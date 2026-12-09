import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:versekit/features/research/domain/entities/finding.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/domain/repositories/findings_repository.dart';
import 'package:versekit/features/research/domain/use_cases/finding_use_cases.dart';
import 'package:versekit/features/research/presentation/providers/findings_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';

import 'research_controller_test.dart' as fake;

class FakeFindings implements FindingsRepository {
  @override
  Future<FindingPhotoReservation?> photoReservation(int profile) async => null;
  @override
  Future<bool> discardPhotoReservation(
    int profile,
    FindingPhotoReservation reservation, {
    required bool preservePhoto,
  }) async => true;
  int saves = 0;
  Character? recoverable;
  @override
  Future<Character?> recoveredCharacter(int profile) async => recoverable;
  Character? recoveryError;
  @override
  Future<Character?> recoveryErrorCharacter(int profile) async => recoveryError;
  @override
  Future<void> clearRecoveryError(int profile) async {
    recoveryError = null;
  }

  Uint8List? recovered;
  @override
  Future<bool> preparePhoto(
    int operation,
    int profile,
    Character character, {
    FindingPhotoRequest? request,
  }) async => true;
  @override
  Future<bool> finishPhoto(
    int operation,
    Uint8List? photo, {
    FindingPhotoRequest? request,
  }) async => true;
  @override
  Future<Uint8List?> restorePhoto(
    int operation,
    int profile,
    int character,
  ) async => recovered;
  @override
  Future<int?> begin(int profile) async => 1;
  @override
  void claimEditor(int operation) {}
  @override
  void releaseEditor(int operation) {}
  @override
  Future<void> cancel(int operation, int profile) async {}
  @override
  Future<void> cancelIfUnreserved(int operation, int profile) async {}
  @override
  Future<List<Finding>> list(int profile) async => [];
  @override
  Future<Uint8List?> photo(int profile, int id) async => null;
  @override
  Future<bool> save(
    int operation,
    int profile,
    int character,
    String name,
    FindingPosition position,
    Uint8List photo,
  ) async {
    saves++;
    return true;
  }
}

class FakeDevice implements FindingDevice {
  @override
  FindingPhotoRequest? newPhotoRequest() => null;
  String? failure;
  Completer<void>? pending;
  Completer<Uint8List?>? pendingPick;
  Completer<FindingPosition>? pendingLocation;
  @override
  Future<void> checkLocationAccess() async {
    if (pending != null) await pending!.future;
    if (failure != null) throw FindingFailure(failure!);
  }

  @override
  Future<FindingPosition> locate() async => pendingLocation == null
      ? FindingPosition(20, -100, DateTime.utc(2026))
      : pendingLocation!.future;
  @override
  Future<Uint8List?> pick(
    PhotoSource source, {
    FindingPhotoRequest? request,
  }) async =>
      pendingPick == null ? Uint8List.fromList([1, 2]) : pendingPick!.future;
}

class RetryFindings extends FakeFindings {
  FindingPhotoReservation? reservation;
  @override
  Future<bool> preparePhoto(
    int operation,
    int profile,
    Character character, {
    FindingPhotoRequest? request,
  }) async {
    reservation = FindingPhotoReservation(
      operation: operation,
      character: character.id,
      pending: true,
      hasPhoto: false,
      requestId: request!.id,
    );
    return true;
  }

  @override
  Future<FindingPhotoReservation?> photoReservation(int profile) async =>
      reservation;
  @override
  Future<bool> discardPhotoReservation(
    int profile,
    FindingPhotoReservation value, {
    required bool preservePhoto,
  }) async {
    if (!identical(value, reservation)) return false;
    reservation = null;
    return true;
  }
}

class RetryDevice extends FakeDevice {
  int count = 0;
  final responses = <String, Completer<Uint8List?>>{};
  @override
  FindingPhotoRequest newPhotoRequest() => FindingPhotoRequest('${++count}', 0);
  @override
  Future<Uint8List?> pick(PhotoSource source, {FindingPhotoRequest? request}) =>
      (responses[request!.id] = Completer<Uint8List?>()).future;
}

class DiscardCommitRace extends RetryFindings {
  final committed = Completer<void>();
  final releaseDiscard = Completer<void>();
  @override
  Future<bool> discardPhotoReservation(
    int profile,
    FindingPhotoReservation value, {
    required bool preservePhoto,
  }) async {
    final accepted = await super.discardPhotoReservation(
      profile,
      value,
      preservePhoto: preservePhoto,
    );
    committed.complete();
    await releaseDiscard.future;
    return accepted;
  }

  @override
  Future<bool> finishPhoto(
    int operation,
    Uint8List? photo, {
    FindingPhotoRequest? request,
  }) async => reservation?.requestId == request?.id;
}

void main() {
  test(
    'failed location refresh keeps valid fix and clears it when access changes',
    () async {
      final repository = FakeFindings();
      final device = FakeDevice();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(repository, device),
          ),
        ],
      );
      addTearDown(container.dispose);
      final research = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(research.close);
      await container.read(researchControllerProvider.future);
      final epoch = container
          .read(researchControllerProvider.notifier)
          .effectEpoch;
      final provider = findingEditorControllerProvider(1, epoch, 1);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(provider.future);
      final controller = container.read(provider.notifier);
      await controller.locate();
      final first = container.read(provider).value!.position;
      device.pendingLocation = Completer<FindingPosition>();
      final refresh = controller.locate();
      await Future<void>.delayed(Duration.zero);
      expect(container.read(provider).value!.position, same(first));
      device.pendingLocation!.completeError(
        const FindingFailure('GPS temporalmente indisponible'),
      );
      await refresh;
      expect(container.read(provider).value!.position, same(first));
      expect(
        container.read(provider).value!.message,
        'GPS temporalmente indisponible',
      );
      device.pendingLocation = Completer<FindingPosition>();
      final revokedRefresh = controller.locate();
      await Future<void>.delayed(Duration.zero);
      device.failure = 'Permiso denegado';
      device.pendingLocation!.completeError(
        const FindingFailure('GPS temporalmente indisponible'),
      );
      await revokedRefresh;
      expect(container.read(provider).value!.position, isNull);
      expect(container.read(provider).value!.message, 'Permiso denegado');
    },
  );

  test(
    'result rejected after discard commit never reaches the editor',
    () async {
      final repository = DiscardCommitRace();
      final device = RetryDevice();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(repository, device),
          ),
        ],
      );
      addTearDown(container.dispose);
      final research = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(research.close);
      await container.read(researchControllerProvider.future);
      final epoch = container
          .read(researchControllerProvider.notifier)
          .effectEpoch;
      final provider = findingEditorControllerProvider(1, epoch, 1);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(provider.future);
      final controller = container.read(provider.notifier);
      final picking = controller.pick(PhotoSource.gallery, fake.character);
      await Future<void>.delayed(Duration.zero);
      final request = container.read(provider).value!.activePhotoRequest!;
      final discarding = controller.discardActivePhoto(request);
      await repository.committed.future;
      device.responses[request.id]!.complete(Uint8List.fromList([7]));
      await picking;
      expect(container.read(provider).value!.photo, isNull);
      expect(container.read(provider).value!.busy, isFalse);
      repository.releaseDiscard.complete();
      await discarding;
      expect(container.read(provider).value!.photo, isNull);
    },
  );
  test(
    'discard in-flight selection permits retry and ignores the late result',
    () async {
      final repository = RetryFindings();
      final device = RetryDevice();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(repository, device),
          ),
        ],
      );
      addTearDown(container.dispose);
      final research = container.listen(researchControllerProvider, (_, _) {});
      addTearDown(research.close);
      await container.read(researchControllerProvider.future);
      final epoch = container
          .read(researchControllerProvider.notifier)
          .effectEpoch;
      final provider = findingEditorControllerProvider(1, epoch, 1);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(provider.future);
      final controller = container.read(provider.notifier);
      final first = controller.pick(PhotoSource.gallery, fake.character);
      await Future<void>.delayed(Duration.zero);
      final request = container.read(provider).value!.activePhotoRequest!;
      await controller.discardActivePhoto(request);
      expect(container.read(provider).value!.busy, isFalse);
      final second = controller.pick(PhotoSource.gallery, fake.character);
      await Future<void>.delayed(Duration.zero);
      expect(device.responses.keys, ['1', '2']);
      device.responses['1']!.complete(Uint8List.fromList([1]));
      await first;
      expect(container.read(provider).value!.photo, isNull);
      device.responses['2']!.complete(Uint8List.fromList([2]));
      await second;
      expect(container.read(provider).value!.photo, [2]);
    },
  );
  test('recovered photo is available only after the draft opens', () async {
    final repository = FakeFindings()..recovered = Uint8List.fromList([4, 5]);
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
        catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(repository, FakeDevice()),
        ),
      ],
    );
    addTearDown(container.dispose);
    final research = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(research.close);
    await container.read(researchControllerProvider.future);
    final epoch = container
        .read(researchControllerProvider.notifier)
        .effectEpoch;
    final provider = findingEditorControllerProvider(1, epoch, 1);
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    final draft = await container.read(provider.future);
    expect(draft.photo, [4, 5]);
    expect(draft.position, isNull);
    expect(draft.message, contains('recuperó'));
  });
  test('late failed recheck does not clear a newer location', () async {
    final device = FakeDevice();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
        catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(FakeFindings(), device),
        ),
      ],
    );
    addTearDown(container.dispose);
    final research = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(research.close);
    await container.read(researchControllerProvider.future);
    final epoch = container
        .read(researchControllerProvider.notifier)
        .effectEpoch;
    final provider = findingEditorControllerProvider(1, epoch, 1);
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    await container.read(provider.future);
    final controller = container.read(provider.notifier);
    await controller.locate();
    device.pending = Completer<void>();
    final checking = controller.recheckLocation();
    await Future<void>.delayed(Duration.zero);
    final newer = FindingPosition(21, -101, DateTime.utc(2026));
    device.pendingLocation = Completer<FindingPosition>()..complete(newer);
    await controller.locate();
    device.failure = 'Permiso denegado';
    device.pending!.complete();
    expect(await checking, isFalse);
    expect(container.read(provider).value!.position, same(newer));
    expect(container.read(provider).value!.message, isNull);
  });

  test('invalidated save cannot commit after location recheck', () async {
    final repository = FakeFindings(), device = FakeDevice();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
        catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(repository, device),
        ),
      ],
    );
    addTearDown(container.dispose);
    final research = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(research.close);
    await container.read(researchControllerProvider.future);
    final epoch = container
        .read(researchControllerProvider.notifier)
        .effectEpoch;
    final provider = findingEditorControllerProvider(1, epoch, 1);
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    await container.read(provider.future);
    final controller = container.read(provider.notifier);
    await controller.locate();
    await controller.pick(PhotoSource.camera, fake.character);
    device.pending = Completer<void>();
    final saving = controller.save(1, 'Rick');
    await Future<void>.delayed(Duration.zero);
    container.invalidate(provider);
    await container.read(provider.future);
    device.pending!.complete();
    await saving;
    expect(repository.saves, 0);
    expect(container.read(provider).value!.position, isNull);
  });

  test('old picker result does not reach a rebuilt finding draft', () async {
    final device = FakeDevice()..pendingPick = Completer<Uint8List?>();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
        catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(FakeFindings(), device),
        ),
      ],
    );
    addTearDown(container.dispose);
    final research = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(research.close);
    await container.read(researchControllerProvider.future);
    final epoch = container
        .read(researchControllerProvider.notifier)
        .effectEpoch;
    final provider = findingEditorControllerProvider(1, epoch, 1);
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    await container.read(provider.future);
    final picking = container
        .read(provider.notifier)
        .pick(PhotoSource.camera, fake.character);
    await Future<void>.delayed(Duration.zero);
    container.invalidate(provider);
    await container.read(provider.future);
    device.pendingPick!.complete(Uint8List.fromList([1, 2]));
    await picking;
    expect(container.read(provider).value!.photo, isNull);
  });

  test('old location does not reach a rebuilt finding draft', () async {
    final device = FakeDevice()..pendingLocation = Completer<FindingPosition>();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
        catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(FakeFindings(), device),
        ),
      ],
    );
    addTearDown(container.dispose);
    final research = container.listen(researchControllerProvider, (_, _) {});
    addTearDown(research.close);
    await container.read(researchControllerProvider.future);
    final epoch = container
        .read(researchControllerProvider.notifier)
        .effectEpoch;
    final provider = findingEditorControllerProvider(1, epoch, 1);
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    await container.read(provider.future);
    final locating = container.read(provider.notifier).locate();
    await Future<void>.delayed(Duration.zero);
    container.invalidate(provider);
    await container.read(provider.future);
    device.pendingLocation!.complete(
      FindingPosition(20, -100, DateTime.utc(2026)),
    );
    await locating;
    expect(container.read(provider).value!.position, isNull);
  });
  for (final reason in ['Permiso denegado', 'Ubicación desactivada']) {
    test('save clears stale location when $reason', () async {
      final repository = FakeFindings(), device = FakeDevice();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(repository, device),
          ),
        ],
      );
      final research = container.listen(researchControllerProvider, (_, _) {});
      await container.read(researchControllerProvider.future);
      final epoch = container
          .read(researchControllerProvider.notifier)
          .effectEpoch;
      final provider = findingEditorControllerProvider(1, epoch, 1);
      final sub = container.listen(provider, (_, _) {});
      await container.read(provider.future);
      final controller = container.read(provider.notifier);
      await controller.locate();
      await controller.pick(PhotoSource.gallery, fake.character);
      device.failure = reason;
      await controller.save(1, 'Rick');
      expect(repository.saves, 0);
      expect(container.read(provider).value!.position, isNull);
      expect(container.read(provider).value!.message, reason);
      sub.close();
      research.close();
      container.dispose();
    });
  }
  test(
    'resume recheck keeps picker busy and preserves recovery message',
    () async {
      final repository = FakeFindings(), device = FakeDevice();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(repository, device),
          ),
        ],
      );
      final research = container.listen(researchControllerProvider, (_, _) {});
      await container.read(researchControllerProvider.future);
      final epoch = container
          .read(researchControllerProvider.notifier)
          .effectEpoch;
      final provider = findingEditorControllerProvider(1, epoch, 1);
      final sub = container.listen(provider, (_, _) {});
      await container.read(provider.future);
      final controller = container.read(provider.notifier);
      await controller.locate();
      device.pendingPick = Completer<Uint8List?>();
      final picking = controller.pick(PhotoSource.camera, fake.character);
      await Future<void>.delayed(Duration.zero);
      device.failure = 'Permiso denegado';
      await controller.recheckLocation();
      expect(container.read(provider).value!.busy, isTrue);
      expect(container.read(provider).value!.position, isNull);
      device.pendingPick!.complete(Uint8List.fromList([1, 2]));
      await picking;
      expect(container.read(provider).value!.busy, isFalse);
      expect(container.read(provider).value!.message, 'Permiso denegado');
      sub.close();
      research.close();
      container.dispose();
    },
  );
  test('late permission recheck cannot save after sign out', () async {
    final repository = FakeFindings(), device = FakeDevice();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => fake.FakeLocal()),
        catalogRepositoryProvider.overrideWith((ref) => fake.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(repository, device),
        ),
      ],
    );
    final research = container.listen(researchControllerProvider, (_, _) {});
    await container.read(researchControllerProvider.future);
    final epoch = container
        .read(researchControllerProvider.notifier)
        .effectEpoch;
    final provider = findingEditorControllerProvider(1, epoch, 1);
    final sub = container.listen(provider, (_, _) {});
    await container.read(provider.future);
    final controller = container.read(provider.notifier);
    await controller.locate();
    await controller.pick(PhotoSource.camera, fake.character);
    device.pending = Completer<void>();
    final saving = controller.save(1, 'Rick');
    await Future<void>.delayed(Duration.zero);
    await container.read(researchControllerProvider.notifier).signOut();
    device.pending!.complete();
    await saving;
    expect(repository.saves, 0);
    sub.close();
    research.close();
    container.dispose();
  });
}
