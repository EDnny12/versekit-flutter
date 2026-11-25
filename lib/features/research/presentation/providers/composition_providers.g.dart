// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'composition_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(cloudConfigured)
final cloudConfiguredProvider = CloudConfiguredProvider._();

final class CloudConfiguredProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  CloudConfiguredProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cloudConfiguredProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cloudConfiguredHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return cloudConfigured(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$cloudConfiguredHash() => r'f94a09c1ca134374ab36f98f20c1aecf0efa149b';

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

/// A short connectivity probe precedes any cloud request. It sends no query.

@ProviderFor(publicConnectivity)
final publicConnectivityProvider = PublicConnectivityProvider._();

/// A short connectivity probe precedes any cloud request. It sends no query.

final class PublicConnectivityProvider
    extends
        $FunctionalProvider<
          Future<bool> Function(),
          Future<bool> Function(),
          Future<bool> Function()
        >
    with $Provider<Future<bool> Function()> {
  /// A short connectivity probe precedes any cloud request. It sends no query.
  PublicConnectivityProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'publicConnectivityProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$publicConnectivityHash();

  @$internal
  @override
  $ProviderElement<Future<bool> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<bool> Function() create(Ref ref) {
    return publicConnectivity(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<bool> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<bool> Function()>(value),
    );
  }
}

String _$publicConnectivityHash() =>
    r'84a42caac48defec6cc0031eebc38a9be2903359';

/// Transport absence is definitive; transport presence does not prove internet.

@ProviderFor(knownOffline)
final knownOfflineProvider = KnownOfflineProvider._();

/// Transport absence is definitive; transport presence does not prove internet.

final class KnownOfflineProvider
    extends
        $FunctionalProvider<
          Future<bool> Function(),
          Future<bool> Function(),
          Future<bool> Function()
        >
    with $Provider<Future<bool> Function()> {
  /// Transport absence is definitive; transport presence does not prove internet.
  KnownOfflineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'knownOfflineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$knownOfflineHash();

  @$internal
  @override
  $ProviderElement<Future<bool> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<bool> Function() create(Ref ref) {
    return knownOffline(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<bool> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<bool> Function()>(value),
    );
  }
}

String _$knownOfflineHash() => r'6b997d2f268b7cb105e50035b780a4945b88ec11';

@ProviderFor(PublicConnection)
final publicConnectionProvider = PublicConnectionProvider._();

final class PublicConnectionProvider
    extends $NotifierProvider<PublicConnection, ConnectivityState> {
  PublicConnectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'publicConnectionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$publicConnectionHash();

  @$internal
  @override
  PublicConnection create() => PublicConnection();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ConnectivityState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ConnectivityState>(value),
    );
  }
}

String _$publicConnectionHash() => r'9e2af1a03de1e53a308405495ff445dc0bd34937';

abstract class _$PublicConnection extends $Notifier<ConnectivityState> {
  ConnectivityState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ConnectivityState, ConnectivityState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ConnectivityState, ConnectivityState>,
              ConnectivityState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
