import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/ios_header.dart';
import '../providers/research_providers.dart';
import 'findings_screen.dart';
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
  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(
      researchControllerProvider.select((s) => s.value?.saved ?? const []),
    );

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
    filtered.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Archivo',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: const Text('Hallazgos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              final controller = ref.read(researchControllerProvider.notifier);
              final profile = ref
                  .read(researchControllerProvider)
                  .value
                  ?.profile;
              if (profile == null ||
                  !controller.effectsAllowed(
                    controller.effectEpoch,
                    profile.id,
                  )) {
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => FindingsScreen(
                    profile: profile.id,
                    epoch: controller.effectEpoch,
                  ),
                ),
              );
            },
          ),
        ),
        if (saved.isNotEmpty) ...[
          const SizedBox(height: 20),
          ResearchSearchField(
            controller: input,
            label: 'Buscar en expedientes',
            onChanged: (v) => setState(() => localQuery = v),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusFilter(
                value: status,
                onChanged: (value) => setState(() => status = value),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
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
            icon: saved.isEmpty ? Icons.bookmark_border : Icons.search_off,
          );
        }
        return characterTile(
          context,
          filtered[index - 1].character,
          saved,
          widget.onOpen,
        );
      },
    );
  }
}
