import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:versekit/features/research/domain/use_cases/finding_use_cases.dart';
import 'package:versekit/features/research/domain/entities/finding.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/presentation/providers/findings_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/findings_screen.dart';
import 'package:versekit/features/research/presentation/widgets/finding_action.dart';

import 'findings_controller_test.dart' as findings;
import 'research_controller_test.dart' as research;

class CountingDevice extends findings.FakeDevice {
  int locateCalls = 0;

  @override
  Future<FindingPosition> locate() {
    locateCalls++;
    return super.locate();
  }
}

class DelayedSaveFindings extends findings.FakeFindings {
  final saved = Completer<bool>();
  @override
  Future<bool> save(
    int operation,
    int profile,
    int character,
    String name,
    FindingPosition position,
    Uint8List photo,
  ) => saved.future;
}

class ConflictingFindings extends findings.FakeFindings {
  final conflict = const FindingPhotoReservation(
    operation: 50,
    character: 99,
    pending: true,
    hasPhoto: true,
    requestId: 'old',
  );
  int discards = 0;
  bool blocked = true;
  @override
  Future<bool> preparePhoto(
    int operation,
    int profile,
    Character character, {
    FindingPhotoRequest? request,
  }) async => !blocked;
  @override
  Future<FindingPhotoReservation?> photoReservation(int profile) async =>
      blocked ? conflict : null;
  @override
  Future<bool> discardPhotoReservation(
    int profile,
    FindingPhotoReservation reservation, {
    required bool preservePhoto,
  }) async {
    expect(reservation, same(conflict));
    expect(preservePhoto, isFalse);
    discards++;
    blocked = false;
    return true;
  }
}

void main() {
  testWidgets(
    'saved detail displays the persisted location without requesting GPS',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final device = CountingDevice();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => research.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => research.FakeCatalog(),
          ),
          findingUseCasesProvider.overrideWith(
            (ref) async => FindingUseCases(findings.FakeFindings(), device),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                if (ref.watch(researchControllerProvider).value?.profile ==
                    null) {
                  return const SizedBox.shrink();
                }
                return FindingDetail(
                  finding: Finding(
                    id: 1,
                    characterId: 1,
                    characterName: 'Rick',
                    latitude: 20,
                    longitude: -100,
                    recordedAt: DateTime.utc(2026),
                  ),
                  profile: 1,
                  epoch: ref
                      .read(researchControllerProvider.notifier)
                      .effectEpoch,
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Latitud: 20.000000 · Longitud: -100.000000'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Ubicación obtenida'), findsOneWidget);
      final date = MaterialLocalizations.of(
        tester.element(find.text('Ubicación obtenida')),
      ).formatMediumDate(DateTime.utc(2026).toLocal());
      expect(find.bySemanticsLabel(RegExp(date)), findsOneWidget);
      expect(device.locateCalls, 0);
      semantics.dispose();
    },
  );

  testWidgets(
    'persistent recovery failure offers retry and confirmed discard',
    (tester) async {
      final repository = ConflictingFindings();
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
          findingRecoveryProvider.overrideWith(
            (ref) async => throw StateError('synthetic read failure'),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                if (ref.watch(researchControllerProvider).value?.profile ==
                    null) {
                  return const SizedBox.shrink();
                }
                return FindingEditor(
                  character: research.character,
                  profile: 1,
                  epoch: ref
                      .read(researchControllerProvider.notifier)
                      .effectEpoch,
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elegir foto'));
      await tester.pumpAndSettle();
      expect(find.text('Reintentar recuperación'), findsOneWidget);
      expect(find.text('Descartar selección anterior'), findsOneWidget);
      await tester.tap(find.text('Reintentar recuperación'));
      await tester.pumpAndSettle();
      expect(find.text('Descartar selección anterior'), findsOneWidget);
      expect(repository.discards, 0);
      await tester.tap(find.text('Descartar selección anterior'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();
      expect(repository.discards, 1);
    },
  );

  testWidgets('conflicting photo requires confirmation before discard', (
    tester,
  ) async {
    final repository = ConflictingFindings();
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
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: Consumer(
            builder: (context, ref, _) {
              if (ref.watch(researchControllerProvider).value?.profile ==
                  null) {
                return const SizedBox.shrink();
              }
              return FindingEditor(
                character: research.character,
                profile: 1,
                epoch: ref
                    .read(researchControllerProvider.notifier)
                    .effectEpoch,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir foto'));
    await tester.pumpAndSettle();
    expect(find.text('Descartar selección anterior'), findsOneWidget);
    await tester.tap(find.text('Descartar selección anterior'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('foto recuperada del otro personaje'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repository.discards, 0);
    await tester.tap(find.text('Descartar selección anterior'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(repository.discards, 1);
    expect(find.text('Ya puedes elegir otra foto.'), findsOneWidget);
    expect(find.text('Descartar selección anterior'), findsNothing);
  });
  testWidgets(
    'late save during back transition does not pop underlying route',
    (tester) async {
      final bytes = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder)
            .drawRect(const ui.Rect.fromLTWH(0, 0, 2, 2), ui.Paint());
        final picture = recorder.endRecording();
        final image = await picture.toImage(2, 2);
        final data = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        image.dispose();
        picture.dispose();
        return data;
      });
      final repository = DelayedSaveFindings()..recovered = bytes;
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
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                if (ref.watch(researchControllerProvider).value?.profile ==
                    null) {
                  return const SizedBox.shrink();
                }
                return Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => FindingEditor(
                          character: research.character,
                          profile: 1,
                          epoch: ref
                              .read(researchControllerProvider.notifier)
                              .effectEpoch,
                        ),
                      ),
                    ),
                    child: const Text('Abrir'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Obtener ubicación actual'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      final update = find.ancestor(
        of: find.text('Actualizar ubicación'),
        matching: find.byType(FindingAction),
      );
      expect(tester.widget<FindingAction>(update).onPressed, isNotNull);
      final card = find.ancestor(of: update, matching: find.byType(Card)).first;
      final height = tester.getSize(card).height;
      await tester.ensureVisible(find.text('Guardar hallazgo'));
      await tester.tap(find.text('Guardar hallazgo'));
      await tester.pump();
      expect(tester.widget<FindingAction>(update).onPressed, isNull);
      expect(tester.getSize(card).height, height);
      await tester.pageBack();
      await tester.pump();
      repository.saved.complete(true);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Abrir'), findsOneWidget);
      expect(find.byType(FindingEditor), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('failed save keeps the editor open and allows retry', (
    tester,
  ) async {
    final bytes = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
          .drawRect(const ui.Rect.fromLTWH(0, 0, 2, 2), ui.Paint());
      final picture = recorder.endRecording();
      final image = await picture.toImage(2, 2);
      final result = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      image.dispose();
      picture.dispose();
      return result;
    });
    final repository = DelayedSaveFindings()..recovered = bytes;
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
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              if (ref.watch(researchControllerProvider).value?.profile ==
                  null) {
                return const SizedBox.shrink();
              }
              return FindingEditor(
                character: research.character,
                profile: 1,
                epoch: ref
                    .read(researchControllerProvider.notifier)
                    .effectEpoch,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Obtener ubicación actual'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Guardar hallazgo'));
    await tester.tap(find.text('Guardar hallazgo'));
    await tester.pump();
    expect(find.text('Guardando…'), findsOneWidget);
    repository.saved.completeError(StateError('synthetic storage failure'));
    await tester.pumpAndSettle();
    expect(find.byType(FindingEditor), findsOneWidget);
    expect(
      find.text('No se pudo guardar el hallazgo. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(find.text('Guardar hallazgo'), findsOneWidget);
    expect(find.textContaining('Hallazgo guardado'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android location disclosure can be cancelled', (tester) async {
    final device = CountingDevice();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => research.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => research.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(findings.FakeFindings(), device),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: Consumer(
            builder: (context, ref, _) {
              final state = ref.watch(researchControllerProvider).value;
              if (state?.profile == null) return const SizedBox.shrink();
              return FindingEditor(
                character: research.character,
                profile: 1,
                epoch: ref
                    .read(researchControllerProvider.notifier)
                    .effectEpoch,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('copias de seguridad de iOS'), findsNothing);
    await tester.tap(find.text('Obtener ubicación actual'));
    await tester.pumpAndSettle();
    expect(find.text('Ubicación para el hallazgo'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(device.locateCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS finding controls use accessible solid glass at large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    final device = CountingDevice();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => research.FakeLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => research.FakeCatalog()),
        findingUseCasesProvider.overrideWith(
          (ref) async => FindingUseCases(findings.FakeFindings(), device),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2),
            ),
            child: Consumer(
              builder: (context, ref, _) {
                final state = ref.watch(researchControllerProvider).value;
                if (state?.profile == null) return const SizedBox.shrink();
                return FindingEditor(
                  character: research.character,
                  profile: 1,
                  epoch: ref
                      .read(researchControllerProvider.notifier)
                      .effectEpoch,
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('copias de seguridad de iOS'), findsNothing);
    await tester.scrollUntilVisible(find.text('Obtener ubicación actual'), 100);
    await tester.pumpAndSettle();
    final locate = tester.widget<GlassButton>(
      find
          .ancestor(
            of: find.text('Obtener ubicación actual'),
            matching: find.byType(GlassButton),
          )
          .first,
    );
    expect(locate.surfaceStyle, GlassSurfaceStyle.solid);
    expect(locate.shape, isA<LiquidRoundedSuperellipse>());
    expect((locate.shape as LiquidRoundedSuperellipse).borderRadius, 16);
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('Obtener ubicación actual'),
                  matching: find.byType(GlassButton),
                )
                .first,
          )
          .height,
      greaterThanOrEqualTo(44),
    );
    await tester.ensureVisible(find.text('Obtener ubicación actual'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Obtener ubicación actual')),
      matchesSemantics(
        label: 'Obtener ubicación actual',
        isFocusable: true,
        hasFocusAction: true,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.text('Obtener ubicación actual'));
    await tester.pumpAndSettle();
    expect(find.text('Ubicación para el hallazgo'), findsOneWidget);
    expect(find.byType(GlassDialog), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(device.locateCalls, 0);
    expect(find.textContaining('20.00000, -100.00000'), findsNothing);
    await tester.tap(find.text('Obtener ubicación actual'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(device.locateCalls, 1);
    expect(find.text('Ubicación obtenida'), findsOneWidget);
    expect(
      find.textContaining('Latitud: 20.000000 · Longitud: -100.000000'),
      findsOneWidget,
    );
    final locationCard = find
        .ancestor(
          of: find.text('Ubicación obtenida'),
          matching: find.byType(Card),
        )
        .first;
    final photoCard = find
        .ancestor(of: find.text('Foto'), matching: find.byType(Card))
        .first;
    final saveAction = find
        .ancestor(
          of: find.text('Guardar hallazgo'),
          matching: find.byType(GlassButton),
        )
        .first;
    expect(tester.getSize(locationCard).width, tester.getSize(photoCard).width);
    expect(tester.getSize(saveAction).width, tester.getSize(photoCard).width);
    expect(tester.getTopLeft(saveAction).dx, tester.getTopLeft(photoCard).dx);
    for (final label in ['Tomar foto', 'Elegir foto', 'Guardar hallazgo']) {
      await tester.scrollUntilVisible(
        find.text(label),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      final button = tester.widget<GlassButton>(
        find
            .ancestor(of: find.text(label), matching: find.byType(GlassButton))
            .first,
      );
      expect(button.surfaceStyle, GlassSurfaceStyle.solid);
      expect(button.shape, isA<LiquidRoundedSuperellipse>());
      expect((button.shape as LiquidRoundedSuperellipse).borderRadius, 16);
      expect(button.label, label);
      if (label == 'Guardar hallazgo') {
        expect(button.enabled, isFalse);
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          matchesSemantics(label: label, isButton: true, hasEnabledState: true),
        );
      }
    }
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
