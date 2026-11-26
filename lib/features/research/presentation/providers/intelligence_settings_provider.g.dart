// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'intelligence_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(IntelligenceChoiceCoordinator)
final intelligenceChoiceCoordinatorProvider =
    IntelligenceChoiceCoordinatorProvider._();

final class IntelligenceChoiceCoordinatorProvider
    extends $NotifierProvider<IntelligenceChoiceCoordinator, int> {
  IntelligenceChoiceCoordinatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'intelligenceChoiceCoordinatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$intelligenceChoiceCoordinatorHash();

  @$internal
  @override
  IntelligenceChoiceCoordinator create() => IntelligenceChoiceCoordinator();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$intelligenceChoiceCoordinatorHash() =>
    r'e353e8a8d2b26d2dd601a6f85f5b810b35f00a79';

abstract class _$IntelligenceChoiceCoordinator extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(IntelligenceSettings)
final intelligenceSettingsProvider = IntelligenceSettingsFamily._();

final class IntelligenceSettingsProvider
    extends
        $AsyncNotifierProvider<IntelligenceSettings, IntelligencePreferences> {
  IntelligenceSettingsProvider._({
    required IntelligenceSettingsFamily super.from,
    required int super.argument,
  }) : super(
         retry: noRetry,
         name: r'intelligenceSettingsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$intelligenceSettingsHash();

  @override
  String toString() {
    return r'intelligenceSettingsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  IntelligenceSettings create() => IntelligenceSettings();

  @override
  bool operator ==(Object other) {
    return other is IntelligenceSettingsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$intelligenceSettingsHash() =>
    r'43ee50b38e20658abd99bfab308fc433607c01fe';

final class IntelligenceSettingsFamily extends $Family
    with
        $ClassFamilyOverride<
          IntelligenceSettings,
          AsyncValue<IntelligencePreferences>,
          IntelligencePreferences,
          FutureOr<IntelligencePreferences>,
          int
        > {
  IntelligenceSettingsFamily._()
    : super(
        retry: noRetry,
        name: r'intelligenceSettingsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  IntelligenceSettingsProvider call(int profileId) =>
      IntelligenceSettingsProvider._(argument: profileId, from: this);

  @override
  String toString() => r'intelligenceSettingsProvider';
}

abstract class _$IntelligenceSettings
    extends $AsyncNotifier<IntelligencePreferences> {
  late final _$args = ref.$arg as int;
  int get profileId => _$args;

  FutureOr<IntelligencePreferences> build(int profileId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<IntelligencePreferences>,
              IntelligencePreferences
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<IntelligencePreferences>,
                IntelligencePreferences
              >,
              AsyncValue<IntelligencePreferences>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
