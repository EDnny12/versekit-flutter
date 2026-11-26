import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/domain/use_cases/research_use_cases.dart';
import 'package:versekit/features/research/domain/entities/research_models.dart';
import 'package:versekit/features/research/domain/repositories/research_repository.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/providers/copilot_provider.dart';

const profile = Profile(id: 1, phone: '+525512345678');
const character = Character(
  id: 1,
  name: 'Rick',
  status: 'Alive',
  species: 'Human',
  type: '',
  gender: 'Male',
  origin: 'Earth',
  location: 'Earth',
  image: '',
  episodes: [],
);

class FakeLocal implements LocalRepository {
  Completer<Either<Failure, void>>? pendingContext;
  Completer<Either<Failure, void>>? pendingSave;
  Completer<Either<Failure, void>>? pendingLogout;
  Completer<Either<Failure, void>>? pendingRemove;
  Profile? active = profile;
  Failure? dossierFailure;
  Failure? logoutFailure;
  int signInCalls = 0;
  @override
  Future<Either<Failure, Profile?>> activeProfile() async => Right(active);
  @override
  Future<Either<Failure, Profile>> signIn(String phone) async {
    signInCalls++;
    active = profile;
    return const Right(profile);
  }

  @override
  Future<Either<Failure, void>> signOut() async => pendingLogout != null
      ? pendingLogout!.future
      : logoutFailure == null
      ? const Right(null)
      : Left(logoutFailure!);
  @override
  Future<Either<Failure, void>> context(
    int profile, {
    String? query,
    String? status,
    int? lastId,
    String? lastName,
  }) async =>
      pendingContext == null ? const Right(null) : pendingContext!.future;
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) async =>
      dossierFailure == null ? const Right([]) : Left(dossierFailure!);
  @override
  Future<Either<Failure, Dossier>> save(
    int profile,
    Character character,
  ) async {
    final result = pendingSave == null
        ? const Right<Failure, void>(null)
        : await pendingSave!.future;
    return result.fold(
      Left.new,
      (_) =>
          Right(Dossier(character: character, savedAt: '2026-01-01T00:00:00Z')),
    );
  }

  @override
  Future<Either<Failure, AtlasPromotion?>> remove(
    int profile,
    int character,
  ) async {
    if (pendingRemove == null) return const Right(null);
    final result = await pendingRemove!.future;
    return result.fold(Left.new, (_) => const Right(null));
  }
}

class FakeCatalog implements CatalogRepository {
  final pending = <String, Completer<Either<Failure, CatalogPage>>>{};
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) {
    if (query.isEmpty) {
      return Future.value(
        const Right(CatalogPage(characters: [], hasNext: false)),
      );
    }
    return (pending[query] = Completer()).future;
  }

  @override
  Future<Either<Failure, Character>> get(int id) async =>
      const Right(character);
}

class PagedCatalog implements CatalogRepository {
  @override
  Future<Either<Failure, Character>> get(int id) async =>
      const Right(character);
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) async {
    if (page == 1) {
      return const Right(
        CatalogPage(characters: [character, character], hasNext: true),
      );
    }
    if (page == 2) {
      return Right(
        CatalogPage(
          characters: [
            character,
            character.copyWith(id: 2),
            character.copyWith(id: 2),
          ],
          hasNext: true,
        ),
      );
    }
    return const Left(Failure(FailureCode.network));
  }
}

class DelayedAppendCatalog implements CatalogRepository {
  int calls = 0;
  final append = Completer<Either<Failure, CatalogPage>>();
  @override
  Future<Either<Failure, Character>> get(int id) async =>
      const Right(character);
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) {
    calls++;
    return page == 1
        ? Future.value(
            const Right(CatalogPage(characters: [character], hasNext: true)),
          )
        : append.future;
  }
}

class PortraitStateLocal extends FakeLocal {
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) async =>
      const Right([
        Dossier(character: character, savedAt: 'saved', generation: 2),
      ]);
}

class SerializedSlotLocal extends FakeLocal {
  final gate = Completer<void>();
  final calls = <String>[];
  final records = List.generate(
    12,
    (i) => Dossier(
      character: character.copyWith(id: i + 1, name: 'C$i'),
      savedAt: 'saved$i',
      atlasSlot: i,
    ),
  );
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) async =>
      Right(List.of(records));
  @override
  Future<Either<Failure, AtlasPromotion?>> remove(int profile, int id) async {
    calls.add('remove$id');
    if (calls.length == 1) await gate.future;
    final removed = records.firstWhere((d) => d.character.id == id);
    records.remove(removed);
    final overflow = records.where((d) => d.atlasSlot! >= 10).toList()
      ..sort((a, b) => a.atlasSlot!.compareTo(b.atlasSlot!));
    if (removed.atlasSlot! < 10 && overflow.isNotEmpty) {
      final index = records.indexOf(overflow.first);
      records[index] = overflow.first.copyWith(atlasSlot: removed.atlasSlot);
      return Right((
        characterId: overflow.first.character.id,
        slot: removed.atlasSlot!,
      ));
    }
    return const Right(null);
  }

  @override
  Future<Either<Failure, Dossier>> save(int profile, Character value) async {
    calls.add('save${value.id}');
    final used = records.map((d) => d.atlasSlot).toSet();
    var slot = 0;
    while (used.contains(slot)) {
      slot++;
    }
    final dossier = Dossier(character: value, savedAt: 'new', atlasSlot: slot);
    records.add(dossier);
    return Right(dossier);
  }
}

class StaleProjectionLocal extends SerializedSlotLocal {
  Completer<Either<Failure, List<Dossier>>>? nextRead;
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) {
    final pending = nextRead;
    if (pending != null) {
      nextRead = null;
      return pending.future;
    }
    return super.dossiers(profile);
  }
}

class OrderedContextLocal extends FakeLocal {
  final writes = <(int?, String?)>[];
  final first = Completer<Either<Failure, void>>();
  @override
  Future<Either<Failure, void>> context(
    int profile, {
    String? query,
    String? status,
    int? lastId,
    String? lastName,
  }) async {
    if (lastId == null) return const Right(null);
    writes.add((lastId, lastName));
    if (writes.length == 1) return first.future;
    return const Right(null);
  }
}

void main() {
  test(
    'a stale refresh cannot overwrite a committed slot projection',
    () async {
      final local = StaleProjectionLocal();
      local.gate.complete();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      final stale = List<Dossier>.of(local.records);
      local.nextRead = Completer();
      final completer = local.nextRead!;
      final refresh = controller.refreshSaved(1);
      await Future<void>.delayed(Duration.zero);
      expect(
        await controller.toggleDossier(1, local.records.first.character, true),
        isTrue,
      );
      completer.complete(Right(stale));
      await refresh;
      final actual = container.read(researchControllerProvider).value!.saved;
      expect(actual.any((d) => d.character.id == 1), isFalse);
      expect(actual.firstWhere((d) => d.character.id == 11).atlasSlot, 0);
    },
  );

  for (final secondIsSave in [false, true]) {
    test(
      'dossier commits serialize and project authoritative slots, save=$secondIsSave',
      () async {
        final local = SerializedSlotLocal();
        final container = ProviderContainer(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => local),
            catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
          ],
        );
        addTearDown(container.dispose);
        final sub = container.listen(researchControllerProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(researchControllerProvider.future);
        final controller = container.read(researchControllerProvider.notifier);
        final first = controller.toggleDossier(
          1,
          local.records.first.character,
          true,
        );
        final secondCharacter = secondIsSave
            ? character.copyWith(id: 99)
            : local.records[1].character;
        final second = controller.toggleDossier(
          1,
          secondCharacter,
          !secondIsSave,
        );
        await Future<void>.delayed(Duration.zero);
        expect(local.calls, ['remove1']);
        local.gate.complete();
        expect(await first, isTrue);
        expect(await second, isTrue);
        expect(local.calls, ['remove1', secondIsSave ? 'save99' : 'remove2']);
        final actual = container.read(researchControllerProvider).value!.saved;
        expect(
          {for (final d in actual) d.character.id: d.atlasSlot},
          {for (final d in local.records) d.character.id: d.atlasSlot},
        );
        expect(actual.map((d) => d.atlasSlot).toSet().length, actual.length);
      },
    );
  }

  test(
    'portrait readiness updates only the matching save generation',
    () async {
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => PortraitStateLocal(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        researchControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      controller.markPortraitReady(1, 1, 'saved', 1);
      expect(
        container
            .read(researchControllerProvider)
            .value!
            .saved
            .single
            .hasPortrait,
        isFalse,
      );
      controller.markPortraitReady(1, 1, 'saved', 2);
      expect(
        container
            .read(researchControllerProvider)
            .value!
            .saved
            .single
            .hasPortrait,
        isTrue,
      );
    },
  );

  test('last opened ID and name are serialized in open order', () async {
    final local = OrderedContextLocal();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => local),
        catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      researchControllerProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);
    await container.read(researchControllerProvider.future);
    final controller = container.read(researchControllerProvider.notifier);
    final first = controller.recordOpen(character);
    final second = controller.recordOpen(
      character.copyWith(id: 2, name: 'Morty'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(local.writes, [(1, 'Rick')]);
    local.first.complete(const Right(null));
    await Future.wait([first, second]);
    expect(local.writes, [(1, 'Rick'), (2, 'Morty')]);
    expect(
      container.read(researchControllerProvider).value!.profile!.lastName,
      'Morty',
    );
    expect(
      container.read(researchControllerProvider).value!.profile!.lastId,
      2,
    );
  });

  for (final retryFinishesFirst in [true, false]) {
    test(
      'context retry survives append (retry first: $retryFinishesFirst)',
      () async {
        final local = FakeLocal()
          ..pendingContext = (Completer()
            ..complete(const Left(Failure(FailureCode.storage))));
        final catalog = DelayedAppendCatalog();
        final container = ProviderContainer(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => local),
            catalogRepositoryProvider.overrideWith((ref) => catalog),
          ],
        );
        addTearDown(container.dispose);
        final sub = container.listen(researchControllerProvider, (_, _) {});
        addTearDown(sub.close);
        await container.read(researchControllerProvider.future);
        final controller = container.read(researchControllerProvider.notifier);
        await controller.search();
        expect(
          container.read(researchControllerProvider).value!.contextFailure,
          isNotNull,
        );
        local.pendingContext = Completer();
        final retry = controller.retryContext();
        await Future<void>.delayed(Duration.zero);
        final append = controller.search(next: true);
        if (retryFinishesFirst) {
          local.pendingContext!.complete(const Right(null));
          await retry;
        }
        catalog.append.complete(
          const Right(CatalogPage(characters: [character], hasNext: false)),
        );
        await append;
        if (!retryFinishesFirst) {
          local.pendingContext!.complete(const Right(null));
          await retry;
        }
        final result = container.read(researchControllerProvider).value!;
        expect(result.contextFailure, isNull);
        expect(result.page, 2);
        expect(catalog.calls, 2);
      },
    );
  }

  test(
    'pagination deduplicates all pages and retains records on later failure',
    () async {
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => FakeLocal()),
          catalogRepositoryProvider.overrideWith((ref) => PagedCatalog()),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      await controller.search();
      expect(
        container
            .read(researchControllerProvider)
            .value!
            .results
            .map((c) => c.id),
        [1],
      );
      await controller.search(next: true);
      expect(
        container
            .read(researchControllerProvider)
            .value!
            .results
            .map((c) => c.id),
        [1, 2],
      );
      await controller.search(next: true);
      final state = container.read(researchControllerProvider).value!;
      expect(state.results.map((c) => c.id), [1, 2]);
      expect(state.moreError, isTrue);
    },
  );

  test('failed logout preserves an in-flight search', () async {
    final local = FakeLocal()
      ..logoutFailure = const Failure(FailureCode.storage);
    final catalog = FakeCatalog();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => local),
        catalogRepositoryProvider.overrideWith((ref) => catalog),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(researchControllerProvider.future);
    final controller = container.read(researchControllerProvider.notifier);
    controller.setQuery('pending');
    final pending = controller.search();
    await Future<void>.delayed(Duration.zero);
    await expectLater(controller.signOut(), throwsA(isA<Failure>()));
    final state = container.read(researchControllerProvider).value!;
    expect(state.loading, isTrue);
    expect(state.needsInitialSearch, isFalse);
    catalog.pending['pending']!.complete(
      const Right(CatalogPage(characters: [], hasNext: false)),
    );
    await pending;
  });

  test(
    'failed logout retains successful pending dossier and context writes',
    () async {
      final local = FakeLocal()
        ..pendingSave = Completer()
        ..pendingContext = Completer()
        ..pendingLogout = Completer();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      final save = controller.toggleDossier(1, character, false);
      final open = controller.recordOpen(character);
      await Future<void>.delayed(Duration.zero);
      final logout = controller.signOut();
      await Future<void>.delayed(Duration.zero);
      local.pendingSave!.complete(const Right(null));
      local.pendingContext!.complete(const Right(null));
      await save;
      await open;
      local.pendingLogout!.complete(const Left(Failure(FailureCode.storage)));
      await expectLater(logout, throwsA(isA<Failure>()));
      final state = container.read(researchControllerProvider).value!;
      expect(state.saved.single.character.id, 1);
      expect(state.profile!.lastId, 1);
      expect(state.signingOut, isFalse);
    },
  );

  test(
    'failed logout leaves append in flight and preserves loaded pages',
    () async {
      final local = FakeLocal()..pendingLogout = Completer();
      final catalog = DelayedAppendCatalog();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      await controller.search();
      final append = controller.search(next: true);
      final logout = controller.signOut();
      await Future<void>.delayed(Duration.zero);
      local.pendingLogout!.complete(const Left(Failure(FailureCode.storage)));
      await expectLater(logout, throwsA(isA<Failure>()));
      catalog.append.complete(
        Right(
          CatalogPage(characters: [character.copyWith(id: 2)], hasNext: true),
        ),
      );
      await append;
      final state = container.read(researchControllerProvider).value!;
      expect(state.results.map((c) => c.id), [1, 2]);
      expect(state.page, 2);
      expect(state.hasNext, isTrue);
    },
  );

  test('pending write results after failed logout retain success and report failure', () async {
    final local = FakeLocal()
      ..pendingSave = Completer()
      ..pendingContext = Completer()
      ..pendingLogout = Completer();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => local),
        catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(researchControllerProvider.future);
    final controller = container.read(researchControllerProvider.notifier);
    final save = controller.toggleDossier(1, character, false);
    final open = controller.recordOpen(character);
    await Future<void>.delayed(Duration.zero);
    final logout = controller.signOut();
    await Future<void>.delayed(Duration.zero);
    local.pendingLogout!.complete(const Left(Failure(FailureCode.storage)));
    await expectLater(logout, throwsA(isA<Failure>()));
    local.pendingSave!.complete(const Right(null));
    local.pendingContext!.complete(const Left(Failure(FailureCode.storage)));
    expect(await save, isTrue);
    await expectLater(open, throwsA(isA<Failure>()));
    final state = container.read(researchControllerProvider).value!;
    expect(state.saved.single.character.id, 1);
    expect(state.profile!.lastId, isNull);
    expect(state.dossierWrites, isEmpty);
  });

  test(
    'effect epochs reject pending logout and same-profile sign in',
    () async {
      final local = FakeLocal()..pendingLogout = Completer();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      final old = controller.effectEpoch;
      final logout = controller.signOut();
      expect(controller.effectsAllowed(old, 1), isFalse);
      local.pendingLogout!.complete(const Right(null));
      await logout;
      await controller.signIn('+525512345678', '2468');
      expect(controller.effectsAllowed(old, 1), isFalse);
      expect(controller.effectsAllowed(controller.effectEpoch, 1), isTrue);
    },
  );

  test('mutation failure is scoped and clears on session switch', () async {
    final local = FakeLocal()
      ..pendingSave = (Completer()
        ..complete(const Left(Failure(FailureCode.storage))));
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => local),
        catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(researchControllerProvider.future);
    final controller = container.read(researchControllerProvider.notifier);
    expect(await controller.toggleDossier(1, character, false), isFalse);
    expect(
      container
          .read(researchControllerProvider)
          .value!
          .dossierFailures[1]
          ?.code,
      FailureCode.storage,
    );
    await controller.signOut();
    await controller.signIn('+525512345678', '2468');
    expect(
      container.read(researchControllerProvider).value!.dossierFailures,
      isEmpty,
    );
  });

  test('invalid demo code never signs in', () async {
    final local = FakeLocal()..active = null;
    final result = await SignIn(local).execute('+525512345678', '0000');
    expect(result.fold((f) => f.code, (_) => null), FailureCode.invalidCode);
    expect(local.signInCalls, 0);
    expect(local.active, isNull);
  });

  test(
    'context failure is typed and opening does not claim a failed write',
    () async {
      final local = FakeLocal();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      local.pendingContext = Completer()
        ..complete(const Left(Failure(FailureCode.storage)));
      await controller.search();
      expect(
        container.read(researchControllerProvider).value!.contextFailure?.code,
        FailureCode.storage,
      );
      await expectLater(
        controller.recordOpen(character),
        throwsA(isA<Failure>()),
      );
      expect(
        container.read(researchControllerProvider).value!.profile!.lastId,
        isNull,
      );
    },
  );

  test(
    'failed dossier load after login exposes recoverable startup error',
    () async {
      final local = FakeLocal()..active = null;
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(researchControllerProvider.future);
      local.dossierFailure = const Failure(FailureCode.storage);
      await expectLater(
        container
            .read(researchControllerProvider.notifier)
            .signIn('+525512345678', '2468'),
        throwsA(isA<Failure>()),
      );
      expect(local.active, profile);
      expect(container.read(researchControllerProvider).hasError, isTrue);
    },
  );

  test('committed dossier does not depend on a subsequent read', () async {
    final local = FakeLocal();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => local),
        catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(researchControllerProvider.future);
    local.dossierFailure = const Failure(FailureCode.storage);
    expect(
      await container
          .read(researchControllerProvider.notifier)
          .toggleDossier(1, character, false),
      isTrue,
    );
    expect(
      container.read(researchControllerProvider).value!.saved.single.character,
      character,
    );
  });

  test(
    'superseded search and sign out cannot restore previous profile data',
    () async {
      final catalog = FakeCatalog();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => FakeLocal()),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        researchControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      controller.setQuery('old');
      final old = controller.search();
      await Future<void>.delayed(Duration.zero);
      controller.setQuery('new');
      final newer = controller.search();
      await Future<void>.delayed(Duration.zero);
      catalog.pending['new']!.complete(
        const Right(CatalogPage(characters: [character], hasNext: false)),
      );
      await newer;
      catalog.pending['old']!.complete(
        const Right(CatalogPage(characters: [], hasNext: false)),
      );
      await old;
      expect(container.read(researchControllerProvider).value!.results, [
        character,
      ]);
      controller.setQuery('late');
      final late = controller.search();
      await Future<void>.delayed(Duration.zero);
      await controller.signOut();
      catalog.pending['late']!.complete(
        const Right(CatalogPage(characters: [character], hasNext: false)),
      );
      await late;
      final state = container.read(researchControllerProvider).value!;
      expect(state.profile, isNull);
      expect(state.results, isEmpty);
    },
  );

  test(
    'query change blocks append and stale context cannot dispatch HTTP',
    () async {
      final catalog = FakeCatalog();
      final local = FakeLocal();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        researchControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      local.pendingContext = Completer();
      controller.setQuery('old');
      final old = controller.search();
      await Future<void>.delayed(Duration.zero);
      controller.setQuery('new');
      await controller.search(next: true);
      local.pendingContext!.complete(const Right(null));
      await old;
      expect(catalog.pending, isEmpty);
      expect(container.read(researchControllerProvider).value!.query, 'new');
    },
  );

  test(
    'a dossier completion after sign-out is not reported as current',
    () async {
      final local = FakeLocal()..pendingSave = Completer();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        researchControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      final save = controller.toggleDossier(1, character, false);
      await Future<void>.delayed(Duration.zero);
      await controller.signOut();
      local.pendingSave!.complete(const Right(null));
      expect(await save, isFalse);
      expect(container.read(researchControllerProvider).value!.profile, isNull);
    },
  );

  test(
    'sign in enters the profile after provider dependencies settle',
    () async {
      final local = FakeLocal()..active = null;
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => FakeCatalog()),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        researchControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(researchControllerProvider.future);
      expect(container.read(researchControllerProvider).value!.profile, isNull);
      await container
          .read(researchControllerProvider.notifier)
          .signIn('+525512345678', '2468');
      expect(container.read(researchControllerProvider).value!.profile?.id, 1);
    },
  );

  test('dependency invalidation discards an in-flight search', () async {
    final catalog = FakeCatalog();
    var created = 0;
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => FakeLocal()),
        catalogRepositoryProvider.overrideWith(
          (ref) => created++ == 0 ? catalog : FakeCatalog(),
        ),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      researchControllerProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);
    await container.read(researchControllerProvider.future);
    final controller = container.read(researchControllerProvider.notifier);
    controller.setQuery('late');
    final late = controller.search();
    await Future<void>.delayed(Duration.zero);
    container.invalidate(catalogRepositoryProvider);
    await container.pump();
    await container.read(researchControllerProvider.future);
    catalog.pending['late']!.complete(
      const Right(CatalogPage(characters: [character], hasNext: false)),
    );
    await late;
    expect(container.read(researchControllerProvider).value!.results, isEmpty);
  });

  test('local A2UI search state is isolated by profile', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final first = container.listen(copilotControllerProvider(1), (_, _) {});
    final second = container.listen(copilotControllerProvider(2), (_, _) {});
    addTearDown(first.close);
    addTearDown(second.close);
    container.read(copilotControllerProvider(1).notifier).search('Rick', [
      character,
    ]);
    expect(container.read(copilotControllerProvider(1)).matches, [character]);
    expect(container.read(copilotControllerProvider(2)).matches, isNull);
  });

  test(
    'disposing controller while a request is in flight discards completion',
    () async {
      final catalog = FakeCatalog();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => FakeLocal()),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
        ],
      );
      final subscription = container.listen(
        researchControllerProvider,
        (_, _) {},
      );
      await container.read(researchControllerProvider.future);
      final controller = container.read(researchControllerProvider.notifier);
      controller.setQuery('late');
      final late = controller.search();
      await Future<void>.delayed(Duration.zero);
      subscription.close();
      container.dispose();
      catalog.pending['late']!.complete(
        const Right(CatalogPage(characters: [character], hasNext: false)),
      );
      await late;
    },
  );
}
