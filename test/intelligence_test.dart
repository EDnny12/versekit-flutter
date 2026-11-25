import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/repositories/research_repository_impl.dart';
import 'package:versekit/features/research/domain/entities/intelligence_preferences.dart';
import 'package:versekit/features/research/domain/use_cases/interpret_copilot.dart';

void main() {
  test(
    'v1 migration preserves data and isolates revocable preferences',
    () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('versekit-migration-');
      final filename = path.join(dir.path, 'v1.db');
      final old = await databaseFactoryFfi.openDatabase(
        filename,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute(
              'CREATE TABLE profiles (id INTEGER PRIMARY KEY, phone TEXT NOT NULL UNIQUE, query TEXT NOT NULL DEFAULT "", status TEXT NOT NULL DEFAULT "", last_id INTEGER)',
            );
            await db.execute(
              'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
            );
            await db.execute(
              'CREATE TABLE dossiers (profile_id INTEGER NOT NULL REFERENCES profiles(id), character_id INTEGER NOT NULL, snapshot TEXT NOT NULL, saved_at TEXT NOT NULL, PRIMARY KEY(profile_id, character_id))',
            );
            await db.insert('profiles', {
              'id': 1,
              'phone': '+521234567890',
              'query': 'Rick',
              'status': 'alive',
              'last_id': 1,
            });
            await db.insert('profiles', {
              'id': 2,
              'phone': '+521234567891',
              'query': 'Morty',
              'status': 'dead',
              'last_id': 2,
            });
            await db.insert('dossiers', {
              'profile_id': 1,
              'character_id': 1,
              'snapshot': '{"name":"Rick"}',
              'saved_at': '2026-01-01',
            });
            await db.insert('dossiers', {
              'profile_id': 2,
              'character_id': 2,
              'snapshot': '{"name":"Morty"}',
              'saved_at': '2026-01-02',
            });
            await db.insert('settings', {'key': 'active', 'value': '1'});
          },
        ),
      );
      await old.close();
      final source = await LocalDataSource.openAt(filename, databaseFactoryFfi);
      final repository = LocalRepositoryImpl(source);
      try {
        expect((await source.activeProfile())?['query'], 'Rick');
        expect((await source.activeProfile())?['status'], 'alive');
        expect((await source.activeProfile())?['last_id'], 1);
        expect(
          (await source.db.rawQuery('PRAGMA user_version'))
              .single
              .values
              .single,
          3,
        );
        expect(
          (await source.db.rawQuery('PRAGMA foreign_keys'))
              .single
              .values
              .single,
          1,
        );
        expect(
          await source.db.query('dossiers', orderBy: 'profile_id'),
          hasLength(2),
        );
        expect(
          (await repository.preferences(1)).fold((e) => throw e, (v) => v),
          const IntelligencePreferences(),
        );
        await repository.setPreferences(
          1,
          const IntelligencePreferences(
            mode: IntelligenceMode.cloud,
            cloudConsent: true,
          ),
        );
        expect(
          (await repository.preferences(2)).fold((e) => throw e, (v) => v),
          const IntelligencePreferences(),
        );
        await repository.setPreferences(
          1,
          const IntelligencePreferences(mode: IntelligenceMode.rules),
        );
        await source.db.close();
        final reopened = await LocalDataSource.openAt(
          filename,
          databaseFactoryFfi,
        );
        try {
          expect(
            (await LocalRepositoryImpl(reopened).preferences(1))
                .fold((e) => throw e, (v) => v),
            const IntelligencePreferences(mode: IntelligenceMode.rules),
          );
          expect((await reopened.activeProfile())?['query'], 'Rick');
          expect((await reopened.activeProfile())?['status'], 'alive');
          expect((await reopened.activeProfile())?['last_id'], 1);
          expect(
            (await reopened.db.query(
              'profiles',
              where: 'id = ?',
              whereArgs: [2],
            )).single['query'],
            'Morty',
          );
          expect(
            (await reopened.db.query(
              'dossiers',
              where: 'profile_id = ?',
              whereArgs: [2],
            )).single['snapshot'],
            '{"name":"Morty"}',
          );
          expect(
            (await LocalRepositoryImpl(reopened).preferences(2))
                .fold((e) => throw e, (v) => v),
            const IntelligencePreferences(),
          );
        } finally {
          await reopened.db.close();
        }
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'rules distinguish private requests, bounded public search and ambiguity',
    () {
      const parser = InterpretCopilot();
      expect(
        parser.execute('Muéstrame mis expedientes', '').intent,
        CopilotIntent.searchLocal,
      );
      expect(
        parser.execute('¿Qué tengo disponible sin conexión?', '').intent,
        CopilotIntent.readiness,
      );
      final request = parser.execute('Muéstrame a los Rick vivos', '');
      expect(request.intent, CopilotIntent.searchPublic);
      expect(request.name, 'rick');
      expect(request.status, 'alive');
      expect(
        parser.execute('Compara a Rick Sanchez y Morty Smith', '').intent,
        CopilotIntent.compare,
      );
      expect(
        parser.execute('Busca mi celular 5512345678', '').intent,
        CopilotIntent.unsupported,
      );
      expect(
        parser.execute('Busca https://evil.example', '').intent,
        CopilotIntent.unsupported,
      );
    },
  );
}
