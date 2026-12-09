import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/dto/character_dto.dart';
import 'package:versekit/features/research/data/repositories/findings_repository_impl.dart';
import 'package:versekit/features/research/domain/use_cases/finding_use_cases.dart';
import 'package:versekit/features/research/domain/entities/finding.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/presentation/providers/findings_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/research_screen.dart';

import 'findings_controller_test.dart' as findings;
import 'research_controller_test.dart' as fixtures;

class ControlledRepository extends FindingsRepositoryImpl {
  ControlledRepository(super.source);
  final cancelStarted = Completer<void>();
  final allowCancel = Completer<void>();
  final transferStarted = Completer<void>();
  final allowTransferReturn = Completer<void>();
  bool delayCancel = false;
  bool delayTransfer = false;
  bool delayPrepare = false;
  final prepared = Completer<void>();
  final allowPrepareReturn = Completer<void>();

  @override
  Future<bool> preparePhoto(
    int operation,
    int profile,
    Character character, {
    FindingPhotoRequest? request,
  }) async {
    final result = await super.preparePhoto(
      operation,
      profile,
      character,
      request: request,
    );
    if (delayPrepare) {
      prepared.complete();
      await allowPrepareReturn.future;
    }
    return result;
  }

  @override
  Future<void> cancel(int operation, int profile) async {
    if (delayCancel) {
      cancelStarted.complete();
      await allowCancel.future;
    }
    await super.cancel(operation, profile);
  }

  @override
  Future<Uint8List?> restorePhoto(
    int operation,
    int profile,
    int character,
  ) async {
    final photo = await super.restorePhoto(operation, profile, character);
    if (delayTransfer) {
      transferStarted.complete();
      await allowTransferReturn.future;
    }
    return photo;
  }
}

class LocationGateDevice extends findings.FakeDevice {
  LocationGateDevice({required this.android});
  final bool android;
  final checking = Completer<void>();
  final release = Completer<void>();
  @override
  FindingPhotoRequest? newPhotoRequest() => android
      ? const FindingPhotoRequest('11111111-1111-4111-8111-111111111111', 1)
      : null;
  @override
  Future<void> checkLocationAccess() async {
    checking.complete();
    await release.future;
  }
}

class PendingIosDevice extends findings.FakeDevice {
  var started = Completer<void>();
  var result = Completer<Uint8List?>();

  @override
  Future<Uint8List?> pick(PhotoSource source, {FindingPhotoRequest? request}) {
    started.complete();
    return result.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  for (final prior in [false, true]) {
    for (final failure in [false, true]) {
      test(
        'iOS active picker survives real recovery (prior: $prior, failure: $failure)',
        () async {
          final source = await LocalDataSource.openAt(
            inMemoryDatabasePath,
            databaseFactoryFfiNoIsolate,
          );
          final profile = (await source.signIn('synthetic'))['id'] as int;
          if (prior) {
            final old = (await source.beginFinding(profile))!;
            await source.prepareFindingPhoto(
              old,
              profile,
              fixtures.character.id,
              CharacterDto.fromEntity(fixtures.character).encode(),
            );
            await source.finishFindingPhoto(old, Uint8List.fromList([9]));
          }
          final device = PendingIosDevice();
          final container = ProviderContainer(
            overrides: [
              localRepositoryProvider.overrideWith(
                (ref) async => fixtures.FakeLocal(),
              ),
              catalogRepositoryProvider.overrideWith(
                (ref) => fixtures.FakeCatalog(),
              ),
              findingUseCasesProvider.overrideWith(
                (ref) async =>
                    FindingUseCases(FindingsRepositoryImpl(source), device),
              ),
              findingRecoveryProvider.overrideWith(
                (ref) => FindingDeviceImpl.recoverPendingPhoto(
                  source,
                  ImagePicker(),
                  retrieveLostData: false,
                ),
              ),
            ],
          );
          final research = container.listen(
            researchControllerProvider,
            (_, _) {},
          );
          await container.read(researchControllerProvider.future);
          final epoch = container
              .read(researchControllerProvider.notifier)
              .effectEpoch;
          final provider = findingEditorControllerProvider(
            profile,
            epoch,
            fixtures.character.id,
          );
          final editor = container.listen(provider, (_, _) {});
          await container.read(provider.future);
          final controller = container.read(provider.notifier);
          await controller.locate();
          final picking = controller.pick(
            PhotoSource.gallery,
            fixtures.character,
          );
          await device.started.future;
          if (!failure) {
            editor.close();
            await container.pump();
          }
          await FindingDeviceImpl.recoverPendingPhoto(
            source,
            ImagePicker(),
            retrieveLostData: false,
          );
          expect(await source.pendingFindingPhoto(), isNotNull);
          if (failure) {
            device.result.completeError(
              const FindingFailure('Error sintético'),
            );
          } else {
            device.result.complete(Uint8List.fromList([1, 2]));
          }
          await picking;
          expect(await source.pendingFindingPhoto(), isNull);
          if (failure) {
            final draft = container.read(provider).value!;
            expect(draft.photo, prior ? [9] : null);
            expect(draft.photoRecoveryBlocked, isFalse);
            expect(draft.photoConflict, isNull);
            expect(draft.message, 'Error sintético');
            if (prior) {
              await controller.save(
                fixtures.character.id,
                fixtures.character.name,
              );
              expect(await source.findings(profile), hasLength(1));
            } else {
              device.started = Completer<void>();
              device.result = Completer<Uint8List?>();
              final retry = controller.pick(
                PhotoSource.camera,
                fixtures.character,
              );
              await device.started.future;
              device.result.complete(Uint8List.fromList([3, 4]));
              await retry;
              expect(container.read(provider).value!.photo, [3, 4]);
              await controller.save(
                fixtures.character.id,
                fixtures.character.name,
              );
              expect(await source.findings(profile), hasLength(1));
            }
            editor.close();
          } else {
            final next = (await source.beginFinding(profile))!;
            expect(
              await source.restoreFindingPhoto(
                next,
                profile,
                fixtures.character.id,
              ),
              [1, 2],
            );
          }
          research.close();
          container.dispose();
          await source.db.close();
        },
      );
    }
  }
  test(
    'iOS settlement reports when the reservation no longer exists',
    () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      final repository = FindingsRepositoryImpl(source);
      expect(
        await repository.preparePhoto(operation, profile, fixtures.character),
        isTrue,
      );
      await source.cancelFinding(operation, profile);
      expect(
        await repository.finishPhoto(operation, Uint8List.fromList([1])),
        isFalse,
      );
      await source.db.close();
    },
  );
  for (final android in [false, true]) {
    for (final prior in [false, true]) {
      test(
        'closing after SQLite photo commit while location check waits preserves replacement (prior: $prior, android request: $android)',
        () async {
          final source = await LocalDataSource.openAt(
            inMemoryDatabasePath,
            databaseFactoryFfiNoIsolate,
          );
          final profile = (await source.signIn('synthetic'))['id'] as int;
          if (prior) {
            final operation = (await source.beginFinding(profile))!;
            await source.prepareFindingPhoto(
              operation,
              profile,
              fixtures.character.id,
              CharacterDto.fromEntity(fixtures.character).encode(),
            );
            await source.finishFindingPhoto(operation, Uint8List.fromList([9]));
          }
          final device = LocationGateDevice(android: android);
          final container = ProviderContainer(
            overrides: [
              localRepositoryProvider.overrideWith(
                (ref) async => fixtures.FakeLocal(),
              ),
              catalogRepositoryProvider.overrideWith(
                (ref) => fixtures.FakeCatalog(),
              ),
              findingUseCasesProvider.overrideWith(
                (ref) async =>
                    FindingUseCases(FindingsRepositoryImpl(source), device),
              ),
              findingRecoveryProvider.overrideWith((ref) async {}),
            ],
          );
          final research = container.listen(
            researchControllerProvider,
            (_, _) {},
          );
          await container.read(researchControllerProvider.future);
          final epoch = container
              .read(researchControllerProvider.notifier)
              .effectEpoch;
          final provider = findingEditorControllerProvider(
            profile,
            epoch,
            fixtures.character.id,
          );
          final editor = container.listen(provider, (_, _) {});
          await container.read(provider.future);
          final controller = container.read(provider.notifier);
          await controller.locate();
          final picking = controller.pick(
            PhotoSource.gallery,
            fixtures.character,
          );
          await device.checking.future;
          expect(container.read(provider).value!.photo, [1, 2]);
          editor.close();
          await container.pump();
          device.release.complete();
          await picking;
          final next = (await source.beginFinding(profile))!;
          expect(
            await source.restoreFindingPhoto(
              next,
              profile,
              fixtures.character.id,
            ),
            [1, 2],
          );
          research.close();
          container.dispose();
          await source.db.close();
        },
      );
    }
  }
  for (final android in [false, true]) {
    for (final prior in [false, true]) {
      test(
        'closing after preparation before picker settles reservation (android: $android, prior: $prior)',
        () async {
          final source = await LocalDataSource.openAt(
            inMemoryDatabasePath,
            databaseFactoryFfiNoIsolate,
          );
          final profile = (await source.signIn('synthetic'))['id'] as int;
          if (prior) {
            final operation = (await source.beginFinding(profile))!;
            await source.prepareFindingPhoto(
              operation,
              profile,
              fixtures.character.id,
              CharacterDto.fromEntity(fixtures.character).encode(),
            );
            await source.finishFindingPhoto(operation, Uint8List.fromList([9]));
          }
          final repository = ControlledRepository(source)..delayPrepare = true;
          final device = LocationGateDevice(android: android);
          final container = ProviderContainer(
            overrides: [
              localRepositoryProvider.overrideWith(
                (ref) async => fixtures.FakeLocal(),
              ),
              catalogRepositoryProvider.overrideWith(
                (ref) => fixtures.FakeCatalog(),
              ),
              findingUseCasesProvider.overrideWith(
                (ref) async => FindingUseCases(repository, device),
              ),
              findingRecoveryProvider.overrideWith((ref) async {}),
            ],
          );
          final research = container.listen(
            researchControllerProvider,
            (_, _) {},
          );
          await container.read(researchControllerProvider.future);
          final epoch = container
              .read(researchControllerProvider.notifier)
              .effectEpoch;
          final provider = findingEditorControllerProvider(
            profile,
            epoch,
            fixtures.character.id,
          );
          final editor = container.listen(provider, (_, _) {});
          await container.read(provider.future);
          final picking = container
              .read(provider.notifier)
              .pick(PhotoSource.gallery, fixtures.character);
          await repository.prepared.future;
          editor.close();
          await container.pump();
          repository.allowPrepareReturn.complete();
          await picking;
          final next = (await source.beginFinding(profile))!;
          final recovered = await source.restoreFindingPhoto(
            next,
            profile,
            fixtures.character.id,
          );
          expect(recovered, prior ? [9] : null);
          expect(await source.pendingFindingPhoto(), isNull);
          research.close();
          container.dispose();
          await source.db.close();
        },
      );
    }
  }
  for (final transfer in [false, true]) {
    testWidgets(
      transfer
          ? 'closing during transfer retains the photo'
          : 'banner refreshes after asynchronous cancellation',
      (tester) async {
        final source = await LocalDataSource.openAt(
          inMemoryDatabasePath,
          databaseFactoryFfiNoIsolate,
        );
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        final photo = Uint8List.fromList([1, 2, 3]);
        await source.prepareFindingPhoto(
          operation,
          profile,
          fixtures.character.id,
          CharacterDto.fromEntity(fixtures.character).encode(),
        );
        await source.finishFindingPhoto(operation, photo);
        final repository = ControlledRepository(source)
          ..delayTransfer = transfer
          ..delayCancel = !transfer;
        final container = ProviderContainer(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fixtures.FakeLocal(),
            ),
            catalogRepositoryProvider.overrideWith(
              (ref) => fixtures.FakeCatalog(),
            ),
            findingUseCasesProvider.overrideWith(
              (ref) async => FindingUseCases(repository, findings.FakeDevice()),
            ),
          ],
        );
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: ResearchApp()),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Hay una foto recuperada'), findsOneWidget);
        await tester.tap(find.text('Reanudar'));
        if (transfer) {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        } else {
          await tester.pumpAndSettle();
        }
        if (transfer) expect(repository.transferStarted.isCompleted, isTrue);
        await tester.pageBack();
        await tester.pumpAndSettle();
        if (transfer) {
          repository.allowTransferReturn.complete();
          await tester.pumpAndSettle();
          expect(await source.recoveredFindingSnapshot(profile), isNotNull);
          final next = (await source.beginFinding(profile))!;
          expect(
            await source.restoreFindingPhoto(
              next,
              profile,
              fixtures.character.id,
            ),
            photo,
          );
          expect(
            find.textContaining('Hay una foto recuperada'),
            findsOneWidget,
          );
        } else {
          expect(repository.cancelStarted.isCompleted, isTrue);
          expect(
            find.textContaining('Hay una foto recuperada'),
            findsOneWidget,
          );
          repository.allowCancel.complete();
          await tester.pumpAndSettle();
          expect(await source.recoveredFindingSnapshot(profile), isNull);
          expect(find.textContaining('Hay una foto recuperada'), findsNothing);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        await source.db.close();
      },
    );
  }
}
