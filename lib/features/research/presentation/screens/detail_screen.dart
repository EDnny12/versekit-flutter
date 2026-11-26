import 'package:animations/animations.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../../../core/widgets/ios_header.dart';

import '../../domain/entities/character.dart';
import '../../domain/entities/public_catalog_safety.dart';
import 'related_characters_screen.dart';
import '../providers/research_providers.dart';
import '../models/character_source.dart';
import '../widgets/research_content.dart';
import '../widgets/character_portrait.dart';
import '../providers/portrait_provider.dart';

class DetailScreen extends ConsumerStatefulWidget {
  const DetailScreen({
    super.key,
    required this.character,
    required this.profileId,
    this.source = CharacterSource.publicCatalog,
    this.onCopilot,
    this.onOpenRelated,
  });
  final Character character;
  final int profileId;
  final CharacterSource source;
  final VoidCallback? onCopilot;
  final void Function(Character)? onOpenRelated;
  @override
  ConsumerState<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends ConsumerState<DetailScreen> {
  bool expanded = false;
  bool portraitRetrying = false;
  bool portraitRetryFailed = false;

  Future<void> _retryPortrait(PortraitKey key) async {
    setState(() {
      portraitRetrying = true;
      portraitRetryFailed = false;
    });
    final saved = await ref.read(portraitDownloadsProvider)(key);
    if (!mounted) return;
    final state = ref.read(researchControllerProvider).value;
    final current = state?.profile?.id == key.profile
        ? state?.saved.where((d) => d.character.id == key.character).firstOrNull
        : null;
    setState(() {
      portraitRetrying = false;
      portraitRetryFailed =
          current?.savedAt == key.savedAt &&
          current?.generation == key.generation &&
          !saved;
    });
  }

  Future<void> _toggle() async {
    final controller = ref.read(researchControllerProvider.notifier);
    final epoch = controller.effectEpoch;
    final current = ref.read(researchControllerProvider).value;
    final savedAt = current?.saved
        .where((d) => d.character.id == widget.character.id)
        .firstOrNull
        ?.savedAt;
    if (current?.dossierWrites.contains(widget.character.id) == true ||
        ref.read(researchControllerProvider).value?.profile?.id !=
            widget.profileId) {
      return;
    }
    if (savedAt != null) {
      final reducedMotion =
          MediaQuery.disableAnimationsOf(context) ||
          MediaQuery.reduceMotionOf(context);
      final isIos = Theme.of(context).platform == TargetPlatform.iOS;
      final confirm = await showModal<bool>(
        context: context,
        configuration: FadeScaleTransitionConfiguration(
          barrierLabel: 'Cerrar',
          transitionDuration: reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 150),
          reverseTransitionDuration: reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 75),
        ),
        builder: (context) => isIos
            ? Localizations.override(
                context: context,
                delegates: const [DefaultCupertinoLocalizations.delegate],
                child: CupertinoAlertDialog(
                  title: const Text('¿Quitar expediente?'),
                  content: const Text(
                    'Ya no estará disponible sin conexión en este espacio.',
                  ),
                  actions: [
                    CupertinoDialogAction(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancelar'),
                    ),
                    CupertinoDialogAction(
                      isDestructiveAction: true,
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Quitar'),
                    ),
                  ],
                ),
              )
            : AlertDialog(
                title: const Text('¿Quitar expediente?'),
                content: const Text(
                  'Ya no estará disponible sin conexión en este espacio.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Quitar'),
                  ),
                ],
              ),
      );
      if (confirm != true ||
          !mounted ||
          !controller.effectsAllowed(epoch, widget.profileId)) {
        return;
      }
    }
    await controller.toggleDossier(
      widget.profileId,
      widget.character,
      savedAt != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.character;
    final firstName = c.name.trim().split(RegExp(r'\s+')).first;
    final current = ref.watch(researchControllerProvider).value;
    final savedAt = current?.profile?.id == widget.profileId
        ? current?.saved
              .where((d) => d.character.id == c.id)
              .firstOrNull
              ?.savedAt
        : null;
    final dossier = current?.profile?.id == widget.profileId
        ? current?.saved.where((d) => d.character.id == c.id).firstOrNull
        : null;
    final generation = dossier?.generation;
    final portrait = savedAt == null || generation == null
        ? null
        : ref.watch(
            portraitProvider((
              profile: widget.profileId,
              character: c.id,
              savedAt: savedAt,
              generation: generation,
            )),
          );
    final busy = current?.dossierWrites.contains(c.id) ?? false;
    final failure = current?.profile?.id == widget.profileId
        ? current?.dossierFailures[c.id]
        : null;
    final body = ListView(
      padding: iosScrollPadding(
        context,
        const EdgeInsets.all(20),
        bottomBar: false,
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: CharacterPortrait(
              characterId: c.id,
              width: 200,
              height: 200,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'PERSONAJE / #${c.id}',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            letterSpacing: 2,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          c.name,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text('${displayStatus(c.status)} · ${displaySpecies(c.species)}'),
        if (!expanded &&
            displayCatalogName(c.origin).toLowerCase() != 'desconocido')
          Text('Origen: ${displayCatalogName(c.origin)}'),
        const SizedBox(height: 12),
        Text(
          savedAt == null
              ? 'Esta ficha aún no está guardada.'
              : 'Datos disponibles sin conexión · ${portrait?.value != null ? 'retrato guardado' : 'retrato pendiente'}\nGuardado: ${DateTime.parse(savedAt).toLocal().toString().substring(0, 16)}',
        ),
        if (savedAt != null && generation != null && portrait?.value == null)
          TextButton.icon(
            onPressed: portraitRetrying
                ? null
                : () => _retryPortrait((
                    profile: widget.profileId,
                    character: c.id,
                    savedAt: savedAt,
                    generation: generation,
                  )),
            icon: const Icon(Icons.download_outlined),
            label: Text(
              portraitRetrying ? 'Guardando retrato…' : 'Guardar retrato',
            ),
          ),
        if (portraitRetryFailed && savedAt != null && portrait?.value == null)
          const Text(
            'No se pudo guardar el retrato. Comprueba la conexión y vuelve a intentarlo.',
          ),
        if (failure != null)
          const Text(
            'No se pudo actualizar el expediente. Inténtalo de nuevo.',
          ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: busy ? null : _toggle,
          icon: Icon(
            savedAt == null
                ? Icons.bookmark_add_outlined
                : Icons.bookmark_remove_outlined,
          ),
          label: Text(
            busy
                ? 'Guardando…'
                : savedAt == null
                ? 'Guardar expediente'
                : 'Quitar expediente',
          ),
        ),
        if (widget.onOpenRelated != null &&
            firstName.isNotEmpty &&
            validPublicCatalogQuery(firstName))
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RelatedCharactersScreen(
                  name: firstName,
                  profileId: widget.profileId,
                  onOpen: widget.onOpenRelated!,
                ),
              ),
            ),
            icon: const Icon(Icons.travel_explore),
            label: Text('Explorar personajes llamados $firstName'),
          ),
        if (widget.onCopilot != null)
          TextButton.icon(
            onPressed: widget.onCopilot,
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const Text('Investigar con Astrolabio'),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => setState(() => expanded = !expanded),
          icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
          label: Text(
            expanded ? 'Ocultar ficha completa' : 'Ver ficha completa',
          ),
        ),
        if (expanded) ...[
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                if (c.type.isNotEmpty)
                  _row(
                    translatedCatalogType(c.type) == null
                        ? 'Tipo (texto original)'
                        : 'Tipo',
                    translatedCatalogType(c.type) ?? c.type,
                  ),
                _row('Género', displayGender(c.gender)),
                _row('Origen', displayCatalogName(c.origin)),
                _row(
                  'Última ubicación conocida',
                  displayCatalogName(c.location),
                ),
                _row(
                  'Episodios',
                  '${c.episodes.length} ${c.episodes.length == 1 ? 'participación' : 'participaciones'}',
                ),
                for (final episode in c.episodes)
                  _row(
                    'Episodio',
                    Uri.tryParse(episode)?.pathSegments.lastOrNull ?? episode,
                  ),
                ListTile(
                  title: Text('Fuente de esta ficha: ${widget.source.label}'),
                  subtitle: const Text('Fuente original: Rick and Morty API'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return GlassScaffold(
        extendBody: true,
        edgeFade: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: IosHeader(
          title: 'Ficha de investigación',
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
    return Scaffold(
      appBar: AppBar(title: const Text('Ficha de investigación')),
      body: body,
    );
  }

  Widget _row(String label, String value) => ListTile(
    title: Text(label, style: Theme.of(context).textTheme.labelMedium),
    subtitle: Text(value),
  );
}
