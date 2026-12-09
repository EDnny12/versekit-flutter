import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/ios_header.dart';
import '../../../../core/widgets/adaptive_loading_indicator.dart';
import '../../domain/entities/character.dart';
import '../../domain/entities/finding.dart';
import '../providers/findings_provider.dart';
import '../providers/research_providers.dart';
import '../widgets/finding_action.dart';
import '../widgets/research_content.dart';

String _date(BuildContext context, DateTime utc) {
  final local = utc.toLocal();
  final l10n = MaterialLocalizations.of(context);
  return '${l10n.formatMediumDate(local)} · ${l10n.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.onUpdate,
    this.updating = false,
    this.busy = false,
  });

  final double latitude, longitude;
  final DateTime recordedAt;
  final VoidCallback? onUpdate;
  final bool updating, busy;

  @override
  Widget build(BuildContext context) {
    final valid =
        latitude.isFinite &&
        longitude.isFinite &&
        latitude.abs() <= 90 &&
        longitude.abs() <= 180;
    return Card(
      margin: EdgeInsets.zero,
      semanticContainer: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  valid
                      ? Icons.check_circle_outline
                      : Icons.location_off_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    valid ? 'Ubicación obtenida' : 'Ubicación no disponible',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            if (valid) ...[
              const SizedBox(height: 8),
              SelectableText(
                'Latitud: ${latitude.toStringAsFixed(6)} · Longitud: ${longitude.toStringAsFixed(6)}',
              ),
            ],
            const SizedBox(height: 4),
            Text(
              _date(context, recordedAt),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (onUpdate != null || updating) ...[
              const SizedBox(height: 12),
              FindingAction(
                onPressed: busy ? null : onUpdate,
                icon: Icons.my_location,
                label: updating
                    ? 'Actualizando ubicación…'
                    : 'Actualizar ubicación',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Widget _shell(BuildContext context, String title, Widget body) {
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

class FindingEditor extends ConsumerStatefulWidget {
  const FindingEditor({
    super.key,
    required this.character,
    required this.profile,
    required this.epoch,
  });
  final Character character;
  final int profile, epoch;
  @override
  ConsumerState<FindingEditor> createState() => _FindingEditorState();
}

class _FindingEditorState extends ConsumerState<FindingEditor>
    with WidgetsBindingObserver {
  int get profile => widget.profile;
  int get epoch => widget.epoch;
  Character get character => widget.character;
  bool _saving = false;
  bool _locating = false;

  Future<void> _save(FindingEditorController controller) async {
    setState(() => _saving = true);
    try {
      await controller.save(character.id, character.name);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDiscard(FindingPhotoReservation reservation) async {
    final losesPhoto =
        reservation.hasPhoto && reservation.character != character.id;
    final message = losesPhoto
        ? 'Se descartará también la foto recuperada del otro personaje.'
        : 'La selección pendiente se descartará. Puedes elegir otra foto.';
    final confirmed = Theme.of(context).platform == TargetPlatform.iOS
        ? await GlassDialog.show<bool>(
            context: context,
            title: 'Descartar selección',
            message: message,
            actions: [
              GlassDialogAction(
                label: 'Cancelar',
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).pop(false),
              ),
              GlassDialogAction(
                label: 'Descartar',
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).pop(true),
              ),
            ],
          )
        : await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Descartar selección'),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Descartar'),
                ),
              ],
            ),
          );
    if (!mounted || confirmed != true) return;
    await ref
        .read(
          findingEditorControllerProvider(
            profile,
            epoch,
            character.id,
          ).notifier,
        )
        .discardPhotoConflict(reservation);
  }

  Future<void> _confirmLocation() async {
    const title = 'Ubicación para el hallazgo';
    const message =
        'VerseKit necesita tu ubicación actual para registrar este hallazgo. '
        'Si continúas, el sistema puede pedirte acceso a la ubicación mientras usas la app. '
        'Puedes rechazarlo o cancelar; sin ubicación no se puede guardar el hallazgo.';
    final confirmed = Theme.of(context).platform == TargetPlatform.iOS
        ? await GlassDialog.show<bool>(
            context: context,
            title: title,
            message: message,
            actions: [
              GlassDialogAction(
                label: 'Cancelar',
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).pop(false),
              ),
              GlassDialogAction(
                label: 'Continuar',
                isPrimary: true,
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).pop(true),
              ),
            ],
          )
        : await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text(title),
              content: const Text(message),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Continuar'),
                ),
              ],
            ),
          );
    if (!mounted || confirmed != true) return;
    setState(() => _locating = true);
    try {
      await ref
          .read(
            findingEditorControllerProvider(
              profile,
              epoch,
              character.id,
            ).notifier,
          )
          .locate();
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        ref
            .read(researchControllerProvider.notifier)
            .effectsAllowed(epoch, profile)) {
      ref
          .read(
            findingEditorControllerProvider(
              profile,
              epoch,
              character.id,
            ).notifier,
          )
          .recheckLocation();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(researchControllerProvider);
    if (!ref
        .read(researchControllerProvider.notifier)
        .effectsAllowed(epoch, profile)) {
      return const SizedBox.shrink();
    }
    final provider = findingEditorControllerProvider(
      profile,
      epoch,
      character.id,
    );
    final async = ref.watch(provider);
    ref.listen(provider, (previous, next) {
      if (next.value?.saved == true &&
          previous?.value?.saved != true &&
          context.mounted &&
          ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    });
    final draft = async.value;
    final controller = ref.read(provider.notifier);
    return _shell(
      context,
      'Registrar hallazgo',
      SingleChildScrollView(
        padding: iosScrollPadding(
          context,
          const EdgeInsets.all(20),
          bottomBar: false,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              character.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Añade tu ubicación y una foto para registrar el hallazgo.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (async.hasError)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Text('No se pudo abrir el almacenamiento.'),
              )
            else if (draft == null)
              const Center(child: AdaptiveLoadingIndicator())
            else ...[
              const SizedBox(height: 24),
              if (draft.position case final p?)
                _LocationCard(
                  latitude: p.latitude,
                  longitude: p.longitude,
                  recordedAt: p.recordedAt,
                  onUpdate: _confirmLocation,
                  updating: _locating,
                  busy: draft.busy,
                )
              else
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ubicación',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        FindingAction(
                          onPressed: draft.busy ? null : _confirmLocation,
                          icon: Icons.my_location,
                          label: _locating
                              ? 'Obteniendo ubicación…'
                              : 'Obtener ubicación actual',
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Foto',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (draft.photo == null && draft.position != null)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Añade una foto para guardar el hallazgo.',
                          ),
                        ),
                      if (draft.photo != null) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 200,
                            child: ColoredBox(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              child: Image.memory(
                                draft.photo!,
                                fit: BoxFit.contain,
                                cacheWidth: 800,
                                errorBuilder: (_, _, _) => const Center(
                                  child: Text('No se pudo mostrar la foto.'),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FindingAction(
                            onPressed: draft.busy || draft.photoRecoveryBlocked
                                ? null
                                : () => controller.pick(
                                    PhotoSource.camera,
                                    character,
                                  ),
                            icon: Icons.camera_alt_outlined,
                            label: 'Tomar foto',
                          ),
                          FindingAction(
                            onPressed: draft.busy || draft.photoRecoveryBlocked
                                ? null
                                : () => controller.pick(
                                    PhotoSource.gallery,
                                    character,
                                  ),
                            icon: Icons.photo_outlined,
                            label: 'Elegir foto',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (draft.message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(draft.message!),
                  ),
                ),
              if (draft.activePhotoRequest case final request?)
                TextButton(
                  onPressed: () => controller.discardActivePhoto(request),
                  child: const Text('Descartar selección en curso'),
                ),
              if (draft.photoRecoveryBlocked)
                TextButton(
                  onPressed: draft.busy ? null : controller.retryPhotoRecovery,
                  child: const Text('Reintentar recuperación'),
                ),
              if (draft.photoConflict case final conflict?)
                TextButton(
                  onPressed: draft.busy
                      ? null
                      : () => _confirmDiscard(conflict),
                  child: const Text('Descartar selección anterior'),
                ),
              const SizedBox(height: 16),
              FindingAction(
                prominent: true,
                onPressed:
                    draft.busy ||
                        draft.photoRecoveryBlocked ||
                        draft.operation == null ||
                        draft.position == null ||
                        draft.photo == null
                    ? null
                    : () => _save(controller),
                label: _saving ? 'Guardando…' : 'Guardar hallazgo',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class FindingsScreen extends ConsumerWidget {
  const FindingsScreen({super.key, required this.profile, required this.epoch});
  final int profile, epoch;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(researchControllerProvider);
    if (!ref
        .read(researchControllerProvider.notifier)
        .effectsAllowed(epoch, profile)) {
      return const SizedBox.shrink();
    }
    final records = ref.watch(findingListProvider(profile));
    return _shell(
      context,
      'Hallazgos',
      records.when(
        loading: () => const Center(child: AdaptiveLoadingIndicator()),
        error: (_, _) =>
            const Center(child: Text('No se pudieron cargar los hallazgos.')),
        data: (items) => items.isEmpty
            ? ListView(
                padding: iosScrollPadding(
                  context,
                  const EdgeInsets.all(20),
                  bottomBar: false,
                ),
                children: [
                  researchEmpty(
                    context,
                    'Aún no tienes hallazgos.',
                    'Abre una ficha de personaje para registrar el primero.',
                    null,
                    null,
                    icon: Icons.location_on_outlined,
                  ),
                ],
              )
            : ListView.builder(
                padding: iosScrollPadding(
                  context,
                  EdgeInsets.zero,
                  bottomBar: false,
                ),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final item = items[i];
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      trailing: const Icon(Icons.chevron_right),
                      title: Text(item.characterName),
                      subtitle: Text(_date(context, item.recordedAt)),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => FindingDetail(
                            finding: item,
                            profile: profile,
                            epoch: epoch,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class FindingDetail extends ConsumerWidget {
  const FindingDetail({
    super.key,
    required this.finding,
    required this.profile,
    required this.epoch,
  });
  final Finding finding;
  final int profile, epoch;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(researchControllerProvider);
    if (!ref
        .read(researchControllerProvider.notifier)
        .effectsAllowed(epoch, profile)) {
      return const SizedBox.shrink();
    }
    final photo = ref.watch(findingPhotoProvider(profile, finding.id));
    return _shell(
      context,
      'Detalle del hallazgo',
      ListView(
        padding: iosScrollPadding(
          context,
          const EdgeInsets.all(20),
          bottomBar: false,
        ),
        children: [
          Text(
            finding.characterName,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          _LocationCard(
            latitude: finding.latitude,
            longitude: finding.longitude,
            recordedAt: finding.recordedAt,
          ),
          const SizedBox(height: 24),
          photo.when(
            loading: () => const Center(child: AdaptiveLoadingIndicator()),
            error: (_, _) => const Text('No se pudo abrir la foto.'),
            data: (bytes) => bytes == null
                ? const Text('No se pudo abrir la foto.')
                : ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(
                      bytes,
                      cacheWidth: 1200,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          const Text('No se pudo abrir la foto.'),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
