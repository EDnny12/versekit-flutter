import 'dart:async';

import 'package:flutter/services.dart';

import '../../../../core/widgets/ios_header.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/copilot_provider.dart';
import '../providers/local_model_status_provider.dart';
import '../models/character_source.dart';

import '../../domain/entities/character.dart';
import '../widgets/local_result_surface.dart';
import '../widgets/research_content.dart';

String _comparisonLabel(Character character, List<Character> candidates) {
  final label =
      '${character.name} · ${displayStatus(character.status)} · '
      '${displaySpecies(character.species)} · ${displayCatalogName(character.origin)} · '
      '${displayCatalogName(character.location)}';
  final same =
      candidates
          .where(
            (c) =>
                c.name == character.name &&
                c.status == character.status &&
                c.species == character.species &&
                c.origin == character.origin &&
                c.location == character.location,
          )
          .length >
      1;
  return same
      ? '$label · ${candidates.where((c) => c.name == character.name && c.origin == character.origin).toList().indexOf(character) + 1}'
      : label;
}

String _shortComparisonLabel(Character character, List<Character> candidates) {
  final label = '${character.name} · ${displayCatalogName(character.origin)}';
  final same =
      candidates
          .where(
            (c) => c.name == character.name && c.origin == character.origin,
          )
          .length >
      1;
  return same
      ? '$label · ${candidates.where((c) => c.name == character.name && c.origin == character.origin).toList().indexOf(character) + 1}'
      : label;
}

class _ComparisonResult extends StatelessWidget {
  const _ComparisonResult({
    required this.characters,
    required this.source,
    required this.onOpen,
  });

  final List<Character> characters;
  final String source;
  final void Function(Character) onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final first = characters[0], second = characters[1];
    final firstLabel = first.name == second.name
        ? _shortComparisonLabel(first, characters)
        : first.name;
    final secondLabel = first.name == second.name
        ? _shortComparisonLabel(second, characters)
        : second.name;
    final labels = [firstLabel, secondLabel];
    final rows = <(String, String, String)>[
      ('Estado', displayStatus(first.status), displayStatus(second.status)),
      (
        'Especie',
        displaySpecies(first.species),
        displaySpecies(second.species),
      ),
      (
        'Origen',
        displayCatalogName(first.origin),
        displayCatalogName(second.origin),
      ),
      (
        'Ubicación',
        displayCatalogName(first.location),
        displayCatalogName(second.location),
      ),
    ];
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) > 1.4 ||
        MediaQuery.sizeOf(context).width < 360;
    Widget characterLink(int index) => TextButton(
      onPressed: () => onOpen(characters[index]),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        alignment: Alignment.centerLeft,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(labels[index])),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Comparación', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(source, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (stacked)
                    for (var index = 0; index < characters.length; index++)
                      characterLink(index)
                  else
                    Row(
                      children: [
                        const SizedBox(width: 70),
                        for (var index = 0; index < characters.length; index++)
                          Expanded(child: characterLink(index)),
                      ],
                    ),
                  for (final (label, left, right) in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: stacked
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(label, style: theme.textTheme.labelLarge),
                                Text('$firstLabel · $left'),
                                Text('$secondLabel · $right'),
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 70,
                                  child: Text(
                                    label,
                                    style: theme.textTheme.labelMedium,
                                  ),
                                ),
                                Expanded(child: Text(left)),
                                Expanded(child: Text(right)),
                              ],
                            ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ExplorerContext {
  ExplorerContext({
    required this.query,
    required this.status,
    required this.ready,
    required List<Character> results,
  }) : results = List.unmodifiable(results);
  final String query;
  final String status;
  final bool ready;
  final List<Character> results;
}

class CopilotScreen extends ConsumerStatefulWidget {
  const CopilotScreen({
    super.key,
    required this.profileId,
    this.routeId = 0,
    required this.characters,
    required this.onOpen,
    this.contextLabel,
    this.subject,
    this.subjectSource = CharacterSource.publicCatalog,
    this.onOpenSubject,
    this.resolveSubject,
    this.explorer,
  });
  final int profileId;
  final int routeId;
  final List<Character> characters;
  final FutureOr<void> Function(Character) onOpen;
  final String? contextLabel;
  final Character? subject;
  final CharacterSource subjectSource;
  final FutureOr<void> Function(Character)? onOpenSubject;
  final Character? Function()? resolveSubject;
  final ExplorerContext? explorer;
  @override
  ConsumerState<CopilotScreen> createState() => _CopilotScreenState();
}

class _CopilotScreenState extends ConsumerState<CopilotScreen>
    with WidgetsBindingObserver {
  final input = TextEditingController();
  final queryFocus = FocusNode();
  final nameFocus = FocusNode();
  int _interactionVersion = 0;
  int _openRevision = 0;
  Animation<double>? _waitingTransition;
  AnimationStatusListener? _transitionListener;
  bool contextRemoved = false;
  bool showSubjectFacts = false;
  bool contextChanging = false;
  String? _submittedQuery;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant CopilotScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.explorer != widget.explorer ||
        oldWidget.subject != widget.subject ||
        oldWidget.subjectSource != widget.subjectSource ||
        oldWidget.contextLabel != widget.contextLabel ||
        oldWidget.profileId != widget.profileId ||
        oldWidget.routeId != widget.routeId) {
      contextChanging = true;
      contextRemoved = false;
      showSubjectFacts = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(
              copilotControllerProvider(
                oldWidget.profileId,
                routeId: oldWidget.routeId,
              ).notifier,
            )
            .cancel();
        ref.invalidate(
          copilotControllerProvider(
            oldWidget.profileId,
            routeId: oldWidget.routeId,
          ),
        );
        if (oldWidget.profileId != widget.profileId) {
          ref
              .read(
                copilotControllerProvider(
                  widget.profileId,
                  routeId: widget.routeId,
                ).notifier,
              )
              .cancel();
          ref.invalidate(
            copilotControllerProvider(
              widget.profileId,
              routeId: widget.routeId,
            ),
          );
        }
        setState(() => contextChanging = false);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(localModelStatusProvider.notifier).refresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      final controller = ref.read(
        copilotControllerProvider(
          widget.profileId,
          routeId: widget.routeId,
        ).notifier,
      );
      if (ref
          .read(
            copilotControllerProvider(
              widget.profileId,
              routeId: widget.routeId,
            ),
          )
          .loading) {
        controller.cancel();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _openRevision++;
    _clearTransitionListener();
    input.dispose();
    queryFocus.dispose();
    nameFocus.dispose();
    super.dispose();
  }

  void _clearTransitionListener() {
    final listener = _transitionListener;
    if (listener != null) _waitingTransition?.removeStatusListener(listener);
    _transitionListener = null;
    _waitingTransition = null;
  }

  void _openResult(
    Character character, {
    FutureOr<void> Function(Character)? open,
  }) {
    final route = ModalRoute.of(context);
    final revision = ++_openRevision;
    final interaction = _interactionVersion;
    _clearTransitionListener();
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(
      Future<void>.sync(() => (open ?? widget.onOpen)(character)).then((_) {
        if (!mounted || route == null || revision != _openRevision) return;
        void settle() {
          _clearTransitionListener();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted ||
                !route.isCurrent ||
                revision != _openRevision ||
                interaction != _interactionVersion) {
              return;
            }
            final focus = FocusManager.instance.primaryFocus;
            if (identical(focus, queryFocus) || identical(focus, nameFocus)) {
              focus?.unfocus();
              unawaited(
                SystemChannels.textInput.invokeMethod<void>('TextInput.hide'),
              );
            } else if (focus == null || focus is FocusScopeNode) {
              unawaited(
                SystemChannels.textInput.invokeMethod<void>('TextInput.hide'),
              );
            }
          });
        }

        final secondary = route.secondaryAnimation;
        if (secondary == null ||
            secondary.status == AnimationStatus.dismissed) {
          settle();
        } else {
          _waitingTransition = secondary;
          _transitionListener = (status) {
            if (status == AnimationStatus.dismissed) settle();
          };
          secondary.addStatusListener(_transitionListener!);
        }
      }),
    );
  }

  void search() {
    _submittedQuery = input.text.trim();
    FocusScope.of(context).unfocus();
    final controller = ref.read(
      copilotControllerProvider(
        widget.profileId,
        routeId: widget.routeId,
      ).notifier,
    );
    final normalized = input.text.toLowerCase().trim().replaceAll('é', 'e');
    if (!contextRemoved &&
        widget.explorer != null &&
        normalized == 'resultados de explorar') {
      controller.showExplorerResults(
        widget.explorer!.results,
        ready: widget.explorer!.ready,
      );
    } else if (!contextRemoved &&
        widget.subject != null &&
        RegExp(r'^[¿? ]*(resume este personaje|resumen del personaje)[?.! ]*$')
            .hasMatch(normalized)) {
      final subject = widget.resolveSubject == null
          ? widget.subject
          : widget.resolveSubject!();
      if (subject != null) {
        controller.subjectSummary(subject, widget.subjectSource);
      }
    } else if (!contextRemoved &&
        widget.subject != null &&
        RegExp(
          r'^[¿? ]*(en que episodios aparece|muestrame sus episodios)[?.! ]*$',
        ).hasMatch(normalized.replaceAll('é', 'e').replaceAll('á', 'a'))) {
      final subject = widget.resolveSubject == null
          ? widget.subject
          : widget.resolveSubject!();
      if (subject != null) {
        controller.subjectEpisodes(subject, widget.subjectSource);
      }
    } else {
      controller.submit(input.text, widget.characters);
    }
  }

  void _clearResults() {
    ref
        .read(
          copilotControllerProvider(
            widget.profileId,
            routeId: widget.routeId,
          ).notifier,
        )
        .clearResults();
    FocusScope.of(context).unfocus();
    input.clear();
    setState(() {
      _submittedQuery = null;
      showSubjectFacts = false;
    });
  }

  Widget _ideaAction(String label, String query, IconData icon) => ActionChip(
    avatar: Icon(icon, size: 18),
    label: Text(label),
    onPressed: () {
      input.text = query;
      search();
    },
  );

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(
      copilotControllerProvider(widget.profileId, routeId: widget.routeId),
    );
    final assistantExplanation = model.assistantExplanation;
    final currentIds = widget.characters.map((c) => c.id).toSet();
    final isLocalSearch =
        !model.publicResults &&
        model.nameSearchActive &&
        model.matches != null &&
        model.localSearchSource != null;
    final matches = isLocalSearch
        ? searchAstrolabioSaved(
            ref.read(searchSavedCharactersUseCaseProvider),
            widget.characters,
            model.activeName,
            model.filter,
          )
        : model.publicResults
        ? model.matches
        : model.matches
              ?.where((c) => currentIds.contains(c.id))
              .map(
                (c) => widget.characters.firstWhere(
                  (current) => current.id == c.id,
                ),
              )
              .toList();
    final membershipChanged =
        isLocalSearch &&
        (matches!
                .map((c) => c.id)
                .toSet()
                .difference(model.matches!.map((c) => c.id).toSet())
                .isNotEmpty ||
            model.matches!
                .map((c) => c.id)
                .toSet()
                .difference(matches.map((c) => c.id).toSet())
                .isNotEmpty);
    var summary = model.summary;
    if (!model.publicResults && summary != null) {
      if (model.message.contains('Preparación')) {
        final count = widget.characters.length;
        summary =
            '$count ${count == 1 ? 'expediente disponible' : 'expedientes disponibles'} en este dispositivo.';
      } else if (model.matches != null &&
          matches?.length != model.matches!.length) {
        summary = null;
      } else if (model.comparisonMode && matches?.length == 2) {
        final left = widget.characters.firstWhere(
          (c) => c.id == matches![0].id,
        );
        final right = widget.characters.firstWhere(
          (c) => c.id == matches![1].id,
        );
        summary = comparisonSummary(left, right);
      }
    }
    final displayMessage =
        (contextChanging
                ? 'Actualizando contexto…'
                : membershipChanged
                ? matches.isEmpty
                      ? '${model.localSearchSource} · No hay coincidencias en tus expedientes. Prueba otro nombre o explora el catálogo.'
                      : '${model.localSearchSource} · ${matches.length} ${matches.length == 1 ? 'coincidencia' : 'coincidencias'} en tus expedientes locales.'
                : model.message)
            .replaceAll('API pública', 'Catálogo público');
    final hasOutput =
        model.loading ||
        contextChanging ||
        model.matches != null ||
        model.summary != null ||
        model.comparisonFirst != null ||
        model.message != 'Escribe un nombre para buscar en tus expedientes.';
    return Listener(
      onPointerDown: (_) => _interactionVersion++,
      child: ListView(
        padding: iosScrollPadding(
          context,
          const EdgeInsets.fromLTRB(20, 24, 20, 32),
          bottomBar: false,
        ),
        children: [
          if (!hasOutput) ...[
            Text(
              'Explora el multiverso',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Pregunta por personajes, compara fichas o consulta lo que guardaste.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
          ],
          TextField(
            controller: input,
            focusNode: queryFocus,
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            onChanged: (_) {
              if (_submittedQuery != null) setState(() {});
            },
            decoration: InputDecoration(
              labelText: 'Consulta de investigación',
              hintText: '¿Qué quieres investigar?',
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerHigh,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
            onSubmitted: (_) => search(),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Tooltip(
              message: 'Enviar consulta',
              excludeFromSemantics: true,
              child: FilledButton.icon(
                onPressed: model.loading || contextChanging ? null : search,
                icon: const Icon(Icons.send),
                label: const Text('Enviar consulta'),
              ),
            ),
          ),
          if (hasOutput && !contextChanging) ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (_submittedQuery != null &&
                    input.text.trim() != _submittedQuery)
                  Text(
                    'Respuesta anterior',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                TextButton.icon(
                  onPressed: _clearResults,
                  icon: const Icon(Icons.close),
                  label: const Text('Limpiar resultados'),
                ),
              ],
            ),
          ],
          if (!model.loading && model.nameSearchActive && hasOutput)
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: Text(
                  'Refinar búsqueda · ${StatusFilter.label(model.filter)}',
                ),
                children: [
                  if (model.activeName.isNotEmpty || model.nameSearchActive)
                    TextFormField(
                      key: ValueKey('active-name-${model.surfaceRevision}'),
                      initialValue: model.activeName,
                      focusNode: nameFocus,
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      decoration: const InputDecoration(
                        labelText: 'Nombre del personaje',
                      ),
                      onChanged: (value) => ref
                          .read(
                            copilotControllerProvider(
                              widget.profileId,
                              routeId: widget.routeId,
                            ).notifier,
                          )
                          .setActiveName(value),
                    ),
                  if (!model.comparisonMode)
                    DropdownButtonFormField<String>(
                      key: ValueKey('filter-${model.filter}'),
                      initialValue: model.filter,
                      decoration: const InputDecoration(labelText: 'Estado'),
                      items: const [
                        DropdownMenuItem(value: '', child: Text('Todos')),
                        DropdownMenuItem(
                          value: 'alive',
                          child: Text('Con vida'),
                        ),
                        DropdownMenuItem(
                          value: 'dead',
                          child: Text('Fallecido'),
                        ),
                        DropdownMenuItem(
                          value: 'unknown',
                          child: Text('Desconocido'),
                        ),
                      ],
                      onChanged: (v) => ref
                          .read(
                            copilotControllerProvider(
                              widget.profileId,
                              routeId: widget.routeId,
                            ).notifier,
                          )
                          .setFilter(v ?? ''),
                    ),
                ],
              ),
            ),
          if (!contextRemoved &&
              widget.contextLabel != null &&
              (widget.subject != null || widget.explorer != null))
            Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                label: Text('Contexto: ${widget.contextLabel}'),
                deleteButtonTooltipMessage: 'Quitar contexto',
                onDeleted: () {
                  ref
                      .read(
                        copilotControllerProvider(
                          widget.profileId,
                          routeId: widget.routeId,
                        ).notifier,
                      )
                      .cancel();
                  ref.invalidate(
                    copilotControllerProvider(
                      widget.profileId,
                      routeId: widget.routeId,
                    ),
                  );
                  setState(() {
                    contextRemoved = true;
                    showSubjectFacts = false;
                  });
                },
              ),
            ),
          if (model.loading)
            Semantics(
              liveRegion: true,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        model.message == 'Escribe un nombre para buscar en tus expedientes.'
                            ? 'Consultando…'
                            : displayMessage,
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(
                              copilotControllerProvider(
                                widget.profileId,
                                routeId: widget.routeId,
                              ).notifier,
                            )
                            .cancel(),
                        child: const Text('Cancelar consulta'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (!contextChanging && assistantExplanation != null)
            Semantics(
              liveRegion: true,
              child: Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.auto_awesome_outlined, size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text(assistantExplanation)),
                    ],
                  ),
                ),
              ),
            ),
          if (!model.loading &&
              model.message !=
                  'Escribe un nombre para buscar en tus expedientes.' &&
              (contextChanging ||
                  matches == null ||
                  (matches.isEmpty && summary == null)))
            Semantics(liveRegion: true, child: Text(displayMessage)),
          if (!contextChanging &&
              model.comparisonFirst != null &&
              model.comparisonSecond != null) ...[
            const SizedBox(height: 12),
            for (final first in [true, false])
              Builder(
                builder: (context) {
                  final candidates =
                      (first ? model.comparisonFirst! : model.comparisonSecond!)
                          .where(
                            (c) =>
                                model.comparisonPublic ||
                                currentIds.contains(c.id),
                          )
                          .toList();
                  final chosen = first ? model.firstChoice : model.secondChoice;
                  final names = candidates.map((c) => c.name).toSet();
                  final groupLabel = names.length == 1
                      ? names.single
                      : first
                      ? 'Primer personaje'
                      : 'Segundo personaje';
                  if (candidates.length == 1 &&
                      chosen == candidates.single.id) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(groupLabel),
                        subtitle: Text(
                          _comparisonLabel(candidates.single, candidates),
                        ),
                        leading: const Icon(Icons.check_circle_outline),
                      ),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Elige una ficha de $groupLabel',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          key: ValueKey(
                            'comparison-${model.surfaceRevision}-$first',
                          ),
                          isExpanded: true,
                          itemHeight: null,
                          selectedItemBuilder: (context) => [
                            for (final c in candidates)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _shortComparisonLabel(c, candidates),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          initialValue: candidates.any((c) => c.id == chosen)
                              ? chosen
                              : null,
                          decoration: const InputDecoration(
                            hintText: 'Selecciona una ficha',
                          ),
                          items: [
                            for (final c in candidates)
                              DropdownMenuItem(
                                value: c.id,
                                child: Text(_comparisonLabel(c, candidates)),
                              ),
                          ],
                          onChanged: candidates.isEmpty
                              ? null
                              : (id) {
                                  if (id != null) {
                                    ref
                                        .read(
                                          copilotControllerProvider(
                                            widget.profileId,
                                            routeId: widget.routeId,
                                          ).notifier,
                                        )
                                        .chooseComparison(first: first, id: id);
                                  }
                                },
                        ),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed:
                  model.firstChoice == null ||
                      model.secondChoice == null ||
                      model.firstChoice == model.secondChoice ||
                      !(model.comparisonFirst?.any(
                            (c) =>
                                c.id == model.firstChoice &&
                                (model.comparisonPublic ||
                                    currentIds.contains(c.id)),
                          ) ??
                          false) ||
                      !(model.comparisonSecond?.any(
                            (c) =>
                                c.id == model.secondChoice &&
                                (model.comparisonPublic ||
                                    currentIds.contains(c.id)),
                          ) ??
                          false)
                  ? null
                  : () => ref
                        .read(
                          copilotControllerProvider(
                            widget.profileId,
                            routeId: widget.routeId,
                          ).notifier,
                        )
                        .compareChoices(widget.characters),
              child: const Text('Comparar seleccionados'),
            ),
          ],
          if (!contextChanging &&
              matches != null &&
              (matches.isNotEmpty || summary != null))
            model.comparisonResult && matches.length == 2
                ? _ComparisonResult(
                    characters: matches,
                    source: displayMessage,
                    onOpen: (character) {
                      final current = model.publicResults
                          ? model.matches
                                ?.where((c) => c.id == character.id)
                                .firstOrNull
                          : widget.characters
                                .where((c) => c.id == character.id)
                                .firstOrNull;
                      if (current != null) _openResult(current);
                    },
                  )
                : Semantics(
                    liveRegion: true,
                    child: LocalResultSurface(
                      summary: summary,
                      source: displayMessage,
                      key: ValueKey(
                        '${model.surfaceRevision}-$displayMessage-$summary-${matches.map((c) => '${c.id}:${c.name}:${c.status}:${c.species}').join(',')}',
                      ),
                      characters: matches,
                      onOpen: (character) {
                        final current = model.publicResults
                            ? model.matches
                                  ?.where((c) => c.id == character.id)
                                  .firstOrNull
                            : widget.characters
                                  .where((c) => c.id == character.id)
                                  .firstOrNull;
                        if (current != null) _openResult(current);
                      },
                    ),
                  ),
          if (!contextRemoved &&
              (widget.explorer != null || widget.subject != null))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!contextRemoved && widget.explorer != null) ...[
                    if (widget.explorer!.query.trim().isNotEmpty ||
                        widget.explorer!.status.isNotEmpty)
                      Text(
                        [
                          if (widget.explorer!.query.trim().isNotEmpty)
                            'Búsqueda: ${widget.explorer!.query}',
                          if (widget.explorer!.status.isNotEmpty)
                            'Estado: ${StatusFilter.label(widget.explorer!.status)}',
                        ].join(' · '),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ActionChip(
                        label: const Text('Ver resultados de esta búsqueda'),
                        onPressed: () {
                          input.text = 'Resultados de Explorar';
                          search();
                        },
                      ),
                    ),
                  ],
                  if (!contextRemoved && widget.subject != null) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ActionChip(
                        label: const Text('¿En qué episodios aparece?'),
                        onPressed: () {
                          final subject = widget.resolveSubject == null
                              ? widget.subject
                              : widget.resolveSubject!();
                          if (subject == null) return;
                          input.text = '¿En qué episodios aparece?';
                          _submittedQuery = input.text;
                          ref
                              .read(
                                copilotControllerProvider(
                                  widget.profileId,
                                  routeId: widget.routeId,
                                ).notifier,
                              )
                              .subjectEpisodes(subject, widget.subjectSource);
                        },
                      ),
                    ),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            title: Text(widget.subject!.name),
                            subtitle: Text(
                              'Ficha seleccionada · ${widget.subjectSource.label}',
                            ),
                          ),
                          OverflowBar(
                            children: [
                              TextButton(
                                onPressed: () {
                                  if (widget.resolveSubject != null &&
                                      widget.resolveSubject!() == null) {
                                    return;
                                  }
                                  setState(
                                    () => showSubjectFacts = !showSubjectFacts,
                                  );
                                },
                                child: Text(
                                  showSubjectFacts
                                      ? 'Ocultar datos'
                                      : 'Consultar datos',
                                ),
                              ),
                              TextButton(
                                onPressed: () => _openResult(
                                  widget.subject!,
                                  open: widget.onOpenSubject,
                                ),
                                child: const Text('Abrir ficha'),
                              ),
                            ],
                          ),
                          if (showSubjectFacts)
                            ListTile(
                              title: Text(
                                '${displayStatus(widget.subject!.status)} · ${displaySpecies(widget.subject!.species)}',
                              ),
                              subtitle: Text(
                                'Origen: ${displayCatalogName(widget.subject!.origin)}\nUbicación: ${displayCatalogName(widget.subject!.location)}\nEpisodios: ${widget.subject!.episodes.length}\nFuente: ${widget.subjectSource.label}',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (!hasOutput) ...[
            const SizedBox(height: 24),
            Text(
              'Prueba una consulta',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ideaAction(
                  'Ver mi archivo',
                  'Mis expedientes',
                  Icons.bookmark_outline,
                ),
                _ideaAction(
                  'Comparar a Rick y Morty',
                  'Compara Rick Sanchez y Morty Smith',
                  Icons.compare_arrows,
                ),
                _ideaAction(
                  'Disponible sin conexión',
                  'Qué tengo disponible sin conexión',
                  Icons.offline_bolt_outlined,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
