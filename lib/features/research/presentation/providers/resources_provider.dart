import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/data_sources/resources_data_source.dart';
import '../../domain/entities/catalog_resource.dart';
import '../../domain/repositories/resources_repository.dart';
import 'research_providers.dart';
part 'resources_provider.g.dart';

class ResourceState {
  const ResourceState({
    this.items = const [],
    this.page = 0,
    this.hasNext = true,
    this.loading = false,
    this.error = false,
  });
  final List<CatalogResource> items;
  final int page;
  final bool hasNext, loading, error;
}

@riverpod
LoadResources loadResources(Ref ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return LoadResources(ResourcesDataSource(client));
}

@Riverpod(retry: noRetry)
class ResourceController extends _$ResourceController {
  @override
  ResourceState build(String kind) {
    ref.watch(loadResourcesProvider);
    return const ResourceState();
  }

  Future<void> load() async {
    final capturedRef = ref;
    final current = state;
    if (current.loading || !current.hasNext) return;
    var obsolete = false;
    final abort = Completer<void>();
    void markObsolete() {
      obsolete = true;
      if (!abort.isCompleted) abort.complete();
    }

    final removeDispose = capturedRef.onDispose(markObsolete);
    state = ResourceState(
      items: current.items,
      page: current.page,
      hasNext: current.hasNext,
      loading: true,
    );
    try {
      final result = await ref
          .read(loadResourcesProvider)
          .execute(kind, current.page + 1, abort: abort.future);
      if (!obsolete && capturedRef.mounted) {
        state = ResourceState(
          items: [...current.items, ...result.items],
          page: current.page + 1,
          hasNext: result.hasNext,
        );
      }
    } catch (_) {
      if (!obsolete && capturedRef.mounted) {
        state = ResourceState(
          items: current.items,
          page: current.page,
          hasNext: current.hasNext,
          error: true,
        );
      }
    } finally {
      removeDispose();
    }
  }
}
