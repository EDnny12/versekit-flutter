import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/ios_header.dart';

import '../../domain/entities/character.dart';
import '../../domain/entities/research_models.dart';
import 'character_portrait.dart';

Widget researchFrame(
  BuildContext context,
  String eyebrow,
  String title,
  List<Widget> children, {
  bool underIosChrome = true,
}) => ListView(
  padding: underIosChrome
      ? iosScrollPadding(context, const EdgeInsets.fromLTRB(20, 24, 20, 32))
      : const EdgeInsets.fromLTRB(20, 24, 20, 32),
  children: [
    Text(
      eyebrow.toUpperCase(),
      style: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        letterSpacing: 2,
        fontWeight: FontWeight.bold,
        fontSize: 11,
      ),
    ),
    const SizedBox(height: 8),
    Text(
      title,
      style: Theme.of(context).textTheme.headlineMedium
          ?.copyWith(fontWeight: FontWeight.bold),
    ),
    const SizedBox(height: 22),
    ...children,
  ],
);
Widget researchEmpty(
  BuildContext context,
  String title,
  String message,
  String? action,
  VoidCallback? onTap, {
  IconData icon = Icons.radar,
}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 12),
  child: Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              icon,
              size: 36,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (action != null && onTap != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onTap, child: Text(action)),
          ],
        ],
      ),
    ),
  ),
);
Widget characterTile(
  BuildContext context,
  Character c,
  List<Dossier> saved,
  void Function(Character) onOpen,
) => Card(
  child: ListTile(
    contentPadding: const EdgeInsets.all(10),
    leading: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CharacterPortrait(characterId: c.id, width: 58, height: 58),
    ),
    title: Text(c.name),
    subtitle: Text('${displayStatus(c.status)} · ${displaySpecies(c.species)}'),
    trailing: saved.any((e) => e.character.id == c.id)
        ? const Icon(Icons.bookmark, semanticLabel: 'Expediente guardado')
        : const Icon(Icons.chevron_right),
    onTap: () => onOpen(c),
  ),
);

/// Search field shared by the public catalogue and local archive.
class ResearchSearchField extends StatelessWidget {
  const ResearchSearchField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.label,
    required this.onChanged,
    this.onSubmitted,
  });
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;
  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) => Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            onChanged: onChanged,
            onSubmitted: (_) => onSubmitted?.call(),
            textInputAction: TextInputAction.search,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              label: ExcludeSemantics(child: Text(label)),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: value.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpiar búsqueda',
                      onPressed: () {
                        controller.clear();
                        onChanged('');
                      },
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
      );
}

class StatusFilter extends StatelessWidget {
  const StatusFilter({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  static String label(String value) => switch (value) {
    'alive' => 'Con vida',
    'dead' => 'Fallecido',
    'unknown' => 'Desconocido',
    _ => 'Todos',
  };
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      OutlinedButton.icon(
        onPressed: () async {
          final selected = await showModalBottomSheet<String>(
            context: context,
            showDragHandle: true,
            builder: (context) => SafeArea(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Filtrar por estado',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      for (final option in ['', 'alive', 'dead', 'unknown'])
                        MergeSemantics(
                          child: Semantics(
                            selected: option == value,
                            child: ListTile(
                              title: Text(label(option)),
                              trailing: option == value
                                  ? const Icon(Icons.check)
                                  : null,
                              onTap: () => Navigator.pop(context, option),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
          if (context.mounted && selected != null) onChanged(selected);
        },
        icon: const Icon(Icons.tune),
        label: const Text('Filtros'),
      ),
      if (value.isNotEmpty)
        InputChip(
          label: Text('Estado: ${label(value)}'),
          deleteButtonTooltipMessage: 'Quitar filtro de estado',
          onDeleted: () => onChanged(''),
        ),
    ],
  );
}

String displayStatus(String value) => switch (value.toLowerCase()) {
  'alive' => 'Con vida',
  'dead' => 'Fallecido',
  'unknown' => 'Desconocido',
  _ => value,
};
String displaySpecies(String value) => switch (value.toLowerCase()) {
  'human' => 'Humano',
  'alien' => 'Extraterrestre',
  'humanoid' => 'Humanoide',
  'mythological creature' => 'Criatura mitológica',
  'animal' => 'Animal',
  'robot' => 'Robot',
  'disease' => 'Enfermedad',
  'unknown' => 'Desconocida',
  _ => value,
};
String? translatedCatalogType(String value) =>
    switch (value.trim().toLowerCase()) {
      'microverse inhabitant' => 'Habitante del microverso',
      "rick's toxic side" => 'Lado tóxico de Rick',
      'unknown' => 'Desconocido',
      _ => null,
    };
String displayGender(String value) => switch (value.toLowerCase()) {
  'female' => 'Femenino',
  'male' => 'Masculino',
  'genderless' => 'Sin género',
  'unknown' => 'Desconocido',
  _ => value,
};

String displayCatalogName(String value) =>
    value.trim().isEmpty || value.trim().toLowerCase() == 'unknown'
    ? 'Desconocido'
    : value;
