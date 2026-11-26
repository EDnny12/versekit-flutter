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
  CatalogDataSource(this.client);
  final http.Client client;
  Future<CatalogResponse> search(String query, String status, int page) async {
    if (!validPublicCatalogQuery(query) ||
        !const ['', 'alive', 'dead', 'unknown'].contains(status)) {
      throw const FormatException('Invalid catalog query');
    }
    final uri = Uri.https('rickandmortyapi.com', '/api/character/', {
      'page': '$page',
      if (query.trim().isNotEmpty) 'name': query.trim(),
      if (status.isNotEmpty) 'status': status,
    });
    final response = await client.get(uri).timeout(const Duration(seconds: 15));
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

  Future<CharacterDto> get(int id) async {
    final response = await client
        .get(Uri.https('rickandmortyapi.com', '/api/character/$id'))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw const CatalogUnavailableException();
    }
    return CharacterDto.fromJson(_object(jsonDecode(response.body)));
  }
}

class LocalDataSource {
  LocalDataSource(this.db);
  final Database db;
  static Future<LocalDataSource> open() async => openAt(
    path.join(await getDatabasesPath(), 'versekit.db'),
    databaseFactory,
  );

  static Future<LocalDataSource> openAt(
    String filename,
    DatabaseFactory factory,
  ) async {
    final db = await factory.openDatabase(
      filename,
      options: OpenDatabaseOptions(
        version: 5,
        onUpgrade: (db, oldVersion, newVersion) async {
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
            for (final row in rows) {
              final profile = row['profile_id'] as int;
              if (profile != lastProfile) {
                lastProfile = profile;
                slot = 0;
              }
              await db.update(
                'dossiers',
                {'atlas_slot': slot++},
                where: 'profile_id = ? AND character_id = ?',
                whereArgs: [profile, row['character_id']],
              );
            }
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
        },
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE profiles (id INTEGER PRIMARY KEY, phone TEXT NOT NULL UNIQUE, query TEXT NOT NULL DEFAULT "", status TEXT NOT NULL DEFAULT "", last_id INTEGER, last_name TEXT)',
          );
          await db.execute(
            'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
          );
          await _createIntelligencePreferences(db);
          await _createPortraitGenerations(db);
          await db.execute(
            'CREATE TABLE dossiers (profile_id INTEGER NOT NULL REFERENCES profiles(id), character_id INTEGER NOT NULL, snapshot TEXT NOT NULL, saved_at TEXT NOT NULL, portrait BLOB, generation INTEGER, atlas_slot INTEGER NOT NULL, PRIMARY KEY(profile_id, character_id))',
          );
          await db.execute(
            'CREATE UNIQUE INDEX dossier_atlas_slots ON dossiers(profile_id, atlas_slot)',
          );
        },
      ),
    );
    return LocalDataSource(db);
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
      "SELECT profiles.* FROM profiles JOIN settings ON settings.value = CAST(profiles.id AS TEXT) WHERE settings.key = 'active'",
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>> signIn(String phone) async =>
      db.transaction((txn) async {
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
    await db.delete('settings', where: 'key = ?', whereArgs: ['active']);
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
    final generation = await db.transaction((txn) async {
      final generation = await txn.insert('portrait_generations', {'id': null});
      await txn.delete(
        'portrait_generations',
        where: 'id = ?',
        whereArgs: [generation],
      );
      final slots = await txn.query(
        'dossiers',
        columns: ['character_id', 'atlas_slot'],
        where: 'profile_id = ?',
        whereArgs: [profile],
      );
      final existing = slots
          .where((row) => row['character_id'] == character.id)
          .firstOrNull;
      final used = slots.map((row) => row['atlas_slot'] as int).toSet();
      var slot = existing?['atlas_slot'] as int? ?? 0;
      if (existing == null) {
        while (used.contains(slot)) {
          slot++;
        }
      }
      await txn.insert('dossiers', {
        'atlas_slot': slot,
        'profile_id': profile,
        'character_id': character.id,
        'snapshot': character.encode(),
        'saved_at': savedAt,
        'generation': generation,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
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
