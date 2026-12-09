import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:versekit/core/theme/app_theme.dart';
import 'package:versekit/core/widgets/ios_header.dart';
import 'package:versekit/features/research/presentation/widgets/research_content.dart';
import 'package:versekit/features/research/domain/entities/catalog_resource.dart';
import 'package:versekit/features/research/domain/repositories/resources_repository.dart';
import 'package:versekit/features/research/presentation/providers/resources_provider.dart';
import 'package:versekit/features/research/presentation/screens/resources_screen.dart';
import 'package:versekit/features/research/presentation/screens/explore_screen.dart';

class FakeResources implements ResourcesRepository {
  final calls = <int>[];
  bool fail = true;
  @override
  Future<ResourcePage> load(
    String kind,
    int page, {
    Future<void>? abort,
  }) async {
    calls.add(page);
    if (page == 2 && fail) throw StateError('offline');
    return ResourcePage(
      List.generate(
        20,
        (i) => EpisodeResource(
          page * 100 + i,
          'Episode $page-$i',
          'S01E$i',
          '2013',
        ),
      ),
      page == 1,
    );
  }
}

class EmptyResources implements ResourcesRepository {
  @override
  Future<ResourcePage> load(
    String kind,
    int page, {
    Future<void>? abort,
  }) async => const ResourcePage([], false);
}

class SingleResource implements ResourcesRepository {
  SingleResource(this.item);
  final CatalogResource item;
  @override
  Future<ResourcePage> load(
    String kind,
    int page, {
    Future<void>? abort,
  }) async => ResourcePage([item], false);
}

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final episode in [true, false]) {
      testWidgets(
        '$platform ${episode ? 'episode' : 'location'} detail wraps a long name at large text',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          const name =
              'Un nombre muy largo para descubrir en este universo distante';
          final item = episode
              ? const EpisodeResource(1, name, 'S01E02', '2013')
              : const LocationResource(1, name, 'Planet', 'Dimension C-137');
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                loadResourcesProvider.overrideWith(
                  (ref) => LoadResources(SingleResource(item)),
                ),
              ],
              child: MaterialApp(
                theme: ThemeData(platform: platform),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!,
                ),
                home: Scaffold(
                  body: ResourcesScreen(kind: episode ? 'episode' : 'location'),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(name));
          await tester.pumpAndSettle();
          expect(find.text(episode ? 'Episodio' : 'Ubicación'), findsOneWidget);
          expect(find.text(name), findsOneWidget);
          final nameText = tester.widget<Text>(find.text(name));
          expect(nameText.maxLines, isNull);
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(name),
          );
          expect(paragraph.didExceedMaxLines, isFalse);
          expect(paragraph.size.height, greaterThan(70));
          if (episode) {
            await tester.scrollUntilVisible(
              find.text('Temporada 1 · Episodio 2'),
              180,
              scrollable: find.byType(Scrollable).last,
            );
            expect(find.text('Temporada 1 · Episodio 2'), findsOneWidget);
          }
          if (platform == TargetPlatform.iOS) {
            expect(find.byType(IosHeader), findsOneWidget);
            await tester.tap(find.byTooltip('Atrás'));
          } else {
            await tester.pageBack();
          }
          await tester.pumpAndSettle();
          expect(find.byType(ResourcesScreen), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('oversized episode numbers remain readable without crashing', (
    tester,
  ) async {
    const code = 'S999999999999999999999999999999E01';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          loadResourcesProvider.overrideWith(
            (ref) => LoadResources(
              SingleResource(
                const EpisodeResource(1, 'Oversized', code, '2013'),
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ResourcesScreen(kind: 'episode')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oversized'));
    await tester.pumpAndSettle();
    expect(find.text(code), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty resource list shows context without a dead action', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          loadResourcesProvider.overrideWith(
            (ref) => LoadResources(EmptyResources()),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ResourcesScreen(kind: 'location')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No hay resultados.'), findsOneWidget);
    expect(
      find.text('Vuelve más tarde para explorar este catálogo.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.public), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty surface and action remain usable at large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: verseKitTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => ListView(
              padding: const EdgeInsets.all(20),
              children: [
                researchEmpty(
                  context,
                  'Sin coincidencias',
                  'Prueba otro nombre o filtro.',
                  'Limpiar filtros',
                  () => tapped = true,
                  icon: Icons.search_off,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.search_off), findsOneWidget);
    expect(find.text('Sin coincidencias'), findsOneWidget);
    await tester.ensureVisible(find.text('Limpiar filtros'));
    await tester.tap(find.text('Limpiar filtros'));
    expect(tapped, isTrue);
    final filled = verseKitTheme.filledButtonTheme.style!.shape!.resolve(
      {},
    ) as RoundedRectangleBorder;
    final outlined = verseKitTheme.outlinedButtonTheme.style!.shape!.resolve(
      {},
    ) as RoundedRectangleBorder;
    expect(filled.borderRadius, BorderRadius.circular(16));
    expect(outlined.borderRadius, BorderRadius.circular(16));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'phone selector keeps full labels and positions across selections',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String selected = 'character';
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(.5)),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: StatefulBuilder(
                builder: (context, setState) => ResourceSelector(
                  value: selected,
                  onChanged: (value) => setState(() => selected = value),
                ),
              ),
            ),
          ),
        ),
      );
      const labels = ['Personajes', 'Episodios', 'Ubicaciones'];
      final original = [
        for (final label in labels) tester.getRect(find.text(label)),
      ];
      for (var i = 0; i < labels.length; i++) {
        final text = tester.renderObject<RenderParagraph>(find.text(labels[i]));
        expect(text.didExceedMaxLines, isFalse);
        expect(original[i].right, lessThanOrEqualTo(370));
        await tester.tap(find.text(labels[i]));
        await tester.pumpAndSettle();
        for (var j = 0; j < labels.length; j++) {
          expect(tester.getRect(find.text(labels[j])), original[j]);
        }
      }
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('iOS glass selector keeps full labels in place', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    String selected = 'character';
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(.5)),
          child: child!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: StatefulBuilder(
              builder: (context, setState) => ResourceSelector(
                value: selected,
                onChanged: (value) => setState(() => selected = value),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(GlassSegmentedControl), findsOneWidget);
    expect(
      tester
          .widget<GlassSegmentedControl>(find.byType(GlassSegmentedControl))
          .isScrollable,
      isFalse,
    );
    const labels = ['Personajes', 'Episodios', 'Ubicaciones'];
    final original = [
      for (final label in labels) tester.getRect(find.text(label)),
    ];
    for (var i = 0; i < labels.length; i++) {
      expect(
        tester
            .renderObject<RenderParagraph>(find.text(labels[i]))
            .didExceedMaxLines,
        isFalse,
      );
      expect(original[i].right, lessThanOrEqualTo(370));
      await tester.tap(find.text(labels[i]));
      await tester.pumpAndSettle();
      for (var j = 0; j < labels.length; j++) {
        expect(tester.getRect(find.text(labels[j])), original[j]);
      }
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(labels[i]))
            .flagsCollection
            .isSelected
            .toBoolOrNull(),
        isTrue,
      );
    }
    expect(selected, 'location');
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('resource selector fits a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = (const Size(320, 640));
    tester.view.devicePixelRatio = (1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: ResourceSelector(value: 'character', onChanged: (_) {}),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ubicaciones'), findsOneWidget);
  });
  testWidgets('iOS selector remains usable at large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    String selected = 'character';
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2),
          ),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => ResourceSelector(
                value: selected,
                onChanged: (v) => setState(() => selected = v),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(ResourceSelector), findsOneWidget);
    expect(find.byType(GlassSegmentedControl), findsNothing);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Episodios'));
    await tester.pumpAndSettle();
    expect(selected, 'episode');
    expect(
      tester.getSemantics(find.bySemanticsLabel('Episodios')),
      matchesSemantics(
        label: 'Episodios',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubicaciones'));
    await tester.pumpAndSettle();
    expect(selected, 'location');
    expect(
      tester
          .renderObject<RenderParagraph>(find.text('Ubicaciones'))
          .didExceedMaxLines,
      isFalse,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
  for (final reduced in [false, true]) {
    testWidgets(
      'iOS floating bar leaves final row and retry reachable, reduced=$reduced',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final semantics = tester.ensureSemantics();
        final fake = FakeResources();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              loadResourcesProvider.overrideWith((ref) => LoadResources(fake)),
            ],
            child: MaterialApp(
              theme: ThemeData(platform: TargetPlatform.iOS),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(390, 844),
                  padding: EdgeInsets.only(top: 59, bottom: 34),
                ),
                child: GlassAccessibilityScope(
                  reduceTransparency: reduced,
                  child: GlassScaffold(
                    extendBody: true,
                    bottomBar: reduced
                        ? cupertino.CupertinoTabBar(
                            items: const [
                              BottomNavigationBarItem(
                                icon: Icon(Icons.home),
                                label: 'Atlas',
                              ),
                              BottomNavigationBarItem(
                                icon: Icon(Icons.search),
                                label: 'Explorar',
                              ),
                            ],
                          )
                        : GlassTabBar.bottom(
                            selectedIndex: 1,
                            onTabSelected: (_) {},
                            tabs: const [
                              GlassTab(icon: Icon(Icons.home), label: 'Atlas'),
                              GlassTab(
                                icon: Icon(Icons.search),
                                label: 'Explorar',
                              ),
                            ],
                          ),
                    body: const Material(
                      child: ResourcesScreen(kind: 'episode'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -800));
        await tester.pumpAndSettle();
        final retry = find.text('No se pudo consultar. Reintentar');
        expect(retry, findsOneWidget);
        expect(
          tester.getSemantics(
            find.bySemanticsLabel('No se pudo consultar. Reintentar'),
          ),
          matchesSemantics(
            label: 'No se pudo consultar. Reintentar',
            isFocusable: true,
            hasFocusAction: true,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        expect(tester.getBottomRight(retry).dy, lessThanOrEqualTo(844 - 104));
        fake.fail = false;
        await tester.tap(retry);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -5000));
        await tester.pumpAndSettle();
        final last = find.text('Episode 2-19');
        expect(last, findsOneWidget);
        expect(tester.getBottomRight(last).dy, lessThanOrEqualTo(844 - 104));
        await tester.tap(last);
        await tester.pumpAndSettle();
        expect(find.text('Fuente: Rick and Morty API'), findsNothing);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      },
    );
  }
  testWidgets(
    'scroll loads one page, preserves items on failure, and retries',
    (tester) async {
      final fake = FakeResources();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            loadResourcesProvider.overrideWith((ref) => LoadResources(fake)),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ResourcesScreen(kind: 'episode')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(fake.calls, [1]);
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(fake.calls, [1, 2]);
      expect(find.text('No se pudo consultar. Reintentar'), findsOneWidget);
      fake.fail = false;
      await tester.ensureVisible(find.text('No se pudo consultar. Reintentar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No se pudo consultar. Reintentar'));
      await tester.pumpAndSettle();
      expect(fake.calls, [1, 2, 2]);
      await tester.scrollUntilVisible(find.text('Episode 2-19'), 500);
      expect(find.text('Episode 2-19'), findsOneWidget);
    },
  );
}
