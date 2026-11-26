// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'research_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(localRepository)
final localRepositoryProvider = LocalRepositoryProvider._();

final class LocalRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<LocalRepository>,
          LocalRepository,
          FutureOr<LocalRepository>
        >
    with $FutureModifier<LocalRepository>, $FutureProvider<LocalRepository> {
  LocalRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'localRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<LocalRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<LocalRepository> create(Ref ref) {
    return localRepository(ref);
  }
}

String _$localRepositoryHash() => r'84be16b8c823a74fdee2ce024b6c9878e7b7bad8';

@ProviderFor(catalogRepository)
final catalogRepositoryProvider = CatalogRepositoryProvider._();

final class CatalogRepositoryProvider
    extends
        $FunctionalProvider<
          CatalogRepository,
          CatalogRepository,
          CatalogRepository
        >
    with $Provider<CatalogRepository> {
  CatalogRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'catalogRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$catalogRepositoryHash();

  @$internal
  @override
  $ProviderElement<CatalogRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CatalogRepository create(Ref ref) {
    return catalogRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CatalogRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CatalogRepository>(value),
    );
  }
}

String _$catalogRepositoryHash() => r'bd6861ee592dd8f8fab2c2a018ac252362f91a5f';

@ProviderFor(getActiveProfileUseCase)
final getActiveProfileUseCaseProvider = GetActiveProfileUseCaseProvider._();

final class GetActiveProfileUseCaseProvider
    extends
        $FunctionalProvider<
          AsyncValue<GetActiveProfile>,
          GetActiveProfile,
          FutureOr<GetActiveProfile>
        >
    with $FutureModifier<GetActiveProfile>, $FutureProvider<GetActiveProfile> {
  GetActiveProfileUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'getActiveProfileUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getActiveProfileUseCaseHash();

  @$internal
  @override
  $FutureProviderElement<GetActiveProfile> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<GetActiveProfile> create(Ref ref) {
    return getActiveProfileUseCase(ref);
  }
}

String _$getActiveProfileUseCaseHash() =>
    r'8d7aaa19bf9299e6a7a18d3cf43e5f4b7657aea6';

@ProviderFor(signInUseCase)
final signInUseCaseProvider = SignInUseCaseProvider._();

final class SignInUseCaseProvider
    extends $FunctionalProvider<AsyncValue<SignIn>, SignIn, FutureOr<SignIn>>
    with $FutureModifier<SignIn>, $FutureProvider<SignIn> {
  SignInUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'signInUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signInUseCaseHash();

  @$internal
  @override
  $FutureProviderElement<SignIn> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<SignIn> create(Ref ref) {
    return signInUseCase(ref);
  }
}

String _$signInUseCaseHash() => r'eef4424ea73b39d9c625bf59cdc7961d7d49070d';

@ProviderFor(signOutUseCase)
final signOutUseCaseProvider = SignOutUseCaseProvider._();

final class SignOutUseCaseProvider
    extends $FunctionalProvider<AsyncValue<SignOut>, SignOut, FutureOr<SignOut>>
    with $FutureModifier<SignOut>, $FutureProvider<SignOut> {
  SignOutUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'signOutUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signOutUseCaseHash();

  @$internal
  @override
  $FutureProviderElement<SignOut> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<SignOut> create(Ref ref) {
    return signOutUseCase(ref);
  }
}

String _$signOutUseCaseHash() => r'9c07e1261c0fab36d25ff0f7533e12094e9cca10';

@ProviderFor(saveContextUseCase)
final saveContextUseCaseProvider = SaveContextUseCaseProvider._();

final class SaveContextUseCaseProvider
    extends
        $FunctionalProvider<
          AsyncValue<SaveContext>,
          SaveContext,
          FutureOr<SaveContext>
        >
    with $FutureModifier<SaveContext>, $FutureProvider<SaveContext> {
  SaveContextUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'saveContextUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$saveContextUseCaseHash();

  @$internal
  @override
  $FutureProviderElement<SaveContext> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SaveContext> create(Ref ref) {
    return saveContextUseCase(ref);
  }
}

String _$saveContextUseCaseHash() =>
    r'7ba5378258ef8cb73740cae464ee15d40192cbaf';

@ProviderFor(getDossiersUseCase)
final getDossiersUseCaseProvider = GetDossiersUseCaseProvider._();

final class GetDossiersUseCaseProvider
    extends
        $FunctionalProvider<
          AsyncValue<GetDossiers>,
          GetDossiers,
          FutureOr<GetDossiers>
        >
    with $FutureModifier<GetDossiers>, $FutureProvider<GetDossiers> {
  GetDossiersUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'getDossiersUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getDossiersUseCaseHash();

  @$internal
  @override
  $FutureProviderElement<GetDossiers> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<GetDossiers> create(Ref ref) {
    return getDossiersUseCase(ref);
  }
}

String _$getDossiersUseCaseHash() =>
    r'35c7e77139c83842493b1aba4206c63e8211e7cb';

@ProviderFor(saveDossierUseCase)
final saveDossierUseCaseProvider = SaveDossierUseCaseProvider._();

final class SaveDossierUseCaseProvider
    extends
        $FunctionalProvider<
          AsyncValue<SaveDossier>,
          SaveDossier,
          FutureOr<SaveDossier>
        >
    with $FutureModifier<SaveDossier>, $FutureProvider<SaveDossier> {
  SaveDossierUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'saveDossierUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$saveDossierUseCaseHash();

  @$internal
  @override
  $FutureProviderElement<SaveDossier> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SaveDossier> create(Ref ref) {
    return saveDossierUseCase(ref);
  }
}

String _$saveDossierUseCaseHash() =>
    r'89fc7f2e1d251591fb66113cc3e8528affbc8728';

@ProviderFor(removeDossierUseCase)
final removeDossierUseCaseProvider = RemoveDossierUseCaseProvider._();

final class RemoveDossierUseCaseProvider
    extends
        $FunctionalProvider<
          AsyncValue<RemoveDossier>,
          RemoveDossier,
          FutureOr<RemoveDossier>
        >
    with $FutureModifier<RemoveDossier>, $FutureProvider<RemoveDossier> {
  RemoveDossierUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'removeDossierUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$removeDossierUseCaseHash();

  @$internal
  @override
  $FutureProviderElement<RemoveDossier> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RemoveDossier> create(Ref ref) {
    return removeDossierUseCase(ref);
  }
}

String _$removeDossierUseCaseHash() =>
    r'0e850550ab95adcac9ea4215716a5ea2476118d8';

@ProviderFor(searchCatalogUseCase)
final searchCatalogUseCaseProvider = SearchCatalogUseCaseProvider._();

final class SearchCatalogUseCaseProvider
    extends $FunctionalProvider<SearchCatalog, SearchCatalog, SearchCatalog>
    with $Provider<SearchCatalog> {
  SearchCatalogUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchCatalogUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchCatalogUseCaseHash();

  @$internal
  @override
  $ProviderElement<SearchCatalog> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SearchCatalog create(Ref ref) {
    return searchCatalogUseCase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchCatalog value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchCatalog>(value),
    );
  }
}

String _$searchCatalogUseCaseHash() =>
    r'87aee5070f958ee3f4d6b6848304233f3e218d61';

@ProviderFor(getCharacterUseCase)
final getCharacterUseCaseProvider = GetCharacterUseCaseProvider._();

final class GetCharacterUseCaseProvider
    extends $FunctionalProvider<GetCharacter, GetCharacter, GetCharacter>
    with $Provider<GetCharacter> {
  GetCharacterUseCaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'getCharacterUseCaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$getCharacterUseCaseHash();

  @$internal
  @override
  $ProviderElement<GetCharacter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GetCharacter create(Ref ref) {
    return getCharacterUseCase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GetCharacter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GetCharacter>(value),
    );
  }
}

String _$getCharacterUseCaseHash() =>
    r'f0932108e59177d88da4e60634f9302de827a154';

@ProviderFor(ResearchController)
final researchControllerProvider = ResearchControllerProvider._();

final class ResearchControllerProvider
    extends $AsyncNotifierProvider<ResearchController, ResearchState> {
  ResearchControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'researchControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$researchControllerHash();

  @$internal
  @override
  ResearchController create() => ResearchController();
}

String _$researchControllerHash() =>
    r'1bed4c5d502a56348846ca3db4c34e6b7417c4d9';

abstract class _$ResearchController extends $AsyncNotifier<ResearchState> {
  FutureOr<ResearchState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ResearchState>, ResearchState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ResearchState>, ResearchState>,
              AsyncValue<ResearchState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
