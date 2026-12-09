import '../../../../core/widgets/adaptive_loading_indicator.dart';
import '../../../../core/widgets/ios_header.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/character.dart';
import '../../domain/entities/research_models.dart';
import '../providers/research_providers.dart';
import '../widgets/research_content.dart';

class RelatedCharactersScreen extends ConsumerStatefulWidget {
  const RelatedCharactersScreen({
    super.key,
    required this.name,
    required this.profileId,
    required this.onOpen,
  });
  final String name;
  final int profileId;
  final void Function(Character) onOpen;

  @override
  ConsumerState<RelatedCharactersScreen> createState() =>
      _RelatedCharactersScreenState();
}

class _RelatedCharactersScreenState
    extends ConsumerState<RelatedCharactersScreen> {
  late Future<CatalogPage?> result;
  late final int epoch;
  @override
  void initState() {
    super.initState();
    epoch = ref.read(researchControllerProvider.notifier).effectEpoch;
    result = _search();
  }

  Future<CatalogPage?> _search() async {
    try {
      final response = await ref
          .read(searchCatalogUseCaseProvider)
          .execute(widget.name, '', 1);
      return response.fold<CatalogPage?>((_) => null, (page) => page);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(researchControllerProvider).value;
    if (state?.profile?.id != widget.profileId ||
        !ref
            .read(researchControllerProvider.notifier)
            .effectsAllowed(epoch, widget.profileId)) {
      return const Scaffold(
        body: Center(child: Text('Este espacio ya no está activo.')),
      );
    }
    final body = FutureBuilder<CatalogPage?>(
      future: result,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: AdaptiveLoadingIndicator());
        }
        final page = snapshot.data;
        if (page == null) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() => result = _search()),
              child: const Text('No se pudo buscar. Reintentar'),
            ),
          );
        }
        if (page.characters.isEmpty) {
          return ListView(
            padding: iosScrollPadding(
              context,
              const EdgeInsets.all(20),
              bottomBar: false,
            ),
            children: [
              researchEmpty(
                context,
                'No hay coincidencias.',
                'Prueba con otro personaje.',
                null,
                null,
                icon: Icons.people_outline,
              ),
            ],
          );
        }
        return ListView(
          padding: iosScrollPadding(context, EdgeInsets.zero, bottomBar: false),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Estos personajes comparten parte del nombre.'),
            ),
            for (final Character character in page.characters)
              characterTile(context, character, state?.saved ?? const [], (c) {
                if (!ref
                    .read(researchControllerProvider.notifier)
                    .effectsAllowed(epoch, widget.profileId)) {
                  return;
                }
                widget.onOpen(c);
              }),
          ],
        );
      },
    );
    final title = 'Explorar ${widget.name}';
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
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: body,
      ),
    );
  }
}
