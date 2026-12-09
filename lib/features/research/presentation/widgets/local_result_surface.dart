import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/basic_catalog.dart';
import 'package:material_ui/material_ui.dart';
// The pinned A2UI basic catalog uses Flutter's legacy Material theme.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;

import '../../domain/entities/character.dart';
import 'research_content.dart'
    show displayStatus, displaySpecies, displayCatalogName;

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
    String detailsFor(Character character) {
      final sameName = widget.characters
          .where((other) => other.name == character.name)
          .toList();
      final sameDetails = sameName.where(
        (other) =>
            other.status == character.status &&
            other.species == character.species &&
            other.origin == character.origin,
      );
      return '${displayStatus(character.status)} · ${displaySpecies(character.species)}'
          '${sameName.length > 1 ? ' · ${displayCatalogName(character.origin)}' : ''}'
          '${sameDetails.length > 1 ? ' · Ficha ${character.id}' : ''}';
    }

    final components = <Map<String, Object?>>[
      {
        'id': 'root',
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
        {'id': 'card_${c.id}', 'component': 'Card', 'child': 'button_${c.id}'},
        {
          'id': 'button_${c.id}',
          'component': 'Button',
          'child': 'row_${c.id}',
          'variant': 'borderless',
          '@accessibility': {'description': 'Abrir ficha'},
          'action': {
            'event': {'name': 'open_${c.id}'},
          },
        },
        {
          'id': 'row_${c.id}',
          'component': 'Row',
          'align': 'center',
          'children': ['facts_${c.id}', 'arrow_${c.id}'],
        },
        {
          'id': 'facts_${c.id}',
          'component': 'Column',
          'weight': 1,
          'children': ['name_${c.id}', 'details_${c.id}'],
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
          'text': detailsFor(c),
          'variant': 'caption',
        },
        {'id': 'arrow_${c.id}', 'component': 'Icon', 'name': 'arrowForward'},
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
        cardTheme: legacy.CardThemeData(
          color: appTheme.cardTheme.color,
          shape: legacy.RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        textButtonTheme: legacy.TextButtonThemeData(
          style: legacy.TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            alignment: AlignmentDirectional.centerStart,
            foregroundColor: colors.onSurface,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.source.contains('Comparación')
                ? 'Comparación'
                : widget.characters.isEmpty
                ? 'Respuesta'
                : 'Resultados',
            style: appTheme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          DefaultTextStyle.merge(
            style:
                appTheme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ) ??
                const TextStyle(fontWeight: FontWeight.w600),
            child: A2uiSurface(surface: surface!),
          ),
        ],
      ),
    );
  }
}
