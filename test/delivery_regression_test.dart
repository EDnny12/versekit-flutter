import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genkit/genkit.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/features/research/domain/entities/research_models.dart';
import 'package:versekit/features/research/domain/entities/intelligence_preferences.dart';
import 'package:versekit/features/research/domain/entities/public_model_query.dart';
import 'package:versekit/features/research/domain/use_cases/route_composition.dart';
import 'package:versekit/features/research/domain/repositories/public_model_repository.dart';
import 'package:versekit/features/research/presentation/providers/composition_providers.dart';
import 'package:versekit/features/research/presentation/providers/copilot_provider.dart';
import 'package:versekit/features/research/presentation/providers/local_model_status_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/archive_screen.dart';
import 'package:versekit/features/research/presentation/screens/copilot_screen.dart';
import 'package:versekit/features/research/presentation/screens/home_screen.dart';

import 'intelligence_routing_test.dart' as intelligence;
import 'research_controller_test.dart' as fakes;

class ManySaved extends fakes.FakeLocal {
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) async => Right([
    for (var i = 0; i < 50; i++)
      Dossier(
        character: fakes.character.copyWith(
          id: i + 1,
          name: 'Rick $i',
          status: i.isEven ? 'Alive' : 'Dead',
        ),
        savedAt: '2026-01-01',
      ),
  ]);
}

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'Home displays masked identity and primary button on $platform',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var switched = false;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localRepositoryProvider.overrideWith(
                (ref) async => fakes.FakeLocal(),
              ),
              catalogRepositoryProvider.overrideWith(
                (ref) => fakes.FakeCatalog(),
              ),
              knownOfflineProvider.overrideWithValue(() async => true),
            ],
            child: MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: HomeScreen(
                  onContinue: () {},
                  onNavigate: (_) {},
                  onSignOut: () => switched = true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Espacio local · ••••'), findsOneWidget);
        expect(find.text('Sin conexión'), findsOneWidget);
        final button = find.widgetWithText(
          platform == TargetPlatform.android ? ElevatedButton : FilledButton,
          'Continuar investigación',
        );
        expect(button, findsOneWidget);
        if (platform == TargetPlatform.android) {
          final style = tester.widget<ElevatedButton>(button).style!;
          expect(style.sizeVariant, ButtonSizeVariant.medium);
          expect(style.shapeVariant, ButtonShapeVariant.round);
        }
        await tester.tap(find.text('Cambiar'));
        expect(switched, isTrue);
      },
    );
  }

  for (final confirmed in [false, true]) {
    testWidgets(
      'Home reports ${confirmed ? 'confirmed' : 'unknown'} reachability',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localRepositoryProvider.overrideWith(
                (ref) async => fakes.FakeLocal(),
              ),
              catalogRepositoryProvider.overrideWith(
                (ref) => fakes.FakeCatalog(),
              ),
              knownOfflineProvider.overrideWithValue(() async => false),
              publicConnectivityProvider.overrideWithValue(
                () async => confirmed,
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: HomeScreen(
                  onContinue: () {},
                  onNavigate: (_) {},
                  onSignOut: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            confirmed ? 'Conexión confirmada' : 'Conexión sin confirmar',
          ),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('archive combines name and status without a 20 item cap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => ManySaved()),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ArchiveScreen(onOpen: (_) {}, onExplore: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Rick');
    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Con vida').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Rick 48'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rick 48'), findsOneWidget);
    expect(find.text('Rick 49'), findsNothing);
  });

  testWidgets(
    'background event cancels in-flight model and suppresses its result',
    (tester) async {
      final cloud = intelligence.ModelLedCloud()
        ..pendingPublic = Completer<void>();
      final started = Completer<void>();
      cloud.onStart = () => started.complete();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => intelligence.PreferenceLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => intelligence.CountingCatalog(),
          ),
          cloudComposerProvider.overrideWith((ref) => cloud),
          cloudConfiguredProvider.overrideWithValue(true),
          knownOfflineProvider.overrideWithValue(() async => false),
          publicConnectivityProvider.overrideWithValue(() async => true),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: CopilotScreen(
                profileId: 1,
                characters: const [],
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final turn = container
          .read(copilotControllerProvider(1).notifier)
          .submit(
            'En el catálogo público compara Rick Sanchez y Morty Smith',
            const [],
          );
      await tester.runAsync(() => started.future);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      cloud.pendingPublic!.complete();
      await tester.runAsync(() => turn);
      await tester.pump();
      expect(cloud.cancellations, 1);
      expect(container.read(copilotControllerProvider(1)).matches, isNull);
      expect(
        container.read(copilotControllerProvider(1)).message,
        'Consulta cancelada.',
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    },
  );
  testWidgets(
    'timeout keeps the router busy until the underlying request settles',
    (tester) async {
      final cloud = intelligence.ModelLedCloud()
        ..pendingPublic = Completer<void>();
      final router = RouteComposition(cloud, intelligence.FakeLocal());
      final query = PublicModelQuery.project(
        'En el catálogo público compara Rick Sanchez y Morty Smith',
      )!;
      Future<PublicQueryOutcome> run() async {
        return router.queryPublic(
          preferences: const IntelligencePreferences(
            mode: IntelligenceMode.cloud,
            cloudConsent: true,
          ),
          online: true,
          query: query,
          read: (_, _) async => [intelligence.rick, intelligence.morty],
          allowed: () => true,
        );
      }

      final first = run();
      await tester.pump();
      expect(cloud.publicCalls, 1);
      await tester.pump(const Duration(seconds: 21));
      final outcome = await first;
      expect(outcome.failure, CloudFailure.timeout);
      await run();
      expect(cloud.publicCalls, 1);
      cloud.pendingPublic!.complete();
      await tester.pump();
      await run();
      expect(cloud.publicCalls, 2);
    },
  );
  testWidgets('download survives leaving and returning to Copilot', (
    tester,
  ) async {
    final local = intelligence.DownloadingLocal();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => intelligence.PreferenceLocal(),
        ),
        localComposerProvider.overrideWith((ref) => local),
        knownOfflineProvider.overrideWithValue(() async => true),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await local.events.close();
    });
    Widget page(bool show) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: show
              ? CopilotScreen(
                  profileId: 1,
                  characters: const [],
                  onOpen: (_) {},
                )
              : const Text('Otra pestaña'),
        ),
      ),
    );
    await tester.pumpWidget(page(true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajustes de inteligencia'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Preparar'), 200);
    await tester.tap(find.text('Preparar'));
    await tester.pump();
    local.events.add('downloading');
    await tester.pump();
    await tester.pumpWidget(page(false));
    await tester.pump();
    local.events.add('available');
    await tester.pump();
    await tester.pumpWidget(page(true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajustes de inteligencia'));
    await tester.pumpAndSettle();
    expect(find.text('Modelo en dispositivo disponible'), findsOneWidget);
    expect(container.read(localModelStatusProvider).value, 'available');
    local.pending.complete('available');
    await tester.pump();
  });

  testWidgets('active name editor remains mounted after clearing', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => intelligence.PreferenceLocal(),
        ),
        knownOfflineProvider.overrideWithValue(() async => true),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: CopilotScreen(
              profileId: 1,
              characters: const [intelligence.rick],
              onOpen: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await container.read(copilotControllerProvider(1).notifier).submit(
      'Rick',
      const [intelligence.rick],
    );
    await tester.pump();
    final editor = find.widgetWithText(TextFormField, 'Nombre activo');
    expect(editor, findsOneWidget);
    await tester.enterText(editor, '');
    await tester.pump();
    expect(editor, findsOneWidget);
    await tester.enterText(editor, 'Morty');
    expect(container.read(copilotControllerProvider(1)).activeName, 'Morty');
  });
  testWidgets('failed Genkit result shows recovery with local comparison', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => intelligence.PreferenceLocal(),
        ),
        cloudComposerProvider.overrideWith(
          (ref) => intelligence.FailingModelCloud(StatusCode.permissionDenied),
        ),
        cloudConfiguredProvider.overrideWithValue(true),
        catalogRepositoryProvider.overrideWith(
          (ref) => intelligence.CountingCatalog(),
        ),
        knownOfflineProvider.overrideWithValue(() async => false),
        publicConnectivityProvider.overrideWithValue(() async => true),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: CopilotScreen(
              profileId: 1,
              characters: const [intelligence.rick, intelligence.morty],
              onOpen: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await container.read(copilotControllerProvider(1).notifier).submit(
      'En el catálogo público compara Rick Sanchez y Morty Smith',
      [intelligence.rick, intelligence.morty],
    );
    await tester.pumpAndSettle();
    final state = container.read(copilotControllerProvider(1));
    expect(state.message, contains('rechazó el acceso'));
    expect(state.summary, contains('Morty Smith'));
    expect(find.textContaining('rechazó el acceso'), findsOneWidget);
  });
}
