import '../entities/catalog_resource.dart';

abstract interface class ResourcesRepository {
  Future<ResourcePage> load(String kind, int page, {Future<void>? abort});
}

class LoadResources {
  const LoadResources(this.repository);
  final ResourcesRepository repository;
  Future<ResourcePage> execute(String kind, int page, {Future<void>? abort}) =>
      repository.load(kind, page, abort: abort);
}
