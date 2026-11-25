import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/research_providers.dart';
import '../widgets/research_content.dart';
import '../../domain/entities/character.dart';

class ArchiveScreen extends ConsumerStatefulWidget {
  const ArchiveScreen({
    super.key,
    required this.onOpen,
    required this.onExplore,
  });
  final void Function(Character) onOpen;
  final VoidCallback onExplore;
  @override
  ConsumerState<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends ConsumerState<ArchiveScreen> {
  String localQuery = '';
  String status = '';
  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(
      researchControllerProvider.select((s) => s.value?.saved ?? const []),
    );
    Widget tile(Character c) => characterTile(context, c, saved, widget.onOpen);
    final filtered = saved
        .where(
          (e) => e.character.name.toLowerCase().contains(
            localQuery.toLowerCase().trim(),
          ),
        )
        .where(
          (e) => status.isEmpty || e.character.status.toLowerCase() == status,
        )
        .toList();
    return researchFrame(
      context,
      'Verse Archive · Expedition Mode',
      'Tus expedientes',
      [
        Text(
          '${saved.length} fichas guardadas en este dispositivo. El texto está disponible sin conexión; las imágenes requieren conexión.',
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: (v) => setState(() => localQuery = v),
          decoration: const InputDecoration(
            labelText: 'Buscar en expedientes',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: status,
          decoration: const InputDecoration(labelText: 'Estado'),
          items: const [
            DropdownMenuItem(value: '', child: Text('Todos')),
            DropdownMenuItem(value: 'alive', child: Text('Con vida')),
            DropdownMenuItem(value: 'dead', child: Text('Fallecido')),
            DropdownMenuItem(value: 'unknown', child: Text('Desconocido')),
          ],
          onChanged: (value) => setState(() => status = value ?? ''),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          researchEmpty(
            context,
            saved.isEmpty ? 'Tu archivo está vacío' : 'Sin coincidencias',
            saved.isEmpty
                ? 'Explora el catálogo y guarda tu primera ficha.'
                : 'Prueba otro nombre.',
            'Ir a explorar',
            widget.onExplore,
          )
        else
          ...filtered.map((e) => tile(e.character)),
      ],
    );
  }
}
