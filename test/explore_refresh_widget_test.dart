import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:versekit/features/research/presentation/providers/research_providers.dart';
import 'package:versekit/features/research/presentation/screens/explore_screen.dart';

import 'research_controller_test.dart' as fixtures;

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('short list refresh and next page are distinct on $platform', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [
          localRepositoryProvider.overrideWith(
            (ref) async => fixtures.FakeLocal(),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => fixtures.PagedCatalog(),
          ),
        ],
      );
      addTearDown(container.dispose);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final requests = <bool>[];
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  if (ref.watch(researchControllerProvider).value == null) {
                    return const SizedBox.shrink();
                  }
                  return ExploreScreen(
                    onOpen: (_) {},
                    scrollController: scroll,
                    onQueryChanged: (_) {},
                    onSearch: ({bool next = false}) async {
                      requests.add(next);
                    },
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      final search = container
          .read(researchControllerProvider.notifier)
          .search();
      await tester.pumpAndSettle();
      await search;
      expect(container.read(researchControllerProvider).value!.hasNext, isTrue);
      final list = find.byKey(const ValueKey('explore-scroll'));
      await tester.drag(list, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(requests, [false]);
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(requests, [false, true]);
      scroll.jumpTo(0);
      await tester.pump();
      await tester.fling(list, const Offset(0, -400), 2000);
      await tester.pumpAndSettle();
      expect(requests, [false, true, true]);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
