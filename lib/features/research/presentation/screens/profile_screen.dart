import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/ios_header.dart';
import '../providers/research_providers.dart';
import '../widgets/intelligence_settings.dart';
import '../../domain/entities/character.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.onSignOut});
  final VoidCallback onSignOut;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(
      researchControllerProvider.select(
        (s) => (s.value?.profile, s.value?.saved.length ?? 0),
      ),
    );
    final profile = model.$1, savedCount = model.$2;
    return ListView(
      padding: iosScrollPadding(
        context,
        const EdgeInsets.fromLTRB(20, 24, 20, 32),
        bottomBar: false,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                radius: 28,
                child: Icon(Icons.person_outline, size: 30),
              ),
              const SizedBox(height: 16),
              Text(
                profile == null ? '' : maskPhone(profile.phone),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                '$savedCount ${savedCount == 1 ? 'expediente guardado' : 'expedientes guardados'} en este dispositivo',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        if (profile != null)
          Card(child: IntelligenceSettings(profileId: profile.id)),
        const SizedBox(height: 28),
        OutlinedButton.icon(
          onPressed: onSignOut,
          icon: const Icon(Icons.logout),
          label: const Text('Cambiar de investigador'),
        ),
        const SizedBox(height: 12),
        Text(
          'Acceso de demostración: quien conozca el número y el código de demostración puede abrir este espacio en el dispositivo.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
