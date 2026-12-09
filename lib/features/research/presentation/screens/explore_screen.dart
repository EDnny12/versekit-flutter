import '../../../../core/widgets/adaptive_loading_indicator.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../providers/research_providers.dart';
import '../widgets/research_content.dart';
import '../../domain/entities/character.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({
    super.key,
    required this.onOpen,
    this.focusNode,
    required this.scrollController,
    required this.onQueryChanged,
    required this.onSearch,
    this.onCompactCopilot,
  });
  final void Function(Character) onOpen;
  final FocusNode? focusNode;
  final ScrollController scrollController;
  final void Function(String) onQueryChanged;
  final Future<void> Function({bool next}) onSearch;
  final VoidCallback? onCompactCopilot;
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  late final TextEditingController input;
  ScrollController get scroll => widget.scrollController;
  (int, String, String)? criteria;
  bool requestedThisGesture = false;
  bool resettingScroll = false;
  @override
  void initState() {
    super.initState();
    input = TextEditingController(
      text: ref.read(researchControllerProvider).value!.query,
    );
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(
      researchControllerProvider.select((s) {
        final value = s.value ?? const ResearchState();
        return (
          profileId: value.profile?.id ?? 0,
          query: value.query,
          status: value.status,
          loading: value.loading,
          error: value.error,
          results: value.results,
          hasNext: value.hasNext,
          moreLoading: value.moreLoading,
          moreError: value.moreError,
          saved: value.saved,
        );
      }),
    );
    final controller = ref.read(researchControllerProvider.notifier);
    final profileId = model.profileId,
        query = model.query,
        status = model.status;
    final loading = model.loading,
        error = model.error,
        results = model.results,
        hasNext = model.hasNext,
        moreLoading = model.moreLoading,
        moreError = model.moreError;
    if (input.text != query) {
      input.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    final nextCriteria = (profileId, query, status);
    if (criteria != nextCriteria) {
      criteria = nextCriteria;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && scroll.hasClients && criteria == nextCriteria) {
          resettingScroll = true;
          scroll.jumpTo(0);
          resettingScroll = false;
        }
      });
    }
    return RefreshIndicator.adaptive(
      onRefresh: () => widget.onSearch(),
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollEndNotification) {
            requestedThisGesture = false;
          }
          if (!resettingScroll &&
              !requestedThisGesture &&
              ((notification is ScrollUpdateNotification &&
                      (notification.scrollDelta ?? 0) > 0 &&
                      notification.metrics.pixels >
                          notification.metrics.minScrollExtent) ||
                  (notification is OverscrollNotification &&
                      notification.overscroll > 0)) &&
              notification.depth == 0 &&
              notification.metrics.extentAfter < 400 &&
              hasNext &&
              !loading &&
              !moreLoading &&
              !moreError) {
            requestedThisGesture = true;
            final capturedCriteria = nextCriteria;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || criteria != capturedCriteria) return;
              final current = ref.read(researchControllerProvider).value;
              if (current != null &&
                  current.profile?.id == capturedCriteria.$1 &&
                  current.query == capturedCriteria.$2 &&
                  current.status == capturedCriteria.$3 &&
                  current.hasNext &&
                  !current.loading &&
                  !current.moreLoading &&
                  !current.moreError) {
                widget.onSearch(next: true);
              }
            });
          }
          return false;
        },
        child: CustomScrollView(
          key: const ValueKey('explore-scroll'),
          controller: scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              sliver: SliverList.list(
                children: [
                  ResearchSearchField(
                    key: ValueKey('search-$profileId'),
                    controller: input,
                    focusNode: widget.focusNode,
                    label: 'Buscar por nombre',
                    onChanged: widget.onQueryChanged,
                    onSubmitted: () => widget.onSearch(),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusFilter(
                        value: status,
                        onChanged: (value) {
                          controller.setStatus(value);
                          widget.onSearch();
                        },
                      ),
                      if (widget.onCompactCopilot != null)
                        TextButton.icon(
                          onPressed: widget.onCompactCopilot,
                          icon: const Icon(Icons.auto_awesome_outlined),
                          label: const Text('Preguntar al Astrolabio'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (loading)
                    const Center(child: AdaptiveLoadingIndicator())
                  else if (error)
                    researchEmpty(
                      context,
                      'No pudimos consultar el catálogo.',
                      'Comprueba tu conexión o abre tus expedientes guardados.',
                      'Reintentar',
                      () => widget.onSearch(),
                      icon: Icons.cloud_off_outlined,
                    )
                  else if (results.isEmpty)
                    researchEmpty(
                      context,
                      'Sin coincidencias',
                      'Prueba otro nombre o filtro.',
                      'Limpiar filtros',
                      () {
                        controller.setQuery('');
                        controller.setStatus('');
                        widget.onSearch();
                      },
                      icon: Icons.search_off,
                    ),
                ],
              ),
            ),
            if (!loading && !error && results.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) => characterTile(
                    context,
                    results[index],
                    model.saved,
                    widget.onOpen,
                  ),
                ),
              ),
            if (!loading && !error && (moreLoading || moreError))
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: moreLoading
                        ? const AdaptiveLoadingIndicator(
                            label: 'Cargando más personajes',
                          )
                        : OutlinedButton(
                            onPressed: () => widget.onSearch(next: true),
                            child: const Text('Reintentar siguiente página'),
                          ),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(
                height:
                    32 +
                    (Theme.of(context).platform == TargetPlatform.iOS
                        ? MediaQuery.paddingOf(context).bottom + 70
                        : 0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ResourceSelector extends StatelessWidget {
  const ResourceSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    const values = ['character', 'episode', 'location'];
    const labels = ['Personajes', 'Episodios', 'Ubicaciones'];
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final style = ios
        ? const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)
        : Theme.of(context).textTheme.labelLarge!;
    final scaler = MediaQuery.textScalerOf(context);
    final maxLabelWidth = labels
        .map((label) {
          final painter = TextPainter(
            text: TextSpan(text: label, style: style),
            textDirection: Directionality.of(context),
            textScaler: scaler,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        })
        .reduce((a, b) => a > b ? a : b);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (maxLabelWidth + 24) * labels.length;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width > constraints.maxWidth ? width : constraints.maxWidth,
            child: ios && width <= constraints.maxWidth
                ? GlassSegmentedControl(
                    segments: const [
                      GlassSegment(label: 'Personajes'),
                      GlassSegment(label: 'Episodios'),
                      GlassSegment(label: 'Ubicaciones'),
                    ],
                    selectedIndex: values.indexOf(value),
                    onSegmentSelected: (index) => onChanged(values[index]),
                    selectedTextStyle: style,
                    unselectedTextStyle: style,
                    height: (scaler.scale(13) + 24).clamp(
                      44.0,
                      double.infinity,
                    ),
                  )
                : Row(
                    children: [
                      for (var index = 0; index < values.length; index++)
                        Expanded(
                          child: MergeSemantics(
                            child: Semantics(
                              selected: value == values[index],
                              child: TextButton(
                                onPressed: () => onChanged(values[index]),
                                style: TextButton.styleFrom(
                                  backgroundColor: value == values[index]
                                      ? Theme.of(context)
                                            .colorScheme
                                            .secondaryContainer
                                      : null,
                                  foregroundColor: value == values[index]
                                      ? Theme.of(context)
                                            .colorScheme
                                            .onSecondaryContainer
                                      : Theme.of(context).colorScheme.onSurface,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 12,
                                  ),
                                ),
                                child: Text(
                                  labels[index],
                                  maxLines: 1,
                                  softWrap: false,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
