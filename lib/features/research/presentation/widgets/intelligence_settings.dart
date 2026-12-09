import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/intelligence_preferences.dart';
import '../providers/intelligence_settings_provider.dart';
import '../providers/local_model_status_provider.dart';

class IntelligenceSettings extends ConsumerStatefulWidget {
  const IntelligenceSettings({
    super.key,
    required this.profileId,
    this.compact = false,
  });
  final int profileId;
  final bool compact;

  @override
  ConsumerState<IntelligenceSettings> createState() =>
      _IntelligenceSettingsState();
}

class _IntelligenceSettingsState extends ConsumerState<IntelligenceSettings> {
  IntelligencePreferences? _lastCommitted;

  @override
  void didUpdateWidget(IntelligenceSettings oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profileId != widget.profileId) _lastCommitted = null;
  }

  @override
  Widget build(BuildContext context) {
    final profileId = widget.profileId;
    final compact = widget.compact;
    final settings = ref.watch(intelligenceSettingsProvider(profileId));
    if (!settings.isLoading && !settings.hasError && settings.value != null) {
      _lastCommitted = settings.value;
    }
    final visibleSettings = settings.isLoading && _lastCommitted != null
        ? AsyncData(_lastCommitted!)
        : settings;
    final status = ref.watch(localModelStatusProvider).value;
    final incompatible = _incompatible(status);
    return visibleSettings.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      skipError: false,
      loading: () => const ListTile(title: Text('Cargando preferencias…')),
      error: (_, _) => ListTile(
        title: const Text('No se pudieron cargar las preferencias.'),
        trailing: TextButton(
          onPressed: () => ref
              .read(intelligenceSettingsProvider(profileId).notifier)
              .retry(),
          child: const Text('Reintentar'),
        ),
      ),
      data: (value) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            dense: compact,
            contentPadding: compact ? EdgeInsets.zero : null,
            visualDensity: compact ? VisualDensity.compact : null,
            title: const Text('Cómo responde Astrolabio'),
            subtitle: Text(
              value.mode == IntelligenceMode.local && status == null
                  ? 'Comprobando opciones…'
                  : _modeLabel(
                      value.mode == IntelligenceMode.local && incompatible
                          ? IntelligenceMode.rules
                          : value.mode,
                    ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (context) => Consumer(
                builder: (context, ref, _) {
                  final currentState = ref.watch(
                    intelligenceSettingsProvider(profileId),
                  );
                  final current = currentState.hasError
                      ? null
                      : currentState.isLoading
                      ? _lastCommitted
                      : currentState.value;
                  final status = ref.watch(localModelStatusProvider).value;
                  final incompatible = _incompatible(status);
                  final showLocal =
                      const {
                        'available',
                        'downloadable',
                        'downloading',
                        'failed',
                        'disabled',
                        'not-ready',
                      }.contains(status) ||
                      (status == 'checking' &&
                          ref
                              .read(localModelStatusProvider.notifier)
                              .preparing);
                  if (current == null) {
                    return SafeArea(
                      child: ListTile(
                        title: const Text(
                          'No se pudieron cargar las preferencias.',
                        ),
                        trailing: TextButton(
                          onPressed: () => ref
                              .read(
                                intelligenceSettingsProvider(profileId)
                                    .notifier,
                              )
                              .retry(),
                          child: const Text('Reintentar'),
                        ),
                      ),
                    );
                  }
                  return SafeArea(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cómo responde Astrolabio',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Visibility(
                              visible: currentState.isLoading,
                              maintainSize: true,
                              maintainAnimation: true,
                              maintainState: true,
                              child: Semantics(
                                liveRegion: true,
                                child: const Text('Guardando preferencias…'),
                              ),
                            ),
                            for (final mode in [
                              IntelligenceMode.local,
                              IntelligenceMode.cloud,
                              IntelligenceMode.rules,
                            ])
                              if (mode != IntelligenceMode.local || showLocal)
                                MergeSemantics(
                                  child: Semantics(
                                    selected:
                                        current.mode == mode ||
                                        (current.mode ==
                                                IntelligenceMode.local &&
                                            incompatible &&
                                            mode == IntelligenceMode.rules),
                                    child: ListTile(
                                      title: Text(_modeLabel(mode)),
                                      trailing:
                                          (current.mode == mode ||
                                              (current.mode ==
                                                      IntelligenceMode.local &&
                                                  incompatible &&
                                                  mode ==
                                                      IntelligenceMode.rules))
                                          ? const Icon(Icons.check)
                                          : null,
                                      onTap: currentState.isLoading
                                          ? null
                                          : () => ref
                                                .read(
                                                  intelligenceSettingsProvider(
                                                    profileId,
                                                  ).notifier,
                                                )
                                                .savePreferences(
                                                  IntelligencePreferences(
                                                    mode: mode,
                                                    cloudConsent:
                                                        mode ==
                                                        IntelligenceMode.cloud,
                                                  ),
                                                ),
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (value.mode == IntelligenceMode.local && status != 'available')
            const _LocalModelStatus(),
        ],
      ),
    );
  }

  static bool _incompatible(String? status) =>
      status == 'ineligible' || status == 'unavailable';

  static String _modeLabel(IntelligenceMode mode) => switch (mode) {
    IntelligenceMode.automatic => 'Automático',
    IntelligenceMode.local => 'En el dispositivo',
    IntelligenceMode.cloud => 'En la nube',
    IntelligenceMode.rules => 'Respuestas básicas',
  };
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
