// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'intelligence_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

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
    r'67b91711b1a47d3cb32f734459e1ee73d43af4b0';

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
