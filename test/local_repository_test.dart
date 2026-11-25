import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/data/dto/character_dto.dart';
import 'package:versekit/features/research/data/repositories/research_repository_impl.dart';
import 'package:versekit/features/research/domain/use_cases/research_use_cases.dart';

void main() {
  test(
    'v2 portraits migrate, reopen, isolate profiles and reject late writes',
    () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('versekit-portrait-');
      final filename = path.join(dir.path, 'test.db');
      const c = Character(
        id: 1,
        name: 'Rick',
        status: 'Alive',
        species: 'Human',
        type: '',
        gender: 'Male',
        origin: 'Earth',
        location: 'Earth',
        image: '',
        episodes: [],
      );
      final dto = CharacterDto.fromEntity(c);
      try {
        final old = await databaseFactoryFfi.openDatabase(
          filename,
          options: OpenDatabaseOptions(
            version: 2,
            onCreate: (db, _) async {
              await db.execute(
                'CREATE TABLE profiles (id INTEGER PRIMARY KEY, phone TEXT NOT NULL UNIQUE, query TEXT NOT NULL DEFAULT "", status TEXT NOT NULL DEFAULT "", last_id INTEGER)',
              );
              await db.execute(
                'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
              );
              await db.execute(
                'CREATE TABLE intelligence_preferences (profile_id INTEGER PRIMARY KEY REFERENCES profiles(id), mode TEXT NOT NULL, cloud_consent INTEGER NOT NULL)',
              );
              await db.execute(
                'CREATE TABLE dossiers (profile_id INTEGER NOT NULL REFERENCES profiles(id), character_id INTEGER NOT NULL, snapshot TEXT NOT NULL, saved_at TEXT NOT NULL, PRIMARY KEY(profile_id, character_id))',
              );
              await db.insert('profiles', {'id': 1, 'phone': 'one'});
              await db.insert('profiles', {'id': 2, 'phone': 'two'});
              await db.insert('dossiers', {
                'profile_id': 1,
                'character_id': 1,
                'snapshot': dto.encode(),
                'saved_at': '2026-01-01',
              });
            },
          ),
        );
        await old.close();
        var source = await LocalDataSource.openAt(filename, databaseFactoryFfi);
        expect((await source.dossiers(1)).single.character.name, 'Rick');
        expect((await source.portrait(1, 1))?.bytes, isNull);
        expect((await source.dossiers(1)).single.hasPortrait, isFalse);
        await source.signIn('one');
        await source.context(1, lastId: 99, lastName: 'Unsaved Rick');
        final oldGeneration = (await source.portraitGeneration(1, 1))!;
        await source.remove(1, 1);
        await source.save(1, dto);
        await source.save(2, dto);
        final bytes = Uint8List.fromList([1, 2, 3]);
        expect(
          await source.attachPortrait(1, 1, oldGeneration, bytes),
          isFalse,
        );
        final generation = (await source.portraitGeneration(1, 1))!;
        expect(generation, greaterThan(oldGeneration));
        expect(await source.attachPortrait(1, 1, generation, bytes), isTrue);
        expect((await source.portrait(2, 1))?.bytes, isNull);
        await source.db.close();
        source = await LocalDataSource.openAt(filename, databaseFactoryFfi);
        expect((await source.portrait(1, 1))?.bytes, bytes);
        expect((await source.dossiers(1)).single.hasPortrait, isTrue);
        expect((await source.dossiers(2)).single.hasPortrait, isFalse);
        expect((await source.activeProfile())?['last_id'], 99);
        expect((await source.activeProfile())?['last_name'], 'Unsaved Rick');
        await source.remove(1, 1);
        expect(await source.portrait(1, 1), isNull);
        await source.db.close();
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'international and default Mexican identities keep separate dossiers',
    () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('versekit-identities-');
      final filename = path.join(dir.path, 'test.db');
      final source = await LocalDataSource.openAt(filename, databaseFactoryFfi);
      final repository = LocalRepositoryImpl(source);
      final signIn = SignIn(repository);
      const character = Character(
        id: 1,
        name: 'Rick',
        status: 'Alive',
        species: 'Human',
        type: '',
        gender: 'Male',
        origin: 'Earth',
        location: 'Earth',
        image: '',
        episodes: [],
      );
      try {
        final international = (await signIn.execute(
          '+47 1234 5678',
          demoCode,
        )).fold((failure) => throw failure, (profile) => profile);
        await repository.save(international.id, character);
        final equivalent = (await signIn.execute(
          '0047 1234 5678',
          demoCode,
        )).fold((failure) => throw failure, (profile) => profile);
        final mexican = (await signIn.execute(
          '4712345678',
          demoCode,
        )).fold((failure) => throw failure, (profile) => profile);
        expect(equivalent.id, international.id);
        expect(mexican.id, isNot(international.id));
        expect(
          (await repository.dossiers(equivalent.id))
              .fold((failure) => throw failure, (dossiers) => dossiers),
          hasLength(1),
        );
        expect(
          (await repository.dossiers(mexican.id))
              .fold((failure) => throw failure, (dossiers) => dossiers),
          isEmpty,
        );
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'SQLite persists sessions and isolates unique dossiers between profiles',
    () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('versekit-test-');
      final filename = path.join(dir.path, 'test.db');
      const rick = Character(
        id: 1,
        name: 'Rick',
        status: 'Alive',
        species: 'Human',
        type: '',
        gender: 'Male',
        origin: 'Earth',
        location: 'Earth',
        image: '',
        episodes: [],
      );
      try {
        var repo = await LocalDataSource.openAt(filename, databaseFactoryFfi);
        final a = await repo.signIn('+525512345678');
        final aId = a['id'] as int;
        await repo.save(aId, CharacterDto.fromEntity(rick));
        final savedAt = await repo.save(aId, CharacterDto.fromEntity(rick));
        expect((await repo.dossiers(aId)).single.savedAt, savedAt);
        await repo.context(aId, query: 'Rick', lastId: 1);
        // A snapshot produced by the v1 implementation remains readable.
        await repo.db.update(
          'dossiers',
          {
            'snapshot': '{"id":1,"name":"Rick","status":"Alive","species":"Human","type":"","gender":"Male","origin":{"name":"Earth"},"location":{"name":"Earth"},"image":"","episode":["legacy"]}',
          },
          where: 'profile_id = ? AND character_id = ?',
          whereArgs: [aId, 1],
        );
        expect((await repo.dossiers(aId)).single.character.episodes, [
          'legacy',
        ]);
        await repo.signOut();
        expect(await repo.activeProfile(), isNull);
        final b = await repo.signIn('+525576543210');
        final bId = b['id'] as int;
        expect(await repo.dossiers(bId), isEmpty);
        await repo.save(bId, CharacterDto.fromEntity(rick));
        await repo.remove(bId, 1);
        await repo.db.close();
        repo = await LocalDataSource.openAt(filename, databaseFactoryFfi);
        expect((await repo.activeProfile())?['id'], bId);
        expect(await repo.dossiers(bId), isEmpty);
        final restored = await repo.signIn('+525512345678');
        expect(restored['id'], aId);
        expect(restored['query'], 'Rick');
        expect(restored['last_id'], 1);
        expect((await repo.dossiers(aId)).single.character.name, 'Rick');
        await repo.db.close();
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );
}
