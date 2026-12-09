import 'package:animations/animations.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../../../core/widgets/ios_header.dart';
import '../../../../core/widgets/local_notice.dart';

import '../../domain/entities/character.dart';
import '../../domain/entities/public_catalog_safety.dart';
import 'related_characters_screen.dart';
import 'findings_screen.dart';
import '../providers/research_providers.dart';
import '../widgets/research_content.dart';
import '../widgets/character_portrait.dart';

class DetailScreen extends ConsumerStatefulWidget {
  const DetailScreen({
    super.key,
    required this.character,
    required this.profileId,
    this.onCopilot,
    this.onOpenRelated,
  });
  final Character character;
  final int profileId;
  final VoidCallback? onCopilot;
  final void Function(Character)? onOpenRelated;
  @override
  ConsumerState<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends ConsumerState<DetailScreen> {
  final _findingNotice = LocalNotice();

  @override
  void dispose() {
    _findingNotice.clear();
    super.dispose();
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
    final displayType = translatedCatalogType(c.type) ?? c.type.trim();
    final hasType =
        displayType.isNotEmpty && displayType.toLowerCase() != 'desconocido';
    final facts = <MapEntry<String, String>>[
      if (hasType) MapEntry('Tipo', displayType),
      MapEntry('Género', displayGender(c.gender)),
      MapEntry('Origen', displayCatalogName(c.origin)),
    ];
    final current = ref.watch(researchControllerProvider).value;
    final savedAt = current?.profile?.id == widget.profileId
        ? current?.saved
              .where((d) => d.character.id == c.id)
              .firstOrNull
              ?.savedAt
        : null;
    final busy = current?.dossierWrites.contains(c.id) ?? false;
    final failure = current?.profile?.id == widget.profileId
        ? current?.dossierFailures[c.id]
        : null;
    Future<void> openFinding() async {
      final controller = ref.read(researchControllerProvider.notifier);
      final epoch = controller.effectEpoch;
      final route = ModalRoute.of(context);
      if (!controller.effectsAllowed(epoch, widget.profileId)) return;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => FindingEditor(
            character: c,
            profile: widget.profileId,
            epoch: epoch,
          ),
        ),
      );
      if (!mounted ||
          saved != true ||
          route?.isCurrent != true ||
          !controller.effectsAllowed(epoch, widget.profileId)) {
        return;
      }
      _findingNotice.show(
        this.context,
        'Hallazgo guardado. Puedes verlo en Archivo → Hallazgos.',
      );
    }

    final topItems = <Widget>[
      LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(1);
          final stacked = constraints.maxWidth < 320 || textScale > 1.2;
          final portraitSize = stacked ? 112.0 : 104.0;
          final portraitWidget = ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Semantics(
              image: true,
              label: 'Retrato de ${c.name}',
              child: CharacterPortrait(
                characterId: c.id,
                width: portraitSize,
                height: portraitSize,
              ),
            ),
          );
          final identity = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                c.name,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text('${displayStatus(c.status)} · ${displaySpecies(c.species)}'),
            ],
          );
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [portraitWidget, const SizedBox(height: 16), identity],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              portraitWidget,
              const SizedBox(width: 16),
              Expanded(child: identity),
            ],
          );
        },
      ),
      const SizedBox(height: 18),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: openFinding,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Registrar hallazgo'),
        ),
      ),
      const SizedBox(height: 16),
      Text('Expediente', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 4),
      Card.outlined(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (savedAt != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Guardado: ${DateTime.parse(savedAt).toLocal().toString().substring(0, 16)}',
                  ),
                ),
              if (failure != null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'No se pudo actualizar el expediente. Inténtalo de nuevo.',
                  ),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: busy ? null : _toggle,
                  icon: Icon(
                    savedAt == null
                        ? Icons.bookmark_add_outlined
                        : Icons.bookmark_remove_outlined,
                  ),
                  label: Text(
                    savedAt == null
                        ? busy
                              ? 'Guardando…'
                              : 'Guardar expediente'
                        : busy
                        ? 'Quitando…'
                        : 'Quitar expediente',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text('Sobre el personaje', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Card.outlined(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns =
                  constraints.maxWidth >= 300 &&
                  MediaQuery.textScalerOf(context).scale(1) <= 1.3;
              const spacing = 12.0;
              final columnWidth = twoColumns
                  ? (constraints.maxWidth - spacing) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final fact in facts)
                    _factCell(context, fact.key, fact.value, columnWidth),
                  _factCell(
                    context,
                    'Última ubicación conocida',
                    displayCatalogName(c.location),
                    constraints.maxWidth,
                  ),
                ],
              );
            },
          ),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'Apariciones en episodios',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 4),
      Card.outlined(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            c.episodes.isEmpty
                ? 'Sin apariciones registradas'
                : c.episodes.length == 1
                ? '1 aparición'
                : '${c.episodes.length} apariciones',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
      if (widget.onOpenRelated != null &&
          firstName.isNotEmpty &&
          validPublicCatalogQuery(firstName)) ...[
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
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
        ),
      ],
      if (widget.onCopilot != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.onCopilot,
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const Text('Investigar con Astrolabio'),
          ),
        ),
    ];
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final systemBottomInset = MediaQuery.paddingOf(context).bottom;
    final contentPadding = isIos
        ? iosScrollPadding(
            context,
            const EdgeInsets.fromLTRB(20, 20, 20, 24),
            bottomBar: false,
          )
        : EdgeInsets.fromLTRB(20, 20, 20, systemBottomInset + 24);
    final body = CustomScrollView(
      slivers: [
        SliverPadding(
          padding: contentPadding,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: topItems,
            ),
          ),
        ),
      ],
    );
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: body,
      ),
    );
    if (isIos) {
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
          child: content,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Ficha de investigación')),
      body: content,
    );
  }

  Widget _factCell(
    BuildContext context,
    String label,
    String value,
    double width,
  ) => SizedBox(
    width: width,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}
