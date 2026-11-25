// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'copilot_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(searchSavedCharactersUseCase)
final searchSavedCharactersUseCaseProvider =
    SearchSavedCharactersUseCaseProvider._();

final class SearchSavedCharactersUseCaseProvider
    extends
        $FunctionalProvider<
          SearchSavedCharacters,
          SearchSavedCharacters,
          SearchSavedCharacters
        >
    with $Provider<SearchSavedCharacters> {
  SearchSavedCharactersUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchSavedCharactersUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchSavedCharactersUseCaseHash();

  @$internal
  @override
  $ProviderElement<SearchSavedCharacters> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SearchSavedCharacters create(Ref ref) {
    return searchSavedCharactersUseCase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchSavedCharacters value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchSavedCharacters>(value),
    );
  }
}

String _$searchSavedCharactersUseCaseHash() =>
    r'2198981d3c9f20fdd803baf95848d020d24bc63d';

@ProviderFor(CopilotController)
final copilotControllerProvider = CopilotControllerFamily._();

final class CopilotControllerProvider
    extends $NotifierProvider<CopilotController, CopilotState> {
  CopilotControllerProvider._({
    required CopilotControllerFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'copilotControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$copilotControllerHash();

  @override
  String toString() {
    return r'copilotControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CopilotController create() => CopilotController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CopilotState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CopilotState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CopilotControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$copilotControllerHash() => r'9eb868db1ced9cd22b012075ff9360c1b6fc7cd2';

final class CopilotControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          CopilotController,
          CopilotState,
          CopilotState,
          CopilotState,
          int
        > {
  CopilotControllerFamily._()
    : super(
        retry: null,
        name: r'copilotControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CopilotControllerProvider call(int profileId) =>
      CopilotControllerProvider._(argument: profileId, from: this);

  @override
  String toString() => r'copilotControllerProvider';
}

abstract class _$CopilotController extends $Notifier<CopilotState> {
  late final _$args = ref.$arg as int;
  int get profileId => _$args;

  CopilotState build(int profileId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CopilotState, CopilotState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CopilotState, CopilotState>,
              CopilotState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
