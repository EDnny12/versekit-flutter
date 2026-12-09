import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
// The logger instruments the resolved sqflite implementation in this test.
// ignore: depend_on_referenced_packages
import 'package:sqflite_common/sqflite_logger.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/dto/character_dto.dart';
import 'package:versekit/features/research/data/repositories/findings_repository_impl.dart';
import 'package:versekit/features/research/domain/entities/finding.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/domain/use_cases/finding_use_cases.dart';
import 'package:versekit/features/research/presentation/providers/findings_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';

import 'findings_controller_test.dart' as devices;
import 'research_controller_test.dart' as fixtures;

class SecondPreparationGate extends FindingsRepositoryImpl {
  SecondPreparationGate(super.source);
  var calls = 0;
  final entered = Completer<void>();
  final proceed = Completer<void>();

  @override
  Future<bool> preparePhoto(
    int operation,
    int profile,
    Character character, {
    FindingPhotoRequest? request,
  }) async {
    if (++calls == 2) {
      entered.complete();
      await proceed.future;
    }
    return super.preparePhoto(operation, profile, character, request: request);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('three actual recovery routes avoid an ignored pending query', () async {
    final sql = <String>[];
    // ignore: experimental_member_use
    final factory = SqfliteDatabaseFactoryLogger(
      databaseFactoryFfiNoIsolate,
      options: SqfliteLoggerOptions(
        log: (event) {
          if (event is SqfliteLoggerSqlEvent) sql.add(event.sql);
        },
      ),
    );
    final source = await LocalDataSource.openAt(inMemoryDatabasePath, factory);
    final profile = (await source.signIn('synthetic'))['id'] as int;
    const snapshotQuery =
        "SELECT r.snapshot FROM finding_photo_recovery r JOIN finding_operations o ON o.id = r.operation_id JOIN settings s ON s.key = 'active' AND s.value = CAST(o.profile_id AS TEXT) WHERE o.profile_id = ? AND r.pending = 0 AND r.photo IS NOT NULL AND r.expires_at > ?";
    // Immediately preceding implementation: same three routes, with the
    // snapshot route calling pendingFindingPhotoRequest and ignoring its row.
    sql.clear();
    await source.pendingFindingPhotoRequest();
    await source.findingPhotoReservation(profile);
    await source.pendingFindingPhotoRequest();
    await source.db.rawQuery(snapshotQuery, [
      profile,
      DateTime.now().millisecondsSinceEpoch,
    ]);
    final before = List<String>.of(sql);
    sql.clear();
    await source.pendingFindingPhotoRequest();
    await source.findingPhotoReservation(profile);
    expect(await source.recoveredFindingSnapshot(profile), isNull);
    final after = List<String>.of(sql);
    expect(before, hasLength(13));
    expect(after, hasLength(12));
    expect(
      before.where((q) => q.contains('WHERE r.pending = 1')),
      hasLength(2),
    );
    expect(after.where((q) => q.contains('WHERE r.pending = 1')), hasLength(1));
    expect(after.where((q) => q == snapshotQuery), hasLength(1));
    await source.db.close();
  });

  test('snapshot expiry and retirement roll back together', () async {
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfiNoIsolate,
    );
    final profile = (await source.signIn('synthetic'))['id'] as int;
    final operation = (await source.beginFinding(profile))!;
    await source.prepareFindingPhoto(
      operation,
      profile,
      11,
      '{}',
      requestId: 'expired',
    );
    await source.db.update('finding_photo_recovery', {'expires_at': 0});
    await source.db.execute(
      "CREATE TRIGGER reject_expiry BEFORE DELETE ON finding_operations BEGIN SELECT RAISE(ABORT, 'synthetic'); END",
    );
    await expectLater(
      source.recoveredFindingSnapshot(profile),
      throwsA(anything),
    );
    expect(await source.db.query('finding_photo_recovery'), hasLength(1));
    expect(await source.photoRequestsToRetire(), isEmpty);
    await source.db.execute('DROP TRIGGER reject_expiry');
    expect(await source.recoveredFindingSnapshot(profile), isNull);
    expect(await source.db.query('finding_photo_recovery'), isEmpty);
    expect(await source.db.query('finding_operations'), isEmpty);
    expect(await source.photoRequestsToRetire(), ['expired']);
    await source.db.close();
  });

  test(
    'settlement and failure project photo presence without reading bytes',
    () async {
      final sql = <String>[];
      // ignore: experimental_member_use
      final factory = SqfliteDatabaseFactoryLogger(
        databaseFactoryFfiNoIsolate,
        options: SqfliteLoggerOptions(
          log: (event) {
            if (event is SqfliteLoggerSqlEvent) sql.add(event.sql);
          },
        ),
      );
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        factory,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(operation, profile, 11, '{}');
      await source.finishFindingPhoto(operation, Uint8List.fromList([1, 2, 3]));
      await source.prepareFindingPhoto(
        operation,
        profile,
        11,
        '{}',
        requestId: 'settlement',
      );
      sql.clear();
      expect(
        await source.settleFindingPhotoRequest('settlement', null),
        isTrue,
      );
      expect(
        sql.singleWhere(
          (q) => q.startsWith('SELECT r.operation_id, r.snapshot'),
        ),
        contains('r.photo IS NOT NULL AS has_photo'),
      );
      await source.prepareFindingPhoto(operation, profile, 11, '{}');
      sql.clear();
      await source.failFindingPhotoRecovery(operation);
      expect(
        sql.singleWhere((q) => q.startsWith('SELECT r.snapshot')),
        contains('r.photo IS NOT NULL AS has_photo'),
      );
      expect(await source.restoreFindingPhoto(operation, profile, 11), [
        1,
        2,
        3,
      ]);
      await source.db.close();
    },
  );

  test('snapshot observes a committed concurrent session change', () async {
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfiNoIsolate,
    );
    final profile = (await source.signIn('synthetic'))['id'] as int;
    final operation = (await source.beginFinding(profile))!;
    await source.prepareFindingPhoto(operation, profile, 11, '{}');
    await source.finishFindingPhoto(operation, Uint8List.fromList([1]));
    final entered = Completer<void>();
    final proceed = Completer<void>();
    final transaction = source.db.transaction((txn) async {
      await txn.delete('settings', where: 'key = ?', whereArgs: ['active']);
      entered.complete();
      await proceed.future;
    });
    await entered.future;
    final snapshot = source.recoveredFindingSnapshot(profile);
    proceed.complete();
    await transaction;
    expect(await snapshot, isNull);
    await source.db.close();
  });

  test(
    'discarded picker completing before retry leaves editor able to save',
    () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final device = devices.RetryDevice();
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
      final research = container.listen(researchControllerProvider, (_, _) {});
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
      final operation = container.read(provider).value!.operation!;
      final first = controller.pick(PhotoSource.gallery, fixtures.character);
      while (!device.responses.containsKey('1')) {
        await Future<void>.delayed(Duration.zero);
      }
      final request = container.read(provider).value!.activePhotoRequest!;
      await controller.discardActivePhoto(request);
      device.responses['1']!.complete(Uint8List.fromList([1]));
      await first;
      expect(
        (await source.db.query('finding_operations')).single['id'],
        operation,
      );
      final second = controller.pick(PhotoSource.gallery, fixtures.character);
      while (!device.responses.containsKey('2')) {
        await Future<void>.delayed(Duration.zero);
      }
      device.responses['2']!.complete(Uint8List.fromList([2]));
      await second;
      await controller.locate();
      await controller.save(fixtures.character.id, fixtures.character.name);
      expect(container.read(provider).value!.saved, isTrue);
      expect((await source.db.query('findings')).single['photo'], [2]);
      editor.close();
      research.close();
      container.dispose();
      await source.db.close();
    },
  );

  test(
    'old picker completion cannot settle a new in-flight protection',
    () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final device = devices.RetryDevice();
      final repository = SecondPreparationGate(source);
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
      final research = container.listen(researchControllerProvider, (_, _) {});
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
      final controller = container.read(provider.notifier);
      final first = controller.pick(PhotoSource.gallery, fixtures.character);
      while (!device.responses.containsKey('1')) {
        await Future<void>.delayed(Duration.zero);
      }
      await controller.discardActivePhoto(
        container.read(provider).value!.activePhotoRequest!,
      );
      final second = controller.pick(PhotoSource.gallery, fixtures.character);
      await repository.entered.future;
      device.responses['1']!.complete(null);
      await first;
      editor.close();
      await container.pump();
      expect(
        await source.db.query(
          'finding_operations',
          where: 'id = ?',
          whereArgs: [operation],
        ),
        isNotEmpty,
      );
      repository.proceed.complete();
      await second;
      for (var i = 0; i < 100; i++) {
        if ((await source.db.query(
          'finding_operations',
          where: 'id = ?',
          whereArgs: [operation],
        )).isEmpty) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      expect(
        await source.db.query(
          'finding_operations',
          where: 'id = ?',
          whereArgs: [operation],
        ),
        isEmpty,
      );
      research.close();
      container.dispose();
      await source.db.close();
    },
  );

  for (final transition in [
    'android cancel',
    'android error',
    'ios cancel',
    'legacy error',
    'global',
    'expiry',
  ]) {
    for (final prior in [false, true]) {
      for (final live in [false, true]) {
        test(
          '$transition prior=$prior editor=$live retains only owned or recoverable operations',
          () async {
            final directory = await Directory.systemTemp.createTemp(
              'finding-owner-',
            );
            final databasePath = path.join(directory.path, 'synthetic.db');
            var source = await LocalDataSource.openAt(
              databasePath,
              databaseFactoryFfiNoIsolate,
            );
            final profile = (await source.signIn('synthetic'))['id'] as int;
            final otherProfile = await source.db.insert('profiles', {
              'phone': 'other-synthetic',
            });
            final other = await source.db.insert('finding_operations', {
              'profile_id': otherProfile,
            });
            final unrelated = (await source.beginFinding(profile))!;
            final operation = (await source.beginFinding(profile))!;
            if (live) source.claimFindingEditor(operation);
            final snapshot = CharacterDto.fromEntity(fixtures.character)
                .encode();
            if (prior) {
              await source.prepareFindingPhoto(
                operation,
                profile,
                fixtures.character.id,
                snapshot,
              );
              await source.finishFindingPhoto(
                operation,
                Uint8List.fromList([9]),
              );
            }
            final android =
                transition.startsWith('android') ||
                transition == 'global' ||
                transition == 'expiry';
            const id = 'synthetic-request';
            await source.prepareFindingPhoto(
              operation,
              profile,
              fixtures.character.id,
              snapshot,
              requestId: android ? id : null,
            );
            if (!live) {
              await source.db.close();
              source = await LocalDataSource.openAt(
                databasePath,
                databaseFactoryFfiNoIsolate,
              );
            }
            if (transition.startsWith('android')) {
              const channel = MethodChannel('versekit/finding_photo');
              final messenger = TestDefaultBinaryMessengerBinding
                  .instance
                  .defaultBinaryMessenger;
              messenger.setMockMethodCallHandler(
                channel,
                (call) async => call.method == 'read'
                    ? {
                        'state': transition == 'android cancel'
                            ? 'cancelled'
                            : 'error',
                      }
                    : null,
              );
              try {
                await FindingDeviceImpl.recoverAndroid(
                  source,
                  retryDelay: Duration.zero,
                );
              } finally {
                messenger.setMockMethodCallHandler(channel, null);
              }
            } else if (transition == 'ios cancel') {
              await FindingDeviceImpl.recoverPendingPhoto(
                source,
                ImagePicker(),
                retrieveLostData: false,
              );
            } else if (transition == 'legacy error') {
              await FindingDeviceImpl.recoverPendingPhoto(
                source,
                ImagePicker(),
              );
            } else if (transition == 'global') {
              expect(
                await source.discardFindingPhotoReservation(
                  profile,
                  operation,
                  fixtures.character.id,
                  id,
                  true,
                  preservePhoto: true,
                ),
                isTrue,
              );
            } else {
              await source.db.update('finding_photo_recovery', {
                'expires_at': 0,
              });
              await source.pendingFindingPhotoRequest();
            }
            final operations = (await source.db.query('finding_operations'))
                .map((row) => row['id'])
                .toSet();
            if (live) {
              expect(operations, containsAll([other, unrelated]));
            } else {
              // A fresh handle reconciles all unreserved parents.
              expect(operations, isNot(contains(other)));
              expect(operations, isNot(contains(unrelated)));
            }
            final retainsPhoto = prior && transition != 'expiry';
            expect(operations.contains(operation), live || retainsPhoto);
            final reservations = await source.db.query(
              'finding_photo_recovery',
            );
            if (retainsPhoto) {
              expect(reservations.single['photo'], [9]);
              expect(reservations.single['pending'], 0);
            } else {
              expect(reservations, isEmpty);
            }
            if (live) source.releaseFindingEditor(operation);
            await source.db.close();
            await directory.delete(recursive: true);
          },
        );
      }
    }
  }

  test(
    'new handle reconciles orphans; reused handle keeps active editors',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'finding-reopen-',
      );
      final filename = path.join(directory.path, 'synthetic.db');
      var source = await LocalDataSource.openAt(
        filename,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final orphan = (await source.beginFinding(profile))!;
      final reserved = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(
        reserved,
        profile,
        fixtures.character.id,
        '{}',
      );
      await source.db.close();
      source = await LocalDataSource.openAt(
        filename,
        databaseFactoryFfiNoIsolate,
      );
      expect(
        (await source.db.query('finding_operations')).map((r) => r['id']),
        [reserved],
      );
      final first = (await source.beginFinding(profile))!;
      final second = (await source.beginFinding(profile))!;
      source.claimFindingEditor(first);
      source.claimFindingEditor(second);
      final reopened = await Future.wait([
        LocalDataSource.openAt(filename, databaseFactoryFfiNoIsolate),
        LocalDataSource.openAt(filename, databaseFactoryFfiNoIsolate),
      ]);
      final reused = reopened.first;
      expect(identical(source.db, reused.db), isTrue);
      expect(identical(source.db, reopened.last.db), isTrue);
      expect(
        (await reused.db.query('finding_operations')).map((r) => r['id']),
        containsAll([reserved, first, second]),
      );
      expect(
        (await reused.db.query('finding_operations')).map((r) => r['id']),
        isNot(contains(orphan)),
      );
      source.releaseFindingEditor(first);
      source.releaseFindingEditor(second);
      await source.db.close();
      await directory.delete(recursive: true);
    },
  );

  test('transferring a photo keeps another live editor operation', () async {
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfiNoIsolate,
    );
    final profile = (await source.signIn('synthetic'))['id'] as int;
    final old = (await source.beginFinding(profile))!;
    final next = (await source.beginFinding(profile))!;
    source.claimFindingEditor(old);
    await source.prepareFindingPhoto(old, profile, fixtures.character.id, '{}');
    await source.finishFindingPhoto(old, Uint8List.fromList([9]));
    expect(
      await source.restoreFindingPhoto(next, profile, fixtures.character.id),
      [9],
    );
    expect(
      (await source.db.query('finding_operations')).map((r) => r['id']),
      containsAll([old, next]),
    );
    source.releaseFindingEditor(old);
    await source.db.close();
  });

  test(
    'terminal cleanup rolls back reservation and operation together',
    () async {
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(
        operation,
        profile,
        fixtures.character.id,
        '{}',
        requestId: 'rollback',
      );
      await source.db.execute(
        "CREATE TRIGGER reject_cleanup BEFORE DELETE ON finding_operations BEGIN SELECT RAISE(ABORT, 'synthetic'); END",
      );
      await expectLater(
        source.settleFindingPhotoRequest('rollback', null),
        throwsA(anything),
      );
      expect(
        (await source.db.query('finding_photo_recovery'))
            .single['operation_id'],
        operation,
      );
      expect(
        (await source.db.query('finding_operations')).single['id'],
        operation,
      );
      expect(await source.photoRequestsToRetire(), isEmpty);
      await source.db.close();
    },
  );
}
