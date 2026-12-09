import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/dto/character_dto.dart';
import 'package:versekit/features/research/data/repositories/findings_repository_impl.dart';
import 'package:versekit/features/research/domain/entities/finding.dart';
import 'package:versekit/features/research/domain/use_cases/finding_use_cases.dart';
import 'package:versekit/features/research/presentation/providers/findings_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';

import 'finding_close_race_test.dart' as race;
import 'findings_controller_test.dart' as fixtures;
import 'research_controller_test.dart' as research;

class AndroidFailureDevice extends FindingDeviceImpl {
  AndroidFailureDevice() : super(ImagePicker());

  @override
  FindingPhotoRequest? newPhotoRequest() =>
      const FindingPhotoRequest('11111111-1111-4111-8111-111111111111', 1);
}

class ThrowAfterCommit extends FindingsRepositoryImpl {
  ThrowAfterCommit(super.source);

  @override
  Future<bool> finishPhoto(
    int operation,
    Uint8List? photo, {
    FindingPhotoRequest? request,
  }) async {
    await super.finishPhoto(operation, photo, request: request);
    throw StateError('synthetic error after commit');
  }
}

Future<void> main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  for (final prior in [false, true]) {
    for (final close in [false, true]) {
      test(
        'iOS rollback retries selected bytes (prior $prior, close $close)',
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
              research.character.id,
              CharacterDto.fromEntity(research.character).encode(),
            );
            await source.finishFindingPhoto(old, Uint8List.fromList([9]));
          }
          final device = race.PendingIosDevice();
          final container = ProviderContainer(
            overrides: [
              localRepositoryProvider.overrideWith(
                (ref) async => research.FakeLocal(),
              ),
              catalogRepositoryProvider.overrideWith(
                (ref) => research.FakeCatalog(),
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
          final listener = container.listen(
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
            research.character.id,
          );
          final editor = container.listen(provider, (_, _) {});
          await container.read(provider.future);
          final controller = container.read(provider.notifier);
          await source.db.execute(
            "CREATE TRIGGER fail_commit BEFORE UPDATE OF pending ON finding_photo_recovery WHEN NEW.pending = 0 BEGIN SELECT RAISE(ABORT, 'commit failed'); END",
          );
          final picking = controller.pick(
            PhotoSource.gallery,
            research.character,
          );
          await device.started.future;
          device.result.complete(Uint8List.fromList([1, 2]));
          await picking;
          expect(container.read(provider).value!.photoRecoveryBlocked, isTrue);
          expect(
            (await source.findingPhotoReservation(profile))!['pending'],
            1,
          );
          if (close) {
            editor.close();
            await container.pump();
            // Wait for the disposal-triggered failed recovery before removing the trigger.
            try {
              await container.read(findingRecoveryProvider.future);
            } catch (_) {}
          }
          await source.db.execute('DROP TRIGGER fail_commit');
          if (close) {
            await FindingDeviceImpl.recoverPendingPhoto(
              source,
              ImagePicker(),
              retrieveLostData: false,
            );
            final next = (await source.beginFinding(profile))!;
            expect(
              await source.restoreFindingPhoto(
                next,
                profile,
                research.character.id,
              ),
              [1, 2],
            );
          } else {
            await controller.retryPhotoRecovery();
            expect(container.read(provider).value!.photo, [1, 2]);
            expect(
              container.read(provider).value!.photoRecoveryBlocked,
              isFalse,
            );
            editor.close();
            await container.pump();
          }
          listener.close();
          container.dispose();
          await source.db.close();
        },
      );
    }
  }

  test('uncertain settlement restores the committed replacement', () async {
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfiNoIsolate,
    );
    final profile = (await source.signIn('synthetic'))['id'] as int;
    final old = (await source.beginFinding(profile))!;
    await source.prepareFindingPhoto(
      old,
      profile,
      research.character.id,
      CharacterDto.fromEntity(research.character).encode(),
    );
    await source.finishFindingPhoto(old, Uint8List.fromList([9]));
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => research.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => research.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async =>
              FindingUseCases(ThrowAfterCommit(source), fixtures.FakeDevice()),
        ),
        findingRecoveryProvider.overrideWith((ref) async {}),
      ],
    );
    final listener = container.listen(researchControllerProvider, (_, _) {});
    await container.read(researchControllerProvider.future);
    final epoch = container
        .read(researchControllerProvider.notifier)
        .effectEpoch;
    final provider = findingEditorControllerProvider(
      profile,
      epoch,
      research.character.id,
    );
    final editor = container.listen(provider, (_, _) {});
    await container.read(provider.future);
    final controller = container.read(provider.notifier);
    await controller.pick(PhotoSource.gallery, research.character);
    expect(container.read(provider).value!.photoRecoveryBlocked, isTrue);
    await controller.retryPhotoRecovery();
    expect(container.read(provider).value!.photo, [1, 2]);
    editor.close();
    await container.pump();
    listener.close();
    container.dispose();
    await source.db.close();
  });

  test(
    'failed replacement preparation keeps own previous photo and error',
    () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final old = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(
        old,
        profile,
        research.character.id,
        CharacterDto.fromEntity(research.character).encode(),
      );
      await source.finishFindingPhoto(old, Uint8List.fromList([9]));
      var failRecovery = false;
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => research.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => research.FakeCatalog(),
          ),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(
              FindingsRepositoryImpl(source),
              fixtures.FakeDevice(),
            ),
          ),
          findingRecoveryProvider.overrideWith((ref) async {
            if (failRecovery) {
              throw const FindingFailure('Recuperación fallida');
            }
          }),
        ],
      );
      final listener = container.listen(researchControllerProvider, (_, _) {});
      await container.read(researchControllerProvider.future);
      final epoch = container
          .read(researchControllerProvider.notifier)
          .effectEpoch;
      final provider = findingEditorControllerProvider(
        profile,
        epoch,
        research.character.id,
      );
      final editor = container.listen(provider, (_, _) {});
      await container.read(provider.future);
      final controller = container.read(provider.notifier);
      await source.db.execute(
        "CREATE TRIGGER fail_prepare BEFORE UPDATE OF pending ON finding_photo_recovery WHEN NEW.pending = 1 BEGIN SELECT RAISE(ABORT, 'prepare failed'); END",
      );
      await controller.pick(PhotoSource.gallery, research.character);
      var draft = container.read(provider).value!;
      expect(draft.photo, [9]);
      expect(draft.photoRecoveryBlocked, isFalse);
      expect(draft.photoConflict, isNull);
      expect(draft.message, contains('No se pudo acceder'));
      failRecovery = true;
      await controller.pick(PhotoSource.gallery, research.character);
      draft = container.read(provider).value!;
      expect(draft.photoRecoveryBlocked, isFalse);
      expect(draft.message, 'Recuperación fallida');
      await controller.locate();
      await controller.save(research.character.id, research.character.name);
      final saved = await source.findings(profile);
      expect(saved, hasLength(1));
      expect(await source.findingPhoto(profile, saved.single['id'] as int), [
        9,
      ]);
      editor.close();
      await container.pump();
      listener.close();
      container.dispose();
      await source.db.close();
    },
  );

  for (final closeDuringTransfer in [false, true]) {
    test(
      'Android retry transfer releases protection only after delivery ($closeDuringTransfer)',
      () async {
        final source = await LocalDataSource.openAt(
          inMemoryDatabasePath,
          databaseFactoryFfiNoIsolate,
        );
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final repository = race.ControlledRepository(source);
        var readFails = true;
        const channel = MethodChannel('versekit/finding_photo');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'launch') return true;
              if (call.method == 'read') {
                if (readFails) throw PlatformException(code: 'synthetic');
                return {
                  'state': 'photo',
                  'photo': Uint8List.fromList([1, 2]),
                };
              }
              return null;
            });
        final container = ProviderContainer(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => research.FakeLocal(),
            ),
            catalogRepositoryProvider.overrideWith(
              (ref) => research.FakeCatalog(),
            ),
            findingUseCasesProvider.overrideWith(
              (ref) async =>
                  FindingUseCases(repository, AndroidFailureDevice()),
            ),
            findingRecoveryProvider.overrideWith(
              (ref) => FindingDeviceImpl.recoverAndroid(
                source,
                retryDelay: Duration.zero,
              ),
            ),
          ],
        );
        final listener = container.listen(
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
          research.character.id,
        );
        final editor = container.listen(provider, (_, _) {});
        await container.read(provider.future);
        final controller = container.read(provider.notifier);
        await controller.pick(PhotoSource.gallery, research.character);
        expect(container.read(provider).value!.photoRecoveryBlocked, isTrue);
        readFails = false;
        repository.delayTransfer = closeDuringTransfer;
        final retry = controller.retryPhotoRecovery();
        if (closeDuringTransfer) {
          await repository.transferStarted.future;
          editor.close();
          await container.pump();
          repository.allowTransferReturn.complete();
        }
        await retry;
        if (closeDuringTransfer) {
          final next = (await source.beginFinding(profile))!;
          expect(
            await source.restoreFindingPhoto(
              next,
              profile,
              research.character.id,
            ),
            [1, 2],
          );
        } else {
          expect(container.read(provider).value!.photo, [1, 2]);
          editor.close();
          await container.pump();
          // Disposal cleanup is asynchronous.
          for (
            var i = 0;
            i < 20 && await source.findingPhotoReservation(profile) != null;
            i++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 5));
          }
          expect(await source.findingPhotoReservation(profile), isNull);
        }
        listener.close();
        container.dispose();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        await source.db.close();
      },
    );
  }

  test(
    'closing during discard transfer preserves the previous photo',
    () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final repository = race.ControlledRepository(source);
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => research.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => research.FakeCatalog(),
          ),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(repository, fixtures.FakeDevice()),
          ),
          findingRecoveryProvider.overrideWith((ref) async {}),
        ],
      );
      final listener = container.listen(researchControllerProvider, (_, _) {});
      await container.read(researchControllerProvider.future);
      final epoch = container
          .read(researchControllerProvider.notifier)
          .effectEpoch;
      final provider = findingEditorControllerProvider(
        profile,
        epoch,
        research.character.id,
      );
      final editor = container.listen(provider, (_, _) {});
      await container.read(provider.future);
      final other = (await source.beginFinding(profile))!;
      final snapshot = CharacterDto.fromEntity(research.character).encode();
      await source.prepareFindingPhoto(
        other,
        profile,
        research.character.id,
        snapshot,
      );
      await source.finishFindingPhoto(other, Uint8List.fromList([9]));
      await source.prepareFindingPhoto(
        other,
        profile,
        research.character.id,
        snapshot,
      );
      final controller = container.read(provider.notifier);
      await controller.pick(PhotoSource.gallery, research.character);
      final conflict = container.read(provider).value!.photoConflict!;
      repository.delayTransfer = true;
      final discard = controller.discardPhotoConflict(conflict);
      await repository.transferStarted.future;
      editor.close();
      await container.pump();
      repository.allowTransferReturn.complete();
      await discard;
      final next = (await source.beginFinding(profile))!;
      expect(
        await source.restoreFindingPhoto(next, profile, research.character.id),
        [9],
      );
      listener.close();
      container.dispose();
      await source.db.close();
    },
  );
}
