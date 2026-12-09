// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'resources_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(loadResources)
final loadResourcesProvider = LoadResourcesProvider._();

final class LoadResourcesProvider
    extends $FunctionalProvider<LoadResources, LoadResources, LoadResources>
    with $Provider<LoadResources> {
  LoadResourcesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loadResourcesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loadResourcesHash();

  @$internal
  @override
  $ProviderElement<LoadResources> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LoadResources create(Ref ref) {
    return loadResources(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LoadResources value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LoadResources>(value),
    );
  }
}

String _$loadResourcesHash() => r'6aeb674ea3fb8cd3182412465c40e89f49ee4aed';

@ProviderFor(ResourceController)
final resourceControllerProvider = ResourceControllerFamily._();

final class ResourceControllerProvider
    extends $NotifierProvider<ResourceController, ResourceState> {
  ResourceControllerProvider._({
    required ResourceControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'resourceControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$resourceControllerHash();

  @override
  String toString() {
    return r'resourceControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ResourceController create() => ResourceController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ResourceState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ResourceState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ResourceControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$resourceControllerHash() =>
    r'478cb2cdbb352a8de35d74e97990ba685ffaead7';

final class ResourceControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          ResourceController,
          ResourceState,
          ResourceState,
          ResourceState,
          String
        > {
  ResourceControllerFamily._()
    : super(
        retry: noRetry,
        name: r'resourceControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ResourceControllerProvider call(String kind) =>
      ResourceControllerProvider._(argument: kind, from: this);

  @override
  String toString() => r'resourceControllerProvider';
}

abstract class _$ResourceController extends $Notifier<ResourceState> {
  late final _$args = ref.$arg as String;
  String get kind => _$args;

  ResourceState build(String kind);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ResourceState, ResourceState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ResourceState, ResourceState>,
              ResourceState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
