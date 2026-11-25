import 'dart:async';
import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/dto/character_dto.dart';
import 'package:versekit/features/research/data/repositories/research_repository_impl.dart';
import 'package:versekit/features/research/domain/entities/character.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'portrait download deduplicates and never attaches to a new save',
    () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp(
        'versekit-portrait-race-',
      );
      final source = await LocalDataSource.openAt(
        path.join(dir.path, 'test.db'),
        databaseFactoryFfi,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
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
      final dto = CharacterDto.fromEntity(character);
      final initial = await source.saveWithGeneration(profile, dto);
      final response = Completer<http.Response>();
      var requests = 0;
      final repository = LocalRepositoryImpl(
        source,
        portraitClient: () => MockClient((request) {
          requests++;
          expect(
            request.url.toString(),
            'https://rickandmortyapi.com/api/character/avatar/1.jpeg',
          );
          expect(request.followRedirects, isFalse);
          return response.future;
        }),
      );
      try {
        final first = repository.downloadPortrait(
          profile,
          1,
          initial.generation,
        );
        final second = repository.downloadPortrait(
          profile,
          1,
          initial.generation,
        );
        while (requests == 0) {
          await Future<void>.delayed(Duration.zero);
        }
        await source.remove(profile, 1);
        final replacement = await source.saveWithGeneration(profile, dto);
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawColor(const ui.Color(0xff123456), ui.BlendMode.src);
        final image = await recorder.endRecording().toImage(1, 1);
        final png = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        image.dispose();
        response.complete(
          http.Response.bytes(png, 200, headers: {'content-type': 'image/png'}),
        );
        expect(await first, isFalse);
        expect(await second, isFalse);
        expect(requests, 1);
        expect(
          (await source.portrait(profile, 1))?.generation,
          replacement.generation,
        );
        expect((await source.portrait(profile, 1))?.bytes, isNull);
        final retry = LocalRepositoryImpl(
          source,
          portraitClient: () => MockClient(
            (_) async => http.Response.bytes(
              png,
              200,
              headers: {'content-type': 'image/png'},
            ),
          ),
        );
        expect(
          await retry.downloadPortrait(profile, 1, replacement.generation),
          isTrue,
        );
        expect((await source.portrait(profile, 1))?.bytes, png);
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
}
