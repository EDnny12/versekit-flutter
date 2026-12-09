import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:versekit/main.dart' as startup;
import 'package:versekit/app.dart';
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/core/widgets/ios_header.dart';
import 'package:versekit/features/research/domain/entities/research_models.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/explore_screen.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../test/research_controller_test.dart' as fakes;

class Catalog extends fakes.FakeCatalog {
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('authenticated glass navigation and detail back', (tester) async {
    await LiquidGlassWidgets.initialize();
    await tester.pumpWidget(
      startup.wrapIosGlass(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith(
              (ref) async => fakes.FakeLocal(),
            ),
            catalogRepositoryProvider.overrideWith((ref) => Catalog()),
          ],
          child: const VerseKitApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GlassTabBar), findsOneWidget);
    expect(find.byTooltip('Perfil'), findsOneWidget);
    final media = MediaQuery.of(tester.element(find.byType(GlassScaffold)));
    expect(media.padding.top, greaterThanOrEqualTo(59));
    expect(media.padding.bottom, greaterThanOrEqualTo(34));
    expect(
      tester.getTopLeft(find.byTooltip('Perfil')).dy,
      greaterThanOrEqualTo(media.padding.top),
    );
    await tester.tapAt(
      tester.getCenter(find.byIcon(Icons.travel_explore).last),
    );
    await tester.pumpAndSettle();
    final scroll = find.byKey(const ValueKey('explore-scroll'));
    expect(scroll, findsOneWidget);
    final heading = find.byType(ResourceSelector);
    final initialY = tester.getTopLeft(heading).dy;
    final controller = tester.widget<CustomScrollView>(scroll).controller!;
    controller.jumpTo(90);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(heading).dy, initialY);
    await tester.scrollUntilVisible(
      find.text('Rick'),
      200,
      scrollable: find
          .descendant(of: scroll, matching: find.byType(Scrollable))
          .first,
    );
    final catalogOffset = controller.offset;
    await tester.tap(find.text('Rick'));
    await tester.pumpAndSettle();
    expect(find.text('Ficha de investigación'), findsOneWidget);
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-scroll')), findsOneWidget);
    expect(controller.offset, catalogOffset);
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    expect(find.byType(IosHeader), findsWidgets);
    expect(find.text('Cambiar de investigador'), findsOneWidget);
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(controller.offset, catalogOffset);
    controller.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preguntar al Astrolabio'));
    await tester.pumpAndSettle();
    expect(find.byType(IosHeader), findsWidgets);
    expect(find.text('Consulta de investigación'), findsOneWidget);
    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('explore-scroll')), findsOneWidget);
  });
  testWidgets('compact iOS header exposes title and large-text actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: GlassAccessibilityScope(
          reduceTransparency: true,
          child: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: IosHeader(
                title: 'VerseKit',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final label in ['Perfil'])
                      IconButton(
                        tooltip: label,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () {},
                        icon: const Icon(Icons.circle),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = tester.getRect(find.text('VerseKit'));
    for (final label in ['Perfil']) {
      final rect = tester.getRect(find.byTooltip(label));
      expect(rect.width, greaterThanOrEqualTo(44));
      expect(rect.height, greaterThanOrEqualTo(44));
      expect(rect.overlaps(title), isFalse);
    }
    expect(tester.takeException(), isNull);
  });
}
