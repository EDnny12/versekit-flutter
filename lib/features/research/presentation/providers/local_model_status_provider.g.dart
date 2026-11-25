// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_model_status_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(LocalModelStatus)
final localModelStatusProvider = LocalModelStatusProvider._();

final class LocalModelStatusProvider
    extends $AsyncNotifierProvider<LocalModelStatus, String> {
  LocalModelStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'localModelStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localModelStatusHash();

  @$internal
  @override
  LocalModelStatus create() => LocalModelStatus();
}

String _$localModelStatusHash() => r'd7f33c7dc182b7f3836d43701716984f6bdad683';

abstract class _$LocalModelStatus extends $AsyncNotifier<String> {
  FutureOr<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String>, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String>, String>,
              AsyncValue<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
