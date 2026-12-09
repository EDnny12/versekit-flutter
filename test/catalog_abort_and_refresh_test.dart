import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/data_sources/resources_data_source.dart';
import 'package:versekit/features/research/data/repositories/research_repository_impl.dart';
import 'package:versekit/features/research/domain/entities/research_models.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';

import 'research_controller_test.dart' as fixtures;

class RefreshCatalog extends fixtures.PagedCatalog {
  bool failFirst = false;
  final calls = <int>[];
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) async {
    calls.add(page);
    if (page == 1 && failFirst) return const Left(Failure(FailureCode.network));
    return super.search(query, status, page);
  }
}

class HangingClient extends http.BaseClient {
  final events = <String>[];
  bool hangBody = false;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final label = request.url.queryParameters['name'] ?? request.url.path;
    events.add('start $label');
    if (hangBody) {
      final stream = StreamController<List<int>>();
      (request as http.AbortableRequest).abortTrigger!.then((_) {
        events.add('abort $label');
        stream.addError(http.RequestAbortedException(request.url));
        stream.close();
      });
      return Future.value(http.StreamedResponse(stream.stream, 200));
    }
    final pending = Completer<http.StreamedResponse>();
    (request as http.AbortableRequest).abortTrigger!.then((_) {
      events.add('abort $label');
      pending.completeError(http.RequestAbortedException(request.url));
    });
    return pending.future;
  }
}

void main() {
  test('failed first page cannot append; retry starts at page one', () async {
    final catalog = RefreshCatalog();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => fixtures.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => catalog),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(researchControllerProvider.future);
    final controller = container.read(researchControllerProvider.notifier);
    await controller.search();
    await controller.search(next: true);
    catalog.failFirst = true;
    await controller.search();
    expect(container.read(researchControllerProvider).value!.error, isTrue);
    await controller.search(next: true);
    expect(catalog.calls, [1, 2, 1]);
    catalog.failFirst = false;
    await controller.search();
    expect(catalog.calls, [1, 2, 1, 1]);
    expect(container.read(researchControllerProvider).value!.page, 1);
  });

  test(
    'changing criteria and disposal abort active catalog transport',
    () async {
      final client = HangingClient();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fixtures.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => CatalogRepositoryImpl(CatalogDataSource(client)),
          ),
        ],
      );
      final sub = container.listen(researchControllerProvider, (_, _) {});
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      controller.setQuery('Rick');
      final first = controller.search();
      await Future<void>.delayed(Duration.zero);
      controller.setQuery('Morty');
      await first;
      final second = controller.search();
      await Future<void>.delayed(Duration.zero);
      container.invalidate(researchControllerProvider);
      await second;
      expect(client.events, [
        'start Rick',
        'abort Rick',
        'start Morty',
        'abort Morty',
      ]);
      sub.close();
      container.dispose();
    },
  );

  for (final detail in [false, true]) {
    for (final hangBody in [false, true]) {
      test(
        'timeout aborts ${detail ? 'detail' : 'search'} ${hangBody ? 'body' : 'request'}',
        () async {
          final client = HangingClient()..hangBody = hangBody;
          final source = CatalogDataSource(
            client,
            timeout: const Duration(milliseconds: 10),
          );
          await expectLater(
            detail ? source.get(1) : source.search('Rick', '', 1),
            throwsA(isA<TimeoutException>()),
          );
          expect(client.events.last, startsWith('abort '));
        },
      );
    }
  }
  test('resource payload requires explicit next', () async {
    final body = jsonEncode({'info': <String, Object?>{}, 'results': []});
    final source = ResourcesDataSource(
      MockClient((_) async => http.Response(body, 200)),
    );
    await expectLater(source.load('episode', 1), throwsFormatException);
    await expectLater(source.load('location', 1), throwsFormatException);
  });
}
