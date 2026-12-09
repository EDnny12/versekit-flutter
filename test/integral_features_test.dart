import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/data_sources/resources_data_source.dart';
import 'package:versekit/features/research/domain/entities/catalog_resource.dart';

void main() {
  sqfliteFfiInit();
  test('findings migrate, persist offline, isolate profiles and invalidate operations', () async {
    final dir = await Directory.systemTemp.createTemp('versekit-findings-');
    final file = path.join(dir.path, 'data.db');
    var store = await LocalDataSource.openAt(file, databaseFactoryFfi);
    try {
      await store.db.execute('DROP TABLE finding_photo_outbox');
      await store.db.execute('DROP TABLE finding_photo_recovery');
      await store.db.execute('DROP TABLE findings');
      await store.db.execute('DROP TABLE finding_operations');
      await store.db.execute('PRAGMA user_version = 5');
      await store.db.close();
      store = await LocalDataSource.openAt(file, databaseFactoryFfi);
      final a = (await store.signIn('1111111111'))['id'] as int;
      final op = (await store.beginFinding(a))!;
      final timestamp = DateTime.utc(2026, 1, 2, 3, 4);
      expect(
        await store.saveFinding(
          op,
          a,
          12,
          'Synthetic',
          20,
          -100,
          timestamp,
          Uint8List.fromList([1, 2, 3]),
        ),
        isTrue,
      );
      expect(
        await store.saveFinding(
          op,
          a,
          12,
          'Duplicate',
          20,
          -100,
          timestamp,
          Uint8List.fromList([1]),
        ),
        isFalse,
      );
      final retry = (await store.beginFinding(a))!;
      await store.db.execute(
        "CREATE TRIGGER reject_finding BEFORE INSERT ON findings BEGIN SELECT RAISE(ABORT, 'synthetic failure'); END",
      );
      await expectLater(
        store.saveFinding(
          retry,
          a,
          13,
          'Retry',
          20,
          -100,
          timestamp,
          Uint8List.fromList([4]),
        ),
        throwsA(anything),
      );
      await store.db.execute('DROP TRIGGER reject_finding');
      expect(
        await store.saveFinding(
          retry,
          a,
          13,
          'Retry',
          20,
          -100,
          timestamp,
          Uint8List.fromList([4]),
        ),
        isTrue,
      );
      await store.db.delete(
        'findings',
        where: 'character_id = ?',
        whereArgs: [13],
      );
      final rows = await store.findings(a);
      expect(rows.single['character_name'], 'Synthetic');
      expect(rows.single.containsKey('photo'), isFalse);
      final id = rows.single['id'] as int;
      expect(await store.findingPhoto(a, id), [1, 2, 3]);
      final stale = (await store.beginFinding(a))!;
      await store.signOut();
      final b = (await store.signIn('2222222222'))['id'] as int;
      expect(await store.findings(b), isEmpty);
      expect(await store.findingPhoto(b, id), isNull);
      await store.signIn('1111111111');
      expect(
        await store.saveFinding(
          stale,
          a,
          12,
          'Stale',
          20,
          -100,
          timestamp,
          Uint8List.fromList([1]),
        ),
        isFalse,
      );
      final cancelled = (await store.beginFinding(a))!;
      await store.cancelFinding(cancelled, a);
      expect(
        await store.saveFinding(
          cancelled,
          a,
          12,
          'Cancelled',
          20,
          -100,
          timestamp,
          Uint8List.fromList([1]),
        ),
        isFalse,
      );
      await store.db.close();
      store = await LocalDataSource.openAt(file, databaseFactoryFfi);
      expect(
        (await store.findings(a)).single['recorded_at'],
        timestamp.toIso8601String(),
      );
      expect(await store.findingPhoto(a, id), [1, 2, 3]);
    } finally {
      await store.db.close();
      await dir.delete(recursive: true);
    }
  });
  test(
    'catalog resources parse types, paginate, and reject invalid responses',
    () async {
      final client = MockClient((request) async {
        final kind = request.url.pathSegments[1];
        final page = request.url.queryParameters['page'];
        if (page == '3') return http.Response('', 404);
        if (page == '4') return http.Response('', 503);
        return http.Response(
          jsonEncode({
            'info': {
              'next': page == '1'
                  ? 'https://rickandmortyapi.com/api/$kind/?page=2'
                  : null,
            },
            'results': [
              kind == 'episode'
                  ? {
                      'id': 1,
                      'name': 'Pilot',
                      'episode': 'S01E01',
                      'air_date': '2013',
                    }
                  : {
                      'id': 2,
                      'name': 'Earth',
                      'type': 'Planet',
                      'dimension': 'C-137',
                    },
            ],
          }),
          200,
        );
      });
      final source = ResourcesDataSource(client);
      final first = await source.load('episode', 1);
      expect(first.hasNext, isTrue);
      expect((first.items.single as EpisodeResource).episode, 'S01E01');
      expect(
        (await source.load('location', 2)).items.single,
        isA<LocationResource>(),
      );
      expect((await source.load('episode', 3)).items, isEmpty);
      await expectLater(source.load('episode', 4), throwsStateError);
      final invalid = ResourcesDataSource(
        MockClient(
          (_) async => http.Response(
            jsonEncode({
              'info': {'next': 'https://evil.example/api/episode/?page=2'},
              'results': [],
            }),
            200,
          ),
        ),
      );
      await expectLater(invalid.load('episode', 1), throwsFormatException);
      client.close();
    },
  );
}
