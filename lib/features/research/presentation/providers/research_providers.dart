import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/failure.dart';
import '../../data/data_sources/research_data_sources.dart';
import '../../data/repositories/research_repository_impl.dart';
import '../../domain/entities/character.dart';
import '../../domain/entities/research_models.dart';
import '../../domain/repositories/research_repository.dart';
import '../../domain/use_cases/research_use_cases.dart';
import 'portrait_provider.dart';

part 'research_providers.freezed.dart';
part 'research_providers.g.dart';

Duration? noRetry(int retryCount, Object error) => null;

@Riverpod(keepAlive: true, retry: noRetry)
Future<LocalRepository> localRepository(Ref ref) async {
  final source = await LocalDataSource.open();
  if (!ref.mounted) {
    await source.db.close();
    throw StateError('Storage provider disposed while opening');
  }
  ref.onDispose(source.db.close);
  return LocalRepositoryImpl(source);
}

@Riverpod(keepAlive: true)
CatalogRepository catalogRepository(Ref ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return CatalogRepositoryImpl(CatalogDataSource(client));
}

@Riverpod(retry: noRetry)
Future<GetActiveProfile> getActiveProfileUseCase(Ref ref) async =>
    GetActiveProfile(await ref.watch(localRepositoryProvider.future));

@Riverpod(retry: noRetry)
Future<SignIn> signInUseCase(Ref ref) async =>
    SignIn(await ref.watch(localRepositoryProvider.future));

@Riverpod(retry: noRetry)
Future<SignOut> signOutUseCase(Ref ref) async =>
    SignOut(await ref.watch(localRepositoryProvider.future));

@Riverpod(retry: noRetry)
Future<SaveContext> saveContextUseCase(Ref ref) async =>
    SaveContext(await ref.watch(localRepositoryProvider.future));

@Riverpod(retry: noRetry)
Future<GetDossiers> getDossiersUseCase(Ref ref) async =>
    GetDossiers(await ref.watch(localRepositoryProvider.future));

@Riverpod(retry: noRetry)
Future<SaveDossier> saveDossierUseCase(Ref ref) async =>
    SaveDossier(await ref.watch(localRepositoryProvider.future));

@Riverpod(retry: noRetry)
Future<RemoveDossier> removeDossierUseCase(Ref ref) async =>
    RemoveDossier(await ref.watch(localRepositoryProvider.future));

@riverpod
SearchCatalog searchCatalogUseCase(Ref ref) =>
    SearchCatalog(ref.watch(catalogRepositoryProvider));

@riverpod
GetCharacter getCharacterUseCase(Ref ref) =>
    GetCharacter(ref.watch(catalogRepositoryProvider));

@freezed
abstract class ResearchState with _$ResearchState {
  const factory ResearchState({
    Profile? profile,
    @Default([]) List<Dossier> saved,
    @Default([]) List<Character> results,
    @Default(true) bool starting,
    @Default(false) bool loading,
    @Default(false) bool needsInitialSearch,
    @Default(false) bool moreLoading,
    @Default(false) bool hasNext,
    @Default(false) bool error,
    @Default(false) bool moreError,
    Failure? contextFailure,
    @Default(false) bool signingOut,
    @Default([]) List<int> dossierWrites,
    @Default({}) Map<int, Failure> dossierFailures,
    @Default(1) int page,
    @Default('') String query,
    @Default('') String status,
  }) = _ResearchState;
}

@Riverpod(retry: noRetry)
class ResearchController extends _$ResearchController {
  int _revision = 0;
  int _searchRevision = 0;
  int _criteriaRevision = 0;
  int _effectEpoch = 0;
  int _contextRevision = 0;
  int _openSerial = 0;
  Future<void> _openWrites = Future.value();
  Future<void> _dossierTail = Future.value();
  int _dossierRevision = 0;

  int get effectEpoch => _effectEpoch;

  bool effectsAllowed(int epoch, int profileId) =>
      ref.mounted &&
      epoch == _effectEpoch &&
      state.value?.profile?.id == profileId &&
      state.value?.signingOut == false;

  @override
  Future<ResearchState> build() async {
    final activeProfile = ref.watch(getActiveProfileUseCaseProvider.future);
    final dossiers = ref.watch(getDossiersUseCaseProvider.future);
    ref.watch(signInUseCaseProvider);
    ref.watch(signOutUseCaseProvider);
    ref.watch(saveContextUseCaseProvider);
    ref.watch(saveDossierUseCaseProvider);
    ref.watch(removeDossierUseCaseProvider);
    ref.watch(searchCatalogUseCaseProvider);
    ref.watch(getCharacterUseCaseProvider);
    ref.onDispose(() {
      _revision++;
      _searchRevision++;
      _criteriaRevision++;
      _effectEpoch++;
      _contextRevision++;
    });
    final profile = (await (await activeProfile).execute()).fold(
      (f) => throw f,
      (v) => v,
    );
    if (profile == null) return const ResearchState(starting: false);
    final saved = (await (await dossiers).execute(profile.id))
        .fold((f) => throw f, (v) => v);
    return ResearchState(
      profile: profile,
      saved: saved,
      query: profile.query,
      status: profile.status,
      starting: false,
      loading: true,
      needsInitialSearch: true,
    );
  }

  void retryStartup() => ref.invalidate(localRepositoryProvider);

  Future<void> signIn(String phone, String code) async {
    final capturedRef = ref;
    var obsolete = false;
    void invalidate() => obsolete = true;
    final removeDispose = capturedRef.onDispose(invalidate);
    final revision = ++_revision;
    ++_effectEpoch;
    try {
      final signInFuture = capturedRef.read(signInUseCaseProvider.future);
      final dossiersFuture = capturedRef.read(
        getDossiersUseCaseProvider.future,
      );
      final signIn = await signInFuture;
      final getDossiers = await dossiersFuture;
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      final profile = (await signIn.execute(
        phone,
        code,
      )).fold((f) => throw f, (v) => v);
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      final savedResult = await getDossiers.execute(profile.id);
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      final saved = savedResult.fold((f) {
        state = AsyncError(f, StackTrace.current);
        throw f;
      }, (v) => v);
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      state = AsyncData(
        ResearchState(
          profile: profile,
          saved: saved,
          query: profile.query,
          status: profile.status,
          starting: false,
        ),
      );
      await search();
    } finally {
      removeDispose();
    }
  }

  Future<void> signOut() async {
    final capturedRef = ref;
    var obsolete = false;
    void invalidate() => obsolete = true;
    final removeDispose = capturedRef.onDispose(invalidate);
    if (state.value?.signingOut == true) {
      removeDispose();
      return;
    }
    final revision = _revision;
    final current = state.value;
    if (current == null) {
      removeDispose();
      return;
    }
    ++_effectEpoch;
    state = AsyncData(current.copyWith(signingOut: true));
    try {
      final signOut = await capturedRef.read(signOutUseCaseProvider.future);
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      (await signOut.execute()).fold((f) => throw f, (_) {});
      if (!obsolete && capturedRef.mounted && revision == _revision) {
        ++_revision;
        ++_searchRevision;
        state = const AsyncData(ResearchState(starting: false));
      }
    } catch (_) {
      if (!obsolete &&
          capturedRef.mounted &&
          revision == _revision &&
          state.value != null) {
        state = AsyncData(state.value!.copyWith(signingOut: false));
      }
      rethrow;
    } finally {
      removeDispose();
    }
  }

  void setQuery(String value) {
    final current = state.value;
    if (current != null && !current.signingOut) {
      ++_searchRevision;
      ++_criteriaRevision;
      state = AsyncData(
        current.copyWith(
          query: value,
          hasNext: false,
          moreLoading: false,
          loading: true,
        ),
      );
    }
  }

  void setStatus(String value) {
    final current = state.value;
    if (current != null && !current.signingOut) {
      ++_searchRevision;
      ++_criteriaRevision;
      state = AsyncData(
        current.copyWith(
          status: value,
          hasNext: false,
          moreLoading: false,
          loading: true,
        ),
      );
    }
  }

  Future<void> search({bool next = false}) async {
    final current = state.value;
    if (current?.profile == null ||
        current!.signingOut ||
        (next && (!current.hasNext || current.moreLoading))) {
      return;
    }
    final capturedRef = ref;
    var obsolete = false;
    void invalidate() => obsolete = true;
    final removeDispose = capturedRef.onDispose(invalidate);
    final rev = _revision, seq = ++_searchRevision;
    final contextRevision = next ? _contextRevision : ++_contextRevision;
    final target = next ? current.page + 1 : 1;
    final id = current.profile!.id,
        query = current.query,
        status = current.status;
    state = AsyncData(
      current.copyWith(
        loading: !next,
        needsInitialSearch: false,
        moreLoading: next,
        error: false,
        moreError: false,
      ),
    );
    try {
      final searchCatalog = capturedRef.read(searchCatalogUseCaseProvider);
      if (!next) {
        final saveContext = await capturedRef.read(
          saveContextUseCaseProvider.future,
        );
        if (obsolete ||
            !capturedRef.mounted ||
            rev != _revision ||
            seq != _searchRevision) {
          return;
        }
        final contextResult = await saveContext.execute(
          id,
          query: query,
          status: status,
        );
        if (obsolete ||
            !capturedRef.mounted ||
            rev != _revision ||
            seq != _searchRevision) {
          return;
        }
        if (contextRevision == _contextRevision) {
          state = AsyncData(
            state.value!.copyWith(
              contextFailure: contextResult.fold(
                (failure) => failure,
                (_) => null,
              ),
            ),
          );
        }
      }
      final result = await searchCatalog.execute(query, status, target);
      if (obsolete ||
          !capturedRef.mounted ||
          rev != _revision ||
          seq != _searchRevision) {
        return;
      }
      final now = state.value!;
      state = AsyncData(
        result.fold(
          (_) => now.copyWith(
            loading: false,
            moreLoading: false,
            error: !next,
            moreError: next,
            results: next ? now.results : [],
          ),
          (page) {
            final ids = <int>{};
            final characters = <Character>[
              if (next) ...now.results,
              ...page.characters,
            ].where((e) => ids.add(e.id)).toList();
            return now.copyWith(
              results: characters,
              page: target,
              hasNext: page.hasNext,
              loading: false,
              moreLoading: false,
            );
          },
        ),
      );
    } finally {
      removeDispose();
    }
  }

  Future<void> retryContext() async {
    final current = state.value;
    if (current?.profile == null || current!.signingOut) return;
    final capturedRef = ref,
        revision = _revision,
        criteriaRevision = _criteriaRevision;
    final profileId = current.profile!.id;
    final contextRevision = ++_contextRevision;
    var obsolete = false;
    final removeDispose = capturedRef.onDispose(() => obsolete = true);
    try {
      final save = await capturedRef.read(saveContextUseCaseProvider.future);
      if (obsolete ||
          !capturedRef.mounted ||
          revision != _revision ||
          criteriaRevision != _criteriaRevision ||
          contextRevision != _contextRevision ||
          state.value?.profile?.id != profileId) {
        return;
      }
      final result = await save.execute(
        profileId,
        query: current.query,
        status: current.status,
      );
      if (obsolete ||
          !capturedRef.mounted ||
          revision != _revision ||
          criteriaRevision != _criteriaRevision ||
          contextRevision != _contextRevision ||
          state.value?.profile?.id != profileId) {
        return;
      }
      state = AsyncData(
        state.value!.copyWith(
          contextFailure: result.fold((failure) => failure, (_) => null),
        ),
      );
    } finally {
      removeDispose();
    }
  }

  Future<Character?> getCharacter(int id) async {
    final capturedRef = ref, revision = _revision;
    var obsolete = false;
    final removeDispose = capturedRef.onDispose(() => obsolete = true);
    try {
      final result = await capturedRef
          .read(getCharacterUseCaseProvider)
          .execute(id);
      if (obsolete || !capturedRef.mounted || revision != _revision) {
        return null;
      }
      return result.fold<Character?>((f) => throw f, (c) => c);
    } finally {
      removeDispose();
    }
  }

  Future<void> recordOpen(Character character) {
    final capturedRef = ref, revision = _revision;
    final current = state.value;
    if (current?.profile == null || current!.signingOut) return Future.value();
    final profile = current.profile!;
    final serial = ++_openSerial;
    final work = _openWrites.then((_) async {
      if (!capturedRef.mounted ||
          revision != _revision ||
          state.value?.profile?.id != profile.id) {
        return;
      }
      final saveContext = await capturedRef.read(
        saveContextUseCaseProvider.future,
      );
      if (!capturedRef.mounted ||
          revision != _revision ||
          state.value?.profile?.id != profile.id) {
        return;
      }
      final result = await saveContext.execute(
        profile.id,
        lastId: character.id,
        lastName: character.name,
      );
      result.fold((f) => throw f, (_) {});
      if (!capturedRef.mounted ||
          revision != _revision ||
          serial != _openSerial ||
          state.value?.profile?.id != profile.id) {
        return;
      }
      final now = state.value!;
      state = AsyncData(
        now.copyWith(
          profile: now.profile!.copyWith(
            lastId: character.id,
            lastName: character.name,
          ),
        ),
      );
    });
    _openWrites = work.catchError((Object _) {});
    return work;
  }

  void markPortraitReady(
    int profile,
    int character,
    String savedAt,
    int generation,
  ) {
    final current = state.value;
    if (current?.profile?.id != profile) return;
    final updated = current!.saved
        .map(
          (dossier) =>
              dossier.character.id == character &&
                  dossier.savedAt == savedAt &&
                  dossier.generation == generation
              ? dossier.copyWith(hasPortrait: true)
              : dossier,
        )
        .toList();
    state = AsyncData(current.copyWith(saved: updated));
  }

  Future<void> refreshSaved(int id) async {
    final capturedRef = ref,
        revision = _revision,
        dossierRevision = _dossierRevision;
    await _dossierTail;
    if (!capturedRef.mounted ||
        revision != _revision ||
        dossierRevision != _dossierRevision) {
      return;
    }
    var obsolete = false;
    final removeDispose = capturedRef.onDispose(() => obsolete = true);
    try {
      final getDossiers = await capturedRef.read(
        getDossiersUseCaseProvider.future,
      );
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      final result = await getDossiers.execute(id);
      if (obsolete ||
          !capturedRef.mounted ||
          revision != _revision ||
          state.value?.profile?.id != id ||
          dossierRevision != _dossierRevision) {
        return;
      }
      final list = result.fold((f) => throw f, (v) => v);
      state = AsyncData(state.value!.copyWith(saved: list));
    } finally {
      removeDispose();
    }
  }

  Future<bool> toggleDossier(int id, Character character, bool saved) async {
    final capturedRef = ref, revision = _revision;
    final current = state.value;
    if (current?.profile?.id != id ||
        current!.signingOut ||
        current.dossierWrites.contains(character.id) ||
        current.saved.any((d) => d.character.id == character.id) != saved) {
      return false;
    }
    final previous = _dossierTail;
    final finished = Completer<void>();
    _dossierTail = finished.future;
    _dossierRevision++;
    state = AsyncData(
      current.copyWith(
        dossierWrites: [...current.dossierWrites, character.id],
        dossierFailures: Map.of(current.dossierFailures)..remove(character.id),
      ),
    );
    var obsolete = false;
    final removeDispose = capturedRef.onDispose(() => obsolete = true);
    try {
      await previous;
      if (obsolete ||
          !capturedRef.mounted ||
          revision != _revision ||
          state.value?.profile?.id != id) {
        return false;
      }
      final saveFuture = capturedRef.read(saveDossierUseCaseProvider.future);
      final removeFuture = capturedRef.read(
        removeDossierUseCaseProvider.future,
      );
      final save = await saveFuture;
      final remove = await removeFuture;
      if (obsolete ||
          !capturedRef.mounted ||
          revision != _revision ||
          state.value?.profile?.id != id) {
        return false;
      }
      Dossier? committed;
      if (saved) {
        final result = await remove.execute(id, character.id);
        if (obsolete || !capturedRef.mounted || revision != _revision) {
          return false;
        }
        result.fold((f) => throw f, (_) {});
      } else {
        final result = await save.execute(id, character);
        if (obsolete || !capturedRef.mounted || revision != _revision) {
          return false;
        }
        committed = result.fold((f) => throw f, (d) => d);
      }
      if (obsolete || !capturedRef.mounted || revision != _revision) {
        return false;
      }
      final now = state.value!;
      final repository = await capturedRef.read(localRepositoryProvider.future);
      if (obsolete ||
          !capturedRef.mounted ||
          revision != _revision ||
          state.value?.profile?.id != id) {
        return false;
      }
      List<Dossier> updated;
      if (repository is AtlasSlotProjection) {
        final getDossiers = await capturedRef.read(
          getDossiersUseCaseProvider.future,
        );
        final projection = await getDossiers.execute(id);
        if (obsolete ||
            !capturedRef.mounted ||
            revision != _revision ||
            state.value?.profile?.id != id) {
          return false;
        }
        final latest = state.value!.saved;
        updated = projection.fold(
          (failure) => throw failure,
          (value) => value.map((dossier) {
            final inMemory = latest
                .where(
                  (d) =>
                      d.character.id == dossier.character.id &&
                      d.generation == dossier.generation &&
                      d.savedAt == dossier.savedAt,
                )
                .firstOrNull;
            return inMemory?.hasPortrait == true
                ? dossier.copyWith(hasPortrait: true)
                : dossier;
          }).toList(),
        );
      } else {
        updated = now.saved
            .where((d) => d.character.id != character.id)
            .toList();
        if (committed != null) updated.insert(0, committed);
      }
      state = AsyncData(state.value!.copyWith(saved: updated));
      if (committed?.generation != null) {
        unawaited(
          capturedRef.read(portraitDownloadsProvider)((
            profile: id,
            character: character.id,
            savedAt: committed!.savedAt,
            generation: committed.generation!,
          )),
        );
      }
      return !obsolete &&
          capturedRef.mounted &&
          revision == _revision &&
          state.value?.profile?.id == id;
    } on Failure catch (failure) {
      if (!obsolete &&
          capturedRef.mounted &&
          revision == _revision &&
          state.value?.profile?.id == id) {
        final now = state.value!;
        state = AsyncData(
          now.copyWith(
            dossierFailures: {...now.dossierFailures, character.id: failure},
          ),
        );
      }
      return false;
    } finally {
      if (!obsolete &&
          capturedRef.mounted &&
          revision == _revision &&
          state.value?.profile?.id == id) {
        final now = state.value!;
        state = AsyncData(
          now.copyWith(
            dossierWrites: now.dossierWrites
                .where((value) => value != character.id)
                .toList(),
          ),
        );
      }
      if (!finished.isCompleted) finished.complete();
      removeDispose();
    }
  }
}
