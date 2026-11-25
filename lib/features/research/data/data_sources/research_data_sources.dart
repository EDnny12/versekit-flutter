import 'dart:convert';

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
        version: 2,
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) await _createIntelligencePreferences(db);
        },
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE profiles (id INTEGER PRIMARY KEY, phone TEXT NOT NULL UNIQUE, query TEXT NOT NULL DEFAULT "", status TEXT NOT NULL DEFAULT "", last_id INTEGER)',
          );
          await db.execute(
            'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
          );
          await _createIntelligencePreferences(db);
          await db.execute(
            'CREATE TABLE dossiers (profile_id INTEGER NOT NULL REFERENCES profiles(id), character_id INTEGER NOT NULL, snapshot TEXT NOT NULL, saved_at TEXT NOT NULL, PRIMARY KEY(profile_id, character_id))',
          );
        },
      ),
    );
    return LocalDataSource(db);
  }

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
  }) async {
    final values = <String, Object?>{
      'query': ?query,
      'status': ?status,
      'last_id': ?lastId,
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

  Future<List<({CharacterDto character, String savedAt})>> dossiers(
    int profile,
  ) async {
    final rows = await db.query(
      'dossiers',
      where: 'profile_id = ?',
      whereArgs: [profile],
      orderBy: 'saved_at DESC',
    );
    return rows
        .map(
          (r) => (
            character: CharacterDto.fromJson(
              _object(jsonDecode(r['snapshot'] as String)),
            ),
            savedAt: r['saved_at'] as String,
          ),
        )
        .toList();
  }

  Future<String> save(int profile, CharacterDto character) async {
    final savedAt = DateTime.now().toUtc().toIso8601String();
    await db.insert('dossiers', {
      'profile_id': profile,
      'character_id': character.id,
      'snapshot': character.encode(),
      'saved_at': savedAt,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    return savedAt;
  }

  Future<void> remove(int profile, int character) async {
    await db.delete(
      'dossiers',
      where: 'profile_id = ? AND character_id = ?',
      whereArgs: [profile, character],
    );
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const FormatException('Invalid object');
  }
  return value;
}
