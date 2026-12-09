import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/ios_header.dart';
import '../../../../core/widgets/adaptive_loading_indicator.dart';
import '../../domain/entities/catalog_resource.dart';
import '../providers/resources_provider.dart';
import '../widgets/research_content.dart';

String _locationType(String value) => switch (value.toLowerCase()) {
  'planet' => 'Planeta',
  'space station' => 'Estación espacial',
  'cluster' => 'Cúmulo',
  'microverse' => 'Microverso',
  'dimension' => 'Dimensión',
  'unknown' || '' => 'Desconocido',
  _ => value,
};

String _episodeLabel(String value) {
  final match = RegExp(
    r'^S(\d+)E(\d+)$',
    caseSensitive: false,
  ).firstMatch(value);
  if (match == null) return value;
  final season = int.tryParse(match[1]!);
  final episode = int.tryParse(match[2]!);
  if (season == null || episode == null) return value;
  return 'Temporada $season · Episodio $episode';
}

class ResourcesScreen extends ConsumerStatefulWidget {
  const ResourcesScreen({super.key, required this.kind});
  final String kind;
  @override
  ConsumerState<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends ConsumerState<ResourcesScreen> {
  bool requestedThisGesture = false;
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(resourceControllerProvider(widget.kind).notifier).load();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = resourceControllerProvider(widget.kind);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollEndNotification) {
          requestedThisGesture = false;
        }
        if (!requestedThisGesture &&
            notification.depth == 0 &&
            (notification is ScrollUpdateNotification ||
                notification is OverscrollNotification) &&
            notification.metrics.extentAfter < 400 &&
            state.hasNext &&
            !state.loading &&
            !state.error) {
          requestedThisGesture = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final current = ref.read(provider);
            if (current.hasNext && !current.loading && !current.error) {
              controller.load();
            }
          });
        }
        return false;
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          Theme.of(context).platform == TargetPlatform.iOS
              ? MediaQuery.paddingOf(context).bottom + 70
              : 0,
        ),
        itemCount: state.items.length + 1,
        itemBuilder: (context, index) {
          if (index == state.items.length) {
            if (state.loading) {
              return const Center(child: AdaptiveLoadingIndicator());
            }
            if (state.error) {
              const label = 'No se pudo consultar. Reintentar';
              if (Theme.of(context).platform == TargetPlatform.iOS) {
                return Center(
                  child: GlassButton.custom(
                    label: label,
                    onTap: controller.load,
                    surfaceStyle: GlassSurfaceStyle.solid,
                    shape: const LiquidRoundedSuperellipse(borderRadius: 16),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Text(label),
                    ),
                  ),
                );
              }
              return OutlinedButton(
                onPressed: controller.load,
                child: const Text(label),
              );
            }
            if (state.items.isEmpty) {
              return researchEmpty(
                context,
                'No hay resultados.',
                'Vuelve más tarde para explorar este catálogo.',
                null,
                null,
                icon: widget.kind == 'episode'
                    ? Icons.movie_outlined
                    : Icons.public,
              );
            }
            return const SizedBox.shrink();
          }
          final item = state.items[index];
          final subtitle = switch (item) {
            EpisodeResource e => e.episode,
            LocationResource l =>
              [_locationType(l.type), l.dimension]
                  .where(
                    (value) =>
                        value.isNotEmpty && value.toLowerCase() != 'unknown',
                  )
                  .join(' · '),
          };
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(10),
              leading: SizedBox(
                width: 58,
                height: 58,
                child: Icon(
                  item is EpisodeResource ? Icons.movie_outlined : Icons.public,
                ),
              ),
              title: Text(item.name),
              subtitle: subtitle.isEmpty ? null : Text(subtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => _ResourceDetail(item: item),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ResourceDetail extends StatelessWidget {
  const _ResourceDetail({required this.item});
  final CatalogResource item;
  @override
  Widget build(BuildContext context) {
    final body = ListView(
      padding: iosScrollPadding(
        context,
        const EdgeInsets.all(20),
        bottomBar: false,
      ),
      children: [
        Text(
          item.name,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  item is EpisodeResource ? Icons.movie_outlined : Icons.public,
                  size: 36,
                ),
                const SizedBox(height: 16),
                switch (item) {
                  EpisodeResource e => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _episodeLabel(e.episode),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text('Emisión: ${e.airDate}'),
                    ],
                  ),
                  LocationResource l => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _locationType(l.type),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Dimensión: ${l.dimension.toLowerCase() == 'unknown' ? 'Desconocida' : l.dimension}',
                      ),
                    ],
                  ),
                },
              ],
            ),
          ),
        ),
      ],
    );
    final title = item is EpisodeResource ? 'Episodio' : 'Ubicación';
    if (Theme.of(context).platform != TargetPlatform.iOS) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: body,
      );
    }
    return GlassScaffold(
      extendBody: true,
      edgeFade: false,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: IosHeader(
        title: title,
        leading: IconButton(
          tooltip: 'Atrás',
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: body,
      ),
    );
  }
}
