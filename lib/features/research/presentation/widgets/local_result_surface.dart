import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/character.dart';
import 'research_content.dart' show displayStatus, displaySpecies;

class LocalResultSurface extends StatefulWidget {
  const LocalResultSurface({
    super.key,
    required this.characters,
    required this.onOpen,
    this.summary,
  });
  final List<Character> characters;
  final void Function(Character) onOpen;
  final String? summary;
  @override
  State<LocalResultSurface> createState() => _LocalResultSurfaceState();
}

class _LocalResultSurfaceState extends State<LocalResultSurface> {
  late final MessageProcessor<ComponentImplementation> processor;
  SurfaceModel<ComponentImplementation>? surface;
  @override
  void initState() {
    super.initState();
    processor = MessageProcessor<ComponentImplementation>(
      catalogs: [basicCatalog()],
      onAction: (action) {
        if (!mounted ||
            action.surfaceId != 'local-results' ||
            !action.name.startsWith('open_')) {
          return;
        }
        final id = int.tryParse(action.name.substring(5));
        if (action.sourceComponentId != 'button_$id') return;
        final match = widget.characters.where((c) => c.id == id).firstOrNull;
        if (match != null) widget.onOpen(match);
      },
    );
    processor.model.onSurfaceCreated.subscribe((created) {
      surface = created;
    });
    final components = <Map<String, Object?>>[
      {
        'id': 'root',
        'component': 'Column',
        'children': [
          if (widget.summary != null) 'summary',
          for (final c in widget.characters) 'button_${c.id}',
        ],
      },
      if (widget.summary != null)
        {'id': 'summary', 'component': 'Text', 'text': widget.summary},
      for (final c in widget.characters) ...[
        {
          'id': 'button_${c.id}',
          'component': 'Button',
          'child': 'label_${c.id}',
          'action': {
            'event': {'name': 'open_${c.id}'},
          },
        },
        {
          'id': 'label_${c.id}',
          'component': 'Text',
          'text':
              '${c.name} · ${displayStatus(c.status)} · ${displaySpecies(c.species)}',
        },
      ],
    ];
    processor.processMessages([
      {
        'version': '1.0',
        'createSurface': {
          'surfaceId': 'local-results',
          'catalogId': BasicCatalog.v1_0Id,
        },
      },
      {
        'version': '1.0',
        'updateComponents': {
          'surfaceId': 'local-results',
          'components': components,
        },
      },
    ]);
  }

  @override
  void dispose() {
    processor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => surface == null
      ? const SizedBox.shrink()
      : A2uiSurface(surface: surface!);
}
