import '../../../../core/widgets/ios_header.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/copilot_provider.dart';
import '../providers/intelligence_settings_provider.dart';
import '../providers/local_model_status_provider.dart';
import '../providers/composition_providers.dart';
import '../../domain/entities/intelligence_preferences.dart';

import '../../domain/entities/character.dart';
import '../widgets/local_result_surface.dart';

class CopilotScreen extends ConsumerStatefulWidget {
  const CopilotScreen({
    super.key,
    required this.profileId,
    required this.characters,
    required this.onOpen,
  });
  final int profileId;
  final List<Character> characters;
  final void Function(Character) onOpen;
  @override
  ConsumerState<CopilotScreen> createState() => _CopilotScreenState();
}

class _CopilotScreenState extends ConsumerState<CopilotScreen>
    with WidgetsBindingObserver {
  final input = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(localModelStatusProvider.notifier).refresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      final controller = ref.read(
        copilotControllerProvider(widget.profileId).notifier,
      );
      if (ref.read(copilotControllerProvider(widget.profileId)).loading) {
        controller.cancel();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    input.dispose();
    super.dispose();
  }

  void search() => ref
      .read(copilotControllerProvider(widget.profileId).notifier)
      .submit(input.text, widget.characters);

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(copilotControllerProvider(widget.profileId));
    final currentIds = widget.characters.map((c) => c.id).toSet();
    final isLocalSearch =
        !model.publicResults &&
        model.nameSearchActive &&
        model.matches != null &&
        model.localSearchSource != null;
    final matches = isLocalSearch
        ? ref
              .read(searchSavedCharactersUseCaseProvider)
              .execute(widget.characters, model.activeName, model.filter)
              .take(20)
              .toList()
        : model.publicResults
        ? model.matches
        : model.matches?.where((c) => currentIds.contains(c.id)).toList();
    final membershipChanged =
        isLocalSearch &&
        (matches!
                .map((c) => c.id)
                .toSet()
                .difference(model.matches!.map((c) => c.id).toSet())
                .isNotEmpty ||
            model.matches!
                .map((c) => c.id)
                .toSet()
                .difference(matches.map((c) => c.id).toSet())
                .isNotEmpty);
    var summary = model.summary;
    if (!model.publicResults && summary != null) {
      if (model.message.contains('Preparación')) {
        final count = widget.characters.length;
        summary =
            '$count ${count == 1 ? 'expediente disponible' : 'expedientes disponibles'} en este dispositivo.';
      } else if (model.matches != null &&
          matches?.length != model.matches!.length) {
        summary = null;
      } else if (model.message.contains('Comparación') &&
          matches?.length == 2) {
        final left = widget.characters.firstWhere(
          (c) => c.id == matches![0].id,
        );
        final right = widget.characters.firstWhere(
          (c) => c.id == matches![1].id,
        );
        summary =
            '${left.name}: ${left.status}, ${left.species} · ${right.name}: ${right.status}, ${right.species}';
      }
    }
    return ListView(
      padding: iosScrollPadding(
        context,
        const EdgeInsets.fromLTRB(20, 24, 20, 32),
      ),
      children: [
        Text(
          'VERSE COPILOT',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            letterSpacing: 2,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Investiga con claridad',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        const Text(
          'Escribe un nombre para buscar en tus expedientes, «Busca a Rick» para consultar el catálogo o pregunta qué tienes sin conexión.',
        ),
        _IntelligenceSettings(profileId: widget.profileId),
        const SizedBox(height: 20),
        TextField(
          controller: input,
          decoration: const InputDecoration(
            labelText: 'Consulta de investigación',
            prefixIcon: Icon(Icons.search),
          ),
          onSubmitted: (_) => search(),
        ),
        const SizedBox(height: 12),
        if (model.activeName.isNotEmpty || model.nameSearchActive)
          TextFormField(
            key: ValueKey('active-name-${model.surfaceRevision}'),
            initialValue: model.activeName,
            decoration: const InputDecoration(labelText: 'Nombre activo'),
            onChanged: (value) => ref
                .read(copilotControllerProvider(widget.profileId).notifier)
                .setActiveName(value),
          ),
        if (!model.comparisonMode)
          DropdownButtonFormField<String>(
            key: ValueKey('filter-${model.filter}'),
            initialValue: model.filter,
            decoration: const InputDecoration(labelText: 'Estado'),
            items: const [
              DropdownMenuItem(value: '', child: Text('Todos')),
              DropdownMenuItem(value: 'alive', child: Text('Con vida')),
              DropdownMenuItem(value: 'dead', child: Text('Fallecido')),
              DropdownMenuItem(value: 'unknown', child: Text('Desconocido')),
            ],
            onChanged: (v) => ref
                .read(copilotControllerProvider(widget.profileId).notifier)
                .setFilter(v ?? ''),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: model.loading ? null : search,
          icon: const Icon(Icons.search),
          label: const Text('Preguntar a Copilot'),
        ),
        if (model.loading)
          TextButton(
            onPressed: () => ref
                .read(copilotControllerProvider(widget.profileId).notifier)
                .cancel(),
            child: const Text('Cancelar consulta'),
          ),
        const SizedBox(height: 20),
        Text(
          membershipChanged
              ? matches.isEmpty
                    ? '${model.localSearchSource} · No hay coincidencias en tus expedientes. Prueba otro nombre o explora el catálogo.'
                    : '${model.localSearchSource} · ${matches.length} ${matches.length == 1 ? 'coincidencia' : 'coincidencias'} en tus expedientes locales.'
              : model.message,
        ),
        if (model.comparisonFirst != null &&
            model.comparisonSecond != null) ...[
          const SizedBox(height: 12),
          for (final first in [true, false])
            Builder(
              builder: (context) {
                final candidates =
                    (first ? model.comparisonFirst! : model.comparisonSecond!)
                        .where(
                          (c) =>
                              model.comparisonPublic ||
                              currentIds.contains(c.id),
                        )
                        .toList();
                final chosen = first ? model.firstChoice : model.secondChoice;
                return DropdownButtonFormField<int>(
                  key: ValueKey('comparison-${model.surfaceRevision}-$first'),
                  initialValue: candidates.any((c) => c.id == chosen)
                      ? chosen
                      : null,
                  decoration: InputDecoration(
                    labelText: first ? 'Primer personaje' : 'Segundo personaje',
                  ),
                  items: [
                    for (final c in candidates)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          '${c.name} · ${c.status} · #${c.id}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: candidates.isEmpty
                      ? null
                      : (id) {
                          if (id != null) {
                            ref
                                .read(
                                  copilotControllerProvider(widget.profileId)
                                      .notifier,
                                )
                                .chooseComparison(first: first, id: id);
                          }
                        },
                );
              },
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => ref
                .read(copilotControllerProvider(widget.profileId).notifier)
                .compareChoices(widget.characters),
            child: const Text('Comparar seleccionados'),
          ),
        ],
        if (matches != null && (matches.isNotEmpty || summary != null))
          LocalResultSurface(
            summary: summary,
            key: ValueKey(
              '${model.surfaceRevision}-$summary-${matches.map((c) => '${c.id}:${c.name}:${c.status}:${c.species}').join(',')}',
            ),
            characters: matches,
            onOpen: (character) {
              final current = model.publicResults
                  ? model.matches
                        ?.where((c) => c.id == character.id)
                        .firstOrNull
                  : widget.characters
                        .where((c) => c.id == character.id)
                        .firstOrNull;
              if (current != null) widget.onOpen(current);
            },
          ),
      ],
    );
  }
}

class _IntelligenceSettings extends ConsumerWidget {
  const _IntelligenceSettings({required this.profileId});
  final int profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(intelligenceSettingsProvider(profileId));
    final connection = ref.watch(publicConnectionProvider);
    final configured = ref.watch(cloudConfiguredProvider);
    return ExpansionTile(
      title: const Text('Ajustes de inteligencia'),
      subtitle: const Text('El resultado indica el motor utilizado.'),
      children: [
        settings.when(
          loading: () => const ListTile(title: Text('Cargando preferencias…')),
          error: (_, _) => ListTile(
            title: const Text(
              'No se pudieron guardar o cargar las preferencias.',
            ),
            trailing: TextButton(
              onPressed: () =>
                  ref.invalidate(intelligenceSettingsProvider(profileId)),
              child: const Text('Reintentar'),
            ),
          ),
          data: (value) => Column(
            children: [
              DropdownButtonFormField<IntelligenceMode>(
                initialValue: value.mode,
                decoration: const InputDecoration(
                  labelText: 'Modo de inteligencia',
                ),
                items: const [
                  DropdownMenuItem(
                    value: IntelligenceMode.automatic,
                    child: Text('Automático'),
                  ),
                  DropdownMenuItem(
                    value: IntelligenceMode.local,
                    child: Text('Solo IA local'),
                  ),
                  DropdownMenuItem(
                    value: IntelligenceMode.cloud,
                    child: Text('IA en la nube'),
                  ),
                  DropdownMenuItem(
                    value: IntelligenceMode.rules,
                    child: Text('Sin IA generativa'),
                  ),
                ],
                onChanged: (mode) {
                  if (mode != null) {
                    ref
                        .read(intelligenceSettingsProvider(profileId).notifier)
                        .savePreferences(value.copyWith(mode: mode));
                  }
                },
              ),
              SwitchListTile(
                title: const Text('Autorizar IA en la nube'),
                subtitle: const Text(
                  'Las solicitudes públicas aptas pueden enviarse a Gemini mediante Firebase AI Logic. Puedes revocar el permiso aquí.',
                ),
                value: value.cloudConsent,
                onChanged: (allowed) => ref
                    .read(intelligenceSettingsProvider(profileId).notifier)
                    .savePreferences(value.copyWith(cloudConsent: allowed)),
              ),
              ListTile(
                title: Text(
                  !configured
                      ? 'Gemini no configurado'
                      : !value.cloudConsent ||
                            value.mode == IntelligenceMode.local ||
                            value.mode == IntelligenceMode.rules
                      ? 'Gemini desactivado'
                      : connection == ConnectivityState.offline
                      ? 'Gemini sin conexión'
                      : 'Gemini disponible para intentar',
                ),
                subtitle: Text(
                  !configured
                      ? 'La aplicación necesita configuración de Firebase para usar la nube.'
                      : !value.cloudConsent ||
                            value.mode == IntelligenceMode.local ||
                            value.mode == IntelligenceMode.rules
                      ? 'Revisa el modo y el permiso de nube.'
                      : connection == ConnectivityState.offline
                      ? 'Conéctate para intentar la nube; puedes usar reglas o IA local.'
                      : 'La disponibilidad se confirmará al realizar una solicitud apta.',
                ),
              ),
              const _LocalModelStatus(),
              const ListTile(
                title: Text('Asistente por reglas disponible'),
                subtitle: Text(
                  'Los proveedores de IA dependen de la configuración y del dispositivo.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LocalModelStatus extends ConsumerWidget {
  const _LocalModelStatus();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(localModelStatusProvider);
    return status.when(
      loading: () =>
          const ListTile(title: Text('Comprobando modelo en dispositivo…')),
      error: (_, _) =>
          const ListTile(title: Text('Modelo en dispositivo no disponible')),
      data: (value) => ListTile(
        title: Text(switch (value) {
          'checking' => 'Comprobando modelo en dispositivo…',
          'failed' => 'No se pudo preparar el modelo en dispositivo',
          'available' => 'Modelo en dispositivo disponible',
          'downloadable' => 'Modelo en dispositivo requiere preparación',
          'downloading' => 'Modelo en dispositivo descargándose',
          'ineligible' => 'Este dispositivo no admite Apple Intelligence',
          'disabled' => 'Activa Apple Intelligence en Ajustes',
          'not-ready' => 'El modelo de Apple Intelligence aún no está listo',
          _ => 'Modelo en dispositivo no disponible',
        }),
        subtitle: switch (value) {
          'downloadable' => const Text(
            'La preparación puede usar red, espacio y tiempo.',
          ),
          'failed' => const Text(
            'Comprueba la conexión y vuelve a intentarlo.',
          ),
          'disabled' => const Text(
            'Revisa Apple Intelligence y Siri en Ajustes.',
          ),
          'not-ready' => const Text(
            'Espera a que el sistema termine de preparar el modelo.',
          ),
          _ => null,
        },
        trailing: value == 'downloadable' || value == 'failed'
            ? TextButton(
                onPressed: () =>
                    ref.read(localModelStatusProvider.notifier).prepare(),
                child: Text(value == 'failed' ? 'Reintentar' : 'Preparar'),
              )
            : null,
      ),
    );
  }
}
