import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/dto/character_dto.dart';
import 'package:versekit/features/research/data/repositories/research_repository_impl.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';

const character = Character(
  id: 1,
  name: 'Synthetic',
  status: 'Alive',
  species: 'Human',
  type: '',
  gender: '',
  origin: '',
  location: '',
  image: '',
  episodes: [],
);

Future<void> historical(
  String file,
  int version, {
  bool nullable = false,
  bool blockIndex = false,
  bool blockBackfill = false,
}) async {
  final db = await databaseFactoryFfi.openDatabase(
    file,
    options: OpenDatabaseOptions(
      version: version,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE profiles (id INTEGER PRIMARY KEY, phone TEXT NOT NULL UNIQUE, query TEXT NOT NULL DEFAULT "", status TEXT NOT NULL DEFAULT "", last_id INTEGER${version >= 4 ? ', last_name TEXT' : ''})',
        );
        await db.execute(
          'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
        );
        if (version >= 2) {
          await db.execute(
            'CREATE TABLE intelligence_preferences (profile_id INTEGER PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE, mode TEXT NOT NULL DEFAULT "automatic", cloud_consent INTEGER NOT NULL DEFAULT 0)',
          );
        }
        if (version >= 3) {
          await db.execute(
            'CREATE TABLE portrait_generations (id INTEGER PRIMARY KEY AUTOINCREMENT)',
          );
        }
        if (version >= 6) {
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
        await db.execute(
          'CREATE TABLE dossiers (profile_id INTEGER NOT NULL REFERENCES profiles(id), character_id INTEGER NOT NULL, snapshot TEXT NOT NULL, saved_at TEXT NOT NULL${version >= 3 ? ', portrait BLOB, generation INTEGER' : ''}${version >= 5 ? ', atlas_slot INTEGER${nullable ? '' : ' NOT NULL'}' : ''}, PRIMARY KEY(profile_id, character_id))',
        );
        if (version >= 5) {
          await db.execute(
            'CREATE UNIQUE INDEX dossier_atlas_slots ON dossiers(profile_id, atlas_slot)',
          );
        }
        await db.insert('profiles', {
          'id': 1,
          'phone': 'synthetic-1',
          'query': 'Q',
        });
        await db.insert('profiles', {'id': 2, 'phone': 'synthetic-2'});
        await db.insert('settings', {'key': 'active', 'value': '1'});
        if (version >= 2) {
          await db.insert('intelligence_preferences', {
            'profile_id': 1,
            'mode': 'rules',
            'cloud_consent': 1,
          });
        }
        if (version >= 6) {
          await db.insert('findings', {
            'profile_id': 1,
            'character_id': 5,
            'character_name': 'F',
            'latitude': 1.0,
            'longitude': 2.0,
            'recorded_at': '2026-01-01',
            'photo': Uint8List.fromList([8, 9]),
          });
          await db.insert('finding_operations', {'profile_id': 1});
        }
        for (var i = 1; i <= 2; i++) {
          await db.insert('dossiers', {
            'rowid': i + 10,
            'profile_id': 1,
            'character_id': i,
            'snapshot': CharacterDto.fromEntity(character.copyWith(id: i))
                .encode(),
            'saved_at': '2026-01-0$i',
            if (version >= 3) 'portrait': Uint8List.fromList([i, 42]),
            if (version >= 3) 'generation': i == 1 ? 17 : null,
            if (version >= 5) 'atlas_slot': i - 1,
          });
        }
        if (blockBackfill) {
          await db.execute('''CREATE TRIGGER mark_first AFTER UPDATE ON dossiers
            WHEN OLD.character_id = 1 BEGIN
            INSERT INTO settings(key, value) VALUES ('batch-marker', 'first');
            END''');
          await db.execute(
            '''CREATE TRIGGER reject_second BEFORE UPDATE ON dossiers
            WHEN OLD.character_id = 2 BEGIN
            SELECT CASE WHEN EXISTS(SELECT 1 FROM settings WHERE key = 'batch-marker')
              THEN RAISE(ABORT, 'second update after first')
              ELSE RAISE(ABORT, 'first update did not run') END;
            END''',
          );
        }
        if (blockIndex) {
          await db.execute('DROP INDEX dossier_atlas_slots');
          await db.execute(
            'CREATE INDEX dossier_atlas_slots ON settings(value)',
          );
        }
      },
    ),
  );
  await db.close();
}

Future<Map<String, Object?>> schema(Database db) async {
  final result = <String, Object?>{};
  for (final table in [
    'profiles',
    'settings',
    'intelligence_preferences',
    'portrait_generations',
    'dossiers',
    'findings',
    'finding_operations',
    'finding_photo_recovery',
  ]) {
    result['$table-columns'] = await db.rawQuery('PRAGMA table_info($table)');
    result['$table-fk'] = await db.rawQuery('PRAGMA foreign_key_list($table)');
    final indices = await db.rawQuery('PRAGMA index_list($table)');
    result['$table-indices'] = indices;
    for (final index in indices) {
      final name = index['name'];
      result['$table-$name'] = await db.rawQuery('PRAGMA index_xinfo($name)');
    }
  }
  return result;
}

void main() {
  sqfliteFfiInit();
  for (final fixture in [
    (1, false),
    (2, false),
    (3, false),
    (4, false),
    (5, false),
    (5, true),
    (6, false),
    (6, true),
    (7, false),
  ]) {
    test(
      'v${fixture.$1} nullable=${fixture.$2} migrates and preserves schema and rows',
      () async {
        final dir = await Directory.systemTemp.createTemp('versekit-audit-');
        final file = path.join(dir.path, 'old.db');
        final fresh = await LocalDataSource.openAt(
          path.join(dir.path, 'fresh.db'),
          databaseFactoryFfi,
        );
        try {
          await historical(file, fixture.$1, nullable: fixture.$2);
          var source = await LocalDataSource.openAt(file, databaseFactoryFfi);
          expect(await schema(source.db), await schema(fresh.db));
          expect(await source.db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(
            (await source.db.rawQuery('PRAGMA foreign_keys'))
                .single
                .values
                .single,
            1,
          );
          final rows = await source.db.rawQuery(
            'SELECT rowid, * FROM dossiers ORDER BY character_id',
          );
          expect(rows.map((r) => r['rowid']), [11, 12]);
          expect(rows.map((r) => r['atlas_slot']), [0, 1]);
          expect(
            rows.map((r) => r['generation']),
            fixture.$1 < 3 ? [-11, -12] : [17, null],
          );
          expect(rows.first['portrait'], fixture.$1 < 3 ? null : [1, 42]);
          expect((await source.activeProfile())!['query'], 'Q');
          if (fixture.$1 >= 2) {
            expect((await source.intelligencePreferences(1))!['mode'], 'rules');
          }
          if (fixture.$1 >= 6) {
            expect((await source.findings(1)).single['character_name'], 'F');
            expect(await source.findingPhoto(1, 1), [8, 9]);
            // A pre-v8 operation cannot have a recovery reservation. The
            // fresh connection reconciles it while preserving saved findings.
            expect(await source.db.query('finding_operations'), isEmpty);
          }
          await expectLater(
            source.db.insert('dossiers', {
              'profile_id': 1,
              'character_id': 9,
              'snapshot': '{}',
              'saved_at': 'x',
              'atlas_slot': null,
            }),
            throwsA(isA<DatabaseException>()),
          );
          await expectLater(
            source.db.insert('dossiers', {
              'profile_id': 1,
              'character_id': 9,
              'snapshot': '{}',
              'saved_at': 'x',
              'atlas_slot': 0,
            }),
            throwsA(isA<DatabaseException>()),
          );
          await expectLater(
            source.db.insert('dossiers', {
              'profile_id': 999,
              'character_id': 9,
              'snapshot': '{}',
              'saved_at': 'x',
              'atlas_slot': 0,
            }),
            throwsA(isA<DatabaseException>()),
          );
          await source.db.close();
          source = await LocalDataSource.openAt(file, databaseFactoryFfi);
          expect((await source.dossiers(1)).length, 2);
          await source.db.close();
        } finally {
          await fresh.db.close();
          await dir.delete(recursive: true);
        }
      },
    );
  }

  test(
    'late migration error rolls back schema, version and rows before retry',
    () async {
      final dir = await Directory.systemTemp.createTemp('versekit-rollback-');
      final file = path.join(dir.path, 'old.db');
      try {
        await historical(file, 6, nullable: true, blockIndex: true);
        await expectLater(
          LocalDataSource.openAt(file, databaseFactoryFfi),
          throwsA(isA<DatabaseException>()),
        );
        final old = await databaseFactoryFfi.openDatabase(file);
        expect(await old.getVersion(), 6);
        expect(
          (await old.rawQuery('PRAGMA table_info(dossiers)'))
              .singleWhere((r) => r['name'] == 'atlas_slot')['notnull'],
          0,
        );
        expect(
          (await old.rawQuery('SELECT rowid, * FROM dossiers ORDER BY rowid'))
              .map((r) => r['rowid']),
          [11, 12],
        );
        expect(
          await old.rawQuery(
            "SELECT name FROM sqlite_master WHERE name = 'dossiers_v7'",
          ),
          isEmpty,
        );
        expect((await old.query('findings')).single['photo'], [8, 9]);
        await old.execute('DROP INDEX dossier_atlas_slots');
        await old.execute(
          'CREATE UNIQUE INDEX dossier_atlas_slots ON dossiers(profile_id, atlas_slot)',
        );
        await old.close();
        final migrated = await LocalDataSource.openAt(file, databaseFactoryFfi);
        expect(await migrated.db.getVersion(), 9);
        expect((await migrated.dossiers(1)).length, 2);
        await migrated.db.close();
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'transaction rollback, gaps, concurrent saves and session exactness',
    () async {
      final dir = await Directory.systemTemp.createTemp('versekit-audit-ops-');
      final source = await LocalDataSource.openAt(
        path.join(dir.path, 'data.db'),
        databaseFactoryFfi,
      );
      try {
        final a = (await source.signIn('synthetic'))['id'] as int;
        for (final value in ['01', '1x', ' 1', '1.0', '']) {
          await source.db.update(
            'settings',
            {'value': value},
            where: 'key = ?',
            whereArgs: ['active'],
          );
          expect(await source.activeProfile(), isNull);
        }
        await source.signIn('synthetic');
        final first = await source.saveWithGeneration(
          a,
          CharacterDto.fromEntity(character),
        );
        await source.attachPortrait(
          a,
          1,
          first.generation,
          Uint8List.fromList([9]),
        );
        await source.db.execute(
          "CREATE TRIGGER reject_update BEFORE UPDATE ON dossiers BEGIN SELECT RAISE(ABORT, 'synthetic'); END",
        );
        await expectLater(
          source.saveWithGeneration(a, CharacterDto.fromEntity(character)),
          throwsA(isA<DatabaseException>()),
        );
        expect((await source.portrait(a, 1))!.bytes, [9]);
        expect((await source.portrait(a, 1))!.generation, first.generation);
        await source.db.execute('DROP TRIGGER reject_update');
        final updated = await source.saveWithGeneration(
          a,
          CharacterDto.fromEntity(character),
        );
        expect(updated.atlasSlot, 0);
        expect(updated.generation, first.generation + 1);
        expect((await source.portrait(a, 1))!.bytes, isNull);
        expect(
          await source.attachPortrait(
            a,
            1,
            first.generation,
            Uint8List.fromList([7]),
          ),
          isFalse,
        );
        final results = await Future.wait(
          [2, 3, 4].map(
            (id) => source.saveWithGeneration(
              a,
              CharacterDto.fromEntity(character.copyWith(id: id)),
            ),
          ),
        );
        expect(results.map((r) => r.atlasSlot).toSet(), {1, 2, 3});
        await source.remove(a, 2);
        expect(
          (await source.saveWithGeneration(
            a,
            CharacterDto.fromEntity(character.copyWith(id: 5)),
          )).atlasSlot,
          1,
        );
        final op = (await source.beginFinding(a))!;
        await source.db.execute(
          "CREATE TRIGGER reject_operation BEFORE DELETE ON finding_operations BEGIN SELECT RAISE(ABORT, 'synthetic'); END",
        );
        await expectLater(
          source.saveFinding(
            op,
            a,
            1,
            'Synthetic',
            1,
            2,
            DateTime.utc(2026),
            Uint8List.fromList([1]),
          ),
          throwsA(isA<DatabaseException>()),
        );
        expect(await source.findings(a), isEmpty);
        expect(await source.db.query('finding_operations'), hasLength(1));
        await source.db.execute('DROP TRIGGER reject_operation');
        expect(
          await source.saveFinding(
            op,
            a,
            1,
            'Synthetic',
            1,
            2,
            DateTime.utc(2026),
            Uint8List.fromList([1]),
          ),
          isTrue,
        );
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'v4 failed second backfill update rolls back first update and schema',
    () async {
      final dir = await Directory.systemTemp.createTemp('versekit-batch-');
      final file = path.join(dir.path, 'old.db');
      try {
        await historical(file, 4, blockBackfill: true);
        await expectLater(
          LocalDataSource.openAt(file, databaseFactoryFfi),
          throwsA(
            isA<DatabaseException>().having(
              (e) => e.toString(),
              'message',
              contains('second update after first'),
            ),
          ),
        );
        final old = await databaseFactoryFfi.openDatabase(file);
        expect(await old.getVersion(), 4);
        expect(
          (await old.rawQuery('PRAGMA table_info(dossiers)'))
              .any((row) => row['name'] == 'atlas_slot'),
          isFalse,
        );
        expect(
          await old.query(
            'settings',
            where: 'key = ?',
            whereArgs: ['batch-marker'],
          ),
          isEmpty,
        );
        expect(
          await old.rawQuery(
            "SELECT name FROM sqlite_master WHERE name IN ('findings', 'finding_operations', 'dossiers_v7', 'dossier_atlas_slots')",
          ),
          isEmpty,
        );
        final rows = await old.rawQuery(
          'SELECT rowid, * FROM dossiers ORDER BY rowid',
        );
        expect(rows.map((r) => r['rowid']), [11, 12]);
        expect(rows.first['portrait'], [1, 42]);
        expect(rows.first['generation'], 17);
        await old.execute('DROP TRIGGER mark_first');
        await old.execute('DROP TRIGGER reject_second');
        await old.close();
        final migrated = await LocalDataSource.openAt(file, databaseFactoryFfi);
        expect((await migrated.dossiers(1)).length, 2);
        expect(await migrated.db.getVersion(), 9);
        await migrated.db.close();
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'production open retries failure and survives provider disposal',
    () async {
      final dir = await Directory.systemTemp.createTemp('versekit-provider-');
      final invalid = File(path.join(dir.path, 'not-a-directory'));
      await invalid.writeAsString('synthetic');
      databaseFactory = null;
      await expectLater(LocalDataSource.open(), throwsA(isA<StateError>()));
      databaseFactory = databaseFactoryFfi;
      await databaseFactoryFfi.setDatabasesPath(invalid.path);
      await expectLater(LocalDataSource.open(), throwsA(anything));
      await databaseFactoryFfi.setDatabasesPath(dir.path);
      final a = ProviderContainer();
      final b = ProviderContainer();
      try {
        final results = await Future.wait([
          a.read(localRepositoryProvider.future),
          b.read(localRepositoryProvider.future),
        ]);
        final sourceA = (results[0] as LocalRepositoryImpl).source;
        final sourceB = (results[1] as LocalRepositoryImpl).source;
        expect(identical(sourceA, sourceB), isTrue);
        final profile = (await sourceA.signIn('synthetic'))['id'];
        a.dispose();
        expect((await sourceB.activeProfile())?['id'], profile);
        await sourceB.save(profile as int, CharacterDto.fromEntity(character));
        expect(await sourceB.dossiers(profile), hasLength(1));
        b.invalidate(localRepositoryProvider);
        final again =
            await b.read(localRepositoryProvider.future) as LocalRepositoryImpl;
        expect((await again.source.activeProfile())?['id'], profile);
        await sourceB.db.close();
      } finally {
        b.dispose();
        await dir.delete(recursive: true);
      }
    },
  );
}
