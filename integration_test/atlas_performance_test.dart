import 'dart:ui' show FrameTiming;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:versekit/core/errors/failure.dart';
import 'package:versekit/features/research/domain/entities/research_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:versekit/features/research/presentation/providers/composition_providers.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/home_screen.dart';

import '../test/research_controller_test.dart' as fakes;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('profile ten-node atlas controls and pan', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith((ref) async => SyntheticLocal()),
          publicConnectionProvider.overrideWith(OfflineConnection.new),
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
    final controller = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    final initial = controller.value.clone();
    final timings = <FrameTiming>[];
    void collect(List<FrameTiming> batch) => timings.addAll(batch);
    binding.addTimingsCallback(collect);
    try {
      final center = tester.getCenter(find.byType(InteractiveViewer));
      Future<void> pan(Offset delta) async {
        final gesture = await tester.startGesture(center);
        await tester.pump(const Duration(milliseconds: 16));
        for (var step = 1; step <= 12; step++) {
          await gesture.moveTo(center + delta * (step / 12));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();
      }

      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Acercar'));
        await tester.pumpAndSettle();
        final y = controller.value.storage[13];
        await pan(const Offset(0, 100));
        expect(controller.value.storage[13], greaterThan(y + 40));
        final x = controller.value.storage[12];
        await pan(const Offset(90, 0));
        expect(controller.value.storage[12], greaterThan(x + 30));
        await tester.tap(find.byTooltip('Alejar'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Centrar atlas'));
        await tester.pumpAndSettle();
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 2)),
      );
    } finally {
      binding.removeTimingsCallback(collect);
    }
    expect(timings, isNotEmpty);
    Map<String, double> distribution(Iterable<Duration> durations) {
      final samples =
          durations.map((value) => value.inMicroseconds / 1000).toList()
            ..sort();
      double percentile(double p) =>
          samples[((samples.length - 1) * p).round()];
      return {
        'p50_ms': percentile(.50),
        'p90_ms': percentile(.90),
        'p99_ms': percentile(.99),
      };
    }

    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['atlas_interactions'] = {
      'sample_count': timings.length,
      'build': distribution(timings.map((frame) => frame.buildDuration)),
      'raster': distribution(timings.map((frame) => frame.rasterDuration)),
      'total_span': distribution(timings.map((frame) => frame.totalSpan)),
    };
    expect(controller.value.storage, orderedEquals(initial.storage));
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });
}

class OfflineConnection extends PublicConnection {
  @override
  ConnectivityState build() => ConnectivityState.offline;
}

class SyntheticLocal extends fakes.FakeLocal {
  @override
  Future<Either<Failure, List<Dossier>>> dossiers(int profile) async => Right([
    for (var index = 0; index < 10; index++)
      Dossier(
        character: fakes.character.copyWith(
          id: index + 1,
          name: 'Person $index',
        ),
        savedAt: '2026-01-01',
        atlasSlot: index,
      ),
  ]);
}
