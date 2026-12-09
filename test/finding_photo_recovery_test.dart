import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart' show MethodChannel, PlatformException;
import 'package:versekit/features/research/data/dto/character_dto.dart';
import 'package:versekit/features/research/domain/entities/finding.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/domain/repositories/findings_repository.dart';
import 'package:versekit/features/research/domain/use_cases/finding_use_cases.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/repositories/findings_repository_impl.dart';
import 'package:versekit/features/research/data/repositories/research_repository_impl.dart';
import 'package:versekit/features/research/presentation/providers/findings_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';

import 'research_controller_test.dart' as fixtures;

class LostPicker extends ImagePicker {
  LostPicker(this.response);
  final LostDataResponse response;
  @override
  Future<LostDataResponse> retrieveLostData() async => response;
}

class UnsupportedRecoveryPicker extends ImagePicker {
  @override
  Future<LostDataResponse> retrieveLostData() =>
      throw StateError('iOS must not call retrieveLostData');
}

class DelayedPendingSource extends LocalDataSource {
  DelayedPendingSource(super.db);
  final entered = Completer<void>();
  final proceed = Completer<void>();

  @override
  Future<Map<String, Object?>?> pendingFindingPhotoRequest() async {
    entered.complete();
    await proceed.future;
    return super.pendingFindingPhotoRequest();
  }
}

class CountingRetirementSource extends LocalDataSource {
  CountingRetirementSource(super.db);
  int scans = 0;

  @override
  Future<List<String>> photoRequestsToRetire() {
    scans++;
    return super.photoRequestsToRetire();
  }
}

class NativeRequestDevice implements FindingDevice {
  NativeRequestDevice(this.id);
  final String id;
  final FindingDeviceImpl delegate = FindingDeviceImpl(ImagePicker());
  @override
  FindingPhotoRequest newPhotoRequest() =>
      FindingPhotoRequest(id, DateTime.now().millisecondsSinceEpoch);
  @override
  Future<Uint8List?> pick(PhotoSource source, {FindingPhotoRequest? request}) =>
      delegate.pick(source, request: request);
  @override
  Future<void> checkLocationAccess() => delegate.checkLocationAccess();
  @override
  Future<FindingPosition> locate() => delegate.locate();
}

class DelayedPreparationRepository extends FindingsRepositoryImpl {
  DelayedPreparationRepository(super.source);
  final prepared = Completer<void>();
  final resume = Completer<void>();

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
    prepared.complete();
    await resume.future;
    return result;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  for (final outcome in ['cancelled', 'error', 'processing']) {
    for (final prior in [false, true]) {
      for (final closeDuring in [false, true]) {
        test(
          'failed picker recovery $outcome prior=$prior closeDuring=$closeDuring',
          () async {
            const id = 'fab11111-1111-4111-8111-111111111111';
            const channel = MethodChannel('versekit/finding_photo');
            final messenger = TestDefaultBinaryMessengerBinding
                .instance
                .defaultBinaryMessenger;
            final source = await LocalDataSource.openAt(
              inMemoryDatabasePath,
              databaseFactoryFfiNoIsolate,
            );
            source.onPhotoRetirementCommitted = () async {};
            final profile = (await source.signIn('synthetic'))['id'] as int;
            final oldPhoto = Uint8List.fromList([3, 2, 1]);
            if (prior) {
              final old = (await source.beginFinding(profile))!;
              await source.prepareFindingPhoto(
                old,
                profile,
                fixtures.character.id,
                CharacterDto.fromEntity(fixtures.character).encode(),
              );
              await source.finishFindingPhoto(old, oldPhoto);
            }
            var fail = true;
            final entered = Completer<void>();
            final proceed = Completer<void>();
            messenger.setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'launch') return true;
              if (call.method == 'read') {
                if (fail) throw PlatformException(code: 'synthetic');
                if (closeDuring && !entered.isCompleted) {
                  entered.complete();
                  await proceed.future;
                }
                return {'state': outcome};
              }
              return null;
            });
            final container = ProviderContainer(
              overrides: [
                localRepositoryProvider.overrideWith(
                  (ref) async => fixtures.FakeLocal(),
                ),
                catalogRepositoryProvider.overrideWith(
                  (ref) => fixtures.FakeCatalog(),
                ),
                findingUseCasesProvider.overrideWith(
                  (ref) async => FindingUseCases(
                    FindingsRepositoryImpl(source),
                    NativeRequestDevice(id),
                  ),
                ),
                findingRecoveryProvider.overrideWith((ref) async {}),
              ],
            );
            final research = container.listen(
              researchControllerProvider,
              (_, _) {},
            );
            try {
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
              final operation = container.read(provider).value!.operation!;
              await container
                  .read(provider.notifier)
                  .pick(PhotoSource.gallery, fixtures.character);
              expect(
                (await source.pendingFindingPhotoRequest())?['request_id'],
                id,
              );
              fail = false;
              final recovery = FindingDeviceImpl.recoverAndroid(
                source,
                retryDelay: Duration.zero,
              );
              if (closeDuring) {
                await entered.future;
                editor.close();
                await container.pump();
                proceed.complete();
              }
              if (outcome == 'processing') {
                await expectLater(recovery, throwsA(isA<FindingFailure>()));
              } else {
                await recovery;
              }
              if (!closeDuring) {
                expect(
                  (await source.db.query(
                    'finding_operations',
                    where: 'id = ?',
                    whereArgs: [operation],
                  )),
                  isNotEmpty,
                );
                editor.close();
                await container.pump();
              }
              for (var i = 0; i < 100; i++) {
                final operations = await source.db.query(
                  'finding_operations',
                  where: 'id = ?',
                  whereArgs: [operation],
                );
                if (operations.isEmpty || outcome == 'processing' || prior) {
                  break;
                }
                await Future<void>.delayed(const Duration(milliseconds: 2));
              }
              final operations = await source.db.query(
                'finding_operations',
                where: 'id = ?',
                whereArgs: [operation],
              );
              final reservation = await source.findingPhotoReservation(profile);
              expect(operations.isNotEmpty, outcome == 'processing' || prior);
              if (outcome == 'processing') {
                expect(reservation?['pending'], 1);
              } else if (prior) {
                expect(reservation?['has_photo'], 1);
                expect(reservation?['pending'], 0);
              } else {
                expect(reservation, isNull);
              }
            } finally {
              research.close();
              container.dispose();
              messenger.setMockMethodCallHandler(channel, null);
              await source.db.close();
            }
          },
        );
      }
    }
  }
  test('closing during preparation settles the unlaunched request and preserves the earlier photo', () async {
    const id = '5b713999-3027-4b5f-90a6-84e519872221';
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfi,
    );
    final profile = (await source.signIn('synthetic'))['id'] as int;
    final old = (await source.beginFinding(profile))!;
    final photo = Uint8List.fromList([1, 2, 3]);
    await source.prepareFindingPhoto(
      old,
      profile,
      fixtures.character.id,
      CharacterDto.fromEntity(fixtures.character).encode(),
    );
    await source.finishFindingPhoto(old, photo);
    final repository = DelayedPreparationRepository(source);
    source.onPhotoRetirementCommitted = () async {};
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => fixtures.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => fixtures.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(repository, NativeRequestDevice(id)),
        ),
        findingRecoveryProvider.overrideWith((ref) async {}),
      ],
    );
    final research = container.listen(researchControllerProvider, (_, _) {});
    try {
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
      repository.resume.complete();
      await picking;
      expect(await source.pendingFindingPhotoRequest(), isNull);
      final next = (await source.beginFinding(profile))!;
      expect(
        await source.restoreFindingPhoto(next, profile, fixtures.character.id),
        photo,
      );
    } finally {
      research.close();
      container.dispose();
      await source.db.close();
    }
  });
  for (final replacing in [false, true]) {
    test(
      'failed photo transaction survives editor and database restart${replacing ? ' while replacing a photo' : ''}',
      () async {
        const id = '5b713999-3027-4b5f-90a6-84e519872222';
        const channel = MethodChannel('versekit/finding_photo');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final directory = await Directory.systemTemp.createTemp(
          'finding_transaction_',
        );
        final dbPath = path.join(directory.path, 'synthetic.db');
        var source = await LocalDataSource.openAt(dbPath, databaseFactoryFfi);
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final newPhoto = Uint8List.fromList([9, 8, 7]);
        final oldPhoto = Uint8List.fromList([1, 2, 3]);
        if (replacing) {
          final operation = (await source.beginFinding(profile))!;
          await source.prepareFindingPhoto(
            operation,
            profile,
            fixtures.character.id,
            CharacterDto.fromEntity(fixtures.character).encode(),
          );
          await source.finishFindingPhoto(operation, oldPhoto);
        }
        var injectFailure = true;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'launch') return true;
          if (call.method == 'read') {
            if (injectFailure) {
              injectFailure = false;
              await source.db.execute(
                "CREATE TRIGGER reject_photo BEFORE UPDATE ON finding_photo_recovery WHEN NEW.pending = 0 BEGIN SELECT RAISE(ABORT, 'synthetic transaction failure'); END",
              );
            }
            return {'state': 'photo', 'photo': newPhoto};
          }
          return null;
        });
        final container = ProviderContainer(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fixtures.FakeLocal(),
            ),
            catalogRepositoryProvider.overrideWith(
              (ref) => fixtures.FakeCatalog(),
            ),
            findingUseCasesProvider.overrideWith(
              (ref) async => FindingUseCases(
                FindingsRepositoryImpl(source),
                NativeRequestDevice(id),
              ),
            ),
            findingRecoveryProvider.overrideWith((ref) async {}),
          ],
        );
        final research = container.listen(
          researchControllerProvider,
          (_, _) {},
        );
        try {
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
          final draft = await container.read(provider.future);
          if (replacing) expect(draft.photo, oldPhoto);
          await container
              .read(provider.notifier)
              .pick(PhotoSource.gallery, fixtures.character);
          expect(container.read(provider).value!.photoConflict?.requestId, id);
          expect(
            (await source.pendingFindingPhotoRequest())?['request_id'],
            id,
          );
          expect(await source.photoRequestsToRetire(), isEmpty);
          editor.close();
          await container.pump();
          expect(
            (await source.pendingFindingPhotoRequest())?['request_id'],
            id,
          );
          research.close();
          container.dispose();
          await source.db.close();
          source = await LocalDataSource.openAt(dbPath, databaseFactoryFfi);
          expect(
            (await source.pendingFindingPhotoRequest())?['request_id'],
            id,
          );
          final reservation = await source.findingPhotoReservation(profile);
          expect(reservation?['has_photo'], replacing ? 1 : 0);
          await source.db.execute('DROP TRIGGER reject_photo');
          source.onPhotoRetirementCommitted = () async {};
          await FindingDeviceImpl.recoverAndroid(
            source,
            retryDelay: Duration.zero,
          );
          final next = (await source.beginFinding(profile))!;
          expect(
            await source.restoreFindingPhoto(
              next,
              profile,
              fixtures.character.id,
            ),
            newPhoto,
          );
        } finally {
          messenger.setMockMethodCallHandler(channel, null);
          await source.db.close();
          await directory.delete(recursive: true);
        }
      },
    );
  }
  for (final persistent in [false, true]) {
    test(
      'channel failure preserves copy and permits ${persistent ? 'discard after repeated failure' : 'retry'}',
      () async {
        const id = '22222222-2222-4222-8222-222222222222';
        const channel = MethodChannel('versekit/finding_photo');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final source = await LocalDataSource.openAt(
          inMemoryDatabasePath,
          databaseFactoryFfi,
        );
        final profile = (await source.signIn('synthetic'))['id'] as int;
        var failRead = true;
        final photo = Uint8List.fromList([1, 2, 3, 4]);
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'launch') return true;
          if (call.method == 'read') {
            if (failRead) throw PlatformException(code: 'synthetic_read_error');
            return {'state': 'photo', 'photo': photo};
          }
          return null;
        });
        final container = ProviderContainer(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fixtures.FakeLocal(),
            ),
            catalogRepositoryProvider.overrideWith(
              (ref) => fixtures.FakeCatalog(),
            ),
            findingUseCasesProvider.overrideWith(
              (ref) async => FindingUseCases(
                FindingsRepositoryImpl(source),
                NativeRequestDevice(id),
              ),
            ),
            findingRecoveryProvider.overrideWith(
              (ref) => FindingDeviceImpl.recoverAndroid(
                source,
                retryDelay: Duration.zero,
              ),
            ),
          ],
        );
        final research = container.listen(
          researchControllerProvider,
          (_, _) {},
        );
        try {
          await container.read(researchControllerProvider.future);
          final epoch = container
              .read(researchControllerProvider.notifier)
              .effectEpoch;
          final provider = findingEditorControllerProvider(
            profile,
            epoch,
            fixtures.character.id,
          );
          var subscription = container.listen(provider, (_, _) {});
          await container.read(provider.future);
          final controller = container.read(provider.notifier);
          await controller.pick(PhotoSource.gallery, fixtures.character);
          expect(
            (await source.pendingFindingPhotoRequest())?['request_id'],
            id,
          );
          expect(container.read(provider).value!.photoConflict?.requestId, id);
          failRead = persistent;
          await controller.retryPhotoRecovery();
          if (persistent) {
            expect(
              (await source.pendingFindingPhotoRequest())?['request_id'],
              id,
            );
            subscription.close();
            await Future<void>.delayed(const Duration(milliseconds: 100));
            expect(
              (await source.pendingFindingPhotoRequest())?['request_id'],
              id,
            );
            subscription = container.listen(provider, (_, _) {});
            await container.read(provider.future);
            final reopened = container.read(provider.notifier);
            await reopened.pick(PhotoSource.gallery, fixtures.character);
            final conflict = container.read(provider).value!.photoConflict!;
            await reopened.discardPhotoConflict(conflict);
            expect(await source.pendingFindingPhotoRequest(), isNull);
          } else {
            expect(container.read(provider).value!.photo, photo);
            expect(await source.pendingFindingPhotoRequest(), isNull);
          }
          subscription.close();
        } finally {
          research.close();
          container.dispose();
          messenger.setMockMethodCallHandler(channel, null);
          await source.db.close();
        }
      },
    );
  }
  for (final prior in [false, true]) {
    for (final discard in [false, true]) {
      test(
        'unresolved channel failure blocks a second pick and preserves the right photo (prior: $prior, discard: $discard)',
        () async {
          const id = '33333333-3333-4333-8333-333333333333';
          const channel = MethodChannel('versekit/finding_photo');
          final messenger =
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
          final source = await LocalDataSource.openAt(
            inMemoryDatabasePath,
            databaseFactoryFfi,
          );
          source.onPhotoRetirementCommitted = () async {};
          final profile = (await source.signIn('synthetic'))['id'] as int;
          final oldPhoto = Uint8List.fromList([1, 2, 3]);
          final latePhoto = Uint8List.fromList([9, 8, 7]);
          if (prior) {
            final operation = (await source.beginFinding(profile))!;
            await source.prepareFindingPhoto(
              operation,
              profile,
              fixtures.character.id,
              CharacterDto.fromEntity(fixtures.character).encode(),
            );
            await source.finishFindingPhoto(operation, oldPhoto);
          }
          var fail = true;
          var launches = 0;
          messenger.setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'launch') {
              launches++;
              return true;
            }
            if (call.method == 'read') {
              if (fail) {
                throw PlatformException(code: 'synthetic_channel_failure');
              }
              return {'state': 'photo', 'photo': latePhoto};
            }
            return null;
          });
          final container = ProviderContainer(
            overrides: [
              localRepositoryProvider.overrideWith(
                (ref) async => fixtures.FakeLocal(),
              ),
              catalogRepositoryProvider.overrideWith(
                (ref) => fixtures.FakeCatalog(),
              ),
              findingUseCasesProvider.overrideWith(
                (ref) async => FindingUseCases(
                  FindingsRepositoryImpl(source),
                  NativeRequestDevice(id),
                ),
              ),
              findingRecoveryProvider.overrideWith(
                (ref) => FindingDeviceImpl.recoverAndroid(
                  source,
                  retryDelay: Duration.zero,
                ),
              ),
            ],
          );
          final research = container.listen(
            researchControllerProvider,
            (_, _) {},
          );
          try {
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
            await controller.pick(PhotoSource.gallery, fixtures.character);
            expect(
              container.read(provider).value!.photoRecoveryBlocked,
              isTrue,
            );
            fail = false;
            await controller.pick(PhotoSource.camera, fixtures.character);
            expect(launches, 1);
            expect(
              (await source.pendingFindingPhotoRequest())?['request_id'],
              id,
            );
            if (discard) {
              await controller.discardPhotoConflict(
                container.read(provider).value!.photoConflict!,
              );
              expect(
                container.read(provider).value!.photo,
                prior ? oldPhoto : null,
              );
            } else {
              await controller.retryPhotoRecovery();
              expect(container.read(provider).value!.photo, latePhoto);
            }
            expect(
              container.read(provider).value!.photoRecoveryBlocked,
              isFalse,
            );
            editor.close();
            await container.pump();
          } finally {
            research.close();
            container.dispose();
            messenger.setMockMethodCallHandler(channel, null);
            await source.db.close();
          }
        },
      );
    }
  }
  test(
    'startup retries a transient processing read and recovers the photo',
    () async {
      const id = '11111111-1111-4111-8111-111111111111';
      const channel = MethodChannel('versekit/finding_photo');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      var reads = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'read') {
          reads++;
          return reads == 1
              ? {'state': 'processing'}
              : {
                  'state': 'photo',
                  'photo': Uint8List.fromList([1, 2, 3]),
                };
        }
        return null;
      });
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(
          operation,
          profile,
          fixtures.character.id,
          CharacterDto.fromEntity(fixtures.character).encode(),
          requestId: id,
        );
        await FindingDeviceImpl.recoverAndroid(
          source,
          retryDelay: Duration.zero,
        );
        expect(reads, 2);
        expect(await source.pendingFindingPhotoRequest(), isNull);
        expect(
          (await FindingsRepositoryImpl(source).recoveredCharacter(profile))
              ?.id,
          fixtures.character.id,
        );
        await FindingDeviceImpl.retirePending(source);
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );

  test('startup processing retries are bounded', () async {
    const id = '11111111-1111-4111-8111-111111111111';
    const channel = MethodChannel('versekit/finding_photo');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfi,
    );
    var reads = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'read') {
        reads++;
        return {'state': 'processing'};
      }
      return null;
    });
    try {
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(
        operation,
        profile,
        11,
        '{}',
        requestId: id,
      );
      await expectLater(
        FindingDeviceImpl.recoverAndroid(source, retryDelay: Duration.zero),
        throwsA(isA<FindingFailure>()),
      );
      expect(reads, 3);
      expect((await source.pendingFindingPhotoRequest())?['request_id'], id);
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
      await source.db.close();
    }
  });

  test(
    'startup retry does not read a replacement after a session change',
    () async {
      const first = '11111111-1111-4111-8111-111111111111';
      const second = '22222222-2222-4222-8222-222222222222';
      const channel = MethodChannel('versekit/finding_photo');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      final entered = Completer<void>();
      final reply = Completer<Map<String, Object?>>();
      var reads = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'read') {
          reads++;
          entered.complete();
          return reply.future;
        }
        return null;
      });
      try {
        final profile = (await source.signIn('synthetic-a'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: first,
        );
        final recovery = FindingDeviceImpl.recoverAndroid(
          source,
          retryDelay: Duration.zero,
        );
        await entered.future;
        await source.signOut();
        final nextProfile = (await source.signIn('synthetic-b'))['id'] as int;
        final nextOperation = (await source.beginFinding(nextProfile))!;
        await source.prepareFindingPhoto(
          nextOperation,
          nextProfile,
          12,
          '{}',
          requestId: second,
        );
        reply.complete({'state': 'processing'});
        await recovery;
        expect(reads, 1);
        expect(
          (await source.pendingFindingPhotoRequest())?['request_id'],
          second,
        );
        await FindingDeviceImpl.retirePending(source);
      } finally {
        if (!reply.isCompleted) reply.complete({'state': 'processing'});
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );
  test('one committed settlement schedules one outbox scan', () async {
    const id = '11111111-1111-4111-8111-111111111111';
    const channel = MethodChannel('versekit/finding_photo');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final original = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfi,
    );
    final source = CountingRetirementSource(original.db);
    final retired = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'abandon') retired.complete();
      return null;
    });
    try {
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(
        operation,
        profile,
        11,
        '{}',
        requestId: id,
      );
      FindingDeviceImpl.enableRetirement(source);
      expect(
        await FindingsRepositoryImpl(source).finishPhoto(
          operation,
          Uint8List.fromList([1]),
          request: FindingPhotoRequest(
            id,
            DateTime.now().millisecondsSinceEpoch,
          ),
        ),
        isTrue,
      );
      await retired.future.timeout(const Duration(seconds: 5));
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while ((await source.db.query('finding_photo_outbox')).isNotEmpty &&
          DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(await source.db.query('finding_photo_outbox'), isEmpty);
      expect(source.scans, 1);
    } finally {
      source.onPhotoRetirementCommitted = null;
      messenger.setMockMethodCallHandler(channel, null);
      await source.db.close();
    }
  });

  test(
    'transactions without new retirement IDs do not scan the outbox',
    () async {
      final original = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      final source = CountingRetirementSource(original.db);
      try {
        FindingDeviceImpl.enableRetirement(source);
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: '11111111-1111-4111-8111-111111111111',
        );
        await source.pendingFindingPhotoRequest();
        await source.findingPhotoReservation(profile);
        await Future<void>.delayed(Duration.zero);
        expect(source.scans, 0);
      } finally {
        source.onPhotoRetirementCommitted = null;
        await source.db.close();
      }
    },
  );

  test(
    'slow retirement does not block recovery or a later selection',
    () async {
      const first = '11111111-1111-4111-8111-111111111111';
      const second = '22222222-2222-4222-8222-222222222222';
      const channel = MethodChannel('versekit/finding_photo');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final entered = Completer<void>();
      final release = Completer<void>();
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'abandon' &&
            (call.arguments as Map)['requestId'] == first) {
          if (!entered.isCompleted) entered.complete();
          await release.future;
        }
        if (call.method == 'launch') return true;
        if (call.method == 'read') {
          return {
            'state': 'photo',
            'photo': Uint8List.fromList([2]),
          };
        }
        return null;
      });
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        FindingDeviceImpl.enableRetirement(source);
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: first,
        );
        await source.settleFindingPhotoRequest(first, Uint8List.fromList([1]));
        await entered.future.timeout(const Duration(seconds: 5));
        await FindingDeviceImpl.recoverAndroid(source)
            .timeout(const Duration(seconds: 5));
        final picked = await FindingDeviceImpl(ImagePicker())
            .pick(
              PhotoSource.gallery,
              request: FindingPhotoRequest(
                second,
                DateTime.now().millisecondsSinceEpoch,
              ),
            )
            .timeout(const Duration(seconds: 5));
        expect(picked, [2]);
        expect(release.isCompleted, isFalse);
      } finally {
        if (!release.isCompleted) release.complete();
        await FindingDeviceImpl.retirePending(source);
        source.onPhotoRetirementCommitted = null;
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );

  test('early pending read can be adopted or cancelled without replacing the prior photo', () async {
    const id = '22222222-2222-4222-8222-222222222222';
    const channel = MethodChannel('versekit/finding_photo');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfi,
    );
    var state = 'started';
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'read') return {'state': state};
      return null;
    });
    try {
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(operation, profile, 11, '{}');
      await source.finishFindingPhoto(operation, Uint8List.fromList([9]));
      await source.prepareFindingPhoto(
        operation,
        profile,
        11,
        '{}',
        requestId: id,
      );
      await expectLater(
        FindingDeviceImpl.recoverAndroid(source),
        throwsA(isA<FindingFailure>()),
      );
      expect((await source.pendingFindingPhotoRequest())?['request_id'], id);
      state = 'cancelled';
      await FindingDeviceImpl.recoverAndroid(source);
      expect(await source.pendingFindingPhotoRequest(), isNull);
      expect(await source.restoreFindingPhoto(operation, profile, 11), [9]);
      final retry = await source.prepareFindingPhoto(
        operation,
        profile,
        11,
        '{}',
        requestId: '33333333-3333-4333-8333-333333333333',
      );
      expect(retry, isTrue);
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
      await source.db.close();
    }
  });
  test(
    'retirement is single-flight and the editor does not wait for cleanup',
    () async {
      const first = '11111111-1111-4111-8111-111111111111';
      const second = '22222222-2222-4222-8222-222222222222';
      const channel = MethodChannel('versekit/finding_photo');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final entered = Completer<void>();
      final release = Completer<void>();
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'abandon') {
          final id = (call.arguments as Map)['requestId'] as String;
          calls.add(id);
          if (id == first) {
            if (!entered.isCompleted) entered.complete();
            await release.future;
          }
        }
        return null;
      });
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        final repository = FindingsRepositoryImpl(source);
        FindingDeviceImpl.enableRetirement(source);
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: first,
        );
        final saved = repository.finishPhoto(
          operation,
          Uint8List.fromList([1]),
          request: FindingPhotoRequest(
            first,
            DateTime.now().millisecondsSinceEpoch,
          ),
        );
        await entered.future.timeout(const Duration(seconds: 5));
        expect(await saved.timeout(const Duration(seconds: 5)), isTrue);
        final explicit = FindingDeviceImpl.retirePending(source);
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: second,
        );
        expect(
          await repository
              .finishPhoto(
                operation,
                Uint8List.fromList([2]),
                request: FindingPhotoRequest(
                  second,
                  DateTime.now().millisecondsSinceEpoch,
                ),
              )
              .timeout(const Duration(seconds: 5)),
          isTrue,
        );
        expect(calls, [first]);
        release.complete();
        await explicit.timeout(const Duration(seconds: 5));
        expect(calls, [first, second]);
        expect(await source.photoRequestsToRetire(), isEmpty);
        expect(await source.restoreFindingPhoto(operation, profile, 11), [2]);
      } finally {
        if (!release.isCompleted) release.complete();
        await FindingDeviceImpl.retirePending(source);
        source.onPhotoRetirementCommitted = null;
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );
  for (final transition in ['signOut', 'signIn', 'expiry']) {
    test(
      'retirement after $transition commits without another operation',
      () async {
        const id = '11111111-2222-4333-8444-555555555555';
        const channel = MethodChannel('versekit/finding_photo');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final entered = Completer<void>();
        final release = Completer<void>();
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'abandon') {
            if (!entered.isCompleted) entered.complete();
            await release.future;
          }
          return null;
        });
        final source = await LocalDataSource.openAt(
          inMemoryDatabasePath,
          databaseFactoryFfi,
        );
        try {
          final profile = (await source.signIn('synthetic'))['id'] as int;
          final operation = (await source.beginFinding(profile))!;
          expect(
            await source.prepareFindingPhoto(
              operation,
              profile,
              1,
              '{}',
              requestId: id,
            ),
            isTrue,
          );
          FindingDeviceImpl.enableRetirement(source);
          if (transition == 'signOut') {
            await source.signOut();
          } else if (transition == 'signIn') {
            await source.signIn('other-synthetic');
          } else {
            await source.db.update('finding_photo_recovery', {'expires_at': 0});
            expect(await source.pendingFindingPhotoRequest(), isNull);
          }
          await entered.future.timeout(const Duration(seconds: 5));
          expect(await source.photoRequestsToRetire(), [id]);
          release.complete();
          final deadline = DateTime.now().add(const Duration(seconds: 5));
          while ((await source.photoRequestsToRetire()).isNotEmpty &&
              DateTime.now().isBefore(deadline)) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          expect(await source.photoRequestsToRetire(), isEmpty);
        } finally {
          if (!release.isCompleted) release.complete();
          source.onPhotoRetirementCommitted = null;
          messenger.setMockMethodCallHandler(channel, null);
          await source.db.close();
        }
      },
    );
  }
  test(
    'Android startup retires a request expired by its pending query',
    () async {
      const id = '11111111-2222-4333-8444-555555555556';
      const channel = MethodChannel('versekit/finding_photo');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final retired = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'abandon') {
          retired.add((call.arguments as Map)['requestId'] as String);
        }
        return null;
      });
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(
          operation,
          profile,
          1,
          '{}',
          requestId: id,
        );
        await source.db.update('finding_photo_recovery', {'expires_at': 0});
        await FindingDeviceImpl.recoverAndroid(source);
        await FindingDeviceImpl.retirePending(source);
        expect(retired, [id]);
        expect(await source.photoRequestsToRetire(), isEmpty);
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );
  test(
    'lost picker token stops polling even when native retirement fails',
    () async {
      const id = '11111111-1111-4111-8111-111111111111';
      const channel = MethodChannel('versekit/finding_photo');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final entered = Completer<void>();
      final reply = Completer<Map<String, Object?>>();
      var reads = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'launch') return true;
        if (call.method == 'read') {
          reads++;
          entered.complete();
          return reply.future;
        }
        if (call.method == 'abandon') {
          throw PlatformException(code: 'synthetic');
        }
        return null;
      });
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: id,
        );
        await source.settleFindingPhotoRequest(id, null);
        final device = FindingDeviceImpl(ImagePicker());
        final future = device.pick(
          PhotoSource.gallery,
          request: FindingPhotoRequest(
            id,
            DateTime.now().millisecondsSinceEpoch,
          ),
        );
        final expectation = expectLater(future, throwsA(isA<FindingFailure>()));
        await entered.future;
        await FindingDeviceImpl.retirePending(source);
        expect(await source.photoRequestsToRetire(), [id]);
        reply.complete({'state': 'processing'});
        await expectation;
        expect(reads, 1);
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );
  test(
    'resume cannot settle a reservation committed before native launch',
    () async {
      const id = '22222222-2222-4222-8222-222222222222';
      const channel = MethodChannel('versekit/finding_photo');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var reads = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'read') {
          reads++;
          return {'state': 'missing'};
        }
        return null;
      });
      final base = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      final source = DelayedPendingSource(base.db);
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        final recovery = FindingDeviceImpl.recoverAndroid(source);
        await source.entered.future;
        final request = FindingPhotoRequest(
          id,
          DateTime.now().millisecondsSinceEpoch,
        );
        expect(
          await FindingsRepositoryImpl(source).preparePhoto(
            operation,
            profile,
            fixtures.character,
            request: request,
          ),
          isTrue,
        );
        source.proceed.complete();
        await recovery;
        expect(reads, 0);
        final row = await base.pendingFindingPhotoRequest();
        expect(row?['request_id'], id);
        expect(await source.findingRecoveryError(profile), isNull);
        FindingDeviceImpl.releasePicker(id);
      } finally {
        FindingDeviceImpl.releasePicker(id);
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );
  test(
    'recovery cannot consume a live picker result before SQLite settles',
    () async {
      const id = '33333333-3333-4333-8333-333333333333';
      const channel = MethodChannel('versekit/finding_photo');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var reads = 0;
      final photo = Uint8List.fromList([1, 2, 3]);
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'launch') return true;
        if (call.method == 'read') {
          reads++;
          return {'state': 'photo', 'photo': photo};
        }
        return null;
      });
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        final request = FindingPhotoRequest(
          id,
          DateTime.now().millisecondsSinceEpoch,
        );
        final repository = FindingsRepositoryImpl(source);
        expect(
          await repository.preparePhoto(
            operation,
            profile,
            fixtures.character,
            request: request,
          ),
          isTrue,
        );
        final result = await FindingDeviceImpl(ImagePicker())
            .pick(PhotoSource.gallery, request: request);
        expect(result, photo);
        await FindingDeviceImpl.recoverAndroid(source);
        expect(reads, 1);
        expect(
          await repository.finishPhoto(operation, result, request: request),
          isTrue,
        );
      } finally {
        FindingDeviceImpl.releasePicker(id);
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );
  for (final hasPrevious in [false, true]) {
    test(
      'v8 ambiguous pending migrates without consuming cache (previous: $hasPrevious)',
      () async {
        final dir = await Directory.systemTemp.createTemp('finding-v8-');
        final file = path.join(dir.path, 'synthetic.db');
        var source = await LocalDataSource.openAt(file, databaseFactoryFfi);
        try {
          final profile = (await source.signIn('synthetic'))['id'] as int;
          final operation = (await source.beginFinding(profile))!;
          final previous = Uint8List.fromList([1, 2, 3]);
          if (hasPrevious) {
            await source.prepareFindingPhoto(operation, profile, 11, '{}');
            await source.finishFindingPhoto(operation, previous);
          }
          await source.prepareFindingPhoto(operation, profile, 11, '{}');
          await source.db.execute('DROP INDEX finding_photo_request');
          await source.db.execute(
            'ALTER TABLE finding_photo_recovery DROP COLUMN request_id',
          );
          await source.db.execute('DROP TABLE finding_photo_outbox');
          await source.db.execute('PRAGMA user_version = 8');
          await source.db.close();
          source = await LocalDataSource.openAt(file, databaseFactoryFfi);
          expect(await source.db.getVersion(), 9);
          await FindingDeviceImpl.recoverPendingPhoto(
            source,
            UnsupportedRecoveryPicker(),
          );
          expect(await source.pendingFindingPhoto(), isNull);
          expect(await source.findingRecoveryError(profile), '{}');
          final next = (await source.beginFinding(profile))!;
          expect(
            await source.restoreFindingPhoto(next, profile, 11),
            hasPrevious ? previous : isNull,
          );
        } finally {
          await source.db.close();
          await dir.delete(recursive: true);
        }
      },
    );
  }

  test(
    'failed native acknowledgement leaves committed photo and retries exact ID',
    () async {
      const id = '11111111-1111-4111-8111-111111111111';
      const channel = MethodChannel('versekit/finding_photo');
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var failAck = true;
      final retired = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'read') {
          return {
            'state': 'photo',
            'photo': Uint8List.fromList([1, 2, 3]),
          };
        }
        if (call.method == 'abandon') {
          if (failAck) throw PlatformException(code: 'synthetic');
          retired.add(call.arguments['requestId'] as String);
        }
        return null;
      });
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: id,
        );
        await FindingDeviceImpl.recoverAndroid(source);
        expect(await source.photoRequestsToRetire(), [id]);
        expect(await source.restoreFindingPhoto(operation, profile, 11), [
          1,
          2,
          3,
        ]);
        failAck = false;
        await FindingDeviceImpl.recoverAndroid(source);
        await FindingDeviceImpl.retirePending(source);
        expect(retired, [id]);
        expect(await source.photoRequestsToRetire(), isEmpty);
        expect(await source.restoreFindingPhoto(operation, profile, 11), [
          1,
          2,
          3,
        ]);
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );
  test(
    'failed retirement does not hide a committed photo or block later IDs',
    () async {
      const first = '11111111-1111-4111-8111-111111111111';
      const second = '22222222-2222-4222-8222-222222222222';
      const channel = MethodChannel('versekit/finding_photo');
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <String>[];
      var failFirst = true;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'abandon') {
          final id = call.arguments['requestId'] as String;
          calls.add(id);
          if (id == first && failFirst) {
            throw PlatformException(code: 'synthetic');
          }
        }
        return null;
      });
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        final repository = FindingsRepositoryImpl(source);
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: first,
        );
        expect(
          await repository.finishPhoto(
            operation,
            Uint8List.fromList([1]),
            request: FindingPhotoRequest(
              first,
              DateTime.now().millisecondsSinceEpoch,
            ),
          ),
          isTrue,
        );
        expect(await source.restoreFindingPhoto(operation, profile, 11), [1]);
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: second,
        );
        expect(
          await repository.finishPhoto(
            operation,
            Uint8List.fromList([2]),
            request: FindingPhotoRequest(
              second,
              DateTime.now().millisecondsSinceEpoch,
            ),
          ),
          isTrue,
        );
        await FindingDeviceImpl.retirePending(source);
        expect(await source.photoRequestsToRetire(), [first]);
        expect(calls.where((id) => id == first), isNotEmpty);
        expect(calls.where((id) => id == second), [second]);
        failFirst = false;
        await FindingDeviceImpl.retirePending(source);
        expect(await source.photoRequestsToRetire(), isEmpty);
        expect(await source.restoreFindingPhoto(operation, profile, 11), [2]);
      } finally {
        messenger.setMockMethodCallHandler(channel, null);
        await source.db.close();
      }
    },
  );

  test(
    'stale result and stale discard cannot replace a retry in the same editor',
    () async {
      const first = '11111111-1111-4111-8111-111111111111';
      const second = '22222222-2222-4222-8222-222222222222';
      const third = '33333333-3333-4333-8333-333333333333';
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        final previous = Uint8List.fromList([3]);
        await source.prepareFindingPhoto(operation, profile, 11, '{}');
        await source.finishFindingPhoto(operation, previous);
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: first,
        );
        expect(
          await source.discardFindingPhotoReservation(
            profile,
            operation,
            11,
            first,
            true,
            preservePhoto: true,
          ),
          isTrue,
        );
        expect(
          await source.prepareFindingPhoto(
            operation,
            profile,
            11,
            '{}',
            requestId: second,
          ),
          isTrue,
        );
        expect(
          await source.settleFindingPhotoRequest(
            first,
            Uint8List.fromList([9]),
          ),
          isFalse,
        );
        expect(
          await source.discardFindingPhotoReservation(
            profile,
            operation,
            11,
            first,
            true,
            preservePhoto: false,
          ),
          isFalse,
        );
        expect(
          (await source.pendingFindingPhotoRequest())?['request_id'],
          second,
        );
        expect(await source.settleFindingPhotoRequest(second, null), isTrue);
        expect(
          await source.restoreFindingPhoto(operation, profile, 11),
          previous,
        );
        expect(
          await source.prepareFindingPhoto(
            operation,
            profile,
            11,
            '{}',
            requestId: third,
          ),
          isTrue,
        );
        expect(
          await source.settleFindingPhotoRequest(
            third,
            Uint8List.fromList([8]),
          ),
          isTrue,
        );
        expect(
          await source.discardFindingPhotoReservation(
            profile,
            operation,
            11,
            third,
            true,
            preservePhoto: false,
          ),
          isFalse,
        );
        expect(await source.restoreFindingPhoto(operation, profile, 11), [8]);
      } finally {
        await source.db.close();
      }
    },
  );
  test(
    'SQLite findings and photo remain readable when recovery fails',
    () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      final photo = Uint8List.fromList([1, 2, 3]);
      await source.saveFinding(
        operation,
        profile,
        11,
        'Synthetic',
        20,
        -100,
        DateTime.utc(2026),
        photo,
      );
      final container = ProviderContainer(
        overrides: [
          findingRecoveryProvider.overrideWith(
            (ref) async => throw StateError('synthetic plugin failure'),
          ),
          localRepositoryProvider.overrideWith(
            (ref) async => LocalRepositoryImpl(source),
          ),
        ],
      );
      try {
        await expectLater(
          container.read(findingRecoveryProvider.future),
          throwsStateError,
        );
        final items = await container.read(findingListProvider(profile).future);
        expect(items.single.characterName, 'Synthetic');
        expect(
          await container.read(
            findingPhotoProvider(profile, items.single.id).future,
          ),
          photo,
        );
      } finally {
        container.dispose();
        await source.db.close();
      }
    },
  );
  test(
    'a stored recovery notice remains readable after recovery throws',
    () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfi,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(
        operation,
        profile,
        fixtures.character.id,
        CharacterDto.fromEntity(fixtures.character).encode(),
      );
      await source.failFindingPhotoRecovery(operation);
      final container = ProviderContainer(
        overrides: [
          findingRecoveryProvider.overrideWith(
            (ref) async => throw StateError('synthetic plugin failure'),
          ),
          localRepositoryProvider.overrideWith(
            (ref) async => LocalRepositoryImpl(source),
          ),
        ],
      );
      try {
        expect(
          (await container.read(findingRecoveryErrorProvider(profile).future))
              ?.id,
          fixtures.character.id,
        );
      } finally {
        container.dispose();
        await source.db.close();
      }
    },
  );
  test('iOS restart reconciles an interrupted replacement and permits a new selection', () async {
    final dir = await Directory.systemTemp.createTemp('finding-recovery-');
    final file = path.join(dir.path, 'synthetic.db');
    var source = await LocalDataSource.openAt(file, databaseFactoryFfi);
    try {
      final profile = (await source.signIn('synthetic-a'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      final previous = Uint8List.fromList([1, 2, 3]);
      await source.prepareFindingPhoto(operation, profile, 11, '{}');
      await source.finishFindingPhoto(operation, previous);
      await source.prepareFindingPhoto(operation, profile, 11, '{}');
      await source.db.close();
      source = await LocalDataSource.openAt(file, databaseFactoryFfi);
      await FindingDeviceImpl.recoverPendingPhoto(
        source,
        UnsupportedRecoveryPicker(),
        retrieveLostData: false,
      );
      expect(await source.pendingFindingPhoto(), isNull);
      expect(await source.recoveredFindingSnapshot(profile), '{}');
      final next = (await source.beginFinding(profile))!;
      expect(await source.restoreFindingPhoto(next, profile, 11), previous);
      expect(await source.prepareFindingPhoto(next, profile, 11, '{}'), isTrue);
      final replacement = Uint8List.fromList([4, 5, 6]);
      await source.finishFindingPhoto(next, replacement);
      expect(await source.restoreFindingPhoto(next, profile, 11), replacement);
    } finally {
      await source.db.close();
      await dir.delete(recursive: true);
    }
  });
  test(
    'iOS restart clears interrupted selection without an earlier photo',
    () async {
      final dir = await Directory.systemTemp.createTemp('finding-recovery-');
      final file = path.join(dir.path, 'synthetic.db');
      var source = await LocalDataSource.openAt(file, databaseFactoryFfi);
      try {
        final profile = (await source.signIn('synthetic-a'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(operation, profile, 11, '{}');
        await source.db.close();
        source = await LocalDataSource.openAt(file, databaseFactoryFfi);
        await FindingDeviceImpl.recoverPendingPhoto(
          source,
          UnsupportedRecoveryPicker(),
          retrieveLostData: false,
        );
        expect(await source.pendingFindingPhoto(), isNull);
        expect(await source.recoveredFindingSnapshot(profile), isNull);
        final next = (await source.beginFinding(profile))!;
        expect(
          await source.prepareFindingPhoto(next, profile, 12, '{}'),
          isTrue,
        );
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'Android recovery reports a picker failure and frees the slot',
    () async {
      final dir = await Directory.systemTemp.createTemp('finding-recovery-');
      final source = await LocalDataSource.openAt(
        path.join(dir.path, 'synthetic.db'),
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic-a'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(
          operation,
          profile,
          fixtures.character.id,
          CharacterDto.fromEntity(fixtures.character).encode(),
        );
        await FindingDeviceImpl.recoverPendingPhoto(
          source,
          LostPicker(
            LostDataResponse(
              exception: PlatformException(
                code: 'synthetic',
                message: 'private details',
              ),
            ),
          ),
        );
        final repository = FindingsRepositoryImpl(source);
        expect(
          (await repository.recoveryErrorCharacter(profile))?.id,
          fixtures.character.id,
        );
        expect(await repository.recoveryErrorCharacter(profile + 1), isNull);
        expect(await source.pendingFindingPhoto(), isNull);
        final next = (await source.beginFinding(profile))!;
        expect(
          await source.prepareFindingPhoto(next, profile, 12, '{}'),
          isTrue,
        );
        await repository.clearRecoveryError(profile);
        expect(await repository.recoveryErrorCharacter(profile), isNull);
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'pending request can be discarded without accepting its late result',
    () async {
      final dir = await Directory.systemTemp.createTemp('finding-recovery-');
      final source = await LocalDataSource.openAt(
        path.join(dir.path, 'synthetic.db'),
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic-a'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        const firstId = '11111111-1111-4111-8111-111111111111';
        const nextId = '22222222-2222-4222-8222-222222222222';
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: firstId,
        );
        final next = (await source.beginFinding(profile))!;
        expect(await source.pendingFindingPhoto(), operation);
        expect(
          await source.prepareFindingPhoto(
            next,
            profile,
            12,
            '{}',
            requestId: nextId,
          ),
          isFalse,
        );
        expect(
          await source.discardFindingPhotoReservation(
            profile,
            operation,
            11,
            firstId,
            true,
            preservePhoto: false,
          ),
          isTrue,
        );
        expect(
          await source.prepareFindingPhoto(
            next,
            profile,
            12,
            '{}',
            requestId: nextId,
          ),
          isTrue,
        );
        expect(
          await source.settleFindingPhotoRequest(
            firstId,
            Uint8List.fromList([1]),
          ),
          isFalse,
        );
        expect(
          (await source.pendingFindingPhotoRequest())?['request_id'],
          nextId,
        );
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'invalid recovered file reports failure while preserving an earlier photo',
    () async {
      final dir = await Directory.systemTemp.createTemp('finding-recovery-');
      final source = await LocalDataSource.openAt(
        path.join(dir.path, 'synthetic.db'),
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic-a'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        final previous = Uint8List.fromList([1, 2, 3]);
        final snapshot = CharacterDto.fromEntity(fixtures.character).encode();
        await source.prepareFindingPhoto(
          operation,
          profile,
          fixtures.character.id,
          snapshot,
        );
        await source.finishFindingPhoto(operation, previous);
        await source.prepareFindingPhoto(
          operation,
          profile,
          fixtures.character.id,
          snapshot,
        );
        await FindingDeviceImpl.recoverPendingPhoto(
          source,
          LostPicker(
            LostDataResponse(
              files: [
                XFile.fromData(Uint8List.fromList([9, 8, 7])),
              ],
            ),
          ),
        );
        final repository = FindingsRepositoryImpl(source);
        expect(
          (await repository.recoveryErrorCharacter(profile))?.id,
          fixtures.character.id,
        );
        expect(await source.pendingFindingPhoto(), isNull);
        final next = (await source.beginFinding(profile))!;
        expect(
          await source.restoreFindingPhoto(
            next,
            profile,
            fixtures.character.id,
          ),
          previous,
        );
        expect(
          await source.prepareFindingPhoto(
            next,
            profile,
            fixtures.character.id,
            snapshot,
          ),
          isTrue,
        );
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test('late cache from a signed-out profile is never attributed to a new reservation', () async {
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfi,
    );
    try {
      final first = (await source.signIn('synthetic-a'))['id'] as int;
      final firstOperation = (await source.beginFinding(first))!;
      await source.prepareFindingPhoto(firstOperation, first, 1, '{}');
      await source.signOut();
      final second = (await source.signIn('synthetic-b'))['id'] as int;
      final secondOperation = (await source.beginFinding(second))!;
      await source.prepareFindingPhoto(secondOperation, second, 2, '{}');

      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
          .drawRect(const ui.Rect.fromLTWH(0, 0, 2, 2), ui.Paint());
      final picture = recorder.endRecording();
      final raster = await picture.toImage(2, 2);
      final image = (await raster.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      raster.dispose();
      picture.dispose();

      // This data belongs to the first selection, but the plugin supplies no
      // request identifier alongside it.
      await FindingDeviceImpl.recoverPendingPhoto(
        source,
        LostPicker(LostDataResponse(files: [XFile.fromData(image)])),
      );
      expect(
        await source.restoreFindingPhoto(secondOperation, second, 2),
        isNull,
      );
    } finally {
      await source.db.close();
    }
  });
  test(
    'session change during recovery cannot attach photo to another profile',
    () async {
      final dir = await Directory.systemTemp.createTemp('finding-recovery-');
      final source = await LocalDataSource.openAt(
        path.join(dir.path, 'synthetic.db'),
        databaseFactoryFfi,
      );
      try {
        const firstId = '11111111-1111-4111-8111-111111111111';
        const secondId = '22222222-2222-4222-8222-222222222222';
        const channel = MethodChannel('versekit/finding_photo');
        final response = Completer<Map<String, Object?>>();
        final started = Completer<void>();
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'read') {
            started.complete();
            return response.future;
          }
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final first = (await source.signIn('synthetic-a'))['id'] as int;
        final operation = (await source.beginFinding(first))!;
        await source.prepareFindingPhoto(
          operation,
          first,
          1,
          '{}',
          requestId: firstId,
        );
        final recovery = FindingDeviceImpl.recoverAndroid(source);
        await started.future;
        await source.signOut();
        final second = (await source.signIn('synthetic-b'))['id'] as int;
        final next = (await source.beginFinding(second))!;
        await source.prepareFindingPhoto(
          next,
          second,
          1,
          '{}',
          requestId: secondId,
        );
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder).drawRect(
          const ui.Rect.fromLTWH(0, 0, 2, 2),
          ui.Paint()..color = const ui.Color(0xff336699),
        );
        final picture = recorder.endRecording();
        final raster = await picture.toImage(2, 2);
        final bytes = (await raster.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        raster.dispose();
        picture.dispose();
        response.complete({'state': 'photo', 'photo': bytes});
        await recovery;
        expect(await source.recoveredFindingSnapshot(second), isNull);
        expect(await source.restoreFindingPhoto(next, second, 1), isNull);
        expect(
          (await source.pendingFindingPhotoRequest())?['request_id'],
          secondId,
        );
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'announcement reads the stored character only for its session',
    () async {
      final dir = await Directory.systemTemp.createTemp('finding-recovery-');
      final source = await LocalDataSource.openAt(
        path.join(dir.path, 'synthetic.db'),
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic-a'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        final repository = FindingsRepositoryImpl(source);
        expect(
          await repository.preparePhoto(operation, profile, fixtures.character),
          isTrue,
        );
        await repository.finishPhoto(operation, Uint8List.fromList([1]));
        final recovered = await repository.recoveredCharacter(profile);
        expect(recovered?.id, fixtures.character.id);
        expect(recovered?.name, fixtures.character.name);
        await source.signOut();
        final other = (await source.signIn('synthetic-b'))['id'] as int;
        expect(await repository.recoveredCharacter(other), isNull);
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'native result is persisted before its exact request is acknowledged',
    () async {
      final dir = await Directory.systemTemp.createTemp('finding-recovery-');
      final source = await LocalDataSource.openAt(
        path.join(dir.path, 'synthetic.db'),
        databaseFactoryFfi,
      );
      try {
        const requestId = '11111111-1111-4111-8111-111111111111';
        const channel = MethodChannel('versekit/finding_photo');
        final calls = <String>[];
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final profile = (await source.signIn('synthetic-a'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        await source.prepareFindingPhoto(
          operation,
          profile,
          11,
          '{}',
          requestId: requestId,
        );
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawRect(
          const ui.Rect.fromLTWH(0, 0, 2, 2),
          ui.Paint()..color = const ui.Color(0xff336699),
        );
        final picture = recorder.endRecording();
        final raster = await picture.toImage(2, 2);
        final image = (await raster.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        raster.dispose();
        picture.dispose();
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add('${call.method}:${call.arguments['requestId']}');
          if (call.method == 'read') return {'state': 'photo', 'photo': image};
          if (call.method == 'abandon') {
            expect(await source.pendingFindingPhoto(), isNull);
            expect(await source.recoveredFindingSnapshot(profile), '{}');
          }
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        await FindingDeviceImpl.recoverAndroid(source);
        await FindingDeviceImpl.retirePending(source);
        expect(calls, ['read:$requestId', 'abandon:$requestId']);
        expect(await source.pendingFindingPhoto(), isNull);
        final newOperation = (await source.beginFinding(profile))!;
        final recovered = await source.restoreFindingPhoto(
          newOperation,
          profile,
          11,
        );
        expect(recovered, isNotNull);
        expect(recovered!.length, greaterThan(0));
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test('pending photo survives restart and is restored only to its profile and character', () async {
    final dir = await Directory.systemTemp.createTemp('finding-recovery-');
    final file = path.join(dir.path, 'synthetic.db');
    var source = await LocalDataSource.openAt(file, databaseFactoryFfi);
    try {
      final profile = (await source.signIn('synthetic-a'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      expect(
        await source.prepareFindingPhoto(operation, profile, 11, '{}'),
        isTrue,
      );
      await source.db.close();
      source = await LocalDataSource.openAt(file, databaseFactoryFfi);
      expect(await source.pendingFindingPhoto(), operation);
      final photo = Uint8List.fromList([1, 2, 3]);
      await source.finishFindingPhoto(operation, photo);
      expect(
        await source.prepareFindingPhoto(operation, profile, 11, '{}'),
        isTrue,
      );
      await source.finishFindingPhoto(operation, null);
      expect(await source.recoveredFindingSnapshot(profile), '{}');
      expect(await source.recoveredFindingSnapshot(profile + 100), isNull);
      final next = (await source.beginFinding(profile))!;
      expect(await source.restoreFindingPhoto(next, profile, 12), isNull);
      expect(await source.restoreFindingPhoto(next, profile, 11), photo);
      expect(
        await source.db.query(
          'finding_operations',
          where: 'id = ?',
          whereArgs: [operation],
        ),
        isEmpty,
      );
      await source.db.close();
      source = await LocalDataSource.openAt(file, databaseFactoryFfi);
      final reopened = (await source.beginFinding(profile))!;
      expect(await source.restoreFindingPhoto(reopened, profile, 11), photo);
      await source.signOut();
      expect(await source.recoveredFindingSnapshot(profile), isNull);
      final other = (await source.signIn('synthetic-b'))['id'] as int;
      final otherOperation = (await source.beginFinding(other))!;
      expect(
        await source.restoreFindingPhoto(otherOperation, other, 11),
        isNull,
      );
      expect(await source.pendingFindingPhoto(), isNull);
    } finally {
      await source.db.close();
      await dir.delete(recursive: true);
    }
  });

  test(
    'expired, cancelled and concurrent operations cannot recover a photo',
    () async {
      final dir = await Directory.systemTemp.createTemp('finding-recovery-');
      final source = await LocalDataSource.openAt(
        path.join(dir.path, 'synthetic.db'),
        databaseFactoryFfi,
      );
      try {
        final profile = (await source.signIn('synthetic-a'))['id'] as int;
        final first = (await source.beginFinding(profile))!;
        final second = (await source.beginFinding(profile))!;
        source.claimFindingEditor(second);
        expect(
          await source.prepareFindingPhoto(first, profile, 1, '{}'),
          isTrue,
        );
        expect(
          await source.prepareFindingPhoto(second, profile, 2, '{}'),
          isFalse,
        );
        await source.cancelFinding(first, profile);
        expect(await source.pendingFindingPhoto(), isNull);
        expect(
          await source.prepareFindingPhoto(second, profile, 2, '{}'),
          isTrue,
        );
        await source.finishFindingPhoto(second, null);
        expect(
          await source.prepareFindingPhoto(first, profile, 1, '{}'),
          isFalse,
        );
        final third = (await source.beginFinding(profile))!;
        expect(
          await source.prepareFindingPhoto(third, profile, 3, '{}'),
          isTrue,
        );
        await source.cancelFinding(third, profile);
        expect(
          await source.prepareFindingPhoto(second, profile, 2, '{}'),
          isTrue,
        );
        await source.db.update('finding_photo_recovery', {'expires_at': 0});
        await source.finishFindingPhoto(second, Uint8List.fromList([1]));
        expect(await source.pendingFindingPhoto(), isNull);
        expect(await source.restoreFindingPhoto(second, profile, 2), isNull);
      } finally {
        await source.db.close();
        await dir.delete(recursive: true);
      }
    },
  );
}
