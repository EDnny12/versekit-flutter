// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'composition_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(cloudComposer)
final cloudComposerProvider = CloudComposerProvider._();

final class CloudComposerProvider
    extends
        $FunctionalProvider<
          CompositionRepository,
          CompositionRepository,
          CompositionRepository
        >
    with $Provider<CompositionRepository> {
  CloudComposerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cloudComposerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cloudComposerHash();

  @$internal
  @override
  $ProviderElement<CompositionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompositionRepository create(Ref ref) {
    return cloudComposer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompositionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompositionRepository>(value),
    );
  }
}

String _$cloudComposerHash() => r'e3f095a1561f7c9f879413797c14ef51eef8dc85';

@ProviderFor(localComposer)
final localComposerProvider = LocalComposerProvider._();

final class LocalComposerProvider
    extends
        $FunctionalProvider<
          LocalIntelligenceRepository,
          LocalIntelligenceRepository,
          LocalIntelligenceRepository
        >
    with $Provider<LocalIntelligenceRepository> {
  LocalComposerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localComposerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localComposerHash();

  @$internal
  @override
  $ProviderElement<LocalIntelligenceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LocalIntelligenceRepository create(Ref ref) {
    return localComposer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalIntelligenceRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalIntelligenceRepository>(value),
    );
  }
}

String _$localComposerHash() => r'0f84ed78d358f81076732344d35d36383afd25f1';

@ProviderFor(routeComposition)
final routeCompositionProvider = RouteCompositionProvider._();

final class RouteCompositionProvider
    extends
        $FunctionalProvider<
          RouteComposition,
          RouteComposition,
          RouteComposition
        >
    with $Provider<RouteComposition> {
  RouteCompositionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routeCompositionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routeCompositionHash();

  @$internal
  @override
  $ProviderElement<RouteComposition> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RouteComposition create(Ref ref) {
    return routeComposition(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RouteComposition value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RouteComposition>(value),
    );
  }
}

String _$routeCompositionHash() => r'700c198418c6b3e7b6f79386dd4e4fb315dd048a';
