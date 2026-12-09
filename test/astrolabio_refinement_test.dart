import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/domain/entities/composition_plan.dart';
import 'package:versekit/features/research/domain/entities/research_models.dart';
import 'package:versekit/features/research/domain/repositories/research_repository.dart';
import 'package:versekit/features/research/presentation/providers/copilot_provider.dart';
import 'package:versekit/features/research/presentation/providers/composition_providers.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/copilot_screen.dart';

import 'intelligence_routing_test.dart' as fixtures;

class NamedCatalog implements CatalogRepository {
  NamedCatalog(this.ricks, this.mortys, {this.hasNext = false});
  final List<Character> ricks, mortys;
  final bool hasNext;

  @override
  Future<Either<Failure, Character>> get(int id) async =>
      const Right(fixtures.rick);

  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) async => Right(
    CatalogPage(
      characters: query.toLowerCase().contains('rick') ? ricks : mortys,
      hasNext: hasNext,
    ),
  );
}

ProviderContainer setup(CatalogRepository catalog) => ProviderContainer(
  overrides: [
    localRepositoryProvider.overrideWith(
      (ref) async => fixtures.PreferenceLocal(),
    ),
    catalogRepositoryProvider.overrideWith((ref) => catalog),
    knownOfflineProvider.overrideWithValue(() async => false),
  ],
);

void main() {
  test('view changes clear a prior public status explanation', () async {
    for (final transition in ['explorer', 'summary', 'episodes']) {
      final cloud = fixtures.ModelLedCloud()
        ..result = const CompositionPlan(
          layout: 'summary',
          reverse: false,
          statusInsight: 'single_alive',
        );
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fixtures.PreferenceLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => NamedCatalog([fixtures.rick], [fixtures.morty]),
          ),
          cloudComposerProvider.overrideWith((ref) => cloud),
          cloudConfiguredProvider.overrideWithValue(true),
          knownOfflineProvider.overrideWithValue(() async => false),
          publicConnectivityProvider.overrideWithValue(() async => true),
        ],
      );
      final sub = container.listen(copilotControllerProvider(1), (_, _) {});
      addTearDown(() {
        sub.close();
        container.dispose();
      });
      final controller = container.read(copilotControllerProvider(1).notifier);
      await controller.submit('¿Está vivo Rick Sanchez?', [fixtures.rick]);
      expect(
        container.read(copilotControllerProvider(1)).assistantExplanation,
        isNotNull,
      );

      switch (transition) {
        case 'explorer':
          controller.showExplorerResults([fixtures.rick], ready: true);
        case 'summary':
          controller.subjectSummary(fixtures.rick);
        case 'episodes':
          controller.subjectEpisodes(fixtures.rick);
      }
      expect(
        container.read(copilotControllerProvider(1)).assistantExplanation,
        isNull,
        reason: '$transition should clear the previous explanation',
      );
    }
  });

  test('unique exact names win over other matching names', () async {
    final catalog = NamedCatalog(
      [
        fixtures.rick.copyWith(id: 11, name: 'Adjudicator Rick Sanchez'),
        fixtures.rick,
      ],
      [fixtures.morty.copyWith(id: 12, name: 'Morty Smith Jr'), fixtures.morty],
    );
    final container = setup(catalog);
    final sub = container.listen(copilotControllerProvider(1), (_, _) {});
    addTearDown(() {
      sub.close();
      container.dispose();
    });
    await container
        .read(copilotControllerProvider(1).notifier)
        .submit('Compara Rick Sanchez y Morty Smith', []);
    final result = container.read(copilotControllerProvider(1));
    expect(result.matches?.map((c) => c.id), [1, 2]);
    expect(result.comparisonResult, isTrue);
    expect(result.comparisonFirst, isNull);
  });

  test('duplicate exact names require only the ambiguous choice', () async {
    final duplicate = fixtures.rick.copyWith(id: 3, origin: 'Other earth');
    final container = setup(
      NamedCatalog([fixtures.rick, duplicate], [fixtures.morty]),
    );
    final sub = container.listen(copilotControllerProvider(1), (_, _) {});
    addTearDown(() {
      sub.close();
      container.dispose();
    });
    final controller = container.read(copilotControllerProvider(1).notifier);
    await controller.submit('Compara Rick Sanchez y Morty Smith', []);
    final state = container.read(copilotControllerProvider(1));
    expect(state.comparisonFirst?.map((c) => c.id), [1, 3]);
    expect(state.firstChoice, isNull);
    expect(state.secondChoice, 2);
    controller.chooseComparison(first: true, id: 3);
    controller.compareChoices([]);
    expect(
      container.read(copilotControllerProvider(1)).matches?.map((c) => c.id),
      [3, 2],
    );
  });

  test('one result cannot be compared with itself', () async {
    final container = setup(NamedCatalog([fixtures.rick], [fixtures.morty]));
    final sub = container.listen(copilotControllerProvider(1), (_, _) {});
    addTearDown(() {
      sub.close();
      container.dispose();
    });
    await container
        .read(copilotControllerProvider(1).notifier)
        .submit('Compara Rick Sanchez y Rick Sanchez', []);
    final state = container.read(copilotControllerProvider(1));
    expect(state.matches, isNull);
    expect(state.comparisonFirst, isNull);
    expect(state.message, contains('distintos'));
  });

  test(
    'offline name matching finds an exact saved name beyond the first 20',
    () async {
      final other = List.generate(
        25,
        (i) => fixtures.rick.copyWith(
          id: i + 100,
          name: 'Rick Sanchez variant $i',
        ),
      );
      final list = [...other, fixtures.rick];
      final container = setup(NamedCatalog([], []));
      final sub = container.listen(copilotControllerProvider(1), (_, _) {});
      addTearDown(() {
        sub.close();
        container.dispose();
      });
      final results = searchAstrolabioSaved(
        container.read(searchSavedCharactersUseCaseProvider),
        list,
        'Rick Sanchez',
        '',
      );
      expect(results.map((c) => c.id), [1]);
    },
  );

  testWidgets(
    'suggestions replace the displayed query with the actual action',
    (tester) async {
      final container = setup(NamedCatalog([], []));
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: CopilotScreen(
                profileId: 1,
                characters: const [fixtures.rick],
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.widgetWithText(TextField, 'Consulta de investigación');
      await tester.enterText(field, 'Una consulta anterior');
      await tester.ensureVisible(find.text('Ver mi archivo'));
      await tester.tap(find.text('Ver mi archivo'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(field).controller!.text,
        'Mis expedientes',
      );
      expect(container.read(copilotControllerProvider(1)).matches, [
        fixtures.rick,
      ]);
      expect(find.text('Más ideas'), findsNothing);
      await tester.enterText(field, 'Otra pregunta');
      await tester.pump();
      expect(find.text('Consulta: Mis expedientes'), findsNothing);
      expect(find.text('Respuesta anterior'), findsOneWidget);
    },
  );

  testWidgets('ambiguous choices identify the requested names', (tester) async {
    final container = setup(
      NamedCatalog(
        [fixtures.rick, fixtures.rick.copyWith(id: 3, origin: 'Earth B')],
        [fixtures.morty, fixtures.morty.copyWith(id: 4, origin: 'Earth C')],
      ),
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
    await tester.ensureVisible(find.text('Comparar a Rick y Morty'));
    await tester.tap(find.text('Comparar a Rick y Morty'));
    await tester.pumpAndSettle();
    expect(find.text('Elige una ficha de Rick Sanchez'), findsOneWidget);
    expect(find.text('Elige una ficha de Morty Smith'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<int>), findsNWidgets(2));
  });

  testWidgets('re-sending Explorer results keeps their source and characters', (
    tester,
  ) async {
    final container = setup(NamedCatalog([], []));
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: CopilotScreen(
              profileId: 1,
              characters: const [fixtures.morty],
              contextLabel: 'Explorar',
              explorer: ExplorerContext(
                query: 'Rick',
                status: '',
                ready: true,
                results: const [fixtures.rick],
              ),
              onOpen: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver resultados de esta búsqueda'));
    await tester.tap(find.text('Ver resultados de esta búsqueda'));
    await tester.pumpAndSettle();
    var state = container.read(copilotControllerProvider(1));
    expect(state.matches, [fixtures.rick]);
    expect(state.publicResults, isTrue);
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Enviar consulta'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Enviar consulta'));
    await tester.pumpAndSettle();
    state = container.read(copilotControllerProvider(1));
    expect(state.matches, [fixtures.rick]);
    expect(state.publicResults, isTrue);
    expect(state.message, contains('Resultados visibles del catálogo'));
  });

  testWidgets('same-name comparison actions identify and open each variant', (
    tester,
  ) async {
    final second = fixtures.rick.copyWith(id: 3, origin: 'Other earth');
    final container = setup(NamedCatalog([fixtures.rick, second], []));
    final opened = <int>[];
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: CopilotScreen(
              profileId: 1,
              characters: const [],
              onOpen: (character) => opened.add(character.id),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final controller = container.read(copilotControllerProvider(1).notifier);
    await controller.submit('Compara Rick Sanchez y Rick Sanchez', []);
    await tester.pumpAndSettle();
    controller.chooseComparison(first: true, id: fixtures.rick.id);
    controller.chooseComparison(first: false, id: second.id);
    controller.compareChoices([]);
    await tester.pumpAndSettle();
    final firstAction = find.widgetWithText(TextButton, 'Rick Sanchez · Earth');
    final secondAction = find.widgetWithText(
      TextButton,
      'Rick Sanchez · Other earth',
    );
    expect(firstAction, findsOneWidget);
    expect(secondAction, findsOneWidget);
    await tester.ensureVisible(firstAction);
    await tester.tap(firstAction);
    await tester.pump();
    await tester.ensureVisible(secondAction);
    await tester.tap(secondAction);
    expect(opened, [fixtures.rick.id, second.id]);
  });
}
