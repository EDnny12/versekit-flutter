import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:versekit/features/research/data/data_sources/resources_data_source.dart';
import 'package:versekit/features/research/domain/entities/catalog_resource.dart';
import 'package:versekit/features/research/domain/repositories/resources_repository.dart';
import 'package:versekit/features/research/presentation/providers/resources_provider.dart';

class PendingResources implements ResourcesRepository {
  final pending = Completer<ResourcePage>();
  @override
  Future<ResourcePage> load(String kind, int page, {Future<void>? abort}) =>
      pending.future;
}

class AbortTrackingClient extends http.BaseClient {
  final events = <String>[];
  bool hangNextPage = true;
  bool hangBody = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final page = int.parse(request.url.queryParameters['page']!);
    events.add('start $page');
    if (page == 2 && hangNextPage) {
      hangNextPage = false;
      final abort = (request as http.AbortableRequest).abortTrigger!;
      if (hangBody) {
        final stream = StreamController<List<int>>();
        abort.then((_) {
          events.add('abort $page');
          stream.addError(http.RequestAbortedException(request.url));
          stream.close();
        });
        return Future.value(http.StreamedResponse(stream.stream, 200));
      }
      final response = Completer<http.StreamedResponse>();
      abort.then((_) {
        events.add('abort $page');
        response.completeError(http.RequestAbortedException(request.url));
      });
      return response.future;
    }
    final body = jsonEncode({
      'info': {
        'next': page == 1
            ? 'https://rickandmortyapi.com/api/episode/?page=2'
            : null,
      },
      'results': [
        {
          'id': page,
          'name': 'Episode $page',
          'episode': 'S01E0$page',
          'air_date': '2013',
        },
      ],
    });
    return Future.value(
      http.StreamedResponse(Stream.value(utf8.encode(body)), 200),
    );
  }
}

void main() {
  for (final hangBody in [false, true]) {
    test(
      'timeout aborts ${hangBody ? 'response body' : 'request'} before retry and retains page',
      () async {
        final client = AbortTrackingClient()..hangBody = hangBody;
        final container = ProviderContainer(
          overrides: [
            loadResourcesProvider.overrideWith(
              (ref) => LoadResources(
                ResourcesDataSource(
                  client,
                  timeout: const Duration(milliseconds: 20),
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        final provider = resourceControllerProvider('episode');
        final subscription = container.listen(provider, (_, _) {});
        addTearDown(subscription.close);
        final controller = container.read(provider.notifier);
        await controller.load();
        await controller.load();
        expect(container.read(provider).page, 1);
        expect(container.read(provider).items, hasLength(1));
        expect(container.read(provider).error, isTrue);
        await controller.load();
        expect(client.events, ['start 1', 'start 2', 'abort 2', 'start 2']);
        expect(container.read(provider).page, 2);
        expect(container.read(provider).items, hasLength(2));
        expect(container.read(provider).hasNext, isFalse);
      },
    );
  }

  test('invalidating a controller aborts its active transport', () async {
    final client = AbortTrackingClient();
    final container = ProviderContainer(
      overrides: [
        loadResourcesProvider.overrideWith(
          (ref) => LoadResources(ResourcesDataSource(client)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final provider = resourceControllerProvider('episode');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    final controller = container.read(provider.notifier);
    await controller.load();
    final pending = controller.load();
    container.invalidate(provider);
    await pending;
    expect(client.events, ['start 1', 'start 2', 'abort 2']);
  });

  test('invalidated request cannot overwrite a new controller state', () async {
    final repository = PendingResources();
    final container = ProviderContainer(
      overrides: [
        loadResourcesProvider.overrideWith((ref) => LoadResources(repository)),
      ],
    );
    addTearDown(container.dispose);
    final provider = resourceControllerProvider('episode');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    final request = container.read(provider.notifier).load();
    container.invalidate(provider);
    await container.pump();
    repository.pending.complete(const ResourcePage([], false));
    await request;
    expect(container.read(provider).page, 0);
    expect(container.read(provider).loading, isFalse);
  });

  test('dependency remains alive during a delayed catalog request', () async {
    final repository = PendingResources();
    var disposed = false;
    final container = ProviderContainer(
      overrides: [
        loadResourcesProvider.overrideWith((ref) {
          ref.onDispose(() => disposed = true);
          return LoadResources(repository);
        }),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      resourceControllerProvider('episode'),
      (_, _) {},
    );
    addTearDown(subscription.close);
    final request = container
        .read(resourceControllerProvider('episode').notifier)
        .load();
    await container.pump();
    expect(disposed, isFalse);
    repository.pending.complete(const ResourcePage([], false));
    await request;
    expect(container.read(resourceControllerProvider('episode')).page, 1);
    subscription.close();
    await container.pump();
    expect(disposed, isTrue);
  });
}
