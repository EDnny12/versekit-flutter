import 'dart:async';
import 'dart:ui' show SemanticsAction;

import 'package:flutter_test/flutter_test.dart';
import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:versekit/features/research/domain/use_cases/research_use_cases.dart';
import 'package:versekit/features/research/presentation/screens/detail_screen.dart';
import 'package:versekit/features/research/presentation/screens/archive_screen.dart';
import 'package:versekit/features/research/presentation/screens/home_screen.dart';
import 'package:versekit/features/research/presentation/screens/profile_screen.dart';
import 'package:versekit/features/research/presentation/widgets/character_portrait.dart';
import 'package:versekit/features/research/presentation/widgets/atlas_map.dart';
import 'package:fpdart/fpdart.dart';
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/features/research/domain/entities/research_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:versekit/app.dart';
import 'package:versekit/main.dart' as startup;
import 'package:versekit/core/widgets/local_notice.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/providers/portrait_provider.dart';
import 'package:versekit/features/research/presentation/providers/copilot_provider.dart';

import 'research_controller_test.dart' as fakes;
import 'intelligence_routing_test.dart' as routing;

import 'package:versekit/features/research/presentation/providers/composition_providers.dart';

import 'package:material_ui/material_ui.dart';
import 'package:versekit/features/research/presentation/screens/login_screen.dart';
import 'package:versekit/features/research/presentation/screens/research_screen.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:versekit/features/research/presentation/screens/copilot_screen.dart';
import 'package:versekit/features/research/presentation/widgets/research_content.dart';
import 'package:versekit/features/research/domain/entities/character.dart';
import 'package:versekit/features/research/domain/entities/intelligence_preferences.dart';

class SavedLocal extends fakes.FakeLocal {
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) async =>
      const Right([
        Dossier(character: fakes.character, savedAt: '2026-01-01T00:00:00Z'),
      ]);
}

class SavedWithGeneration extends fakes.FakeLocal {
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) async =>
      const Right([
        Dossier(
          character: fakes.character,
          savedAt: '2026-01-01T00:00:00Z',
          generation: 1,
        ),
      ]);
}

class ManySavedLocal extends fakes.FakeLocal {
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) async => Right(
    List.generate(
      20,
      (i) => Dossier(
        character: fakes.character.copyWith(id: i + 1, name: 'Person $i'),
        savedAt: '2026-01-01T00:00:00Z',
      ),
    ),
  );
}

class DelayedDetailCatalog extends fakes.FakeCatalog {
  final detail = Completer<Either<Failure, Character>>();
  @override
  Future<Either<Failure, Character>> get(int id) => detail.future;
}

class OneCharacterCatalog extends fakes.FakeCatalog {
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) async => Right(
    CatalogPage(
      characters: List.generate(
        12,
        (i) => fakes.character.copyWith(
          id: i + 1,
          name: i == 0 ? 'Rick' : 'Person $i',
        ),
      ),
      hasNext: false,
    ),
  );
}

class DeepCatalog extends fakes.FakeCatalog {
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) async => Right(
    CatalogPage(
      characters: List.generate(
        80,
        (i) => fakes.character.copyWith(id: i + 1, name: 'Rick $i'),
      ),
      hasNext: false,
    ),
  );
}

class ForcedConnection extends PublicConnection {
  ForcedConnection(this.value);
  final ConnectivityState value;
  @override
  ConnectivityState build() => value;
}

class FilteredExplorerCatalog extends fakes.FakeCatalog {
  int calls = 0;
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) async {
    calls++;
    final values = [
      fakes.character.copyWith(id: 1, name: 'Rick Alive', status: 'Alive'),
      fakes.character.copyWith(id: 2, name: 'Rick Dead', status: 'Dead'),
      fakes.character.copyWith(id: 3, name: 'Morty Alive', status: 'Alive'),
      for (var i = 0; i < 20; i++)
        fakes.character.copyWith(
          id: i + 10,
          name: 'Rick Extra $i',
          status: 'Alive',
        ),
    ];
    return Right(
      CatalogPage(
        characters: values
            .where(
              (c) =>
                  c.name.toLowerCase().contains(query.toLowerCase()) &&
                  (status.isEmpty || c.status.toLowerCase() == status),
            )
            .toList(),
        hasNext: false,
      ),
    );
  }
}

class DualSourceCatalog extends fakes.FakeCatalog {
  final publicCharacter = fakes.character.copyWith(
    id: 1,
    name: 'Public Rick',
    status: 'Dead',
    origin: 'unknown',
    location: '',
    episodes: const ['https://rickandmortyapi.com/api/episode/7'],
  );
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) async => Right(CatalogPage(characters: [publicCharacter], hasNext: false));
  @override
  Future<Either<Failure, Character>> get(int id) async =>
      Right(publicCharacter);
}

class MythCatalog extends fakes.FakeCatalog {
  final character = fakes.character.copyWith(
    species: 'Mythological Creature',
    type: 'Microverse inhabitant',
  );
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) async => Right(CatalogPage(characters: [character], hasNext: false));
  @override
  Future<Either<Failure, Character>> get(int id) async => Right(character);
}

class CountingCatalog extends fakes.PagedCatalog {
  int calls = 0;
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) {
    calls++;
    return super.search(query, status, page);
  }
}

class ScrollCatalog extends fakes.FakeCatalog {
  final requests = <int>[];
  final pendingAppend = Completer<Either<Failure, CatalogPage>>();
  bool failed = false;
  Completer<Either<Failure, CatalogPage>>? pendingRetry;
  @override
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  ) async {
    requests.add(page);
    if (page == 1) {
      return const Right(
        CatalogPage(characters: [fakes.character], hasNext: true),
      );
    }
    if (!failed) {
      failed = true;
      return pendingAppend.future;
    }
    if (pendingRetry != null) return pendingRetry!.future;
    return Right(
      CatalogPage(
        characters: [
          fakes.character,
          fakes.character.copyWith(id: 2, name: 'Morty'),
        ],
        hasNext: false,
      ),
    );
  }
}

Future<void> scrollHomeTo(WidgetTester tester, Finder target) async {
  final page = find.byKey(const ValueKey('atlas-scroll'));
  final scrollable = find
      .descendant(of: page, matching: find.byType(Scrollable))
      .first;
  for (var attempt = 0; attempt < 10 && target.evaluate().isEmpty; attempt++) {
    final before = tester.state<ScrollableState>(scrollable).position.pixels;
    final rect = tester.getRect(scrollable);
    await tester.dragFrom(
      Offset(rect.left + 5, rect.center.dy),
      const Offset(0, -180),
    );
    await tester.pumpAndSettle();
    final after = tester.state<ScrollableState>(scrollable).position.pixels;
    expect(
      after,
      greaterThan(before),
      reason: 'Home should scroll from its outside margin',
    );
  }
  expect(target, findsOneWidget);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('new Copilot from re-saved detail binds current generation', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => SavedWithGeneration(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rick'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Quitar expediente'));
    await tester.tap(find.text('Quitar expediente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar expediente'));
    await tester.pumpAndSettle();
    expect(find.text('Quitar expediente'), findsOneWidget);
    await tester.ensureVisible(find.text('Investigar con Astrolabio'));
    await tester.tap(find.text('Investigar con Astrolabio'));
    await tester.pumpAndSettle();
    expect(find.text('Contexto: Rick'), findsOneWidget);
    expect(
      find.textContaining('Ficha seleccionada · Expediente guardado'),
      findsOneWidget,
    );
    expect(find.text('Abrir ficha'), findsOneWidget);
    await tester.ensureVisible(find.text('Consultar datos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consultar datos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Fuente: Expediente guardado'), findsOneWidget);
    await tester.tap(find.text('¿En qué episodios aparece?'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Episodios · Expediente guardado'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Episodios · Expediente guardado'),
      findsOneWidget,
    );
  });
  for (final deleteFromSubject in [true, false]) {
    testWidgets(
      'deleted archived subject is cleared (nested: $deleteFromSubject)',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => SavedWithGeneration(),
            ),
            catalogRepositoryProvider.overrideWith(
              (ref) => fakes.FakeCatalog(),
            ),
            knownOfflineProvider.overrideWithValue(() async => true),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const VerseKitApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rick'));
        await tester.pumpAndSettle();
        if (deleteFromSubject) {
          await tester.scrollUntilVisible(
            find.text('Investigar con Astrolabio'),
            200,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.tap(find.text('Investigar con Astrolabio'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('¿En qué episodios aparece?'));
          await tester.pumpAndSettle();
          final field = find.widgetWithText(
            TextField,
            'Consulta de investigación',
          );
          await tester.scrollUntilVisible(
            field,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.enterText(field, 'Borrador');
          await tester.scrollUntilVisible(
            find.text('Abrir ficha'),
            -200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(find.text('Abrir ficha'));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(find.text('Quitar expediente'));
        await tester.tap(find.text('Quitar expediente'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Quitar').last);
        await tester.pumpAndSettle();
        if (deleteFromSubject) {
          await tester.tap(find.byTooltip('Atrás'));
        } else {
          await tester.ensureVisible(find.text('Investigar con Astrolabio'));
          await tester.tap(find.text('Investigar con Astrolabio'));
        }
        await tester.pumpAndSettle();
        expect(find.text('Contexto: Rick'), findsNothing);
        expect(find.text('Abrir ficha'), findsNothing);
        expect(find.text('Consultar datos'), findsNothing);
        expect(find.text('¿En qué episodios aparece?'), findsNothing);
        expect(
          find.textContaining('Episodios · Expediente guardado'),
          findsNothing,
        );
        if (deleteFromSubject) {
          final field = find.widgetWithText(
            TextField,
            'Consulta de investigación',
          );
          expect(tester.widget<TextField>(field).controller!.text, 'Borrador');
          expect(tester.testTextInput.isVisible, isFalse);
          await container
              .read(researchControllerProvider.notifier)
              .toggleDossier(1, fakes.character, false);
          await tester.pumpAndSettle();
          expect(find.text('Contexto: Rick'), findsNothing);
          expect(find.text('Abrir ficha'), findsNothing);
        }
      },
    );
  }

  testWidgets('public subject remains public after same-ID saved removal', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => SavedWithGeneration(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => DualSourceCatalog()),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Public Rick'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Quitar expediente'));
    await tester.tap(find.text('Quitar expediente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Investigar con Astrolabio'));
    await tester.tap(find.text('Investigar con Astrolabio'));
    await tester.pumpAndSettle();
    expect(find.text('Contexto: Public Rick'), findsOneWidget);
    expect(
      find.textContaining('Ficha seleccionada · Catálogo público'),
      findsOneWidget,
    );
    await tester.tap(find.text('¿En qué episodios aparece?'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Episodios · Catálogo público'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Episodios · Catálogo público'), findsOneWidget);
  });
  testWidgets('catalog species and saved semantics follow the real app flow', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => MythCatalog()),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    expect(find.text('Con vida · Criatura mitológica'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Expediente guardado')), findsNothing);
    await tester.tap(find.text('Rick').last);
    await tester.pumpAndSettle();
    expect(find.text('Con vida · Criatura mitológica'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ver ficha completa'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Ver ficha completa'));
    await tester.pumpAndSettle();
    expect(find.text('Habitante del microverso'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Guardar expediente'),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Guardar expediente'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Rick').last).label,
      contains('Expediente guardado'),
    );
    expect(
      tester
          .getSemantics(find.text('Rick').last)
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    await tester.tap(find.text('Archivo').last);
    await tester.pumpAndSettle();
    expect(find.text('Con vida · Criatura mitológica'), findsOneWidget);
    await tester.tap(find.byTooltip('Abrir Astrolabio'));
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextField, 'Consulta de investigación');
    await tester.enterText(field, 'Rick');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Rick').last,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rick').last, findsOneWidget);
    semantics.dispose();
  });

  for (final type in ["Rick's Toxic Side", 'Arbitrary proper name']) {
    testWidgets('detail type presentation preserves source for $type', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          ],
          child: MaterialApp(
            home: DetailScreen(
              character: fakes.character.copyWith(type: type),
              profileId: 1,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ver ficha completa'));
      await tester.tap(find.text('Ver ficha completa'));
      await tester.pumpAndSettle();
      expect(
        find.text(type == "Rick's Toxic Side" ? 'Lado tóxico de Rick' : type),
        findsOneWidget,
      );
      expect(
        find.text(
          type == "Rick's Toxic Side" ? 'Tipo' : 'Tipo (texto original)',
        ),
        findsOneWidget,
      );
    });
  }
  testWidgets('mode sheet exposes effective and changed selections', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final local = routing.PreferenceLocal()
      ..value = const IntelligencePreferences(mode: IntelligenceMode.local);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
          cloudConfiguredProvider.overrideWithValue(false),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cómo responde Astrolabio'));
    await tester.pumpAndSettle();
    expect(find.text('En el dispositivo'), findsNothing);
    expect(
      tester
          .getSemantics(find.text('Respuestas básicas').last)
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isTrue,
    );
    await tester.tap(find.text('En la nube'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.text('En la nube').last)
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isTrue,
    );
    expect(
      tester
          .getSemantics(find.text('Respuestas básicas').last)
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isFalse,
    );
    semantics.dispose();
  });
  test('catalog presentation translates known values and preserves names', () {
    expect(displaySpecies('Mythological Creature'), 'Criatura mitológica');
    expect(displaySpecies('Disease'), 'Enfermedad');
    expect(displaySpecies('Animal'), 'Animal');
    expect(displaySpecies('Robot'), 'Robot');
    expect(displaySpecies('Cronenberg'), 'Cronenberg');
    expect(displaySpecies('Poopybutthole'), 'Poopybutthole');
    expect(
      translatedCatalogType('Microverse inhabitant'),
      'Habitante del microverso',
    );
    expect(translatedCatalogType("Rick's Toxic Side"), 'Lado tóxico de Rick');
    expect(translatedCatalogType('unknown'), 'Desconocido');
    expect(translatedCatalogType('Arbitrary proper name'), isNull);
  });

  testWidgets('filter and saved row expose their actual state', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => DualSourceCatalog()),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('Expediente guardado')),
      findsOneWidget,
    );
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.text('Todos'))
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isTrue,
    );
    expect(
      tester
          .getSemantics(find.text('Con vida').last)
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isFalse,
    );
    await tester.tap(find.text('Con vida').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.text('Con vida').last)
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isTrue,
    );
    expect(
      tester
          .getSemantics(find.text('Todos'))
          .flagsCollection
          .isSelected
          .toBoolOrNull(),
      isFalse,
    );
    semantics.dispose();
  });
  testWidgets(
    'framework navigation semantics use Spanish on an English device',
    (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
            catalogRepositoryProvider.overrideWith(
              (ref) => fakes.FakeCatalog(),
            ),
            knownOfflineProvider.overrideWithValue(() async => true),
          ],
          child: const VerseKitApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp('Pestaña 1 de 3')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Pestaña 2 de 3')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Pestaña 3 de 3')), findsOneWidget);
      await tester.tap(find.text('Rick'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Atrás'), findsOneWidget);
      expect(find.bySemanticsLabel('Atrás'), findsOneWidget);
      semantics.dispose();
    },
  );
  testWidgets(
    'scroll appends once, preserves results on failure, retries and stops at end',
    (tester) async {
      final catalog = ScrollCatalog();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fakes.FakeLocal(),
            ),
            catalogRepositoryProvider.overrideWith((ref) => catalog),
          ],
          child: const VerseKitApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explorar').last);
      await tester.pumpAndSettle();
      final scroll = find.byKey(const ValueKey('explore-scroll'));
      await tester.drag(scroll, const Offset(0, -350));
      await tester.pump();
      await tester.drag(scroll, const Offset(0, -350));
      await tester.pump();
      expect(catalog.requests, [1, 2]);
      expect(find.bySemanticsLabel('Cargando más personajes'), findsOneWidget);
      catalog.pendingAppend.complete(const Left(Failure(FailureCode.network)));
      await tester.pumpAndSettle();
      expect(find.text('Rick'), findsOneWidget);
      expect(find.text('Reintentar siguiente página'), findsOneWidget);
      await tester.tap(find.text('Reintentar siguiente página'));
      await tester.pumpAndSettle();
      expect(catalog.requests, [1, 2, 2]);
      expect(find.text('Morty'), findsOneWidget);
      await tester.drag(scroll, const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(catalog.requests, [1, 2, 2]);
      expect(find.text('Cargar más'), findsNothing);
    },
  );

  for (final highContrast in [false, true]) {
    testWidgets('iOS trailing results and retry clear tabs ($highContrast)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final catalog = ScrollCatalog();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fakes.FakeLocal(),
            ),
            catalogRepositoryProvider.overrideWith((ref) => catalog),
          ],
          child: MaterialApp(
            theme: ThemeData(platform: TargetPlatform.iOS),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: 59, bottom: 34),
                highContrast: highContrast,
              ),
              child: child!,
            ),
            home: const ResearchApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tapAt(
        tester.getCenter(find.byIcon(Icons.travel_explore).last),
      );
      await tester.pumpAndSettle();
      final scroll = find.byKey(const ValueKey('explore-scroll'));
      await tester.drag(scroll, const Offset(0, -600));
      await tester.pump();
      await tester.drag(scroll, const Offset(0, -600));
      await tester.pump();
      expect(catalog.requests, [1, 2]);
      catalog.pendingAppend.complete(const Left(Failure(FailureCode.network)));
      await tester.pumpAndSettle();
      final controller = tester.widget<CustomScrollView>(scroll).controller!;
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      final bar = highContrast
          ? find.byType(CupertinoTabBar)
          : find.byType(GlassTabBar);
      final retry = find.text('Reintentar siguiente página');
      expect(
        tester.getBottomLeft(retry).dy,
        lessThan(tester.getTopLeft(bar).dy),
      );
      catalog.pendingRetry = Completer();
      await tester.tap(retry);
      await tester.pump();
      await tester.drag(scroll, const Offset(0, -300));
      await tester.pump();
      expect(catalog.requests, [1, 2, 2]);
      catalog.pendingRetry!.complete(
        Right(
          CatalogPage(
            characters: [
              fakes.character,
              fakes.character.copyWith(id: 2, name: 'Morty'),
            ],
            hasNext: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.text('Morty')).dy,
        lessThan(tester.getTopLeft(bar).dy),
      );
      await tester.tap(find.text('Morty'));
      await tester.pumpAndSettle();
      expect(find.text('Ficha de investigación'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('glass startup follows dark Material theme on light system', (
    tester,
  ) async {
    Brightness? resolved;
    await tester.pumpWidget(
      startup.wrapIosGlass(
        MaterialApp(
          theme: ThemeData.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(platformBrightness: Brightness.light),
            child: Builder(
              builder: (context) {
                resolved = GlassTheme.brightnessOf(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    expect(resolved, Brightness.dark);
  });

  testWidgets('iOS high contrast uses accessible Cupertino navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(highContrast: true, disableAnimations: true),
              child: const ResearchApp(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GlassScaffold), findsOneWidget);
    expect(find.byType(CupertinoTabBar), findsOneWidget);
    expect(
      tester
          .widget<CupertinoTabBar>(find.byType(CupertinoTabBar))
          .backgroundColor!
          .a,
      1,
    );
    expect(
      find.descendant(
        of: find.byType(CupertinoTabBar),
        matching: find.byType(BackdropFilter),
      ),
      findsNothing,
    );
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-scroll')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS reduce transparency uses opaque unfiltered tab bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: const GlassAccessibilityScope(
            reduceTransparency: true,
            child: ResearchApp(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final tab = find.byType(CupertinoTabBar);
    expect(tab, findsOneWidget);
    expect(tester.widget<CupertinoTabBar>(tab).backgroundColor!.a, 1);
    expect(
      find.descendant(of: tab, matching: find.byType(BackdropFilter)),
      findsNothing,
    );
  });

  testWidgets('portrait retry exposes pending and failure', (tester) async {
    final pending = Completer<bool>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => SavedWithGeneration(),
          ),
          portraitDownloadsProvider.overrideWithValue((key) => pending.future),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: const MaterialApp(
          home: DetailScreen(character: fakes.character, profileId: 1),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Guardar retrato'));
    await tester.tap(find.text('Guardar retrato'));
    await tester.pump();
    expect(find.text('Guardando retrato…'), findsOneWidget);
    pending.complete(false);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No se pudo guardar el retrato'),
      findsOneWidget,
    );
    expect(find.text('Guardar retrato'), findsOneWidget);
  });

  testWidgets('atlas nodes have distinct actionable semantic bounds', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: AtlasMap(
              characters: [
                fakes.character,
                fakes.character.copyWith(id: 2, name: 'Morty'),
              ],
              onOpen: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final first = tester.getSemantics(
      find.bySemanticsLabel(RegExp('Abrir Rick,')),
    );
    final second = tester.getSemantics(
      find.bySemanticsLabel(RegExp('Abrir Morty,')),
    );
    expect(first.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    expect(second.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    expect(first.id, isNot(second.id));
    expect(first.rect.width, lessThan(150));
    expect(second.rect.width, lessThan(150));
    expect(
      first.transform?.getTranslation(),
      isNot(second.transform?.getTranslation()),
    );
    semantics.dispose();
  });

  testWidgets('atlas button zoom composes with gestures and resets pan', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: AtlasMap(characters: const [fakes.character], onOpen: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    final transform = viewer.transformationController!;
    final initial = transform.value.clone();
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.byTooltip('Alejar'));
      await tester.pump();
    }
    expect(transform.value.storage[0], closeTo(.7, .001));
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.byTooltip('Acercar'));
      await tester.pump();
    }
    expect(transform.value.storage[0], closeTo(2.5, .001));
    await tester.drag(find.byType(InteractiveViewer), const Offset(30, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Alejar'));
    await tester.pump();
    expect(transform.value.storage[0], closeTo(2, .001));
    await tester.tap(find.byTooltip('Centrar atlas'));
    await tester.pump();
    expect(transform.value.storage, orderedEquals(initial.storage));
  });

  testWidgets('pinch and buttons share uniform scale and clamps', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: AtlasMap(characters: const [fakes.character], onOpen: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final controller = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    final initial = controller.value.clone();
    Future<void> pinch(double from, double to) async {
      final center = tester.getCenter(find.byType(InteractiveViewer));
      final a = await tester.startGesture(
        center + Offset(-from, 0),
        pointer: 1,
      );
      final b = await tester.startGesture(center + Offset(from, 0), pointer: 2);
      await tester.pump();
      await a.moveTo(center + Offset(-to, 0));
      await b.moveTo(center + Offset(to, 0));
      await tester.pump();
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
    }

    void uniform() {
      expect(
        controller.value.storage[0],
        closeTo(controller.value.storage[5], .001),
      );
      expect(
        controller.value.storage[0],
        closeTo(controller.value.storage[10], .001),
      );
      expect(controller.value.storage[15], 1);
    }

    await tester.tap(find.byTooltip('Alejar'));
    await tester.pump();
    await pinch(50, 100);
    expect(controller.value.storage[0], greaterThan(.8));
    uniform();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byTooltip('Alejar'));
      await tester.pump();
    }
    await pinch(100, 30);
    expect(controller.value.storage[0], closeTo(.7, .001));
    uniform();
    await tester.tap(find.byTooltip('Centrar atlas'));
    await tester.pump();
    await pinch(100, 50);
    expect(controller.value.storage[0], closeTo(.7, .001));
    await tester.tap(find.byTooltip('Acercar'));
    await tester.pump();
    await pinch(50, 100);
    expect(controller.value.storage[0], greaterThan(.875));
    uniform();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byTooltip('Acercar'));
      await tester.pump();
    }
    await pinch(40, 100);
    expect(controller.value.storage[0], closeTo(2.5, .001));
    uniform();
    await tester.drag(find.byType(InteractiveViewer), const Offset(25, 15));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Centrar atlas'));
    await tester.pump();
    expect(controller.value.storage, orderedEquals(initial.storage));
  });

  for (final textScale in [1.0, 1.5, 1.7, 2.0]) {
    for (final geometry
        in textScale == 1.0
            ? [(390.0, 5), (390.0, 7), (600.0, 6), (600.0, 7)]
            : textScale == 2.0
            ? [(390.0, 5), (390.0, 7), (278.0, 1), (278.0, 2)]
            : [(390.0, 3), (390.0, 4), (348.0, 3), (348.0, 4)]) {
      final (width, outerSlot) = geometry;
      testWidgets(
        'atlas frames remaining slot $outerSlot at $width and $textScale',
        (tester) async {
          tester.view.physicalSize = Size(width, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final characters = List.generate(
            6,
            (i) => fakes.character.copyWith(id: i + 1, name: 'Node $i'),
          );
          final otherSlots = List.generate(
            10,
            (i) => i,
          ).where((i) => i != outerSlot).take(5).toList();
          final slots = {
            for (var i = 0; i < 5; i++) i + 1: otherSlots[i],
            6: outerSlot,
          };
          final opened = <int>[];
          Widget page(List<Character> items) => ProviderScope(
            overrides: [
              localRepositoryProvider.overrideWith(
                (ref) async => fakes.FakeLocal(),
              ),
              knownOfflineProvider.overrideWithValue(() async => true),
            ],
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
              home: Scaffold(
                body: AtlasMap(
                  characters: items,
                  slots: slots,
                  onOpen: (c) => opened.add(c.id),
                ),
              ),
            ),
          );
          final node = find.bySemanticsLabel(RegExp('Abrir Node 5,'));
          Positioned position() => tester.widget<Positioned>(
            find.ancestor(of: node, matching: find.byType(Positioned)).first,
          );
          void visiblePortrait() {
            final portrait = find.descendant(
              of: node,
              matching: find.byType(CharacterPortrait),
            );
            final rect = tester.getRect(portrait);
            final viewport = tester.getRect(find.byType(InteractiveViewer));
            expect(rect.left, greaterThanOrEqualTo(viewport.left));
            expect(rect.top, greaterThanOrEqualTo(viewport.top));
            expect(rect.right, lessThanOrEqualTo(viewport.right));
            expect(rect.bottom, lessThanOrEqualTo(viewport.bottom));
            expect(portrait.hitTestable(), findsOneWidget);
            final fullNode = tester.getRect(node);
            expect(fullNode.left, greaterThanOrEqualTo(viewport.left));
            expect(fullNode.top, greaterThanOrEqualTo(viewport.top));
            expect(fullNode.right, lessThanOrEqualTo(viewport.right));
            expect(fullNode.bottom, lessThanOrEqualTo(viewport.bottom));
            expect(
              find.descendant(
                of: node,
                matching: find.text('Retrato pendiente'),
              ),
              findsOneWidget,
            );
            expect(
              find.descendant(of: node, matching: find.text('Node 5')),
              findsOneWidget,
            );
          }

          await tester.pumpWidget(page(characters));
          await tester.pumpAndSettle();
          final left = position().left;
          final top = position().top;
          await tester.pumpWidget(page([characters.last]));
          await tester.pumpAndSettle();
          expect(position().left, left);
          expect(position().top, top);
          expect(node.hitTestable(), findsOneWidget);
          visiblePortrait();
          await tester.tap(node);
          expect(opened, [6]);
          await tester.tap(find.byTooltip('Centrar atlas'));
          await tester.pumpAndSettle();
          expect(node.hitTestable(), findsOneWidget);
          visiblePortrait();
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(page([characters.last]));
          await tester.pumpAndSettle();
          expect(position().left, left);
          expect(position().top, top);
          expect(node.hitTestable(), findsOneWidget);
          visiblePortrait();
          await tester.tap(node);
          expect(opened, [6, 6]);
        },
      );
    }
    testWidgets(
      'atlas slots stay fixed and outer nodes remain reachable at $textScale',
      (tester) async {
        final opened = <int>[];
        final characters = List.generate(
          10,
          (i) => fakes.character.copyWith(id: 100 - i, name: 'Node $i'),
        );
        Widget page(List<Character> items) => ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fakes.FakeLocal(),
            ),
            knownOfflineProvider.overrideWithValue(() async => true),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: Scaffold(
              body: AtlasMap(
                characters: items,
                slots: {
                  for (var i = 0; i < characters.length; i++)
                    characters[i].id: i,
                },
                onOpen: (c) => opened.add(c.id),
              ),
            ),
          ),
        );
        Finder node(int i) => find.bySemanticsLabel(RegExp('Abrir Node $i,'));
        await tester.pumpWidget(page(characters.take(2).toList()));
        await tester.pumpAndSettle();
        final a = tester.getCenter(node(0)), b = tester.getCenter(node(1));
        await tester.pumpWidget(page(characters));
        await tester.pumpAndSettle();
        expect(tester.getCenter(node(0)), a);
        expect(tester.getCenter(node(1)), b);
        final rects = [for (var i = 0; i < 10; i++) tester.getRect(node(i))];
        if (textScale == 1) {
          final viewport = tester.getRect(find.byType(InteractiveViewer));
          for (var i = 0; i < 3; i++) {
            expect(
              viewport.contains(rects[i].topLeft),
              isTrue,
              reason: 'node $i top',
            );
            expect(
              viewport.contains(rects[i].bottomRight),
              isTrue,
              reason: 'node $i bottom',
            );
          }
        }
        for (var i = 0; i < rects.length; i++) {
          for (var j = i + 1; j < rects.length; j++) {
            expect(
              rects[i].overlaps(rects[j]),
              isFalse,
              reason: '$i overlaps $j',
            );
          }
        }
        await tester.drag(
          find.byType(InteractiveViewer),
          Offset(0, 300 * (1 + (textScale - 1) * .24)),
        );
        await tester.pumpAndSettle();
        await tester.tap(node(5));
        await tester.pump();
        expect(opened, contains(characters[5].id));
        await tester.tap(find.byTooltip('Centrar atlas'));
        await tester.pump();
        await tester.pumpWidget(
          page(characters.where((c) => c.id != characters[2].id).toList()),
        );
        await tester.pumpAndSettle();
        expect(tester.getCenter(node(0)), a);
        expect(tester.getCenter(node(1)), b);
      },
    );
  }

  testWidgets(
    'embedded Home map pans both axes, pinches and leaves outside scroll usable',
    (tester) async {
      tester.view.physicalSize = const Size(390, 620);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final opened = <int>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => ManySavedLocal(),
            ),
            publicConnectionProvider.overrideWith(
              () => ForcedConnection(ConnectivityState.offline),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: HomeScreen(
                onContinue: () {},
                onNavigate: (_) {},
                onOpen: (c) => opened.add(c.id),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final viewer = find.byType(InteractiveViewer);
      final controller = tester
          .widget<InteractiveViewer>(viewer)
          .transformationController!;
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('atlas-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      Future<void> gradual(Offset start, Offset delta) async {
        final gesture = await tester.startGesture(start);
        for (var step = 1; step <= 12; step++) {
          await gesture.moveTo(start + delta * (step / 12));
          if (step >= 4) await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();
      }

      final center = tester.getCenter(viewer);
      final y = controller.value.storage[13],
          initialPage = scroll.position.pixels;
      await gradual(center, const Offset(0, 130));
      expect(controller.value.storage[13], greaterThan(y + 50));
      expect(scroll.position.pixels, initialPage);
      final x = controller.value.storage[12];
      await gradual(center, const Offset(100, 0));
      expect(controller.value.storage[12], greaterThan(x + 40));
      expect(scroll.position.pixels, initialPage);
      final a = await tester.startGesture(
        center + const Offset(-40, 0),
        pointer: 11,
      );
      final b = await tester.startGesture(
        center + const Offset(40, 0),
        pointer: 12,
      );
      await tester.pump(const Duration(milliseconds: 16));
      for (var step = 1; step <= 6; step++) {
        await a.moveTo(center + Offset(-40 - step * 8, 0));
        await b.moveTo(center + Offset(40 + step * 8, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      expect(controller.value.storage[0], greaterThan(1));
      expect(
        controller.value.storage[0],
        closeTo(controller.value.storage[10], .001),
      );
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.byTooltip('Acercar'));
        await tester.pump();
      }
      expect(controller.value.storage[0], closeTo(2.5, .001));
      for (var i = 0; i < 12; i++) {
        await tester.tap(find.byTooltip('Alejar'));
        await tester.pump();
      }
      expect(controller.value.storage[0], closeTo(.7, .001));
      await tester.tap(find.byTooltip('Centrar atlas'));
      await tester.pump();
      await gradual(center, const Offset(0, 300));
      await tester.tap(find.text('Person 5'));
      await tester.pump();
      expect(opened, contains(6));
      await tester.tap(find.byTooltip('Centrar atlas'));
      await tester.pump();
      await gradual(center, const Offset(-100, -230));
      await tester.tap(find.text('Person 8'));
      await tester.pump();
      expect(opened, contains(9));
      final cancelled = await tester.startGesture(center);
      await tester.pump();
      await cancelled.cancel();
      await tester.pumpAndSettle();
      await gradual(const Offset(100, 55), const Offset(0, -120));
      expect(scroll.position.pixels, greaterThan(initialPage));
    },
  );

  testWidgets(
    'empty Home canvas lets a vertical swipe reach the Explore action',
    (tester) async {
      tester.view.physicalSize = const Size(390, 520);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var destination = -1;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fakes.FakeLocal(),
            ),
            publicConnectionProvider.overrideWith(
              () => ForcedConnection(ConnectivityState.offline),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: HomeScreen(
                onContinue: () {},
                onNavigate: (value) => destination = value,
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('atlas-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      final start = tester.getCenter(find.byType(InteractiveViewer));
      final gesture = await tester.startGesture(start);
      for (var step = 1; step <= 12; step++) {
        await gesture.moveTo(start + Offset(0, -step * 15));
        if (step >= 4) await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, greaterThan(0));
      final action = find.text('Explorar personajes');
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      expect(action, findsOneWidget);
      expect(tester.getRect(action).bottom, lessThanOrEqualTo(520));
      await tester.tap(action);
      await tester.pump();
      expect(destination, 1);
    },
  );

  testWidgets('atlas opens a saved node and keeps the map after return', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rick'), findsOneWidget);
    expect(find.byTooltip('Centrar atlas'), findsOneWidget);
    await tester.tap(find.text('Rick'));
    await tester.pumpAndSettle();
    expect(find.text('Ficha de investigación'), findsOneWidget);
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Rick'), findsOneWidget);
  });

  testWidgets('atlas bounds nodes and exposes all saved records', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => ManySavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Person 0'), findsOneWidget);
    expect(find.text('Person 16'), findsNothing);
    await scrollHomeTo(tester, find.text('Se muestran 10 de 20'));
    expect(find.text('Se muestran 10 de 20'), findsOneWidget);
    await scrollHomeTo(tester, find.text('Ver todos en Archivo (20)'));
    await tester.tap(find.text('Ver todos en Archivo (20)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('20 fichas guardadas'), findsOneWidget);
  });

  testWidgets(
    'Explorer context exposes only current filtered results and preserves search',
    (tester) async {
      final catalog = FilteredExplorerCatalog();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
          knownOfflineProvider.overrideWithValue(() async => true),
          publicConnectionProvider.overrideWith(
            () => ForcedConnection(ConnectivityState.offline),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const VerseKitApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explorar').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Rick');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Filtros'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Con vida').last);
      await tester.pumpAndSettle();
      expect(find.text('Rick Alive'), findsOneWidget);
      expect(find.text('Rick Dead'), findsNothing);
      final scroll = tester
          .widget<CustomScrollView>(
            find.byKey(const ValueKey('explore-scroll')),
          )
          .controller!;
      scroll.jumpTo(150);
      await tester.pumpAndSettle();
      final before = scroll.offset;
      expect(before, greaterThan(0));
      await tester.tap(find.byTooltip('Abrir Astrolabio'));
      await tester.pumpAndSettle();
      expect(find.text('Contexto: Explorar'), findsOneWidget);
      expect(
        find.textContaining('Búsqueda: Rick · Estado: Con vida'),
        findsOneWidget,
      );
      final calls = catalog.calls;
      await tester.tap(find.text('Ver resultados de esta búsqueda'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Abrir ficha de Rick Alive'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Rick Dead'), findsNothing);
      expect(catalog.calls, calls);
      await tester.ensureVisible(find.textContaining('Abrir ficha de ').last);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Abrir ficha de ').last);
      await tester.pumpAndSettle();
      expect(find.text('Ficha de investigación'), findsOneWidget);
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byTooltip('Quitar contexto'),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Quitar contexto'));
      await tester.pumpAndSettle();
      expect(find.text('Ver resultados de esta búsqueda'), findsNothing);
      expect(find.text('Rick Alive'), findsNothing);
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(container.read(researchControllerProvider).value!.query, 'Rick');
      expect(container.read(researchControllerProvider).value!.status, 'alive');
      expect(scroll.offset, before);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
        isFalse,
      );
      expect(tester.testTextInput.isVisible, isFalse);
    },
  );

  testWidgets(
    'filter-only Explorer context presents matching visible results',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fakes.FakeLocal(),
            ),
            catalogRepositoryProvider.overrideWith(
              (ref) => FilteredExplorerCatalog(),
            ),
            knownOfflineProvider.overrideWithValue(() async => true),
            publicConnectionProvider.overrideWith(
              () => ForcedConnection(ConnectivityState.offline),
            ),
          ],
          child: const VerseKitApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explorar').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Filtros'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Con vida').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Abrir Astrolabio'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Búsqueda: Todos los nombres · Estado: Con vida'),
        findsOneWidget,
      );
      await tester.tap(find.text('Ver resultados de esta búsqueda'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Morty Alive'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Rick Dead'), findsNothing);
    },
  );

  testWidgets('empty Explorer context reports no results and can be removed', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: CopilotScreen(
              profileId: 1,
              characters: const [],
              onOpen: (_) {},
              contextLabel: 'Explorar',
              explorer: ExplorerContext(
                query: '',
                status: '',
                ready: true,
                results: const [],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver resultados de esta búsqueda'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No hay resultados en esta búsqueda.'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No hay resultados en esta búsqueda.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byTooltip('Quitar contexto'),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Quitar contexto'));
    await tester.pumpAndSettle();
    expect(find.text('Ver resultados de esta búsqueda'), findsNothing);
    expect(find.text('No hay resultados en esta búsqueda.'), findsNothing);
  });

  testWidgets('iOS header keeps title and actions distinct at large text', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const GlassAccessibilityScope(
            reduceTransparency: true,
            child: ResearchApp(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('VerseKit'), findsOneWidget);
    expect(find.bySemanticsLabel('VerseKit'), findsOneWidget);
    final title = tester.getRect(find.text('VerseKit'));
    for (final tooltip in ['Buscar personajes', 'Abrir Astrolabio', 'Perfil']) {
      final rect = tester.getRect(find.byTooltip(tooltip));
      expect(rect.width, greaterThanOrEqualTo(44));
      expect(rect.height, greaterThanOrEqualTo(44));
      expect(title.overlaps(rect), isFalse);
    }
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets(
    'iOS Profile and Astrolabio routes work at 320 and 200 percent with keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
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
            knownOfflineProvider.overrideWithValue(() async => true),
          ],
          child: MaterialApp(
            theme: ThemeData(platform: TargetPlatform.iOS),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const GlassAccessibilityScope(
              reduceTransparency: true,
              child: ResearchApp(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Perfil'));
      await tester.pumpAndSettle();
      expect(find.text('Perfil'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Cambiar de investigador'),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Abrir Astrolabio'));
      await tester.pumpAndSettle();
      final field = find.widgetWithText(TextField, 'Consulta de investigación');
      await tester.scrollUntilVisible(
        field,
        140,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.enterText(field, 'Rick');
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Enviar consulta'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Enviar consulta')).bottom,
        lessThanOrEqualTo(420),
      );
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(find.text('VerseKit'), findsOneWidget);
    },
  );

  testWidgets('header search focuses and retains the query across tabs', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => OneCharacterCatalog(),
          ),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Buscar personajes'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isTrue,
    );
    await tester.enterText(find.byType(TextField), 'Rick');
    await tester.tap(find.text('Atlas').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Rick',
    );
    expect(find.byTooltip('Limpiar búsqueda'), findsOneWidget);
  });

  testWidgets(
    'header search reveals detached Explorer field without changing criteria',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => DeepCatalog()),
          publicConnectionProvider.overrideWith(
            () => ForcedConnection(ConnectivityState.offline),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const VerseKitApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explorar').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Rick');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Filtros'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Con vida').last);
      await tester.pumpAndSettle();
      final scroll = tester
          .widget<CustomScrollView>(
            find.byKey(const ValueKey('explore-scroll')),
          )
          .controller!;
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('search-1')), findsNothing);
      final deepOffset = scroll.offset;
      await tester.tap(find.text('Rick 79'));
      await tester.pumpAndSettle();
      expect(find.text('Ficha de investigación'), findsOneWidget);
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(scroll.offset, deepOffset);
      expect(find.byKey(const ValueKey('search-1')), findsNothing);
      await tester.tap(find.text('Atlas').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explorar').last);
      await tester.pumpAndSettle();
      expect(scroll.offset, deepOffset);
      expect(find.byKey(const ValueKey('search-1')), findsNothing);
      await tester.tap(find.text('Atlas').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Buscar personajes'));
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.focusNode!.hasFocus, isTrue);
      expect(field.controller!.text, 'Rick');
      expect(scroll.offset, 0);
      expect(find.text('Estado: Con vida'), findsOneWidget);
      expect(container.read(researchControllerProvider).value!.status, 'alive');
    },
  );

  for (final connection in [
    ConnectivityState.confirmed,
    ConnectivityState.offline,
  ]) {
    testWidgets('unsaved last viewed portrait uses its ID when $connection', (
      tester,
    ) async {
      final local = fakes.FakeLocal()
        ..active = fakes.profile.copyWith(lastId: 42, lastName: 'Unsaved Rick');
      var continued = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => local),
            publicConnectionProvider.overrideWith(
              () => ForcedConnection(connection),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: HomeScreen(
                onContinue: () => continued = true,
                onNavigate: (_) {},
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await scrollHomeTo(tester, find.text('Unsaved Rick'));
      await tester.pump();
      final portrait = tester.widget<CharacterPortrait>(
        find.byType(CharacterPortrait),
      );
      expect(portrait.characterId, 42);
      if (connection == ConnectivityState.confirmed) {
        final image = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        expect(
          image.imageUrl,
          'https://rickandmortyapi.com/api/character/avatar/42.jpeg',
        );
      } else {
        expect(find.byType(CachedNetworkImage), findsNothing);
        expect(find.byIcon(Icons.person_outline), findsOneWidget);
      }
      await tester.tap(find.text('Unsaved Rick'));
      expect(continued, isTrue);
    });
  }

  testWidgets(
    'legacy last viewed ID keeps the fallback and offline placeholder',
    (tester) async {
      final local = fakes.FakeLocal()
        ..active = fakes.profile.copyWith(lastId: 77);
      var continued = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => local),
            publicConnectionProvider.overrideWith(
              () => ForcedConnection(ConnectivityState.offline),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: HomeScreen(
                onContinue: () => continued = true,
                onNavigate: (_) {},
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await scrollHomeTo(tester, find.text('Continuar última ficha'));
      expect(
        tester
            .widget<CharacterPortrait>(find.byType(CharacterPortrait))
            .characterId,
        77,
      );
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      await tester.tap(find.text('Continuar última ficha'));
      expect(continued, isTrue);
    },
  );

  testWidgets('filter sheet remains scrollable with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var selected = '';
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: StatusFilter(value: '', onChanged: (value) => selected = value),
        ),
      ),
    );
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Desconocido'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Desconocido'));
    await tester.pumpAndSettle();
    expect(selected, 'unknown');
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS standard shell exposes glass tabs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: const ResearchApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GlassScaffold), findsOneWidget);
    expect(find.byType(GlassTabBar), findsOneWidget);
    final labels = tester
        .widgetList<RichText>(
          find.descendant(
            of: find.byType(GlassTabBar),
            matching: find.byType(RichText),
          ),
        )
        .where((text) => text.text.toPlainText().isNotEmpty)
        .toList();
    expect(labels, isNotEmpty);
    for (final label in labels) {
      expect(
        label.text.style?.decoration?.contains(TextDecoration.underline) ??
            false,
        isFalse,
      );
    }
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Cómo responde Astrolabio'), findsOneWidget);
    await tester.tap(find.text('Cómo responde Astrolabio'));
    await tester.pumpAndSettle();
    expect(find.text('En el dispositivo'), findsNothing);

    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS inset shell underlaps scrolling and detail back works', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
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
            (ref) => OneCharacterCatalog(),
          ),
        ],
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: const EdgeInsets.only(top: 59, bottom: 34),
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: const ResearchApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byTooltip('Perfil')).dy,
      greaterThanOrEqualTo(59),
    );
    expect(find.byType(GlassTabBar), findsOneWidget);
    await tester.tapAt(
      tester.getCenter(find.byIcon(Icons.travel_explore).last),
    );
    await tester.pumpAndSettle();
    final scroll = find.byKey(const ValueKey('explore-scroll'));
    final first = find.text('VERSE EXPLORER');
    expect(tester.getTopLeft(first).dy, greaterThan(100));
    final controller = tester.widget<CustomScrollView>(scroll).controller!;
    controller.jumpTo(90);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(first).dy, lessThan(100));
    await tester.scrollUntilVisible(
      find.text('Rick'),
      250,
      scrollable: find
          .descendant(of: scroll, matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(find.text('Rick'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Ficha de investigación')).dy,
      greaterThanOrEqualTo(59),
    );
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-scroll')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android navigation uses safe available width consistently', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(820, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget app(double inset) => ProviderScope(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => fakes.FakeLocal()),
        catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
      ],
      child: MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(padding: EdgeInsets.only(left: inset)),
          child: child!,
        ),
        home: const ResearchApp(),
      ),
    );
    await tester.pumpWidget(app(30));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    await tester.pumpWidget(app(0));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('rail scrolls and archive filter survives width changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(820, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: const ResearchApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rail = find.byType(NavigationRail);
    await tester.scrollUntilVisible(
      find.text('Archivo'),
      150,
      scrollable: find.descendant(of: rail, matching: find.byType(Scrollable)),
    );
    await tester.tap(find.text('Archivo'));
    await tester.pumpAndSettle();
    expect(find.text('Archivo').last, findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(TextField),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ArchiveScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.enterText(find.byType(TextField), 'missing');
    await tester.pumpAndSettle();
    expect(find.text('Sin coincidencias'), findsOneWidget);
    tester.view.physicalSize = const Size(790, 420);
    await tester.pumpAndSettle();
    expect(find.text('missing'), findsOneWidget);
    expect(find.text('Sin coincidencias'), findsOneWidget);
    tester.view.physicalSize = const Size(820, 420);
    await tester.pumpAndSettle();
    expect(find.text('missing'), findsOneWidget);
    expect(find.text('Sin coincidencias'), findsOneWidget);
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Cambiar de investigador'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Cambiar de investigador'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending detail cannot navigate during logout', (tester) async {
    final local = fakes.FakeLocal()
      ..active = fakes.profile.copyWith(lastId: 1)
      ..pendingLogout = Completer();
    final catalog = DelayedDetailCatalog();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await scrollHomeTo(tester, find.text('Continuar última ficha'));
    await tester.tap(find.text('Continuar última ficha'));
    await tester.pump();
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar de investigador'));
    await tester.pump();
    catalog.detail.complete(const Right(fakes.character));
    await tester.pump();
    expect(find.text('Ficha de investigación'), findsNothing);
    local.pendingLogout!.complete(const Right(null));
    await tester.pumpAndSettle();
    expect(find.text('Número de celular'), findsOneWidget);
    expect(find.text('Ficha de investigación'), findsNothing);
  });

  testWidgets('failed logout resumes undispatched debounced query', (
    tester,
  ) async {
    final local = fakes.FakeLocal()..pendingLogout = Completer();
    final catalog = fakes.FakeCatalog();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pending');
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar de investigador'));
    await tester.pump();
    local.pendingLogout!.complete(const Left(Failure(FailureCode.storage)));
    await tester.pump();
    await tester.pump();
    expect(catalog.pending.containsKey('pending'), isTrue);
    catalog.pending['pending']!.complete(
      const Right(CatalogPage(characters: [fakes.character], hasNext: false)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    expect(find.text('Rick'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('local context retry retains pages and does not query catalog', (
    tester,
  ) async {
    final local = fakes.FakeLocal()
      ..pendingContext = (Completer()
        ..complete(const Left(Failure(FailureCode.storage))));
    final catalog = CountingCatalog();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('explore-scroll')),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('2 personajes cargados', skipOffstage: false),
      findsOneWidget,
    );
    expect(catalog.calls, 2);
    await tester.tap(find.text('Reintentar').first);
    await tester.pumpAndSettle();
    expect(catalog.calls, 2);
    expect(
      find.text('2 personajes cargados', skipOffstage: false),
      findsOneWidget,
    );
    local.pendingContext = null;
    await tester.tap(find.text('Reintentar').first);
    await tester.pumpAndSettle();
    expect(catalog.calls, 2);
    expect(
      find.text('2 personajes cargados', skipOffstage: false),
      findsOneWidget,
    );
    expect(find.text('No se pudo guardar la búsqueda.'), findsNothing);
  });

  for (final fail in [true, false]) {
    testWidgets(
      'popped detail reports delayed dossier result (failure: $fail)',
      (tester) async {
        final local = fakes.FakeLocal()..pendingSave = Completer();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localRepositoryProvider.overrideWith((ref) async => local),
              catalogRepositoryProvider.overrideWith(
                (ref) => fakes.PagedCatalog(),
              ),
            ],
            child: const VerseKitApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Explorar').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rick').first);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Guardar expediente'));
        await tester.tap(find.text('Guardar expediente'));
        await tester.pump();
        await tester.tap(find.byTooltip('Atrás'));
        await tester.pumpAndSettle();
        local.pendingSave!.complete(
          fail ? const Left(Failure(FailureCode.storage)) : const Right(null),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text(
            fail
                ? 'No se pudo actualizar el expediente. Inténtalo de nuevo.'
                : 'Expediente guardado en este dispositivo.',
          ),
          findsOneWidget,
        );
        if (fail) {
          await tester.tap(find.text('Rick').first);
          await tester.pumpAndSettle();
          expect(
            find.text(
              'No se pudo actualizar el expediente. Inténtalo de nuevo.',
            ),
            findsOneWidget,
          );
        } else {
          expect(
            find.text('Expediente guardado en este dispositivo.'),
            findsOneWidget,
          );
          await tester.tap(find.byTooltip('Perfil'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Cambiar de investigador'));
          for (var frame = 0; frame < 20; frame++) {
            await tester.pump();
            expect(
              find.text('Expediente guardado en este dispositivo.'),
              findsNothing,
            );
            if (find.text('Número de celular').evaluate().isNotEmpty) break;
          }
          expect(find.text('Número de celular'), findsOneWidget);
          expect(
            find.text('Expediente guardado en este dispositivo.'),
            findsNothing,
          );
        }
      },
    );
  }

  testWidgets('dossier completion during failed logout is reported on return', (
    tester,
  ) async {
    final local = fakes.FakeLocal()
      ..pendingSave = Completer()
      ..pendingLogout = Completer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => fakes.PagedCatalog()),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rick').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Guardar expediente'));
    await tester.tap(find.text('Guardar expediente'));
    await tester.pump();
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar de investigador'));
    await tester.pump();
    local.pendingSave!.complete(const Left(Failure(FailureCode.storage)));
    await tester.pump();
    expect(
      find.text('No se pudo actualizar el expediente. Inténtalo de nuevo.'),
      findsNothing,
    );
    local.pendingLogout!.complete(const Left(Failure(FailureCode.storage)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.text('No se pudo actualizar el expediente. Inténtalo de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('notice leaves the active detail route current', (tester) async {
    final local = fakes.FakeLocal()
      ..pendingContext = (Completer()
        ..complete(const Left(Failure(FailureCode.storage))))
      ..pendingSave = Completer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => fakes.PagedCatalog()),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rick').first);
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo guardar la última ficha. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Guardar expediente'));
    await tester.tap(find.text('Guardar expediente'));
    await tester.pump();
    local.pendingSave!.complete(const Left(Failure(FailureCode.storage)));
    await tester.pump();
    expect(
      find.text('No se pudo actualizar el expediente. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(find.text('Ficha de investigación'), findsOneWidget);
  });

  testWidgets(
    'notice replaces its predecessor and leaves content interactive',
    (tester) async {
      final notice = LocalNotice();
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  TextButton(
                    onPressed: () => notice.show(context, 'Primero'),
                    child: const Text('Mostrar'),
                  ),
                  TextButton(
                    onPressed: () {
                      taps++;
                      notice.show(context, 'Segundo');
                    },
                    child: const Text('Cambiar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Mostrar'));
      await tester.pump();
      expect(find.text('Primero'), findsOneWidget);
      await tester.tap(find.text('Cambiar'));
      await tester.pump();
      expect(taps, 1);
      expect(find.text('Primero'), findsNothing);
      expect(find.text('Segundo'), findsOneWidget);
      notice.clear();
      await tester.pump();
      expect(find.text('Segundo'), findsNothing);
    },
  );

  testWidgets('notice respects iOS reduce motion signal', (tester) async {
    final notice = LocalNotice();
    addTearDown(notice.clear);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(reduceMotion: true),
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => notice.show(context, 'Aviso'),
                child: const Text('Mostrar'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mostrar'));
    await tester.pump();
    final animation = tester.widget<TweenAnimationBuilder<double>>(
      find.byType(TweenAnimationBuilder<double>),
    );
    expect(animation.duration, Duration.zero);
  });

  testWidgets(
    'one saved dossier uses singular labels across home archive and profile',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
      );
      addTearDown(container.dispose);
      Future<void> show(Widget child) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(home: Scaffold(body: child)),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(
        HomeScreen(onContinue: () {}, onNavigate: (_) {}, onOpen: (_) {}),
      );
      expect(find.textContaining('1 expediente ·'), findsNothing);
      await show(ArchiveScreen(onOpen: (_) {}, onExplore: () {}));
      expect(
        find.textContaining('1 ficha guardada en este dispositivo'),
        findsOneWidget,
      );
      await show(ProfileScreen(onSignOut: () {}));
      expect(
        find.text('1 expediente guardado en este dispositivo'),
        findsOneWidget,
      );
    },
  );

  testWidgets('broken portrait retains offline detail and saved action', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: MaterialApp(
          home: DetailScreen(
            character: fakes.character.copyWith(
              image: 'https://invalid.example/broken.png',
            ),
            profileId: 1,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
    expect(find.text(fakes.character.name), findsOneWidget);
    expect(find.text('Con vida · Humano'), findsOneWidget);
    expect(find.text('Origen: Earth'), findsOneWidget);
    final portrait = tester.widget<CharacterPortrait>(
      find.byType(CharacterPortrait),
    );
    expect(portrait.width, portrait.height);
    await tester.ensureVisible(find.text('Ver ficha completa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver ficha completa'));
    await tester.pumpAndSettle();
    expect(find.text('Ocultar ficha completa'), findsOneWidget);
    expect(find.text('Con vida · Humano'), findsOneWidget);
    expect(find.text('Origen: Earth'), findsNothing);
    expect(find.text('Origen'), findsOneWidget);
    expect(find.text('Earth'), findsWidgets);
    expect(
      find.textContaining('Datos disponibles sin conexión'),
      findsOneWidget,
    );
    expect(find.text('Quitar expediente'), findsOneWidget);
    await tester.ensureVisible(find.text('Quitar expediente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar expediente'));
    await tester.pumpAndSettle();
    expect(find.text('¿Quitar expediente?'), findsOneWidget);
  });

  testWidgets('iOS confirmation can cancel with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(reduceMotion: true),
              child: const DetailScreen(
                character: fakes.character,
                profileId: 1,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Quitar expediente'), 250);
    await tester.tap(find.text('Quitar expediente'));
    await tester.pump();
    final route = ModalRoute.of(
      tester.element(find.byType(CupertinoAlertDialog)),
    )!;
    expect(route.transitionDuration, Duration.zero);
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Quitar expediente'), findsOneWidget);
  });

  testWidgets('demo login validates and requires confirmation', (tester) async {
    String? signedIn;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          onLogin: (phone, code) async {
            final result = await SignIn(fakes.FakeLocal()).execute(phone, code);
            result.fold((failure) => throw failure, (_) => signedIn = phone);
          },
        ),
      ),
    );
    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    expect(find.textContaining('Introduce un número válido'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '+47 1234 5678');
    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Verificación simulada'), findsOneWidget);
    expect(signedIn, isNull);
    await tester.enterText(find.byType(TextField).last, '0000');
    await tester.ensureVisible(find.text('Confirmar acceso simulado'));
    await tester.tap(find.text('Confirmar acceso simulado'));
    await tester.pump();
    expect(signedIn, isNull);
    await tester.enterText(find.byType(TextField).last, '2468');
    await tester.ensureVisible(find.text('Confirmar acceso simulado'));
    await tester.tap(find.text('Confirmar acceso simulado'));
    await tester.pump();
    expect(signedIn, '+4712345678');
  });
  testWidgets('reopened detail follows delayed save and remove commits', (
    tester,
  ) async {
    final local = fakes.FakeLocal()..pendingSave = Completer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              final state = ref.watch(researchControllerProvider);
              if (state.value?.profile == null) return const SizedBox();
              return Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const DetailScreen(
                        character: fakes.character,
                        profileId: 1,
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
    await tester.ensureVisible(find.text('Guardar expediente'));
    await tester.tap(find.text('Guardar expediente'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Guardando…'), findsOneWidget);
    local.pendingSave!.complete(const Left(Failure(FailureCode.storage)));
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo actualizar el expediente. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    local.pendingSave = Completer();
    await tester.tap(find.text('Guardar expediente'));
    await tester.pump();
    expect(
      find.text('No se pudo actualizar el expediente. Inténtalo de nuevo.'),
      findsNothing,
    );
    local.pendingSave!.complete(const Right(null));
    await tester.pumpAndSettle();
    expect(find.text('Quitar expediente'), findsOneWidget);
    local.pendingRemove = Completer();
    await tester.ensureVisible(find.text('Quitar expediente'));
    await tester.tap(find.text('Quitar expediente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar').last);
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Guardando…'), findsOneWidget);
    local.pendingRemove!.complete(const Left(Failure(FailureCode.storage)));
    await tester.pumpAndSettle();
    expect(
      find.text('No se pudo actualizar el expediente. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    local.pendingRemove = Completer();
    await tester.tap(find.text('Quitar expediente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar').last);
    await tester.pump();
    expect(
      find.text('No se pudo actualizar el expediente. Inténtalo de nuevo.'),
      findsNothing,
    );
    local.pendingRemove!.complete(const Right(null));
    await tester.pumpAndSettle();
    expect(find.text('Guardar expediente'), findsOneWidget);
  });

  testWidgets('context failure remains actionable through repeated retry', (
    tester,
  ) async {
    final local = fakes.FakeLocal()
      ..pendingContext = (Completer()
        ..complete(const Left(Failure(FailureCode.storage))));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => local),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No se pudo guardar la búsqueda.'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('No se pudo guardar la búsqueda.'), findsOneWidget);
    local.pendingContext = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('No se pudo guardar la búsqueda.'), findsNothing);
  });

  testWidgets(
    'detail follow-up uses a validated name and returns without changing search',
    (tester) async {
      final catalog = fakes.FakeCatalog();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: DetailScreen(
              character: fakes.character,
              profileId: 1,
              onOpenRelated: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final before = container.read(researchControllerProvider).value!.query;
      await tester.tap(find.text('Explorar personajes llamados Rick'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(catalog.pending.containsKey('Rick'), isTrue);
      catalog.pending['Rick']!.complete(
        const Right(CatalogPage(characters: [fakes.character], hasNext: false)),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('compartir nombre no implica parentesco'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(container.read(researchControllerProvider).value!.query, before);
      expect(find.text('Quitar expediente'), findsOneWidget);
    },
  );

  testWidgets('related result opens through shared history and Copilot', (
    tester,
  ) async {
    final catalog = fakes.FakeCatalog();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
        catalogRepositoryProvider.overrideWith((ref) => catalog),
        knownOfflineProvider.overrideWithValue(() async => true),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rick'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explorar personajes llamados Rick'));
    await tester.pump();
    catalog.pending['Rick']!.complete(
      Right(
        CatalogPage(
          characters: [fakes.character.copyWith(id: 2, name: 'Rick Two')],
          hasNext: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rick Two'));
    await tester.pumpAndSettle();
    expect(
      container.read(researchControllerProvider).value!.profile!.lastId,
      2,
    );
    expect(
      container.read(researchControllerProvider).value!.profile!.lastName,
      'Rick Two',
    );
    expect(find.text('Investigar con Astrolabio'), findsOneWidget);
    await tester.tap(find.text('Investigar con Astrolabio'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Ficha seleccionada · Catálogo público'),
      findsOneWidget,
    );
  });

  testWidgets('delayed result return preserves a new user focus', (
    tester,
  ) async {
    final opened = Completer<void>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: CopilotScreen(
              profileId: 1,
              characters: const [fakes.character],
              onOpen: (_) => opened.future,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextField, 'Consulta de investigación');
    await tester.enterText(field, 'Rick');
    await tester.ensureVisible(find.text('Enviar consulta'));
    await tester.tap(find.text('Enviar consulta'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Rick').last,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.textContaining('Abrir ficha de ').last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Abrir ficha de ').last);
    await tester.pump();
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.pump();
    final editor = tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );
    expect(editor.focusNode.hasFocus, isTrue);
    opened.complete();
    await tester.pumpAndSettle();
    expect(editor.focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('nested Copilot routes retain their own turns', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Abrir Astrolabio'));
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextField, 'Consulta de investigación');
    await tester.enterText(field, 'Rick');
    await tester.ensureVisible(find.text('Enviar consulta'));
    await tester.tap(find.text('Enviar consulta'));
    await tester.pumpAndSettle();
    final editor = tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );
    expect(editor.focusNode.hasFocus, isFalse);
    // Android Back can hide the IME while keeping the editor focused.
    editor.focusNode.requestFocus();
    await tester.pump();
    expect(editor.focusNode.hasFocus, isTrue);
    tester.testTextInput.hide();
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Abrir ficha de Rick'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(CopilotScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.textContaining('Abrir ficha de ').last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Abrir ficha de ').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Investigar con Astrolabio'));
    await tester.tap(find.text('Investigar con Astrolabio'));
    await tester.pumpAndSettle();
    expect(find.text('Contexto: Rick'), findsOneWidget);
    expect(
      find.textContaining('Ficha seleccionada · Expediente guardado'),
      findsOneWidget,
    );
    expect(find.text('Con vida · Humano'), findsNothing);
    await tester.tap(find.text('¿En qué episodios aparece?'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('no hay episodios verificables'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(CopilotScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(
      find.textContaining('no hay episodios verificables'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Atrás'));
    // Model the platform restoring the query editor while the detail route exits.
    editor.focusNode.requestFocus();
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Abrir ficha de Rick'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(CopilotScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Rick').last, findsOneWidget);
    expect(editor.focusNode.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.textContaining('no hay episodios verificables'), findsNothing);
  });

  testWidgets(
    'old Copilot route stays hidden across sign-out and same-profile sign-in',
    (tester) async {
      final catalog = fakes.FakeCatalog();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => catalog),
          knownOfflineProvider.overrideWithValue(() async => true),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const VerseKitApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rick'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Investigar con Astrolabio'));
      await tester.tap(find.text('Investigar con Astrolabio'));
      await tester.pumpAndSettle();
      expect(find.text('Contexto: Rick'), findsOneWidget);
      final controller = container.read(researchControllerProvider.notifier);
      await controller.signOut();
      await tester.pumpAndSettle();
      expect(find.text('Contexto: Rick'), findsNothing);
      final signIn = controller.signIn('+525512345678', demoCode);
      await tester.pump();
      await tester.pump();
      expect(find.text('Contexto: Rick'), findsNothing);
      for (final pending in catalog.pending.values) {
        if (!pending.isCompleted) {
          pending.complete(
            const Right(CatalogPage(characters: [], hasNext: false)),
          );
        }
      }
      await signIn;
      await tester.pumpAndSettle();
      expect(find.text('Contexto: Rick'), findsNothing);
    },
  );

  testWidgets(
    'offline Atlas subject labels saved facts, summary and episodes',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
            catalogRepositoryProvider.overrideWith(
              (ref) => DualSourceCatalog(),
            ),
            knownOfflineProvider.overrideWithValue(() async => true),
            publicConnectionProvider.overrideWith(
              () => ForcedConnection(ConnectivityState.offline),
            ),
          ],
          child: const VerseKitApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rick'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Investigar con Astrolabio'),
        -200,
        scrollable: find
            .descendant(
              of: find.byType(DetailScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Investigar con Astrolabio'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Consultar datos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Consultar datos'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Fuente: Expediente guardado'),
        findsOneWidget,
      );
      final field = find.widgetWithText(TextField, 'Consulta de investigación');
      await tester.scrollUntilVisible(
        field,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(field, 'Resume este personaje');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Resumen · Expediente guardado'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('Resumen · Expediente guardado'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('¿En qué episodios aparece?'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('¿En qué episodios aparece?'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Episodios · Expediente guardado'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('Episodios · Expediente guardado'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Explorer A2UI result remains public even when the same ID is saved',
    (tester) async {
      final catalog = DualSourceCatalog();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
            catalogRepositoryProvider.overrideWith((ref) => catalog),
            knownOfflineProvider.overrideWithValue(() async => true),
            publicConnectionProvider.overrideWith(
              () => ForcedConnection(ConnectivityState.offline),
            ),
          ],
          child: const VerseKitApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explorar').last);
      await tester.pumpAndSettle();
      expect(find.text('1 personaje cargado'), findsOneWidget);
      await tester.tap(find.byTooltip('Abrir Astrolabio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver resultados de esta búsqueda'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Abrir ficha de Public Rick'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.textContaining('Abrir ficha de ').last);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Abrir ficha de ').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Ver ficha completa'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(DetailScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Ver ficha completa'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Última ubicación conocida'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Origen'), findsOneWidget);
      expect(find.text('Desconocido'), findsNWidgets(2));
      expect(find.text('1 participación'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Investigar con Astrolabio'),
        -200,
        scrollable: find
            .descendant(
              of: find.byType(DetailScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Investigar con Astrolabio'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Consultar datos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Consultar datos'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Fuente: Catálogo público'), findsOneWidget);
      final field = find.widgetWithText(TextField, 'Consulta de investigación');
      await tester.scrollUntilVisible(
        field,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(field, 'Resume este personaje');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Resumen · Catálogo público'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Resumen · Catálogo público'), findsOneWidget);
      expect(find.textContaining('Public Rick: Fallecido'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('¿En qué episodios aparece?'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('¿En qué episodios aparece?'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Episodios · Catálogo público'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('Episodios · Catálogo público'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        field,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(field, 'Borrador conservado');
      final editor = tester.widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
      expect(editor.focusNode.hasFocus, isTrue);
      await tester.scrollUntilVisible(
        find.text('Abrir ficha'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Abrir ficha'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Atrás'));
      editor.focusNode.requestFocus();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(editor.focusNode.hasFocus, isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(editor.controller.text, 'Borrador conservado');
      await tester.scrollUntilVisible(
        find.textContaining('Episodios · Catálogo público'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('Episodios · Catálogo público'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Abrir ficha'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Abrir ficha'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Investigar con Astrolabio'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Investigar con Astrolabio'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Ficha seleccionada · Catálogo público'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Atlas shortcut shows deterministic offline readiness', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => routing.PreferenceLocal(),
          ),
          cloudConfiguredProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: CopilotScreen(
              profileId: 1,
              characters: const [fakes.character],
              contextLabel: 'Atlas',
              onOpen: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver qué tengo sin conexión'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 expediente disponible'), findsOneWidget);
  });

  testWidgets(
    'selected Copilot context reveals local facts and can be removed',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => routing.PreferenceLocal(),
            ),
            cloudConfiguredProvider.overrideWithValue(false),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: CopilotScreen(
                profileId: 1,
                characters: const [],
                contextLabel: 'Rick',
                subject: fakes.character.copyWith(
                  origin: 'unknown',
                  location: 'unknown',
                  episodes: ['https://rickandmortyapi.com/api/episode/7'],
                ),
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final query = find.widgetWithText(TextField, 'Consulta de investigación');
      await tester.ensureVisible(query);
      await tester.enterText(query, 'Resume este personaje');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('Rick: Con vida · Humano'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Rick: Con vida · Humano'), findsOneWidget);
      expect(
        find.textContaining('Origen: Desconocido. Ubicación: Desconocido.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('¿En qué episodios aparece?'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('¿En qué episodios aparece?'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('episodios registrados en el catálogo, números: 7'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('episodios registrados en el catálogo, números: 7'),
        findsOneWidget,
      );
      final field = find.widgetWithText(TextField, 'Consulta de investigación');
      await tester.scrollUntilVisible(
        field,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(field, '¿En qué episodios aparece?');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('episodios registrados en el catálogo, números: 7'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('episodios registrados en el catálogo, números: 7'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Contexto: Rick'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Contexto: Rick'), findsOneWidget);
      await tester.ensureVisible(find.text('Consultar datos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Consultar datos'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Fuente: Catálogo público'), findsOneWidget);
      await tester.tap(find.byTooltip('Quitar contexto'));
      await tester.pumpAndSettle();
      expect(find.text('Contexto: Rick'), findsNothing);
      expect(find.text('Consultar datos'), findsNothing);
      expect(
        find.textContaining('episodios registrados en el catálogo, números: 7'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'projected searches replace stale controls and comparisons hide them',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => routing.PreferenceLocal(),
          ),
          cloudConfiguredProvider.overrideWithValue(false),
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
                characters: const [routing.rick, routing.morty],
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      );
      final controller = container.read(copilotControllerProvider(1).notifier);
      await controller.submit('Morty', [routing.rick, routing.morty]);
      await tester.pumpAndSettle();
      await controller.submit('En el catálogo público muestra a Rick Sanchez', [
        routing.rick,
        routing.morty,
      ]);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.textContaining('Opciones ·'));
      await tester.tap(find.textContaining('Opciones ·'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextFormField, 'Rick Sanchez'),
        findsOneWidget,
      );
      expect(find.text('Estado'), findsOneWidget);
      for (final invalid in [
        'En el catálogo público compara entre Rick y Morty',
        'Busca contraseña azul',
      ]) {
        await controller.submit(invalid, [routing.rick, routing.morty]);
        await tester.pumpAndSettle();
        expect(find.text('Nombre activo'), findsNothing);
        expect(find.text('Estado'), findsNothing);
        expect(container.read(copilotControllerProvider(1)).matches, isNull);
        expect(
          container.read(copilotControllerProvider(1)).comparisonFirst,
          isNull,
        );
        await controller.submit('Morty', [routing.rick, routing.morty]);
        await tester.pumpAndSettle();
      }
      await controller.submit(
        'En el catálogo público compara Rick Sanchez y Morty Smith',
        [routing.rick, routing.morty],
      );
      await tester.pumpAndSettle();
      expect(find.text('Nombre activo'), findsNothing);
      expect(find.text('Estado'), findsNothing);
      expect(container.read(copilotControllerProvider(1)).matches, [
        routing.rick,
        routing.morty,
      ]);
    },
  );

  testWidgets('local fallback reflects removal and preserves source', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith(
          (ref) async => routing.PreferenceLocal(),
        ),
        knownOfflineProvider.overrideWithValue(() async => true),
      ],
    );
    addTearDown(container.dispose);
    Widget screen(List<Character> characters) => UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: CopilotScreen(
            profileId: 1,
            characters: characters,
            onOpen: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpWidget(screen([routing.rick]));
    await tester.enterText(find.byType(TextField).first, 'Busca a Rick');
    await tester.tap(find.text('Enviar consulta'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Sin conexión · Asistente por reglas'),
      findsOneWidget,
    );
    expect(find.textContaining('No hay coincidencias'), findsNothing);
    await tester.pumpWidget(screen([]));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'Sin conexión · Asistente por reglas · No hay coincidencias',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(screen([]));
    await tester.tap(find.text('Enviar consulta'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No hay coincidencias'), findsOneWidget);
    await tester.pumpWidget(screen([routing.rick]));
    await tester.pumpAndSettle();
    expect(find.textContaining('No hay coincidencias'), findsNothing);
    expect(
      find.textContaining(
        'Sin conexión · Asistente por reglas · 1 coincidencia',
      ),
      findsOneWidget,
    );
  });

  testWidgets('local A2UI results open only a displayed character', (
    tester,
  ) async {
    const rick = Character(
      id: 1,
      name: 'Rick',
      status: 'Alive',
      species: 'Human',
      type: '',
      gender: 'Male',
      origin: 'Earth',
      location: 'Earth',
      image: '',
      episodes: [],
    );
    Character? opened;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: CopilotScreen(
              profileId: 1,
              characters: const [rick],
              onOpen: (c) => opened = c,
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Rick');
    await tester.tap(find.text('Enviar consulta'));
    await tester.pumpAndSettle();
    expect(find.text('Rick').last, findsOneWidget);
    await tester.ensureVisible(find.textContaining('Abrir ficha de ').last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Abrir ficha de ').last);
    await tester.pump();
    expect(opened?.id, 1);
  });
  testWidgets(
    'local readiness and comparison summaries refresh after removal and return',
    (tester) async {
      final first = fakes.character;
      final second = first.copyWith(id: 2, name: 'Morty');
      for (final readiness in [true, false]) {
        final state = CopilotState(
          matches: [first, second],
          summary: readiness
              ? '2 expedientes disponibles en este dispositivo.'
              : 'Rick: Alive, Human · Morty: Alive, Human',
          message: readiness ? 'Preparación local' : 'Comparación local',
        );
        final container = ProviderContainer(
          overrides: [copilotControllerProvider(1).overrideWithValue(state)],
        );
        Widget screen(List<Character> characters) => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: CopilotScreen(
                profileId: 1,
                characters: characters,
                onOpen: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpWidget(screen([first, second]));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            readiness
                ? '2 expedientes disponibles'
                : 'Rick: Con vida, Humano · Morty: Con vida, Humano',
          ),
          findsOneWidget,
        );
        await tester.pumpWidget(screen([first]));
        await tester.pumpAndSettle();
        expect(find.textContaining('2 expedientes disponibles'), findsNothing);
        expect(
          find.textContaining(
            'Rick: Con vida, Humano · Morty: Con vida, Humano',
          ),
          findsNothing,
        );
        if (readiness) {
          expect(
            find.textContaining('1 expediente disponible'),
            findsOneWidget,
          );
        }
        await tester.pumpWidget(screen([first, second]));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            readiness
                ? '2 expedientes disponibles'
                : 'Rick: Con vida, Humano · Morty: Con vida, Humano',
          ),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox());
        container.dispose();
      }
    },
  );
  testWidgets('removing an opened saved result removes it on return', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SavedLocal()),
          catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
        ],
        child: const VerseKitApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Abrir Astrolabio'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Rick');
    await tester.tap(find.text('Enviar consulta'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('Abrir ficha de ').last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Abrir ficha de ').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar expediente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.text('Con vida · Humano'), findsNothing);
    expect(find.textContaining('No hay coincidencias'), findsOneWidget);
  });
  testWidgets(
    'restored session shows home while initial catalog loads and opens explore',
    (tester) async {
      final catalog = fakes.FakeCatalog();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fakes.FakeLocal(),
            ),
            catalogRepositoryProvider.overrideWith((ref) => catalog),
          ],
          child: const VerseKitApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tu atlas está vacío'), findsOneWidget);
      await tester.tap(find.text('Explorar').last);
      await tester.pumpAndSettle();
      expect(find.text('Sin coincidencias'), findsOneWidget);
      await tester.tap(find.byTooltip('Perfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cambiar de investigador'));
      await tester.pumpAndSettle();
      expect(find.text('Número de celular'), findsOneWidget);
    },
  );
}
