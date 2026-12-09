import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:versekit/features/research/data/data_sources/research_data_sources.dart';
import 'package:versekit/features/research/data/dto/character_dto.dart';
import 'package:versekit/features/research/data/repositories/findings_repository_impl.dart';
import 'package:versekit/features/research/domain/use_cases/finding_use_cases.dart';
import 'package:versekit/features/research/domain/entities/finding.dart';
import 'package:versekit/features/research/presentation/providers/findings_provider.dart';
import 'package:versekit/features/research/presentation/providers/composition_providers.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/archive_screen.dart';
import 'package:versekit/features/research/presentation/screens/detail_screen.dart';
import 'package:versekit/features/research/presentation/screens/findings_screen.dart';
import 'package:versekit/features/research/presentation/screens/research_screen.dart';
import 'package:versekit/main.dart' show FindingRecoveryBootstrap;

import 'dart:ui' as ui;
import 'dart:async';

import 'findings_controller_test.dart' as findings;
import 'research_controller_test.dart' as research;

void main() {
  for (final pendingState in ['started', 'processing']) {
    testWidgets(
      'offline $pendingState recovery exposes profile-scoped retry and discard',
      (tester) async {
        sqfliteFfiInit();
        final source = await LocalDataSource.openAt(
          inMemoryDatabasePath,
          databaseFactoryFfiNoIsolate,
        );
        final profile = (await source.signIn('synthetic'))['id'] as int;
        final operation = (await source.beginFinding(profile))!;
        final snapshot = CharacterDto.fromEntity(research.character).encode();
        await source.prepareFindingPhoto(
          operation,
          profile,
          research.character.id,
          snapshot,
        );
        await source.finishFindingPhoto(operation, Uint8List.fromList([9]));
        await source.prepareFindingPhoto(
          operation,
          profile,
          research.character.id,
          snapshot,
          requestId: '11111111-1111-4111-8111-111111111111',
        );
        const channel = MethodChannel('versekit/finding_photo');
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async =>
              call.method == 'read' ? {'state': pendingState} : null,
        );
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
                findings.FakeDevice(),
              ),
            ),
            findingRecoveryWorkProvider.overrideWith(
              (ref) =>
                  () => FindingDeviceImpl.recoverAndroid(
                    source,
                    retryDelay: Duration.zero,
                  ),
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
        expect(
          find.text('No se pudo recuperar una foto pendiente.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Reintentar').first);
        await tester.pumpAndSettle();
        expect(
          find.text('No se pudo recuperar una foto pendiente.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Descartar').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Descartar').last);
        await tester.pumpAndSettle();
        expect(await source.pendingFindingPhotoRequest(), isNull);
        expect(
          await source.restoreFindingPhoto(
            operation,
            profile,
            research.character.id,
          ),
          [9],
        );
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        );
        await source.db.close();
      },
    );
  }
  testWidgets('blocked native reads leave retry and safe discard available', (
    tester,
  ) async {
    sqfliteFfiInit();
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfiNoIsolate,
    );
    final profile = (await source.signIn('synthetic'))['id'] as int;
    final operation = (await source.beginFinding(profile))!;
    final snapshot = CharacterDto.fromEntity(research.character).encode();
    await source.prepareFindingPhoto(
      operation,
      profile,
      research.character.id,
      snapshot,
    );
    await source.finishFindingPhoto(operation, Uint8List.fromList([9]));
    await source.prepareFindingPhoto(
      operation,
      profile,
      research.character.id,
      snapshot,
      requestId: '11111111-1111-4111-8111-111111111111',
    );
    final reads = <Completer<Map<String, Object?>>>[];
    const channel = MethodChannel('versekit/finding_photo');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) {
      if (call.method != 'read') {
        throw PlatformException(code: 'synthetic-retirement-failure');
      }
      final read = Completer<Map<String, Object?>>();
      reads.add(read);
      return read.future;
    });
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => research.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => research.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(
            FindingsRepositoryImpl(source),
            findings.FakeDevice(),
          ),
        ),
        findingRecoveryWorkProvider.overrideWith(
          (ref) =>
              () => FindingDeviceImpl.recoverAndroid(
                source,
                retryDelay: Duration.zero,
              ),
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
    expect(reads, hasLength(1));
    expect(
      find.text('No se pudo recuperar una foto pendiente.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Reintentar').first);
    await tester.pumpAndSettle();
    expect(reads, hasLength(1));
    await tester.tap(find.text('Reintentar').first);
    await tester.pumpAndSettle();
    expect(reads, hasLength(1));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo recuperar una foto pendiente.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Descartar').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar').last);
    await tester.pumpAndSettle();
    expect(await source.pendingFindingPhotoRequest(), isNull);
    expect(
      await source.photoRequestsToRetire(),
      contains('11111111-1111-4111-8111-111111111111'),
    );
    expect(
      await source.restoreFindingPhoto(
        operation,
        profile,
        research.character.id,
      ),
      [9],
    );
    await source.cancelFinding(operation, profile);
    final nextOperation = (await source.beginFinding(profile))!;
    expect(
      await source.prepareFindingPhoto(
        nextOperation,
        profile,
        research.character.id,
        snapshot,
        requestId: '33333333-3333-4333-8333-333333333333',
      ),
      isTrue,
    );
    final next = FindingDeviceImpl.recoverAndroid(source);
    await tester.pumpAndSettle();
    expect(reads, hasLength(2));
    reads.last.complete({'state': 'cancelled'});
    await next;
    reads.first.complete({
      'state': 'photo',
      'photo': Uint8List.fromList([8]),
    });
    await tester.pumpAndSettle();
    expect(await source.pendingFindingPhotoRequest(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
    await source.db.close();
  });
  testWidgets('late recovery commit refreshes the visible reservation', (
    tester,
  ) async {
    sqfliteFfiInit();
    final source = await LocalDataSource.openAt(
      inMemoryDatabasePath,
      databaseFactoryFfiNoIsolate,
    );
    final profile = (await source.signIn('synthetic'))['id'] as int;
    final operation = (await source.beginFinding(profile))!;
    await source.prepareFindingPhoto(
      operation,
      profile,
      research.character.id,
      CharacterDto.fromEntity(research.character).encode(),
      requestId: '44444444-4444-4444-8444-444444444444',
    );
    final read = Completer<Map<String, Object?>>();
    const channel = MethodChannel('versekit/finding_photo');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) => call.method == 'read' ? read.future : Future.value(null),
    );
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => research.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => research.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(
            FindingsRepositoryImpl(source),
            findings.FakeDevice(),
          ),
        ),
        findingRecoveryWorkProvider.overrideWith(
          (ref) =>
              () => FindingDeviceImpl.recoverAndroid(source),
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
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo recuperar una foto pendiente.'),
      findsOneWidget,
    );
    read.complete({
      'state': 'photo',
      'photo': Uint8List.fromList([8]),
    });
    await tester.pumpAndSettle();
    await source.pendingFindingPhotoRequest();
    await tester.pumpAndSettle();
    expect(find.text('No se pudo recuperar una foto pendiente.'), findsNothing);
    expect(find.text('Hay una foto recuperada para Rick.'), findsOneWidget);
    expect(await source.pendingFindingPhotoRequest(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
    await source.db.close();
  });
  test(
    'editor recovery timeout releases discard while native work hangs',
    () async {
      sqfliteFfiInit();
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final operation = (await source.beginFinding(profile))!;
      await source.prepareFindingPhoto(
        operation,
        profile,
        research.character.id,
        CharacterDto.fromEntity(research.character).encode(),
        requestId: '22222222-2222-4222-8222-222222222222',
      );
      final hung = Completer<void>();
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
              findings.FakeDevice(),
            ),
          ),
          findingRecoveryWorkProvider.overrideWith(
            (ref) =>
                () => hung.future,
          ),
        ],
      );
      final session = container.listen(researchControllerProvider, (_, _) {});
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
      final pending = controller.retryPhotoRecovery();
      await Future<void>.delayed(Duration.zero);
      expect(container.read(provider).value!.busy, isTrue);

      await pending;
      final state = container.read(provider).value!;
      expect(state.busy, isFalse);
      expect(state.photoRecoveryBlocked, isTrue);
      await controller.discardPhotoConflict(state.photoConflict!);
      expect(container.read(provider).value!.photoRecoveryBlocked, isFalse);
      expect(await source.pendingFindingPhotoRequest(), isNull);
      hung.complete();
      editor.close();
      session.close();
      container.dispose();
      await source.db.close();
    },
  );
  testWidgets(
    'startup recovery failure permits retry and discard without opening a character',
    (tester) async {
      final repository = _PendingRecoveryFindings();
      var attempts = 0;
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => research.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => research.FakeCatalog(),
          ),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(repository, findings.FakeDevice()),
          ),
          findingRecoveryProvider.overrideWith((ref) async {
            attempts++;
            throw StateError('synthetic');
          }),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ResearchApp()),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No se pudo recuperar una foto pendiente.'),
        findsOneWidget,
      );
      final previousAttempts = attempts;
      await tester.tap(find.text('Reintentar').first);
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(previousAttempts));
      expect(repository.discards, 0);
      await tester.tap(find.text('Descartar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar').last);
      await tester.pumpAndSettle();
      expect(repository.discards, 1);
      expect(
        find.text('No se pudo recuperar una foto pendiente.'),
        findsNothing,
      );
    },
  );
  testWidgets(
    'pending reservation is visible after a successful recovery pass',
    (tester) async {
      final repository = _PendingRecoveryFindings();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => research.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => research.FakeCatalog(),
          ),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(repository, findings.FakeDevice()),
          ),
          findingRecoveryProvider.overrideWith((ref) async {}),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ResearchApp()),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No se pudo recuperar una foto pendiente.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Descartar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar').last);
      await tester.pumpAndSettle();
      expect(repository.discards, 1);
      expect(
        find.text('No se pudo recuperar una foto pendiente.'),
        findsNothing,
      );
    },
  );
  testWidgets('startup recovery is shared and can be retried', (tester) async {
    var recoveries = 0;
    final container = ProviderContainer(
      overrides: [
        findingRecoveryProvider.overrideWith((ref) async {
          recoveries++;
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: FindingRecoveryBootstrap(
          child: Consumer(
            builder: (context, ref, child) {
              ref.watch(findingRecoveryProvider);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(recoveries, 1);
    container.invalidate(findingRecoveryProvider);
    await tester.pumpAndSettle();
    expect(recoveries, 2);
  });

  testWidgets('late recovery failure refreshes the visible notice', (
    tester,
  ) async {
    final repository = findings.FakeFindings();
    var recoveries = 0;
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => research.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => research.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(repository, findings.FakeDevice()),
        ),
        findingRecoveryProvider.overrideWith((ref) async {
          recoveries++;
          if (recoveries > 1) repository.recoveryError = research.character;
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: ResearchApp()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No se pudo recuperar la foto de'),
      findsNothing,
    );
    container.invalidate(findingRecoveryProvider);
    await tester.pumpAndSettle();
    expect(recoveries, 2);
    expect(
      find.textContaining(
        'No se pudo recuperar la foto de ${research.character.name}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('iOS recovery error remains visible when dismissal fails', (
    tester,
  ) async {
    final repository = _FailingDismissFindings()
      ..recoveryError = research.character;
    final container = ProviderContainer(
      overrides: [
        publicConnectionProvider.overrideWith(_OfflineConnection.new),
        localRepositoryProvider.overrideWith(
          (ref) async => research.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => research.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(repository, findings.FakeDevice()),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          builder: (context, child) => MediaQuery(
            data: const MediaQueryData(
              size: Size(800, 600),
              padding: EdgeInsets.only(top: 30),
            ),
            child: child!,
          ),
          home: const ResearchApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final banner = find.byType(MaterialBanner);
    expect(banner, findsOneWidget);
    expect(tester.getTopLeft(banner).dy, greaterThanOrEqualTo(74));
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No se pudo descartar el aviso'),
      findsOneWidget,
    );
    expect(find.byType(MaterialBanner), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'saving a finding confirms it and refreshes the archive with its photo',
    (tester) async {
      sqfliteFfiInit();
      final source = await LocalDataSource.openAt(
        inMemoryDatabasePath,
        databaseFactoryFfiNoIsolate,
      );
      final profile = (await source.signIn('synthetic'))['id'] as int;
      final bytes = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder).drawRect(
          const ui.Rect.fromLTWH(0, 0, 2, 2),
          ui.Paint()..color = const ui.Color(0xff336699),
        );
        final picture = recorder.endRecording();
        final image = await picture.toImage(2, 2);
        final data = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        image.dispose();
        picture.dispose();
        return data;
      });
      final device = _ImageDevice(bytes!);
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
        ],
      );
      final subscription = container.listen(
        findingListProvider(profile),
        (_, _) {},
      );
      expect(
        await container.read(findingListProvider(profile).future),
        isEmpty,
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => Column(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => DetailScreen(
                            character: research.character,
                            profileId: profile,
                          ),
                        ),
                      ),
                      child: const Text('Abrir ficha'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ArchiveScreen(onOpen: (_) {}, onExplore: () {}),
                        ),
                      ),
                      child: const Text('Abrir archivo'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir ficha'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrar hallazgo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Obtener ubicación actual'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Ubicación obtenida'), findsOneWidget);
      expect(
        find.textContaining('Latitud: 20.000000 · Longitud: -100.000000'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Elegir foto'));
      await tester.tap(find.text('Elegir foto'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Guardar hallazgo'));
      await tester.tap(find.text('Guardar hallazgo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Hallazgo guardado'), findsOneWidget);
      final saved = await container.read(findingListProvider(profile).future);
      expect(saved, hasLength(1));
      expect(saved.single.latitude, 20);
      expect(await source.findingPhoto(profile, saved.single.id), bytes);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir archivo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hallazgos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(research.character.name));
      await tester.pumpAndSettle();
      expect(find.byType(FindingDetail), findsOneWidget);
      expect(
        find.textContaining('Latitud: 20.000000 · Longitud: -100.000000'),
        findsOneWidget,
      );
      expect(find.byType(Image), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      subscription.close();
      container.dispose();
      await source.db.close();
    },
  );

  testWidgets('recovered photo can reopen its character without catalog', (
    tester,
  ) async {
    final bytes = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawRect(
        const ui.Rect.fromLTWH(0, 0, 2, 2),
        ui.Paint()..color = const ui.Color(0xff336699),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(2, 2);
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      image.dispose();
      picture.dispose();
      return bytes;
    });
    final repository = findings.FakeFindings()
      ..recoverable = research.character
      ..recovered = bytes!;
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => research.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => research.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(repository, findings.FakeDevice()),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: const ResearchApp()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Hay una foto recuperada'), findsOneWidget);
    await tester.tap(find.text('Reanudar'));
    await tester.pumpAndSettle();
    expect(find.text('Registrar hallazgo'), findsOneWidget);
    expect(find.textContaining('Se recuperó la foto'), findsOneWidget);
  });
  testWidgets(
    'recovery banner returns after editor closes before begin completes',
    (tester) async {
      final repository = _DelayedBeginFindings()
        ..recoverable = research.character;
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => research.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => research.FakeCatalog(),
          ),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(repository, findings.FakeDevice()),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ResearchApp()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reanudar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.textContaining('Hay una foto recuperada'), findsOneWidget);
      repository.beginResult.complete(1);
      await tester.pumpAndSettle();
    },
  );
  testWidgets('recovery error names the character and can be dismissed', (
    tester,
  ) async {
    final repository = findings.FakeFindings()
      ..recoveryError = research.character;
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => research.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => research.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(repository, findings.FakeDevice()),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: ResearchApp()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'No se pudo recuperar la foto de ${research.character.name}',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No se pudo recuperar la foto de'),
      findsNothing,
    );
  });
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final archive in [false, true]) {
      testWidgets(
        '$platform ${archive ? 'archive' : 'detail'} finding entry opens its route',
        (tester) async {
          final semantics = tester.ensureSemantics();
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
                  findings.FakeFindings(),
                  findings.FakeDevice(),
                ),
              ),
            ],
          );
          addTearDown(container.dispose);
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: ThemeData(platform: platform),
                home: Consumer(
                  builder: (context, ref, _) {
                    final state = ref.watch(researchControllerProvider).value;
                    if (state?.profile == null) return const SizedBox.shrink();
                    return archive
                        ? Scaffold(
                            body: ArchiveScreen(
                              onOpen: (_) {},
                              onExplore: () {},
                            ),
                          )
                        : const DetailScreen(
                            character: research.character,
                            profileId: 1,
                          );
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final label = archive ? 'Hallazgos' : 'Registrar hallazgo';
          if (archive) {
            await tester.scrollUntilVisible(
              find.text(label),
              200,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
          }
          final action = find.ancestor(
            of: find.text(label),
            matching: find.byType(archive ? ListTile : FilledButton),
          );
          expect(action, findsOneWidget);
          if (!archive) {
            final button = tester.widget<FilledButton>(action);
            expect(
              button.style?.shape?.resolve({}),
              isA<RoundedRectangleBorder>(),
            );
            expect(tester.getSize(action).height, greaterThanOrEqualTo(52));
          }
          final node = tester.getSemantics(find.bySemanticsLabel(label));
          expect(
            node,
            matchesSemantics(
              label: label,
              isButton: true,
              hasEnabledState: true,
              isEnabled: true,
              hasTapAction: true,
              isFocusable: true,
              hasFocusAction: true,
              hasSelectedState: archive,
            ),
          );
          if (archive) {
            await tester.ensureVisible(action);
            await tester.pumpAndSettle();
          }
          await tester.tap(find.text(label).hitTestable());
          await tester.pumpAndSettle();
          expect(
            find.byType(archive ? FindingsScreen : FindingEditor),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          semantics.dispose();
        },
      );
    }
  }
}

class _PendingRecoveryFindings extends findings.FakeFindings {
  FindingPhotoReservation? pending = const FindingPhotoReservation(
    operation: 12,
    character: 99,
    requestId: 'synthetic',
    pending: true,
    hasPhoto: true,
  );
  int discards = 0;
  @override
  Future<FindingPhotoReservation?> photoReservation(int profile) async =>
      pending;
  @override
  Future<bool> discardPhotoReservation(
    int profile,
    FindingPhotoReservation reservation, {
    required bool preservePhoto,
  }) async {
    expect(preservePhoto, isTrue);
    discards++;
    pending = null;
    return true;
  }
}

class _DelayedBeginFindings extends findings.FakeFindings {
  final Completer<int?> beginResult = Completer<int?>();
  @override
  Future<int?> begin(int profile) => beginResult.future;
}

class _FailingDismissFindings extends findings.FakeFindings {
  @override
  Future<void> clearRecoveryError(int profile) async =>
      throw StateError('synthetic SQLite error');
}

class _OfflineConnection extends PublicConnection {
  @override
  ConnectivityState build() => ConnectivityState.offline;
  @override
  Future<void> refresh() async {}
}

class _ImageDevice extends findings.FakeDevice {
  _ImageDevice(this.bytes);
  final Uint8List bytes;
  @override
  Future<Uint8List?> pick(
    PhotoSource source, {
    FindingPhotoRequest? request,
  }) async => bytes;
}
