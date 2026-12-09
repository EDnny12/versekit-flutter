// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'findings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(findingUseCases)
final findingUseCasesProvider = FindingUseCasesProvider._();

final class FindingUseCasesProvider
    extends
        $FunctionalProvider<
          AsyncValue<FindingUseCases>,
          FindingUseCases,
          FutureOr<FindingUseCases>
        >
    with $FutureModifier<FindingUseCases>, $FutureProvider<FindingUseCases> {
  FindingUseCasesProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'findingUseCasesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$findingUseCasesHash();

  @$internal
  @override
  $FutureProviderElement<FindingUseCases> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FindingUseCases> create(Ref ref) {
    return findingUseCases(ref);
  }
}

String _$findingUseCasesHash() => r'56b1c4ee5316dfb2d331f9082ef63739aea81cb8';

@ProviderFor(findingList)
final findingListProvider = FindingListFamily._();

final class FindingListProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Finding>>,
          List<Finding>,
          FutureOr<List<Finding>>
        >
    with $FutureModifier<List<Finding>>, $FutureProvider<List<Finding>> {
  FindingListProvider._({
    required FindingListFamily super.from,
    required int super.argument,
  }) : super(
         retry: noRetry,
         name: r'findingListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$findingListHash();

  @override
  String toString() {
    return r'findingListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Finding>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Finding>> create(Ref ref) {
    final argument = this.argument as int;
    return findingList(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FindingListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$findingListHash() => r'bd36d3f4ced398c3f967f7a4b9a2b2c5fd9f9e69';

final class FindingListFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Finding>>, int> {
  FindingListFamily._()
    : super(
        retry: noRetry,
        name: r'findingListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FindingListProvider call(int profile) =>
      FindingListProvider._(argument: profile, from: this);

  @override
  String toString() => r'findingListProvider';
}

@ProviderFor(findingPhoto)
final findingPhotoProvider = FindingPhotoFamily._();

final class FindingPhotoProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List?>,
          Uint8List?,
          FutureOr<Uint8List?>
        >
    with $FutureModifier<Uint8List?>, $FutureProvider<Uint8List?> {
  FindingPhotoProvider._({
    required FindingPhotoFamily super.from,
    required (int, int) super.argument,
  }) : super(
         retry: noRetry,
         name: r'findingPhotoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$findingPhotoHash();

  @override
  String toString() {
    return r'findingPhotoProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<Uint8List?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Uint8List?> create(Ref ref) {
    final argument = this.argument as (int, int);
    return findingPhoto(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is FindingPhotoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$findingPhotoHash() => r'8d1ae6f0fc972f215d4a8dee640e92e4e0068600';

final class FindingPhotoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List?>, (int, int)> {
  FindingPhotoFamily._()
    : super(
        retry: noRetry,
        name: r'findingPhotoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FindingPhotoProvider call(int profile, int id) =>
      FindingPhotoProvider._(argument: (profile, id), from: this);

  @override
  String toString() => r'findingPhotoProvider';
}

@ProviderFor(recoveredFindingCharacter)
final recoveredFindingCharacterProvider = RecoveredFindingCharacterFamily._();

final class RecoveredFindingCharacterProvider
    extends
        $FunctionalProvider<
          AsyncValue<Character?>,
          Character?,
          FutureOr<Character?>
        >
    with $FutureModifier<Character?>, $FutureProvider<Character?> {
  RecoveredFindingCharacterProvider._({
    required RecoveredFindingCharacterFamily super.from,
    required int super.argument,
  }) : super(
         retry: noRetry,
         name: r'recoveredFindingCharacterProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$recoveredFindingCharacterHash();

  @override
  String toString() {
    return r'recoveredFindingCharacterProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Character?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Character?> create(Ref ref) {
    final argument = this.argument as int;
    return recoveredFindingCharacter(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RecoveredFindingCharacterProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$recoveredFindingCharacterHash() =>
    r'fbb70591915830a1499f919a7483ec97b22aefd1';

final class RecoveredFindingCharacterFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Character?>, int> {
  RecoveredFindingCharacterFamily._()
    : super(
        retry: noRetry,
        name: r'recoveredFindingCharacterProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  RecoveredFindingCharacterProvider call(int profile) =>
      RecoveredFindingCharacterProvider._(argument: profile, from: this);

  @override
  String toString() => r'recoveredFindingCharacterProvider';
}

@ProviderFor(FindingEditorController)
final findingEditorControllerProvider = FindingEditorControllerFamily._();

final class FindingEditorControllerProvider
    extends $AsyncNotifierProvider<FindingEditorController, FindingDraft> {
  FindingEditorControllerProvider._({
    required FindingEditorControllerFamily super.from,
    required (int, int, int) super.argument,
  }) : super(
         retry: noRetry,
         name: r'findingEditorControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$findingEditorControllerHash();

  @override
  String toString() {
    return r'findingEditorControllerProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  FindingEditorController create() => FindingEditorController();

  @override
  bool operator ==(Object other) {
    return other is FindingEditorControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$findingEditorControllerHash() =>
    r'71925626bf2a6dd733b00de04b4d04f2e07a84ef';

final class FindingEditorControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          FindingEditorController,
          AsyncValue<FindingDraft>,
          FindingDraft,
          FutureOr<FindingDraft>,
          (int, int, int)
        > {
  FindingEditorControllerFamily._()
    : super(
        retry: noRetry,
        name: r'findingEditorControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FindingEditorControllerProvider call(int profile, int epoch, int character) =>
      FindingEditorControllerProvider._(
        argument: (profile, epoch, character),
        from: this,
      );

  @override
  String toString() => r'findingEditorControllerProvider';
}

abstract class _$FindingEditorController extends $AsyncNotifier<FindingDraft> {
  late final _$args = ref.$arg as (int, int, int);
  int get profile => _$args.$1;
  int get epoch => _$args.$2;
  int get character => _$args.$3;

  FutureOr<FindingDraft> build(int profile, int epoch, int character);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FindingDraft>, FindingDraft>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FindingDraft>, FindingDraft>,
              AsyncValue<FindingDraft>,
              Object?,
              Object?
            >;
    return element.handleCreate(
      ref,
      () => build(_$args.$1, _$args.$2, _$args.$3),
    );
  }
}
