import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:material_ui/material_ui.dart';
// The pinned A2UI basic catalog uses Flutter's legacy Material theme.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;

import '../../domain/entities/character.dart';
import 'research_content.dart' show displayStatus, displaySpecies;

class LocalResultSurface extends StatefulWidget {
  const LocalResultSurface({
    super.key,
    required this.characters,
    required this.onOpen,
    this.summary,
    required this.source,
  });
  final List<Character> characters;
  final void Function(Character) onOpen;
  final String? summary;
  final String source;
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
      {'id': 'root', 'component': 'Card', 'child': 'content'},
      {
        'id': 'content',
        'component': 'Column',
        'children': [
          'source',
          if (widget.summary != null) 'summary',
          for (final c in widget.characters) 'card_${c.id}',
        ],
      },
      {
        'id': 'source',
        'component': 'Text',
        'text': widget.source,
        'variant': 'caption',
      },
      if (widget.summary != null)
        {'id': 'summary', 'component': 'Text', 'text': widget.summary},
      for (final c in widget.characters) ...[
        {'id': 'card_${c.id}', 'component': 'Card', 'child': 'row_${c.id}'},
        {
          'id': 'row_${c.id}',
          'component': 'Column',
          'children': ['name_${c.id}', 'details_${c.id}', 'button_${c.id}'],
        },
        {
          'id': 'name_${c.id}',
          'component': 'Text',
          'text': c.name,
          'variant': 'body',
        },
        {
          'id': 'details_${c.id}',
          'component': 'Text',
          'text': '${displayStatus(c.status)} · ${displaySpecies(c.species)}',
          'variant': 'caption',
        },
        {
          'id': 'button_${c.id}',
          'component': 'Button',
          'child': 'label_${c.id}',
          'variant': 'borderless',
          'action': {
            'event': {'name': 'open_${c.id}'},
          },
        },
        {
          'id': 'label_${c.id}',
          'component': 'Text',
          'text': 'Abrir ficha de ${c.name}',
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
  Widget build(BuildContext context) {
    if (surface == null) return const SizedBox.shrink();
    final appTheme = Theme.of(context);
    final colors = appTheme.colorScheme;
    final scheme =
        legacy.ColorScheme.fromSeed(
          seedColor: colors.primary,
          brightness: colors.brightness,
        ).copyWith(
          primary: colors.primary,
          onPrimary: colors.onPrimary,
          surface: colors.surface,
          onSurface: colors.onSurface,
          surfaceContainerLow: colors.surfaceContainerLow,
          onSurfaceVariant: colors.onSurfaceVariant,
        );
    return legacy.Theme(
      data: legacy.ThemeData(
        colorScheme: scheme,
        cardTheme: legacy.CardThemeData(color: appTheme.cardTheme.color),
      ),
      child: A2uiSurface(surface: surface!),
    );
  }
}
