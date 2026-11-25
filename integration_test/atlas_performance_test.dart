import 'dart:ui' show FrameTiming;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:versekit/features/research/presentation/providers/composition_providers.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/widgets/atlas_map.dart';

import '../test/research_controller_test.dart' as fakes;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('profile ten-node atlas controls and pan', (tester) async {
    final characters = List.generate(
      10,
      (index) => fakes.character.copyWith(id: index + 1, name: 'Person $index'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fakes.FakeLocal(),
          ),
          publicConnectionProvider.overrideWith(OfflineConnection.new),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: AtlasMap(characters: characters, onOpen: (_) {}),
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
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byTooltip('Acercar'));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(InteractiveViewer), const Offset(35, 20));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Alejar'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Centrar atlas'));
      await tester.pumpAndSettle();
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
