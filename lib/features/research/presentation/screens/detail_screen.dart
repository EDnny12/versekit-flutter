import 'package:animations/animations.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../../../core/widgets/ios_header.dart';

import '../../domain/entities/character.dart';
import '../providers/research_providers.dart';

class DetailScreen extends ConsumerStatefulWidget {
  const DetailScreen({
    super.key,
    required this.character,
    required this.profileId,
  });
  final Character character;
  final int profileId;
  @override
  ConsumerState<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends ConsumerState<DetailScreen> {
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
    final body = ListView(
      padding: iosScrollPadding(
        context,
        const EdgeInsets.all(20),
        bottomBar: false,
      ),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.network(
            c.image,
            height: 240,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              height: 160,
              color: const Color(0xff162431),
              child: const Icon(Icons.person_outline, size: 64),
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
        const SizedBox(height: 12),
        Text(
          savedAt == null
              ? 'Esta ficha aún no está guardada.'
              : 'Datos disponibles sin conexión · imagen no descargada\nGuardado: ${DateTime.parse(savedAt).toLocal().toString().substring(0, 16)}',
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
        const SizedBox(height: 20),
        Card(
          child: Column(
            children: [
              _row('Estado', c.status),
              _row('Especie', c.species),
              _row('Tipo', c.type),
              _row('Género', c.gender),
              _row('Origen', c.origin),
              _row('Última ubicación conocida', c.location),
              _row('Episodios', '${c.episodes.length} participaciones'),
            ],
          ),
        ),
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
