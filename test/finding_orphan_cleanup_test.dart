import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/dto/character_dto.dart';
import 'package:versekit/features/research/data/repositories/findings_repository_impl.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/domain/entities/finding.dart';
import 'package:versekit/features/research/domain/use_cases/finding_use_cases.dart';
import 'package:versekit/features/research/presentation/providers/findings_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';

import 'findings_controller_test.dart' as fixtures;
import 'research_controller_test.dart' as research;

class GatedRepository extends FindingsRepositoryImpl {
  GatedRepository(super.source);
  final entered = Completer<void>();
  final release = Completer<void>();
  bool failPreparation = false;
  bool failRestore = false;
  bool afterTransfer = false;

  @override
  Future<bool> preparePhoto(
    int operation,
    int profile,
    Character character, {
    FindingPhotoRequest? request,
  }) async {
    if (!failPreparation) {
      return super.preparePhoto(
        operation,
        profile,
        character,
        request: request,
      );
    }
    entered.complete();
    await release.future;
    // A SQLite error rolls the reservation transaction back.
    return super.preparePhoto(operation, profile, character, request: request);
  }

  @override
  Future<Uint8List?> restorePhoto(
    int operation,
    int profile,
    int character,
  ) async {
    if (!failRestore) return super.restorePhoto(operation, profile, character);
    if (afterTransfer) await super.restorePhoto(operation, profile, character);
    entered.complete();
    await release.future;
    throw StateError('synthetic restore failure');
  }
}

class GatedDevice extends fixtures.FakeDevice {
  GatedDevice(this.android);
  final bool android;
  final entered = Completer<void>();
  final result = Completer<Uint8List?>();
  @override
  FindingPhotoRequest? newPhotoRequest() => android
      ? const FindingPhotoRequest('11111111-1111-4111-8111-111111111111', 1)
      : null;
  @override
  Future<Uint8List?> pick(PhotoSource source, {FindingPhotoRequest? request}) {
    entered.complete();
    return result.future;
  }
}

class TransferGate extends FindingsRepositoryImpl {
  TransferGate(super.source);
  final entered = Completer<void>();
  final release = Completer<void>();
  String? outcome;

  @override
  Future<Uint8List?> restorePhoto(
    int operation,
    int profile,
    int character,
  ) async {
    if (outcome == null) {
      return super.restorePhoto(operation, profile, character);
    }
    entered.complete();
    await release.future;
    if (outcome == 'expired') {
      await source.db.update('finding_photo_recovery', {'expires_at': 0});
      return super.restorePhoto(operation, profile, character);
    }
    if (outcome == 'failure') throw StateError('synthetic before commit');
    final photo = await super.restorePhoto(operation, profile, character);
    if (outcome == 'uncertain') throw StateError('synthetic after commit');
    return photo;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  for (final discard in [false, true]) {
    for (final outcome in ['expired', 'failure', 'uncertain', 'success']) {
      for (final closeDuring in [false, true]) {
        test(
          'close ${closeDuring ? 'during' : 'after'} ${discard ? 'discard' : 'retry'} transfer: $outcome',
          () async {
            final source = await LocalDataSource.openAt(
              inMemoryDatabasePath,
              databaseFactoryFfiNoIsolate,
            );
            final profile = (await source.signIn('synthetic'))['id'] as int;
            final repository = TransferGate(source);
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
                      FindingUseCases(repository, fixtures.FakeDevice()),
                ),
                findingRecoveryProvider.overrideWith((ref) async {}),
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
            final operation = container.read(provider).value!.operation!;
            final other = (await source.beginFinding(profile))!;
            final snapshot = CharacterDto.fromEntity(research.character)
                .encode();
            await source.prepareFindingPhoto(
              other,
              profile,
              research.character.id,
              snapshot,
            );
            await source.finishFindingPhoto(other, Uint8List.fromList([9]));
            if (discard) {
              await source.prepareFindingPhoto(
                other,
                profile,
                research.character.id,
                snapshot,
              );
            }
            final controller = container.read(provider.notifier);
            await controller.pick(PhotoSource.gallery, research.character);
            final conflict = container.read(provider).value!.photoConflict!;
            repository.outcome = outcome;
            final action = discard
                ? controller.discardPhotoConflict(conflict)
                : controller.retryPhotoRecovery();
            await repository.entered.future;
            if (closeDuring) {
              editor.close();
              await container.pump();
            }
            repository.release.complete();
            await action;
            if (!closeDuring) {
              editor.close();
              await container.pump();
              // Disposal cleanup runs in a microtask and awaits SQLite.
              for (var i = 0; i < 50; i++) {
                if ((await source.db.query(
                      'finding_operations',
                      where: 'id = ?',
                      whereArgs: [operation],
                    )).isEmpty ||
                    outcome == 'uncertain') {
                  break;
                }
                await Future<void>.delayed(const Duration(milliseconds: 2));
              }
            }
            final operations = (await source.db.query('finding_operations'))
                .map((r) => r['id'])
                .toSet();
            final reservations = await source.db.query(
              'finding_photo_recovery',
            );
            expect(
              operations.contains(operation),
              outcome == 'uncertain' || (outcome == 'success' && closeDuring),
            );
            if (outcome == 'expired' ||
                (outcome == 'success' && !closeDuring)) {
              expect(reservations, isEmpty);
            } else {
              expect(reservations.single['photo'], [9]);
              expect(
                reservations.single['operation_id'],
                outcome == 'failure' ? other : operation,
              );
            }
            listener.close();
            container.dispose();
            await source.db.close();
          },
        );
      }
    }
  }
  test(
    'conditional cleanup leaves pending and other operations untouched',
    () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final pending = (await source.beginFinding(profile))!;
      final other = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(
        pending,
        profile,
        research.character.id,
        CharacterDto.fromEntity(research.character).encode(),
      );
      await source.cancelUnreservedFinding(pending, profile);
      await source.cancelUnreservedFinding(other, profile + 1);
      expect(
        (await source.db.query('finding_operations')).map((r) => r['id']),
        [pending, other],
      );
      expect(
        (await source.db.query('finding_photo_recovery')).single['pending'],
        1,
      );
      await source.cancelUnreservedFinding(other, profile);
      expect(
        (await source.db.query('finding_operations')).single['id'],
        pending,
      );
      await source.db.close();
    },
  );
  for (final android in [false, true]) {
    for (final prior in [false, true]) {
      for (final rollback in [false, true]) {
        test(
          'close: android=$android prior=$prior rollback=$rollback',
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
            final repository = GatedRepository(source)
              ..failPreparation = rollback;
            final device = GatedDevice(android);
            final container = ProviderContainer(
              overrides: [
                localRepositoryProvider.overrideWith(
                  (ref) async => research.FakeLocal(),
                ),
                catalogRepositoryProvider.overrideWith(
                  (ref) => research.FakeCatalog(),
                ),
                findingUseCasesProvider.overrideWith(
                  (ref) async => FindingUseCases(repository, device),
                ),
                findingRecoveryProvider.overrideWith((ref) async {}),
              ],
            );
            final researchListener = container.listen(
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
            final operation = container.read(provider).value!.operation!;
            if (rollback) {
              await source.db.execute(
                "CREATE TRIGGER fail_prepare BEFORE UPDATE OF pending ON finding_photo_recovery WHEN NEW.pending = 1 BEGIN SELECT RAISE(ABORT, 'synthetic'); END",
              );
              await source.db.execute(
                "CREATE TRIGGER fail_prepare_insert BEFORE INSERT ON finding_photo_recovery BEGIN SELECT RAISE(ABORT, 'synthetic'); END",
              );
            }
            final picking = container
                .read(provider.notifier)
                .pick(PhotoSource.gallery, research.character);
            await (rollback
                ? repository.entered.future
                : device.entered.future);
            editor.close();
            await container.pump();
            if (rollback) {
              repository.release.complete();
            } else {
              device.result.complete(null);
            }
            await picking;
            final operations = await source.db.query('finding_operations');
            final recovery = await source.db.query('finding_photo_recovery');
            expect(
              operations.map((row) => row['id']),
              prior ? [operation] : isEmpty,
            );
            expect(recovery.length, prior ? 1 : 0);
            if (prior) {
              expect(recovery.single['operation_id'], operation);
              expect(recovery.single['photo'], [9]);
              expect(recovery.single['pending'], 0);
            }
            researchListener.close();
            container.dispose();
            await source.db.close();
          },
        );
      }
    }
  }
  for (final transfer in [false, true]) {
    test('restore error preserves transferred photo=$transfer', () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      if (transfer) {
        final old = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(
          old,
          profile,
          research.character.id,
          CharacterDto.fromEntity(research.character).encode(),
        );
        await source.finishFindingPhoto(old, Uint8List.fromList([9]));
      }
      final repository = GatedRepository(source)
        ..failRestore = true
        ..afterTransfer = transfer;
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
      final future = container.read(provider.future);
      await repository.entered.future;
      repository.release.complete();
      await expectLater(future, throwsStateError);
      final operations = await source.db.query('finding_operations');
      final recovery = await source.db.query('finding_photo_recovery');
      expect(operations.length, transfer ? 1 : 0);
      expect(recovery.length, transfer ? 1 : 0);
      if (transfer) {
        expect(recovery.single['operation_id'], operations.single['id']);
        expect(recovery.single['photo'], [9]);
      }
      editor.close();
      listener.close();
      container.dispose();
      await source.db.close();
    });
  }
}
