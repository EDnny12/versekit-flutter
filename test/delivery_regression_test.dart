import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genkit/genkit.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
// The pinned A2UI basic catalog uses Flutter's legacy Material theme.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:versekit/core/theme/app_theme.dart';
import 'package:versekit/features/research/presentation/widgets/local_result_surface.dart';
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/features/research/domain/entities/research_models.dart';
import 'package:versekit/features/research/domain/entities/intelligence_preferences.dart';
import 'package:versekit/features/research/domain/entities/public_model_query.dart';
import 'package:versekit/features/research/domain/use_cases/route_composition.dart';
import 'package:versekit/features/research/domain/use_cases/intelligence_preferences_use_cases.dart';
import 'package:versekit/features/research/domain/repositories/public_model_repository.dart';
import 'package:versekit/features/research/presentation/providers/composition_providers.dart';
import 'package:versekit/features/research/presentation/providers/copilot_provider.dart';
import 'package:versekit/features/research/presentation/providers/local_model_status_provider.dart';
import 'package:versekit/features/research/presentation/providers/intelligence_settings_provider.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/archive_screen.dart';
import 'package:versekit/features/research/presentation/screens/copilot_screen.dart';
import 'package:versekit/features/research/presentation/screens/home_screen.dart';
import 'package:versekit/features/research/presentation/widgets/research_content.dart';
import 'package:versekit/features/research/presentation/widgets/intelligence_settings.dart'
    as ui_settings;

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

class DatedSaved extends fakes.FakeLocal {
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) async => Right([
    Dossier(
      character: fakes.character.copyWith(id: 1, name: 'Anterior'),
      savedAt: '2026-01-01T00:00:00Z',
    ),
    Dossier(
      character: fakes.character.copyWith(id: 2, name: 'Reciente'),
      savedAt: '2026-12-01T00:00:00Z',
    ),
  ]);
}

class StatusLocal extends intelligence.FakeLocal {
  StatusLocal(this.result);
  final String result;
  @override
  Future<String> status() async => result;
}

class FailingPreferenceLocal extends intelligence.PreferenceLocal {
  bool fail = true;
  @override
  Future<Either<Failure, void>> setPreferences(
    int profileId,
    IntelligencePreferences preferences,
  ) async => fail
      ? const Left(Failure(FailureCode.storage))
      : super.setPreferences(profileId, preferences);
}

class DelayedPreferenceLocal extends intelligence.PreferenceLocal {
  final firstWrite = Completer<void>();
  int writes = 0;
  @override
  Future<Either<Failure, void>> setPreferences(
    int profileId,
    IntelligencePreferences preferences,
  ) async {
    writes++;
    if (writes == 1) await firstWrite.future;
    return super.setPreferences(profileId, preferences);
  }
}

void main() {
  test('legacy modes normalize without widening cloud consent', () {
    for (final mode in IntelligenceMode.values) {
      for (final consent in [false, true]) {
        final normalized = normalizeIntelligencePreferences(
          IntelligencePreferences(mode: mode, cloudConsent: consent),
        );
        expect(
          normalized.cloudConsent,
          mode == IntelligenceMode.cloud && consent,
        );
        expect(
          normalized.mode,
          mode == IntelligenceMode.cloud && consent
              ? IntelligenceMode.cloud
              : mode == IntelligenceMode.local
              ? IntelligenceMode.local
              : IntelligenceMode.rules,
        );
      }
    }
  });

  test('failed revocation remains blocked across invalidation and retry saves choice', () async {
    final repository = FailingPreferenceLocal();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      intelligenceSettingsProvider(1),
      (_, _) {},
    );
    addTearDown(subscription.close);
    await container.read(intelligenceSettingsProvider(1).future);
    await container
        .read(intelligenceSettingsProvider(1).notifier)
        .savePreferences(
          const IntelligencePreferences(mode: IntelligenceMode.rules),
        );
    expect(container.read(intelligenceSettingsProvider(1)).hasError, isTrue);
    container.invalidate(intelligenceSettingsProvider(1));
    await expectLater(
      container.read(intelligenceSettingsProvider(1).future),
      throwsA(isA<Failure>()),
    );
    repository.fail = false;
    await container.read(intelligenceSettingsProvider(1).notifier).retry();
    expect(repository.value.mode, IntelligenceMode.rules);
    expect(repository.value.cloudConsent, isFalse);
    expect(container.read(intelligenceSettingsProvider(1)).hasValue, isTrue);
  });

  test(
    'invalidation cannot let an older cloud write overtake revocation',
    () async {
      final repository = DelayedPreferenceLocal()
        ..value = const IntelligencePreferences(mode: IntelligenceMode.rules);
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => repository),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        intelligenceSettingsProvider(1),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(intelligenceSettingsProvider(1).future);
      final first = container
          .read(intelligenceSettingsProvider(1).notifier)
          .savePreferences(
            const IntelligencePreferences(
              mode: IntelligenceMode.cloud,
              cloudConsent: true,
            ),
          );
      await Future<void>.delayed(Duration.zero);
      container.invalidate(intelligenceSettingsProvider(1));
      await Future<void>.delayed(Duration.zero);
      final second = container
          .read(intelligenceSettingsProvider(1).notifier)
          .savePreferences(
            const IntelligencePreferences(mode: IntelligenceMode.rules),
          );
      await Future<void>.delayed(Duration.zero);
      expect(repository.writes, 1);
      repository.firstWrite.complete();
      await Future.wait([first, second]);
      expect(repository.value.mode, IntelligenceMode.rules);
      expect(repository.value.cloudConsent, isFalse);
    },
  );

  test('in-flight accepted write completes after route disposal', () async {
    final repository = DelayedPreferenceLocal();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      intelligenceSettingsProvider(1),
      (_, _) {},
    );
    await container.read(intelligenceSettingsProvider(1).future);
    final work = container
        .read(intelligenceSettingsProvider(1).notifier)
        .savePreferences(
          const IntelligencePreferences(mode: IntelligenceMode.rules),
        );
    await Future<void>.delayed(Duration.zero);
    subscription.close();
    await container.pump();
    repository.firstWrite.complete();
    await work;
    final reopened = container.listen(
      intelligenceSettingsProvider(1),
      (_, _) {},
    );
    addTearDown(reopened.close);
    expect(
      (await container.read(intelligenceSettingsProvider(1).future)).mode,
      IntelligenceMode.rules,
    );
    expect(repository.value.cloudConsent, isFalse);
  });

  test(
    'accepted queued writes finish after route disposal and reopen',
    () async {
      final repository = DelayedPreferenceLocal();
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => repository),
        ],
      );
      addTearDown(container.dispose);
      var sub = container.listen(intelligenceSettingsProvider(1), (_, _) {});
      await container.read(intelligenceSettingsProvider(1).future);
      final first = container
          .read(intelligenceSettingsProvider(1).notifier)
          .savePreferences(
            const IntelligencePreferences(
              mode: IntelligenceMode.cloud,
              cloudConsent: true,
            ),
          );
      await Future<void>.delayed(Duration.zero);
      final second = container
          .read(intelligenceSettingsProvider(1).notifier)
          .savePreferences(
            const IntelligencePreferences(mode: IntelligenceMode.rules),
          );
      sub.close();
      await container.pump();
      sub = container.listen(intelligenceSettingsProvider(1), (_, _) {});
      final reopened = container.read(intelligenceSettingsProvider(1).future);
      repository.firstWrite.complete();
      await Future.wait([first, second]);
      final value = await reopened;
      expect(repository.writes, 2);
      expect(value.mode, IntelligenceMode.rules);
      expect(value.cloudConsent, isFalse);
      sub.close();
    },
  );

  testWidgets('A2UI card uses VerseKit dark colors and opens its result', (
    tester,
  ) async {
    int? opened;
    await tester.pumpWidget(
      MaterialApp(
        theme: verseKitTheme,
        home: Scaffold(
          body: ListView(
            children: [
              LocalResultSurface(
                characters: const [intelligence.rick, intelligence.morty],
                source: 'Expedientes locales',
                onOpen: (character) => opened = character.id,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(legacy.Card).first);
    expect(legacy.Theme.of(context).cardTheme.color, const Color(0xff162431));
    expect(
      legacy.Theme.of(context).colorScheme.primary,
      verseKitTheme.colorScheme.primary,
    );
    expect(legacy.Theme.of(context).brightness, Brightness.dark);
    expect(find.byType(legacy.Card), findsNWidgets(2));
    expect(find.text('Morty Smith'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(legacy.Card).first,
        matching: find.text('Rick Sanchez'),
      ),
    );
    expect(opened, intelligence.rick.id);
  });

  testWidgets('mode choice saves and revokes consent atomically', (
    tester,
  ) async {
    final repository = intelligence.PreferenceLocal()
      ..value = const IntelligencePreferences(mode: IntelligenceMode.rules);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => repository),
          localComposerProvider.overrideWith(
            (ref) => StatusLocal('unavailable'),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ui_settings.IntelligenceSettings(profileId: 1)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cómo responde Astrolabio'));
    await tester.pumpAndSettle();
    expect(find.text('En el dispositivo'), findsNothing);
    expect(find.text('Automático'), findsNothing);
    expect(find.text('En la nube'), findsOneWidget);
    expect(find.text('Respuestas básicas'), findsWidgets);
    await tester.tap(find.text('En la nube'));
    await tester.pumpAndSettle();
    expect(repository.value.mode, IntelligenceMode.cloud);
    expect(repository.value.cloudConsent, isTrue);
    await tester.tap(find.text('Respuestas básicas'));
    await tester.pumpAndSettle();
    expect(repository.value.mode, IntelligenceMode.rules);
    expect(repository.value.cloudConsent, isFalse);
  });

  testWidgets('archive displays newest saved dossiers first', (tester) async {
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => DatedSaved()),
        catalogRepositoryProvider.overrideWith((ref) => fakes.FakeCatalog()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: ArchiveScreen(onOpen: (_) {}, onExplore: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Reciente')).dy,
      lessThan(tester.getTopLeft(find.text('Anterior')).dy),
    );
    expect(find.byTooltip('Ordenar por'), findsNothing);
  });

  testWidgets('search keyboard dismisses outside without changing the query', (
    tester,
  ) async {
    final first = TextEditingController();
    final second = TextEditingController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ResearchSearchField(
                controller: first,
                label: 'Primero',
                onChanged: (_) {},
              ),
              ResearchSearchField(
                controller: second,
                label: 'Segundo',
                onChanged: (_) {},
              ),
              TextButton(onPressed: () => taps++, child: const Text('Acción')),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).first, 'Rick');
    await tester.tap(find.byType(TextField).last);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(first.text, 'Rick');
    await tester.tap(find.text('Acción'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(first.text, 'Rick');
    expect(taps, 1);
  });

  testWidgets('mode sheet remains stable while a preference is saved', (
    tester,
  ) async {
    final repository = DelayedPreferenceLocal()
      ..value = const IntelligencePreferences(mode: IntelligenceMode.rules);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => repository),
          localComposerProvider.overrideWith((ref) => StatusLocal('available')),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(
            body: ui_settings.IntelligenceSettings(profileId: 1),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cómo responde Astrolabio'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    final cloud = find.descendant(of: sheet, matching: find.text('En la nube'));
    final row = find.ancestor(of: cloud, matching: find.byType(ListTile));
    final before = tester.getRect(row);
    await tester.tap(cloud);
    await tester.pump();
    expect(find.text('Guardando preferencias…'), findsOneWidget);
    expect(tester.getRect(row), before);
    expect(
      find.descendant(of: sheet, matching: find.byType(ListTile)),
      findsNWidgets(3),
    );
    repository.firstWrite.complete();
    await tester.pumpAndSettle();
    expect(tester.getRect(row), before);
    expect(repository.value.mode, IntelligenceMode.cloud);
    await tester.tap(
      find.descendant(of: sheet, matching: find.text('En el dispositivo')),
    );
    await tester.pumpAndSettle();
    expect(repository.value.mode, IntelligenceMode.local);
    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Respuestas básicas')),
    );
    await tester.pumpAndSettle();
    expect(repository.value.mode, IntelligenceMode.rules);
    Navigator.of(tester.element(sheet)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cómo responde Astrolabio'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );
  });

  testWidgets('supported local picker contains only choices and selection', (
    tester,
  ) async {
    final repository = intelligence.PreferenceLocal()
      ..value = const IntelligencePreferences(mode: IntelligenceMode.local);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => repository),
          localComposerProvider.overrideWith((ref) => StatusLocal('available')),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ui_settings.IntelligenceSettings(profileId: 1)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cómo responde Astrolabio'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.byType(ListTile)),
      findsNWidgets(3),
    );
    expect(
      find.descendant(of: sheet, matching: find.text('En el dispositivo')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: sheet,
        matching: find.text('Modelo en dispositivo disponible'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(of: sheet, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
  });

  testWidgets(
    'open picker shows failed revocation and retries pending choice',
    (tester) async {
      final repository = FailingPreferenceLocal();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => repository),
            localComposerProvider.overrideWith(
              (ref) => StatusLocal('unavailable'),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: ui_settings.IntelligenceSettings(profileId: 1),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cómo responde Astrolabio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Respuestas básicas'));
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text('En la nube')),
        findsNothing,
      );
      expect(
        find.descendant(of: sheet, matching: find.byIcon(Icons.check)),
        findsNothing,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('Reintentar')),
        findsOneWidget,
      );
      repository.fail = false;
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Reintentar')),
      );
      await tester.pumpAndSettle();
      expect(repository.value.mode, IntelligenceMode.rules);
      expect(repository.value.cloudConsent, isFalse);
      expect(
        find.descendant(of: sheet, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
    },
  );

  testWidgets('local choice stays selected while preparation checks', (
    tester,
  ) async {
    final repository = intelligence.PreferenceLocal()
      ..value = const IntelligencePreferences(mode: IntelligenceMode.local);
    final local = intelligence.DownloadingLocal();
    addTearDown(() async => local.events.close());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => repository),
          localComposerProvider.overrideWith((ref) => local),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ui_settings.IntelligenceSettings(profileId: 1)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preparar'));
    await tester.pump();
    await tester.tap(find.text('Cómo responde Astrolabio'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('En el dispositivo')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    local.pending.complete('available');
    await tester.pumpAndSettle();
  });

  testWidgets('unverified checking does not expose local option', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => intelligence.PreferenceLocal(),
          ),
          localComposerProvider.overrideWith((ref) => StatusLocal('checking')),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ui_settings.IntelligenceSettings(profileId: 1)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cómo responde Astrolabio'));
    await tester.pumpAndSettle();
    expect(find.text('En el dispositivo'), findsNothing);
  });

  testWidgets('comparison suggestion displays the query it executes', (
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
              characters: const [intelligence.rick, intelligence.morty],
              onOpen: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextField, 'Consulta de investigación');
    await tester.enterText(field, 'mi borrador');
    await tester.ensureVisible(find.text('Comparar a Rick y Morty'));
    await tester.tap(find.text('Comparar a Rick y Morty'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(field).controller!.text,
      'Compara Rick Sanchez y Morty Smith',
    );
    expect(
      container.read(copilotControllerProvider(1)).summary,
      contains('Morty'),
    );
    expect(find.widgetWithText(TextButton, 'Rick Sanchez'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Morty Smith'), findsOneWidget);
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.enterText(field, 'zzxxyyzz');
    expect(tester.widget<TextField>(field).controller!.text, 'zzxxyyzz');
    await tester.tap(find.widgetWithText(FilledButton, 'Enviar consulta'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No hay coincidencias'), findsOneWidget);
  });

  testWidgets('busy route cannot cancel a different route owner', (
    tester,
  ) async {
    final cloud = intelligence.ModelLedCloud()
      ..pendingPublic = Completer<void>();
    final router = RouteComposition(cloud, intelligence.FakeLocal());
    final a = Object(), b = Object();
    final query = PublicModelQuery.project(
      'En el catálogo público compara Rick Sanchez y Morty Smith',
    )!;
    Future<PublicQueryOutcome> run(Object owner) => router.queryPublic(
      owner: owner,
      preferences: const IntelligencePreferences(
        mode: IntelligenceMode.cloud,
        cloudConsent: true,
      ),
      online: true,
      query: query,
      read: (_, _) async => [intelligence.rick, intelligence.morty],
      allowed: () => true,
    );
    final first = run(a);
    await tester.pump();
    await run(b);
    router.cancel(owner: b);
    await tester.pump();
    expect(cloud.cancellations, 0);
    router.cancel(owner: a);
    await tester.pump();
    expect(cloud.cancellations, 1);
    cloud.pendingPublic!.complete();
    await first;
  });

  test('settings invalidate every active route only for its profile', () async {
    final repository = intelligence.PreferenceLocal();
    final container = ProviderContainer(
      overrides: [
        localRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
    addTearDown(container.dispose);
    final one = copilotControllerProvider(1, routeId: 100);
    final two = copilotControllerProvider(1, routeId: 101);
    final other = copilotControllerProvider(2, routeId: 102);
    final subscriptions = [
      for (final p in [one, two, other]) container.listen(p, (_, _) {}),
    ];
    addTearDown(() {
      for (final sub in subscriptions) {
        sub.close();
      }
    });
    container.read(one.notifier).subjectSummary(intelligence.rick);
    container.read(two.notifier).subjectSummary(intelligence.morty);
    container.read(other.notifier).subjectSummary(intelligence.rick);
    await container.read(intelligenceSettingsProvider(1).future);
    await container
        .read(intelligenceSettingsProvider(1).notifier)
        .savePreferences(
          const IntelligencePreferences(mode: IntelligenceMode.rules),
        );
    expect(container.read(one).summary, isNull);
    expect(container.read(two).summary, isNull);
    expect(container.read(other).summary, isNotNull);
  });
  for (final scenario in [
    (
      platform: TargetPlatform.android,
      status: 'unavailable',
      compatible: false,
    ),
    (platform: TargetPlatform.iOS, status: 'ineligible', compatible: false),
    (platform: TargetPlatform.iOS, status: 'unavailable', compatible: false),
    (platform: TargetPlatform.android, status: 'available', compatible: true),
  ]) {
    testWidgets('settings respect local availability: $scenario', (
      tester,
    ) async {
      final repository = intelligence.PreferenceLocal()
        ..value = const IntelligencePreferences(
          mode: IntelligenceMode.local,
          cloudConsent: false,
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localRepositoryProvider.overrideWith((ref) async => repository),
            localComposerProvider.overrideWith(
              (ref) => StatusLocal(scenario.status),
            ),
            knownOfflineProvider.overrideWithValue(() async => true),
          ],
          child: MaterialApp(
            theme: ThemeData(platform: scenario.platform),
            home: const Scaffold(
              body: ui_settings.IntelligenceSettings(profileId: 1),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          scenario.compatible ? 'En el dispositivo' : 'Respuestas básicas',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cómo responde Astrolabio'));
      await tester.pumpAndSettle();
      expect(
        find.text('En el dispositivo'),
        scenario.compatible ? findsWidgets : findsNothing,
      );
      if (!scenario.compatible) {
        expect(
          find.textContaining('modelo en dispositivo', findRichText: true),
          findsNothing,
        );
        expect(repository.value.mode, IntelligenceMode.local);
        expect(repository.value.cloudConsent, isFalse);
      }
    });
  }
  test(
    'incompatible persisted local mode uses rules without invoking native AI',
    () async {
      final local = StatusLocal('ineligible');
      final repository = intelligence.PreferenceLocal()
        ..value = const IntelligencePreferences(
          mode: IntelligenceMode.local,
          cloudConsent: false,
        );
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => repository),
          localComposerProvider.overrideWith((ref) => local),
        ],
      );
      addTearDown(container.dispose);
      await container.read(localModelStatusProvider.future);
      await container.read(intelligenceSettingsProvider(1).future);
      await container.read(copilotControllerProvider(1).notifier).submit(
        'Rick',
        const [intelligence.rick],
      );
      expect(local.interpretations, 0);
      expect(
        container.read(copilotControllerProvider(1)).message,
        contains('reglas'),
      );
      expect(repository.value.mode, IntelligenceMode.local);
      expect(repository.value.cloudConsent, isFalse);
    },
  );
  for (final label in ['Buscar por nombre', 'Buscar en expedientes']) {
    testWidgets('search field exposes $label to accessibility', (tester) async {
      final semantics = tester.ensureSemantics();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ResearchSearchField(
              controller: controller,
              label: label,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(TextField)),
        matchesSemantics(
          isTextField: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
          label: label,
          textDirection: TextDirection.ltr,
        ),
      );
      semantics.dispose();
    });
  }

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'Home displays masked identity and primary button on $platform',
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
              knownOfflineProvider.overrideWithValue(() async => true),
            ],
            child: MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: HomeScreen(
                  onContinue: () {},
                  onNavigate: (_) {},
                  onOpen: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('••••'), findsNothing);
        expect(
          find.textContaining('Sin conexión. El catálogo'),
          findsOneWidget,
        );
        expect(find.text('Tu atlas está vacío'), findsOneWidget);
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
                  onOpen: (_) {},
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
          findsNothing,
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
    await tester.tap(find.text('Filtros'));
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
  testWidgets('download survives navigation between Profile and Copilot', (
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
              ? const ui_settings.IntelligenceSettings(profileId: 1)
              : CopilotScreen(
                  profileId: 1,
                  characters: const [],
                  onOpen: (_) {},
                ),
        ),
      ),
    );
    await tester.pumpWidget(page(true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cómo responde Astrolabio').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('En el dispositivo'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Preparar'),
      ),
      findsNothing,
    );
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Preparar'));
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
    await tester.tap(find.text('Cómo responde Astrolabio').first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Modelo en dispositivo disponible'),
      ),
      findsNothing,
    );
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
    await tester.ensureVisible(find.textContaining('Refinar búsqueda ·'));
    await tester.tap(find.textContaining('Refinar búsqueda ·'));
    await tester.pumpAndSettle();
    final editor = find.widgetWithText(TextFormField, 'Nombre del personaje');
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
    expect(state.message, contains('no pudo responder'));
    expect(state.summary, contains('Morty Smith'));
    expect(find.textContaining('no pudo responder'), findsOneWidget);
  });
}
