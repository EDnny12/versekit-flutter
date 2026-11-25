import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/research_providers.dart';
import '../widgets/research_content.dart';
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
    return researchFrame(context, 'Investigador', 'Tu espacio', [
      Card(
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person_outline)),
          title: Text(profile == null ? '' : maskPhone(profile.phone)),
          subtitle: Text(
            '$savedCount ${savedCount == 1 ? 'expediente local' : 'expedientes locales'}',
          ),
        ),
      ),
      const SizedBox(height: 16),
      const Text(
        'La identificación es una demostración local, no una autenticación segura. Cualquier persona que conozca el número puede abrir este espacio en el dispositivo.',
      ),
      const SizedBox(height: 20),
      if (profile != null)
        Card(child: IntelligenceSettings(profileId: profile.id)),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: onSignOut,
        icon: const Icon(Icons.logout),
        label: const Text('Cambiar de investigador'),
      ),
    ], underIosChrome: false);
  }
}
