import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/features/research/data/repositories/research_repository_impl.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/data/dto/character_dto.dart';

void main() {
  test('normalizes equivalent Mexican forms and rejects invalid input', () {
    expect(normalizePhone('55 1234-5678'), '+525512345678');
    expect(normalizePhone('+52 (55) 1234 5678'), '+525512345678');
    expect(normalizePhone('00525512345678'), '+525512345678');
    expect(normalizePhone('+47 1234 5678'), '+4712345678');
    expect(normalizePhone('0047 1234 5678'), '+4712345678');
    expect(normalizePhone('4712345678'), '+524712345678');
    expect(normalizePhone('+1234'), '+1234');
    expect(normalizePhone('001234'), '+1234');
    expect(normalizePhone('+123'), isNull);
    expect(normalizePhone('+0012345678'), isNull);
    expect(normalizePhone('000012345678'), isNull);
    expect(normalizePhone('+1234567890123456'), isNull);
    expect(normalizePhone('555'), isNull);
    expect(normalizePhone('55abc12345678'), isNull);
  });
  test('snapshot preserves the basic fields offline', () {
    final c = CharacterDto.fromJson({
      'id': 1,
      'name': 'Rick',
      'status': 'Alive',
      'species': 'Human',
      'type': '',
      'gender': 'Male',
      'origin': {'name': 'Earth'},
      'location': {'name': 'Citadel'},
      'image': 'https://example.org/rick',
      'episode': ['https://example.org/1'],
    }).toEntity();
    final restored = CharacterDto.fromJson(
      jsonDecode(CharacterDto.fromEntity(c).encode()) as Map<String, dynamic>,
    ).toEntity();
    expect(restored.name, 'Rick');
    expect(restored.origin, 'Earth');
    expect(restored.episodes, hasLength(1));
  });
  test('outbound catalog rejects private identifiers before HTTP', () async {
    var calls = 0;
    final source = CatalogDataSource(
      MockClient((_) async {
        calls++;
        return http.Response('', 404);
      }),
    );
    for (final query in [
      '55 1234 5678',
      'Juan 55-1234-5678',
      '123456789',
      'usuario 123456',
      'teléfono Juan',
      'tele\u0301fono Juan',
      'dirección Ana',
      'direccio\u0301n Ana',
      'contraseña secreta',
      'password Rick',
      'Clave azul',
      'abc123xyz',
      'PIN 7',
      'recovery phrase',
      'OTP',
      'frases de recuperación',
      'seed phrase',
    ]) {
      await expectLater(source.search(query, '', 1), throwsFormatException);
    }
    expect(calls, 0);
    await source.search('Rick Sanchez', '', 1);
    await source.search('Rick C-137', '', 1);
    await source.search('José', '', 1);
    expect(calls, 3);
  });
  test(
    'catalog maps timeout and transport failures to network failure',
    () async {
      for (final error in [
        TimeoutException('synthetic'),
        const SocketException('synthetic'),
      ]) {
        final repo = CatalogRepositoryImpl(
          CatalogDataSource(MockClient((_) async => throw error)),
        );
        expect(
          (await repo.search('Rick', '', 1)).fold((f) => f.code, (_) => null),
          FailureCode.network,
        );
      }
    },
  );
  test('catalog maps no matches and preserves query parameters', () async {
    final repo = CatalogDataSource(
      MockClient((request) async {
        expect(request.url.queryParameters['name'], 'Rick');
        expect(request.url.queryParameters['status'], 'alive');
        expect(request.url.queryParameters['page'], '2');
        return http.Response('', 404);
      }),
    );
    final result = await repo.search(' Rick ', 'alive', 2);
    expect(result.characters, isEmpty);
    expect(result.hasNext, isFalse);
  });
  test('catalog validates next metadata without following it', () async {
    for (final next in [
      42,
      'https://evil.example/api/character/?page=2',
      'https://rickandmortyapi.com/api/character/?page=9',
    ]) {
      final source = CatalogDataSource(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'results': [],
              'info': {'next': next},
            }),
            200,
          ),
        ),
      );
      await expectLater(source.search('', '', 1), throwsFormatException);
    }
    final source = CatalogDataSource(
      MockClient(
        (_) async => http.Response(
          jsonEncode({
            'results': [],
            'info': {
              'next': 'https://rickandmortyapi.com/api/character/?page=2',
            },
          }),
          200,
        ),
      ),
    );
    expect((await source.search('', '', 1)).hasNext, isTrue);
  });
  test('catalog rejects server failure', () async {
    final repo = CatalogDataSource(
      MockClient((_) async => http.Response('', 500)),
    );
    await expectLater(
      repo.search('', '', 1),
      throwsA(isA<CatalogUnavailableException>()),
    );
  });
  test(
    'repository maps invalid payloads and service failures to typed failures',
    () async {
      final invalid = CatalogRepositoryImpl(
        CatalogDataSource(
          MockClient(
            (_) async =>
                http.Response('{"results":[{"id":"bad"}],"info":{}}', 200),
          ),
        ),
      );
      final unavailable = CatalogRepositoryImpl(
        CatalogDataSource(MockClient((_) async => http.Response('', 500))),
      );
      expect(
        (await invalid.search(
          '',
          '',
          1,
        )).fold((failure) => failure.code, (_) => null),
        FailureCode.invalidData,
      );
      expect(
        (await unavailable.search(
          '',
          '',
          1,
        )).fold((failure) => failure.code, (_) => null),
        FailureCode.unavailable,
      );
    },
  );
}
