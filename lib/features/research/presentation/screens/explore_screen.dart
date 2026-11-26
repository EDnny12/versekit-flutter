import '../../../../core/widgets/ios_header.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  });
  final void Function(Character) onOpen;
  final FocusNode? focusNode;
  final ScrollController scrollController;
  final void Function(String) onQueryChanged;
  final Future<void> Function({bool next}) onSearch;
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
    return RefreshIndicator(
      onRefresh: () => widget.onSearch(),
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollEndNotification) {
            requestedThisGesture = false;
          }
          if (!resettingScroll &&
              !requestedThisGesture &&
              (notification is ScrollUpdateNotification ||
                  notification is OverscrollNotification) &&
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
              padding: EdgeInsets.fromLTRB(
                20,
                24 +
                    (Theme.of(context).platform == TargetPlatform.iOS
                        ? MediaQuery.paddingOf(context).top +
                              iosToolbarHeight(context)
                        : 0),
                20,
                32,
              ),
              sliver: SliverList.list(
                children: [
                  Text(
                    'VERSE EXPLORER',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Explorar',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 22),
                  ResearchSearchField(
                    key: ValueKey('search-$profileId'),
                    controller: input,
                    focusNode: widget.focusNode,
                    label: 'Buscar por nombre',
                    onChanged: widget.onQueryChanged,
                    onSubmitted: () => widget.onSearch(),
                  ),
                  const SizedBox(height: 12),
                  StatusFilter(
                    value: status,
                    onChanged: (value) {
                      controller.setStatus(value);
                      widget.onSearch();
                    },
                  ),
                  const SizedBox(height: 18),
                  if (loading)
                    const Center(child: CircularProgressIndicator())
                  else if (error)
                    researchEmpty(
                      context,
                      'No pudimos consultar el catálogo.',
                      'Comprueba tu conexión o abre tus expedientes guardados.',
                      'Reintentar',
                      () => widget.onSearch(),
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
                    )
                  else ...[
                    Text(
                      '${results.length} ${results.length == 1 ? 'personaje cargado' : 'personajes cargados'}',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 8),
                  ],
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
                        ? Semantics(
                            label: 'Cargando más personajes',
                            child: const CircularProgressIndicator(),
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
