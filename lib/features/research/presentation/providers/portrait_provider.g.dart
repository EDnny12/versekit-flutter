// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'portrait_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(portrait)
final portraitProvider = PortraitFamily._();

final class PortraitProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List?>,
          Uint8List?,
          FutureOr<Uint8List?>
        >
    with $FutureModifier<Uint8List?>, $FutureProvider<Uint8List?> {
  PortraitProvider._({
    required PortraitFamily super.from,
    required PortraitKey super.argument,
  }) : super(
         retry: null,
         name: r'portraitProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$portraitHash();

  @override
  String toString() {
    return r'portraitProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Uint8List?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Uint8List?> create(Ref ref) {
    final argument = this.argument as PortraitKey;
    return portrait(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PortraitProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$portraitHash() => r'6aa522d11ac54ee3d65f4d00a334712ac5e8bacc';

final class PortraitFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List?>, PortraitKey> {
  PortraitFamily._()
    : super(
        retry: null,
        name: r'portraitProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PortraitProvider call(PortraitKey key) =>
      PortraitProvider._(argument: key, from: this);

  @override
  String toString() => r'portraitProvider';
}

@ProviderFor(portraitDownloads)
final portraitDownloadsProvider = PortraitDownloadsProvider._();

final class PortraitDownloadsProvider
    extends
        $FunctionalProvider<
          Future<void> Function(PortraitKey),
          Future<void> Function(PortraitKey),
          Future<void> Function(PortraitKey)
        >
    with $Provider<Future<void> Function(PortraitKey)> {
  PortraitDownloadsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'portraitDownloadsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$portraitDownloadsHash();

  @$internal
  @override
  $ProviderElement<Future<void> Function(PortraitKey)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<void> Function(PortraitKey) create(Ref ref) {
    return portraitDownloads(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<void> Function(PortraitKey) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<void> Function(PortraitKey)>(
        value,
      ),
    );
  }
}

String _$portraitDownloadsHash() => r'609d9111c6476b42a972d0f7434683efbff790e4';
