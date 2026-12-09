import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
// A2UI renders its basic catalog with Flutter Material.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/domain/entities/composition_input.dart';
import 'package:versekit/features/research/domain/entities/composition_plan.dart';
import 'package:versekit/features/research/domain/entities/public_model_query.dart';
import 'package:versekit/features/research/domain/entities/research_models.dart';
import 'package:versekit/features/research/domain/repositories/research_repository.dart';
import 'package:versekit/features/research/domain/use_cases/interpret_copilot.dart';
import 'package:versekit/features/research/presentation/providers/composition_providers.dart';
import 'package:versekit/features/research/presentation/providers/copilot_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/copilot_screen.dart';
import 'package:versekit/features/research/presentation/widgets/local_result_surface.dart';

import 'intelligence_routing_test.dart' as fixtures;

class StatusCatalog implements CatalogRepository {
  StatusCatalog(this.characters);
  final List<Character> characters;
  final filters = <String>[];
  final queries = <String>[];
  Completer<Either<Failure, CatalogPage>>? pending;

  @override
  Future<Either<Failure, Character>> get(int id) async =>
      Right(characters.firstWhere((c) => c.id == id));

  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) {
    queries.add(query);
    filters.add(status);
    return pending?.future ??
        Future.value(
          Right(CatalogPage(characters: characters, hasNext: false)),
        );
  }
}

ProviderContainer containerFor(StatusCatalog catalog, {bool offline = false}) =>
    ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => fixtures.PreferenceLocal(),
        ),
        catalogRepositoryProvider.overrideWith((ref) => catalog),
        knownOfflineProvider.overrideWithValue(() async => offline),
      ],
    );

void main() {
  test('public model projection keeps its explicit catalog boundary', () {
    expect(
      PublicModelQuery.project('En el catálogo público muestra a Rick Sanchez')
          ?.names,
      ['Rick Sanchez'],
    );
    expect(PublicModelQuery.project('¿Está vivo Rick Sanchez?'), isNull);
    expect(
      PublicModelQuery.project(
        '¿Está vivo Rick Sanchez? mi teléfono 5512345678',
      ),
      isNull,
    );
    expect(PublicModelQuery.project('¿Está vivo Rick?'), isNull);
  });

  test('model status interpretation accepts only bounded, exact output', () {
    expect(
      CompositionPlan.parse(
        '{"intent":"search","layout":"summary","order":"source","statusInsight":"single_alive"}',
        'search',
      )?.statusInsight,
      'single_alive',
    );
    expect(
      CompositionPlan.parse(
        '{"intent":"search","layout":"summary","order":"source","statusInsight":"invented"}',
        'search',
      ),
      isNull,
    );
    expect(
      verifiedStatusExplanation('single_alive', [fixtures.rick]),
      'Rick Sanchez figura como vivo en el catálogo público.',
    );
    expect(verifiedStatusExplanation('single_dead', [fixtures.rick]), isNull);
    expect(
      verifiedStatusExplanation('different', [fixtures.rick, fixtures.morty]),
      isNull,
    );
    final input = CompositionInput.fromPublic('compare', [
      fixtures.rick,
      fixtures.morty,
    ])!;
    expect(input.facts, [
      {'name': 'Rick Sanchez', 'status': 'alive'},
      {'name': 'Morty Smith', 'status': 'alive'},
    ]);
    expect(input.question, isNot(contains('id')));
    expect(input.question, isNot(contains('5512345678')));
    expect(
      CompositionInput.fromPublic('search', [
        fixtures.rick,
      ], statusQuestion: true)!.question,
      contains('estado confirmado'),
    );
  });

  test('status questions keep the name and never impose a status filter', () {
    const interpreter = InterpretCopilot();
    for (final input in [
      '¿Está vivo Morty?',
      'Dime si está vivo Morty',
      '¿Morty está vivo?',
      '¿Cuál es el estado de Morty?',
    ]) {
      final request = interpreter.execute(input, 'dead');
      expect(request.intent, CopilotIntent.searchPublic, reason: input);
      expect(request.name, 'morty', reason: input);
      expect(request.status, isEmpty, reason: input);
      expect(request.statusQuestion, isTrue, reason: input);
    }
    expect(
      interpreter.execute('¿Está vivo 5512345678?', '').intent,
      CopilotIntent.unsupported,
    );
  });

  test('status lookup retains alive, dead and unknown variants', () async {
    final variants = [
      fixtures.morty,
      fixtures.morty.copyWith(id: 3, status: 'Dead'),
      fixtures.morty.copyWith(id: 4, status: 'unknown'),
    ];
    final catalog = StatusCatalog(variants);
    final container = containerFor(catalog);
    final subscription = container.listen(
      copilotControllerProvider(1),
      (_, _) {},
    );
    addTearDown(() {
      subscription.close();
      container.dispose();
    });
    final controller = container.read(copilotControllerProvider(1).notifier);
    controller.setFilter('dead');
    await controller.submit('¿Está vivo Morty?', []);
    final result = container.read(copilotControllerProvider(1));
    expect(catalog.queries, ['morty']);
    expect(catalog.filters, ['']);
    expect(result.matches?.map((c) => c.status), ['Alive', 'Dead', 'unknown']);
    expect(result.message, contains('varias fichas'));
  });

  test(
    'status lookup stays local offline and clear rejects a late response',
    () async {
      final catalog = StatusCatalog([fixtures.morty]);
      final offlineContainer = containerFor(catalog, offline: true);
      final offlineSub = offlineContainer.listen(
        copilotControllerProvider(1),
        (_, _) {},
      );
      addTearDown(() {
        offlineSub.close();
        offlineContainer.dispose();
      });
      await offlineContainer.read(copilotControllerProvider(1).notifier).submit(
        '¿Está vivo Morty?',
        [fixtures.morty.copyWith(status: 'Dead')],
      );
      expect(catalog.queries, isEmpty);
      expect(
        offlineContainer
            .read(copilotControllerProvider(1))
            .matches!
            .single
            .status,
        'Dead',
      );

      final delayed = StatusCatalog([fixtures.morty])
        ..pending = Completer<Either<Failure, CatalogPage>>();
      final container = containerFor(delayed);
      final sub = container.listen(copilotControllerProvider(1), (_, _) {});
      addTearDown(() {
        sub.close();
        container.dispose();
      });
      final controller = container.read(copilotControllerProvider(1).notifier);
      final work = controller.submit('¿Está vivo Morty?', []);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(copilotControllerProvider(1)).loading, isTrue);
      controller.clearResults();
      delayed.pending!.complete(
        Right(CatalogPage(characters: [fixtures.morty], hasNext: false)),
      );
      await work;
      expect(container.read(copilotControllerProvider(1)).matches, isNull);
      expect(container.read(copilotControllerProvider(1)).loading, isFalse);
    },
  );

  testWidgets(
    'clearing results resets the composer but keeps Explorer context',
    (tester) async {
      final container = containerFor(StatusCatalog([fixtures.morty]));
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
                  query: 'Morty',
                  status: '',
                  ready: true,
                  results: const [fixtures.morty],
                ),
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final input = find.widgetWithText(TextField, 'Consulta de investigación');
      await tester.enterText(input, '¿Está vivo Morty?');
      await tester.tap(find.widgetWithText(FilledButton, 'Enviar consulta'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Consulta: '), findsNothing);
      expect(find.text('Limpiar resultados'), findsOneWidget);
      await tester.enterText(input, 'Otra pregunta');
      await tester.pump();
      expect(find.text('Respuesta anterior'), findsOneWidget);
      await tester.tap(find.text('Limpiar resultados'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(find.text('Respuesta anterior'), findsNothing);
      expect(find.text('Limpiar resultados'), findsNothing);
      expect(find.text('Prueba una consulta'), findsOneWidget);
      expect(find.text('Contexto: Explorar'), findsOneWidget);
      expect(find.text('Ver resultados de esta búsqueda'), findsOneWidget);
    },
  );

  testWidgets(
    'result rows distinguish and open matching variants at large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final second = fixtures.morty.copyWith(id: 44, origin: 'Other Earth');
      final opened = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: LocalResultSurface(
                characters: [fixtures.morty, second],
                source: 'Catálogo público',
                onOpen: (character) => opened.add(character.id),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Abrir ficha de'), findsNothing);
      expect(find.textContaining('Other Earth'), findsOneWidget);
      final actions = find.byType(legacy.TextButton);
      expect(actions, findsNWidgets(2));
      await tester.ensureVisible(actions.first);
      await tester.tap(actions.first);
      await tester.ensureVisible(actions.last);
      await tester.tap(actions.last);
      expect(opened, [fixtures.morty.id, second.id]);
      expect(tester.takeException(), isNull);
    },
  );
}
