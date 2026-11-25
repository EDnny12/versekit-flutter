import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/ios_header.dart';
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
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  String status = '';
  String order = 'recent';
  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(
      researchControllerProvider.select((s) => s.value?.saved ?? const []),
    );
    Widget tile(Character c) {
      final dossier = saved.firstWhere((d) => d.character.id == c.id);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          characterTile(context, c, saved, widget.onOpen),
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 6),
            child: Text(
              dossier.hasPortrait
                  ? 'Texto y retrato sin conexión'
                  : 'Texto sin conexión · retrato pendiente',
            ),
          ),
        ],
      );
    }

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
    if (order == 'name') {
      filtered.sort(
        (a, b) => a.character.name.toLowerCase().compareTo(
          b.character.name.toLowerCase(),
        ),
      );
    } else {
      filtered.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    }
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TU COLECCIÓN',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Archivo',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Text(
          '${saved.length} ${saved.length == 1 ? 'ficha guardada' : 'fichas guardadas'} en este dispositivo. Texto disponible sin conexión · ${saved.where((d) => d.hasPortrait).length} con retrato guardado.',
        ),
        const SizedBox(height: 16),
        ResearchSearchField(
          controller: input,
          label: 'Buscar en expedientes',
          onChanged: (v) => setState(() => localQuery = v),
        ),
        const SizedBox(height: 12),
        StatusFilter(
          value: status,
          onChanged: (value) => setState(() => status = value),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: order,
          decoration: const InputDecoration(labelText: 'Ordenar por'),
          items: const [
            DropdownMenuItem(value: 'recent', child: Text('Más recientes')),
            DropdownMenuItem(value: 'name', child: Text('Nombre')),
          ],
          onChanged: (value) => setState(() => order = value ?? 'recent'),
        ),
        const SizedBox(height: 16),
      ],
    );
    return ListView.builder(
      key: const ValueKey('archive-scroll'),
      padding: iosScrollPadding(
        context,
        const EdgeInsets.fromLTRB(20, 24, 20, 32),
      ),
      itemCount: filtered.isEmpty ? 2 : filtered.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return header;
        if (filtered.isEmpty) {
          return researchEmpty(
            context,
            saved.isEmpty ? 'Tu archivo está vacío' : 'Sin coincidencias',
            saved.isEmpty
                ? 'Explora el catálogo y guarda tu primera ficha.'
                : 'Prueba otro nombre o filtro.',
            saved.isEmpty ? 'Ir a explorar' : 'Limpiar filtros',
            saved.isEmpty
                ? widget.onExplore
                : () => setState(() {
                    input.clear();
                    localQuery = '';
                    status = '';
                  }),
          );
        }
        return tile(filtered[index - 1].character);
      },
    );
  }
}
