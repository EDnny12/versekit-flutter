import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/intelligence_preferences.dart';
import '../providers/intelligence_settings_provider.dart';
import '../providers/local_model_status_provider.dart';
import '../providers/composition_providers.dart';

class IntelligenceSettings extends ConsumerWidget {
  const IntelligenceSettings({super.key, required this.profileId});
  final int profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(intelligenceSettingsProvider(profileId));
    final connection = ref.watch(publicConnectionProvider);
    final configured = ref.watch(cloudConfiguredProvider);
    final status = ref.watch(localModelStatusProvider).value;
    final incompatible = _incompatible(status);
    return settings.when(
      loading: () => const ListTile(title: Text('Cargando preferencias…')),
      error: (_, _) => ListTile(
        title: const Text('No se pudieron cargar las preferencias.'),
        trailing: TextButton(
          onPressed: () =>
              ref.invalidate(intelligenceSettingsProvider(profileId)),
          child: const Text('Reintentar'),
        ),
      ),
      data: (value) => ListTile(
        title: const Text('Cómo responde Copilot'),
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
              final current = ref
                  .watch(intelligenceSettingsProvider(profileId))
                  .value;
              final status = ref.watch(localModelStatusProvider).value;
              final incompatible = _incompatible(status);
              final showLocal = status != null && !incompatible;
              if (current == null) {
                return SafeArea(
                  child: ListTile(
                    title: const Text(
                      'No se pudieron cargar las preferencias.',
                    ),
                    trailing: TextButton(
                      onPressed: () => ref.invalidate(
                        intelligenceSettingsProvider(profileId),
                      ),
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
                          'Cómo responde Copilot',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        for (final mode in IntelligenceMode.values)
                          if (mode != IntelligenceMode.local || showLocal)
                            MergeSemantics(
                              child: Semantics(
                                selected:
                                    current.mode == mode ||
                                    (current.mode == IntelligenceMode.local &&
                                        incompatible &&
                                        mode == IntelligenceMode.rules),
                                child: ListTile(
                                  title: Text(_modeLabel(mode)),
                                  trailing:
                                      (current.mode == mode ||
                                          (current.mode ==
                                                  IntelligenceMode.local &&
                                              incompatible &&
                                              mode == IntelligenceMode.rules))
                                      ? const Icon(Icons.check)
                                      : null,
                                  onTap: () => ref
                                      .read(
                                        intelligenceSettingsProvider(profileId)
                                            .notifier,
                                      )
                                      .savePreferences(
                                        current.copyWith(mode: mode),
                                      ),
                                ),
                              ),
                            ),
                        if (current.mode == IntelligenceMode.automatic ||
                            current.mode == IntelligenceMode.cloud ||
                            current.cloudConsent)
                          SwitchListTile(
                            title: const Text('Permitir respuestas en la nube'),
                            subtitle: Text(
                              !configured
                                  ? 'La nube no está configurada en esta aplicación.'
                                  : connection == ConnectivityState.offline
                                  ? 'Sin conexión. Las consultas públicas compatibles se envían a Gemini cuando está disponible. Puedes retirar el permiso.'
                                  : 'Las consultas públicas compatibles se envían a Gemini. Puedes retirar el permiso en cualquier momento.',
                            ),
                            value: current.cloudConsent,
                            onChanged: (allowed) => ref
                                .read(
                                  intelligenceSettingsProvider(profileId)
                                      .notifier,
                                )
                                .savePreferences(
                                  current.copyWith(cloudConsent: allowed),
                                ),
                          ),
                        if (showLocal &&
                            (current.mode == IntelligenceMode.local ||
                                current.mode == IntelligenceMode.automatic))
                          const _LocalModelStatus(),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static bool _incompatible(String? status) =>
      status == 'ineligible' || status == 'unavailable';

  static String _modeLabel(IntelligenceMode mode) => switch (mode) {
    IntelligenceMode.automatic => 'Automático',
    IntelligenceMode.local => 'En este dispositivo',
    IntelligenceMode.cloud => 'En la nube',
    IntelligenceMode.rules => 'Sin IA',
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
