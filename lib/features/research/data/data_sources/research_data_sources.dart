import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../dto/character_dto.dart';
import '../../domain/entities/public_catalog_safety.dart';

class CatalogUnavailableException implements Exception {
  const CatalogUnavailableException();
}

class CatalogResponse {
  const CatalogResponse(this.characters, this.hasNext);
  final List<CharacterDto> characters;
  final bool hasNext;
}

class CatalogDataSource {
  CatalogDataSource(this.client, {this.timeout = const Duration(seconds: 15)});
  final http.Client client;
  final Duration timeout;

  Future<http.Response> _get(Uri uri, Future<void>? abort) async {
    final cancellation = Completer<void>();
    void cancel() {
      if (!cancellation.isCompleted) cancellation.complete();
    }

    abort?.then((_) => cancel());
    final request = http.AbortableRequest(
      'GET',
      uri,
      abortTrigger: cancellation.future,
    );
    return (() async => http.Response.fromStream(
      await client.send(request),
    ))().timeout(
      timeout,
      onTimeout: () async {
        cancel();
        await Future<void>.delayed(Duration.zero);
        throw TimeoutException('Catalog request timed out', timeout);
      },
    );
  }

  Future<CatalogResponse> search(
    String query,
    String status,
    int page, {
    Future<void>? abort,
  }) async {
    if (!validPublicCatalogQuery(query) ||
        !const ['', 'alive', 'dead', 'unknown'].contains(status)) {
      throw const FormatException('Invalid catalog query');
    }
    final uri = Uri.https('rickandmortyapi.com', '/api/character/', {
      'page': '$page',
      if (query.trim().isNotEmpty) 'name': query.trim(),
      if (status.isNotEmpty) 'status': status,
    });
    final response = await _get(uri, abort);
    if (response.statusCode == 404) return const CatalogResponse([], false);
    if (response.statusCode != 200) {
      throw const CatalogUnavailableException();
    }
    final value = jsonDecode(response.body);
    if (value is! Map<String, dynamic> ||
        value['results'] is! List ||
        value['info'] is! Map) {
      throw const FormatException('Invalid catalog');
    }
    if (!(value['info'] as Map).containsKey('next')) {
      throw const FormatException('Missing next page');
    }
    final next = (value['info'] as Map)['next'];
    if (next != null) {
      if (next is! String) throw const FormatException('Invalid next page');
      final uri = Uri.tryParse(next);
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host != 'rickandmortyapi.com' ||
          uri.hasPort ||
          uri.userInfo.isNotEmpty ||
          uri.fragment.isNotEmpty ||
          uri.path != '/api/character/' ||
          int.tryParse(uri.queryParameters['page'] ?? '') != page + 1) {
        throw const FormatException('Invalid next page');
      }
    }
    return CatalogResponse(
      (value['results'] as List)
          .map((e) => CharacterDto.fromJson(_object(e)))
          .toList(),
      next != null,
    );
  }

  Future<CharacterDto> get(int id, {Future<void>? abort}) async {
    final response = await _get(
      Uri.https('rickandmortyapi.com', '/api/character/$id'),
      abort,
    );
    if (response.statusCode != 200) {
      throw const CatalogUnavailableException();
    }
    return CharacterDto.fromJson(_object(jsonDecode(response.body)));
  }
}

class LocalDataSource {
  LocalDataSource(this.db);
  final Database db;
  Future<void> Function()? onPhotoRetirementCommitted;

  // Handles are shared by sqflite, including between repository instances.
  // This process-local ownership deliberately disappears after a restart.
  static final Expando<Set<int>> _findingEditors = Expando();
  Set<int> get _editors => _findingEditors[db] ??= <int>{};
  void claimFindingEditor(int operation) => _editors.add(operation);
  void releaseFindingEditor(int operation) => _editors.remove(operation);

  Future<void> _deleteUnownedFinding(Transaction txn, int operation) async {
    if (_editors.contains(operation)) return;
    await txn.rawDelete(
      'DELETE FROM finding_operations WHERE id = ? AND NOT EXISTS '
      '(SELECT 1 FROM finding_photo_recovery r WHERE r.operation_id = finding_operations.id)',
      [operation],
    );
  }

  Future<void> _expireFindingPhotos(
    Transaction txn,
    int now,
    void Function() retirementAdded,
  ) async {
    final expired = await txn.query(
      'finding_photo_recovery',
      columns: ['operation_id'],
      where: 'expires_at <= ?',
      whereArgs: [now],
    );
    if (expired.isEmpty) return;
    await _retirePhotoRequests(txn, 'expires_at <= ?', [now], retirementAdded);
    await txn.delete(
      'finding_photo_recovery',
      where: 'expires_at <= ?',
      whereArgs: [now],
    );
    for (final row in expired) {
      await _deleteUnownedFinding(txn, row['operation_id'] as int);
    }
  }

  Future<T> _retiringTransaction<T>(
    Future<T> Function(Transaction, void Function()) action,
  ) async {
    var addedRetirement = false;
    final result = await db.transaction(
      (txn) => action(txn, () => addedRetirement = true),
    );
    final callback = onPhotoRetirementCommitted;
    if (addedRetirement && callback != null) {
      unawaited(
        Future<void>.sync(callback).catchError((Object _) {
          // The committed outbox is retried by the next recovery.
        }),
      );
    }
    return result;
  }

  // sqflite shares the handle per path, so it belongs to the process rather
  // than any individual provider container.
  static Future<LocalDataSource>? _production;

  // Schedule opening after the shared future is assigned, including failures
  // thrown synchronously while resolving the database factory.
  static Future<LocalDataSource> open() =>
      _production ??= Future.microtask(_openProduction);

  static Future<LocalDataSource> _openProduction() async {
    try {
      return await openAt(
        path.join(await getDatabasesPath(), 'versekit.db'),
        databaseFactory,
      );
    } catch (_) {
      _production = null;
      rethrow;
    }
  }

  static Future<LocalDataSource> openAt(
    String filename,
    DatabaseFactory factory,
  ) async {
    final db = await factory.openDatabase(
      filename,
      options: OpenDatabaseOptions(
        version: 9,
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 6) await _createFindings(db);
          if (oldVersion < 8) await _createFindingRecovery(db);
          if (oldVersion < 9) {
            await db.execute(
              'ALTER TABLE finding_photo_recovery ADD COLUMN request_id TEXT',
            );
            await db.execute(
              'CREATE UNIQUE INDEX finding_photo_request ON finding_photo_recovery(request_id)',
            );
            await db.execute(
              'CREATE TABLE finding_photo_outbox (request_id TEXT PRIMARY KEY)',
            );
          }
          if (oldVersion < 4) {
            await db.execute('ALTER TABLE profiles ADD COLUMN last_name TEXT');
          }
          if (oldVersion < 5) {
            await db.execute(
              'ALTER TABLE dossiers ADD COLUMN atlas_slot INTEGER',
            );
            final rows = await db.query(
              'dossiers',
              columns: ['profile_id', 'character_id'],
              orderBy: 'profile_id, saved_at, character_id',
            );
            var lastProfile = -1;
            var slot = 0;
            final batch = db.batch();
            for (final row in rows) {
              final profile = row['profile_id'] as int;
              if (profile != lastProfile) {
                lastProfile = profile;
                slot = 0;
              }
              batch.update(
                'dossiers',
                {'atlas_slot': slot++},
                where: 'profile_id = ? AND character_id = ?',
                whereArgs: [profile, row['character_id']],
              );
            }
            await batch.commit(noResult: true);
            await db.execute(
              'CREATE UNIQUE INDEX dossier_atlas_slots ON dossiers(profile_id, atlas_slot)',
            );
          }
          if (oldVersion < 2) await _createIntelligencePreferences(db);
          if (oldVersion < 3) {
            await db.execute('ALTER TABLE dossiers ADD COLUMN portrait BLOB');
            await db.execute(
              'ALTER TABLE dossiers ADD COLUMN generation INTEGER',
            );
            await _createPortraitGenerations(db);
            await db.execute('UPDATE dossiers SET generation = -rowid');
          }
          if (oldVersion < 7) {
            final columns = await db.rawQuery('PRAGMA table_info(dossiers)');
            final atlas = columns.singleWhere((c) => c['name'] == 'atlas_slot');
            if (atlas['notnull'] == 0) {
              await _createDossiers(db, 'dossiers_v7');
              await db.execute(
                '''INSERT INTO dossiers_v7
                (rowid, profile_id, character_id, snapshot, saved_at, portrait, generation, atlas_slot)
                SELECT rowid, profile_id, character_id, snapshot, saved_at, portrait, generation, atlas_slot FROM dossiers''',
              );
              await db.execute('DROP TABLE dossiers');
              await db.execute('ALTER TABLE dossiers_v7 RENAME TO dossiers');
              await db.execute(
                'CREATE UNIQUE INDEX dossier_atlas_slots ON dossiers(profile_id, atlas_slot)',
              );
            }
          }
        },
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        // Called only for a newly opened single-instance handle, before it is
        // returned to callers. Reservations remain available for recovery.
        onOpen: (db) => db.rawDelete(
          'DELETE FROM finding_operations WHERE NOT EXISTS '
          '(SELECT 1 FROM finding_photo_recovery r WHERE r.operation_id = finding_operations.id)',
        ),
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE profiles (id INTEGER PRIMARY KEY, phone TEXT NOT NULL UNIQUE, query TEXT NOT NULL DEFAULT "", status TEXT NOT NULL DEFAULT "", last_id INTEGER, last_name TEXT)',
          );
          await db.execute(
            'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
          );
          await _createIntelligencePreferences(db);
          await _createPortraitGenerations(db);
          await _createFindings(db);
          await _createFindingRecovery(db);
          await db.execute(
            'ALTER TABLE finding_photo_recovery ADD COLUMN request_id TEXT',
          );
          await db.execute(
            'CREATE UNIQUE INDEX finding_photo_request ON finding_photo_recovery(request_id)',
          );
          await db.execute(
            'CREATE TABLE finding_photo_outbox (request_id TEXT PRIMARY KEY)',
          );
          await _createDossiers(db, 'dossiers');
          await db.execute(
            'CREATE UNIQUE INDEX dossier_atlas_slots ON dossiers(profile_id, atlas_slot)',
          );
        },
      ),
    );
    return LocalDataSource(db);
  }

  static Future<void> _createDossiers(Database db, String table) => db.execute(
    'CREATE TABLE $table (profile_id INTEGER NOT NULL REFERENCES profiles(id), character_id INTEGER NOT NULL, snapshot TEXT NOT NULL, saved_at TEXT NOT NULL, portrait BLOB, generation INTEGER, atlas_slot INTEGER NOT NULL, PRIMARY KEY(profile_id, character_id))',
  );

  static Future<void> _createFindings(Database db) async {
    await db.execute(
      'CREATE TABLE finding_operations (id INTEGER PRIMARY KEY AUTOINCREMENT, profile_id INTEGER NOT NULL REFERENCES profiles(id))',
    );
    await db.execute(
      'CREATE TABLE findings (id INTEGER PRIMARY KEY AUTOINCREMENT, profile_id INTEGER NOT NULL REFERENCES profiles(id), character_id INTEGER NOT NULL, character_name TEXT NOT NULL, latitude REAL NOT NULL, longitude REAL NOT NULL, recorded_at TEXT NOT NULL, photo BLOB NOT NULL)',
    );
    await db.execute(
      'CREATE INDEX findings_profile ON findings(profile_id, recorded_at)',
    );
  }

  static Future<void> _createFindingRecovery(Database db) => db.execute(
    'CREATE TABLE finding_photo_recovery (slot INTEGER PRIMARY KEY CHECK(slot = 1), operation_id INTEGER NOT NULL REFERENCES finding_operations(id) ON DELETE CASCADE, character_id INTEGER NOT NULL, snapshot TEXT NOT NULL, expires_at INTEGER NOT NULL, pending INTEGER NOT NULL, photo BLOB)',
  );

  Future<bool> prepareFindingPhoto(
    int operation,
    int profile,
    int character,
    String snapshot, {
    String? requestId,
  }) => _retiringTransaction((txn, retirementAdded) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _expireFindingPhotos(txn, now, retirementAdded);
    final valid = await txn.rawQuery(
      "SELECT o.id FROM finding_operations o JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE o.id = ? AND o.profile_id = ?",
      [operation, profile],
    );
    if (valid.isEmpty) return false;
    final existing = await txn.query(
      'finding_photo_recovery',
      columns: ['operation_id', 'character_id', 'pending'],
    );
    if (existing.isNotEmpty && existing.single['operation_id'] != operation) {
      return false;
    }
    if (existing.isNotEmpty && existing.single['pending'] == 1) return false;
    if (existing.isEmpty) {
      await txn.insert('finding_photo_recovery', {
        'slot': 1,
        'operation_id': operation,
        'character_id': character,
        'snapshot': snapshot,
        'expires_at': now + const Duration(days: 1).inMilliseconds,
        'pending': 1,
        'request_id': requestId,
      });
    } else {
      if (existing.single['character_id'] != character) return false;
      await txn.update('finding_photo_recovery', {
        'pending': 1,
        'request_id': requestId,
        'expires_at': now + const Duration(days: 1).inMilliseconds,
      }, where: 'slot = 1');
    }
    return true;
  });

  static Future<void> _retirePhotoRequests(
    Transaction txn,
    String where,
    List<Object?> arguments,
    void Function() retirementAdded,
  ) async {
    final added = await txn.rawUpdate(
      'INSERT OR IGNORE INTO finding_photo_outbox (request_id) '
      'SELECT request_id FROM finding_photo_recovery '
      'WHERE request_id IS NOT NULL AND ($where)',
      arguments,
    );
    if (added > 0) retirementAdded();
  }

  Future<Map<String, Object?>?> pendingFindingPhotoRequest() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return _retiringTransaction((txn, retirementAdded) async {
      await _expireFindingPhotos(txn, now, retirementAdded);
      final rows = await txn.rawQuery(
        "SELECT r.operation_id, r.character_id, r.request_id FROM finding_photo_recovery r JOIN finding_operations o ON o.id = r.operation_id JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE r.pending = 1",
      );
      return rows.isEmpty ? null : rows.single;
    });
  }

  Future<Map<String, Object?>?> findingPhotoReservation(int profile) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return _retiringTransaction((txn, retirementAdded) async {
      await _expireFindingPhotos(txn, now, retirementAdded);
      final rows = await txn.rawQuery(
        "SELECT r.operation_id, r.character_id, r.request_id, r.pending, r.photo IS NOT NULL AS has_photo FROM finding_photo_recovery r JOIN finding_operations o ON o.id = r.operation_id JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE o.profile_id = ? AND r.expires_at > ?",
        [profile, now],
      );
      return rows.isEmpty ? null : rows.single;
    });
  }

  Future<bool> discardFindingPhotoReservation(
    int profile,
    int operation,
    int character,
    String? requestId,
    bool pending, {
    required bool preservePhoto,
  }) => _retiringTransaction((txn, retirementAdded) async {
    final rows = await txn.rawQuery(
      "SELECT r.photo IS NOT NULL AS has_photo FROM finding_photo_recovery r JOIN finding_operations o ON o.id = r.operation_id JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE o.profile_id = ? AND r.operation_id = ? AND r.character_id = ? AND r.request_id IS ? AND r.pending = ? AND r.expires_at > ?",
      [
        profile,
        operation,
        character,
        requestId,
        pending ? 1 : 0,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
    if (rows.isEmpty) return false;
    await _retirePhotoRequests(txn, 'operation_id = ?', [
      operation,
    ], retirementAdded);
    if (preservePhoto && rows.single['has_photo'] == 1) {
      await txn.update(
        'finding_photo_recovery',
        {'pending': 0, 'request_id': null},
        where: 'operation_id = ?',
        whereArgs: [operation],
      );
    } else {
      await txn.delete(
        'finding_photo_recovery',
        where: 'operation_id = ?',
        whereArgs: [operation],
      );
      await _deleteUnownedFinding(txn, operation);
    }
    return true;
  });

  Future<List<String>> photoRequestsToRetire() async => (await db.query(
    'finding_photo_outbox',
    columns: ['request_id'],
  )).map((row) => row['request_id'] as String).toList();

  Future<void> photoRequestRetired(String requestId) async {
    await db.delete(
      'finding_photo_outbox',
      where: 'request_id = ?',
      whereArgs: [requestId],
    );
  }

  Future<bool> settleFindingPhotoRequest(
    String requestId,
    Uint8List? photo, {
    bool failed = false,
  }) => _retiringTransaction((txn, retirementAdded) async {
    final rows = await txn.rawQuery(
      "SELECT r.operation_id, r.snapshot, r.photo IS NOT NULL AS has_photo, o.profile_id FROM finding_photo_recovery r JOIN finding_operations o ON o.id = r.operation_id JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE r.request_id = ? AND r.pending = 1 AND r.expires_at > ?",
      [requestId, DateTime.now().millisecondsSinceEpoch],
    );
    final added = await txn.rawUpdate(
      'INSERT OR IGNORE INTO finding_photo_outbox (request_id) VALUES (?)',
      [requestId],
    );
    if (added > 0) retirementAdded();
    if (rows.isEmpty) return false;
    final row = rows.single;
    if (failed) {
      await txn.insert('settings', {
        'key': 'finding_recovery_error_${row['profile_id']}',
        'value': row['snapshot'],
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    if (photo == null && row['has_photo'] == 0) {
      await txn.delete(
        'finding_photo_recovery',
        where: 'request_id = ?',
        whereArgs: [requestId],
      );
      await _deleteUnownedFinding(txn, row['operation_id'] as int);
    } else {
      await txn.rawUpdate(
        'UPDATE finding_photo_recovery SET pending = 0, photo = COALESCE(?, photo), request_id = NULL WHERE request_id = ?',
        [photo, requestId],
      );
    }
    return true;
  });

  Future<bool> finishFindingPhoto(int operation, Uint8List? photo) =>
      db.transaction((txn) async {
        final updated = await txn.rawUpdate(
          "UPDATE finding_photo_recovery SET pending = 0, photo = COALESCE(?, photo) WHERE operation_id = ? AND pending = 1 AND request_id IS NULL AND expires_at > ? AND EXISTS (SELECT 1 FROM finding_operations o JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE o.id = finding_photo_recovery.operation_id)",
          [photo, operation, DateTime.now().millisecondsSinceEpoch],
        );
        if (updated != 0) {
          final deleted = await txn.delete(
            'finding_photo_recovery',
            where: 'operation_id = ? AND pending = 0 AND photo IS NULL',
            whereArgs: [operation],
          );
          if (deleted != 0) await _deleteUnownedFinding(txn, operation);
        }
        return updated != 0;
      });

  Future<void> failFindingPhotoRecovery(int operation) =>
      db.transaction((txn) async {
        final rows = await txn.rawQuery(
          "SELECT r.snapshot, r.photo IS NOT NULL AS has_photo, o.profile_id FROM finding_photo_recovery r JOIN finding_operations o ON o.id = r.operation_id JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE r.operation_id = ? AND r.pending = 1 AND r.expires_at > ?",
          [operation, DateTime.now().millisecondsSinceEpoch],
        );
        if (rows.isEmpty) return;
        await txn.insert('settings', {
          'key': 'finding_recovery_error_${rows.single['profile_id']}',
          'value': rows.single['snapshot'],
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        if (rows.single['has_photo'] == 1) {
          await txn.update(
            'finding_photo_recovery',
            {'pending': 0},
            where: 'operation_id = ?',
            whereArgs: [operation],
          );
        } else {
          await txn.delete(
            'finding_photo_recovery',
            where: 'operation_id = ?',
            whereArgs: [operation],
          );
          await _deleteUnownedFinding(txn, operation);
        }
      });

  Future<String?> findingRecoveryError(int profile) async {
    final rows = await db.rawQuery(
      "SELECT e.value FROM settings e JOIN settings s ON s.key = 'active' AND s.value = ? WHERE e.key = ?",
      ['$profile', 'finding_recovery_error_$profile'],
    );
    return rows.isEmpty ? null : rows.single['value'] as String;
  }

  Future<void> clearFindingRecoveryError(int profile) async {
    await db.delete(
      'settings',
      where: 'key = ?',
      whereArgs: ['finding_recovery_error_$profile'],
    );
  }

  Future<int?> pendingFindingPhoto() async {
    final row = await pendingFindingPhotoRequest();
    return row?['operation_id'] as int?;
  }

  Future<String?> recoveredFindingSnapshot(int profile) =>
      _retiringTransaction((txn, retirementAdded) async {
        final now = DateTime.now().millisecondsSinceEpoch;
        await _expireFindingPhotos(txn, now, retirementAdded);
        final rows = await txn.rawQuery(
          "SELECT r.snapshot FROM finding_photo_recovery r JOIN finding_operations o ON o.id = r.operation_id JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE o.profile_id = ? AND r.pending = 0 AND r.photo IS NOT NULL AND r.expires_at > ?",
          [profile, now],
        );
        return rows.isEmpty ? null : rows.single['snapshot'] as String;
      });

  Future<Uint8List?> restoreFindingPhoto(
    int operation,
    int profile,
    int character,
  ) => _retiringTransaction((txn, retirementAdded) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _expireFindingPhotos(txn, now, retirementAdded);
    final rows = await txn.rawQuery(
      "SELECT r.operation_id, r.photo FROM finding_photo_recovery r JOIN finding_operations o ON o.id = r.operation_id JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE o.profile_id = ? AND r.character_id = ? AND r.pending = 0 AND r.photo IS NOT NULL AND EXISTS (SELECT 1 FROM finding_operations n WHERE n.id = ? AND n.profile_id = o.profile_id)",
      [profile, character, operation],
    );
    if (rows.isEmpty) return null;
    final oldOperation = rows.single['operation_id'] as int;
    await txn.update('finding_photo_recovery', {
      'operation_id': operation,
    }, where: 'slot = 1');
    if (oldOperation != operation) {
      await _deleteUnownedFinding(txn, oldOperation);
    }
    return rows.single['photo'] as Uint8List;
  });

  Future<int?> beginFinding(int profile) => db.transaction((txn) async {
    final active = await txn.query(
      'settings',
      where: "key = 'active' AND value = ?",
      whereArgs: ['$profile'],
    );
    if (active.isEmpty) return null;
    return txn.insert('finding_operations', {'profile_id': profile});
  });

  Future<void> cancelUnreservedFinding(int operation, int profile) async {
    await db.rawDelete(
      'DELETE FROM finding_operations WHERE id = ? AND profile_id = ? AND NOT EXISTS (SELECT 1 FROM finding_photo_recovery r WHERE r.operation_id = finding_operations.id)',
      [operation, profile],
    );
  }

  Future<void> cancelFinding(int operation, int profile) async {
    await _retiringTransaction((txn, retirementAdded) async {
      await _retirePhotoRequests(
        txn,
        'operation_id = ? AND EXISTS (SELECT 1 FROM finding_operations o WHERE o.id = operation_id AND o.profile_id = ?)',
        [operation, profile],
        retirementAdded,
      );
      await txn.delete(
        'finding_operations',
        where: 'id = ? AND profile_id = ?',
        whereArgs: [operation, profile],
      );
    });
  }

  Future<bool> saveFinding(
    int operation,
    int profile,
    int character,
    String name,
    double latitude,
    double longitude,
    DateTime date,
    Uint8List photo,
  ) => _retiringTransaction((txn, retirementAdded) async {
    final rows = await txn.rawQuery(
      "SELECT o.id FROM finding_operations o JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE o.id = ? AND o.profile_id = ?",
      [operation, profile],
    );
    if (rows.isEmpty) return false;
    await txn.insert('findings', {
      'profile_id': profile,
      'character_id': character,
      'character_name': name,
      'latitude': latitude,
      'longitude': longitude,
      'recorded_at': date.toUtc().toIso8601String(),
      'photo': photo,
    });
    await _retirePhotoRequests(txn, 'operation_id = ?', [
      operation,
    ], retirementAdded);
    await txn.delete(
      'finding_operations',
      where: 'id = ?',
      whereArgs: [operation],
    );
    return true;
  });

  Future<List<Map<String, Object?>>> findings(int profile) => db.query(
    'findings',
    columns: [
      'id',
      'character_id',
      'character_name',
      'latitude',
      'longitude',
      'recorded_at',
    ],
    where: 'profile_id = ?',
    whereArgs: [profile],
    orderBy: 'recorded_at DESC, id DESC',
  );
  Future<Uint8List?> findingPhoto(int profile, int id) async {
    final rows = await db.query(
      'findings',
      columns: ['photo'],
      where: 'profile_id = ? AND id = ?',
      whereArgs: [profile, id],
    );
    return rows.isEmpty ? null : rows.single['photo'] as Uint8List;
  }

  static Future<void> _createPortraitGenerations(Database db) => db.execute(
    'CREATE TABLE portrait_generations (id INTEGER PRIMARY KEY AUTOINCREMENT)',
  );

  static Future<void> _createIntelligencePreferences(Database db) => db.execute(
    'CREATE TABLE intelligence_preferences (profile_id INTEGER PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE, mode TEXT NOT NULL DEFAULT "automatic", cloud_consent INTEGER NOT NULL DEFAULT 0)',
  );

  Future<Map<String, Object?>?> intelligencePreferences(int profile) async {
    final rows = await db.query(
      'intelligence_preferences',
      where: 'profile_id = ?',
      whereArgs: [profile],
    );
    return rows.isEmpty ? null : rows.single;
  }

  Future<void> setIntelligencePreferences(
    int profile,
    String mode,
    bool consent,
  ) async {
    await db.insert('intelligence_preferences', {
      'profile_id': profile,
      'mode': mode,
      'cloud_consent': consent ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, Object?>?> activeProfile() async {
    final rows = await db.rawQuery(
      "SELECT profiles.* FROM settings JOIN profiles ON profiles.id = CAST(settings.value AS INTEGER) AND settings.value = CAST(profiles.id AS TEXT) WHERE settings.key = 'active'",
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>> signIn(String phone) async =>
      _retiringTransaction((txn, retirementAdded) async {
        await _retirePhotoRequests(txn, '1 = 1', [], retirementAdded);
        await txn.delete('finding_operations');
        await txn.delete(
          'settings',
          where: "key LIKE 'finding_recovery_error_%'",
        );
        await txn.insert('profiles', {
          'phone': phone,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
        final row = (await txn.query(
          'profiles',
          where: 'phone = ?',
          whereArgs: [phone],
        )).single;
        await txn.insert('settings', {
          'key': 'active',
          'value': '${row['id']}',
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        return row;
      });
  Future<void> signOut() async {
    await _retiringTransaction((txn, retirementAdded) async {
      await _retirePhotoRequests(txn, '1 = 1', [], retirementAdded);
      await txn.delete('finding_operations');
      await txn.delete(
        'settings',
        where: "key LIKE 'finding_recovery_error_%'",
      );
      await txn.delete('settings', where: 'key = ?', whereArgs: ['active']);
    });
  }

  Future<void> context(
    int profile, {
    String? query,
    String? status,
    int? lastId,
    String? lastName,
  }) async {
    final values = <String, Object?>{
      'query': ?query,
      'status': ?status,
      'last_id': ?lastId,
      if (lastId != null) 'last_name': lastName,
    };
    if (values.isNotEmpty) {
      await db.update(
        'profiles',
        values,
        where: 'id = ?',
        whereArgs: [profile],
      );
    }
  }

  Future<
    List<
      ({
        CharacterDto character,
        String savedAt,
        int? generation,
        bool hasPortrait,
        int? atlasSlot,
      })
    >
  >
  dossiers(int profile) async {
    final rows = await db.rawQuery(
      'SELECT snapshot, saved_at, generation, atlas_slot, portrait IS NOT NULL AS has_portrait FROM dossiers WHERE profile_id = ? ORDER BY saved_at DESC',
      [profile],
    );
    return rows
        .map(
          (r) => (
            character: CharacterDto.fromJson(
              _object(jsonDecode(r['snapshot'] as String)),
            ),
            savedAt: r['saved_at'] as String,
            generation: r['generation'] as int?,
            hasPortrait: r['has_portrait'] == 1,
            atlasSlot: r['atlas_slot'] as int?,
          ),
        )
        .toList();
  }

  Future<String> save(int profile, CharacterDto character) async =>
      (await saveWithGeneration(profile, character)).savedAt;

  Future<({String savedAt, int generation, int atlasSlot})> saveWithGeneration(
    int profile,
    CharacterDto character,
  ) async {
    final savedAt = DateTime.now().toUtc().toIso8601String();
    final snapshot = character.encode();
    final generation = await db.transaction((txn) async {
      final generation = await txn.insert('portrait_generations', {'id': null});
      await txn.delete(
        'portrait_generations',
        where: 'id = ?',
        whereArgs: [generation],
      );
      final existing = await txn.query(
        'dossiers',
        columns: ['atlas_slot'],
        where: 'profile_id = ? AND character_id = ?',
        whereArgs: [profile, character.id],
      );
      if (existing.isNotEmpty) {
        final slot = existing.single['atlas_slot'] as int;
        await txn.update(
          'dossiers',
          {
            'snapshot': snapshot,
            'saved_at': savedAt,
            'generation': generation,
            'portrait': null,
          },
          where: 'profile_id = ? AND character_id = ?',
          whereArgs: [profile, character.id],
        );
        return (generation: generation, atlasSlot: slot);
      }
      final gaps = await txn.rawQuery(
        '''
        SELECT CASE WHEN NOT EXISTS (
          SELECT 1 FROM dossiers WHERE profile_id = ? AND atlas_slot = 0
        ) THEN 0 ELSE (
          SELECT d.atlas_slot + 1 FROM dossiers d
          WHERE d.profile_id = ? AND NOT EXISTS (
            SELECT 1 FROM dossiers next
            WHERE next.profile_id = d.profile_id AND next.atlas_slot = d.atlas_slot + 1
          ) ORDER BY d.atlas_slot LIMIT 1
        ) END AS slot
      ''',
        [profile, profile],
      );
      final slot = gaps.single['slot'] as int;
      await txn.insert('dossiers', {
        'atlas_slot': slot,
        'profile_id': profile,
        'character_id': character.id,
        'snapshot': snapshot,
        'saved_at': savedAt,
        'generation': generation,
      });
      return (generation: generation, atlasSlot: slot);
    });
    return (
      savedAt: savedAt,
      generation: generation.generation,
      atlasSlot: generation.atlasSlot,
    );
  }

  Future<({int? generation, Uint8List? bytes})?> portrait(
    int profile,
    int character,
  ) async {
    final rows = await db.query(
      'dossiers',
      columns: ['generation', 'portrait'],
      where: 'profile_id = ? AND character_id = ?',
      whereArgs: [profile, character],
    );
    if (rows.isEmpty) return null;
    return (
      generation: rows.single['generation'] as int?,
      bytes: rows.single['portrait'] as Uint8List?,
    );
  }

  Future<int?> portraitGeneration(int profile, int character) => db.transaction(
    (txn) async {
      final rows = await txn.query(
        'dossiers',
        columns: ['generation'],
        where: 'profile_id = ? AND character_id = ?',
        whereArgs: [profile, character],
      );
      if (rows.isEmpty) return null;
      final existing = rows.single['generation'] as int?;
      if (existing != null) return existing;
      final generation = await txn.insert('portrait_generations', {'id': null});
      await txn.delete(
        'portrait_generations',
        where: 'id = ?',
        whereArgs: [generation],
      );
      await txn.update(
        'dossiers',
        {'generation': generation},
        where: 'profile_id = ? AND character_id = ? AND generation IS NULL',
        whereArgs: [profile, character],
      );
      return generation;
    },
  );

  Future<bool> attachPortrait(
    int profile,
    int character,
    int generation,
    Uint8List bytes,
  ) async =>
      await db.update(
        'dossiers',
        {'portrait': bytes},
        where: 'profile_id = ? AND character_id = ? AND generation = ?',
        whereArgs: [profile, character, generation],
      ) ==
      1;

  Future<({int characterId, int slot})?> remove(
    int profile,
    int character,
  ) async {
    return db.transaction((txn) async {
      final rows = await txn.query(
        'dossiers',
        columns: ['atlas_slot'],
        where: 'profile_id = ? AND character_id = ?',
        whereArgs: [profile, character],
      );
      if (rows.isEmpty) return null;
      final slot = rows.single['atlas_slot'] as int;
      await txn.delete(
        'dossiers',
        where: 'profile_id = ? AND character_id = ?',
        whereArgs: [profile, character],
      );
      if (slot < 10) {
        final overflow = await txn.query(
          'dossiers',
          columns: ['character_id'],
          where: 'profile_id = ? AND atlas_slot >= 10',
          whereArgs: [profile],
          orderBy: 'atlas_slot',
          limit: 1,
        );
        if (overflow.isNotEmpty) {
          await txn.update(
            'dossiers',
            {'atlas_slot': slot},
            where: 'profile_id = ? AND character_id = ?',
            whereArgs: [profile, overflow.single['character_id']],
          );
          return (
            characterId: overflow.single['character_id'] as int,
            slot: slot,
          );
        }
      }
      return null;
    });
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const FormatException('Invalid object');
  }
  return value;
}
