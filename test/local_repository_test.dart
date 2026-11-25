import 'dart:io';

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
