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
import '../widgets/intelligence_settings.dart';
import '../widgets/research_content.dart';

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
  bool showComparisonExample = false;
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
    FocusScope.of(context).unfocus();
    final controller = ref.read(
      copilotControllerProvider(
        widget.profileId,
        routeId: widget.routeId,
      ).notifier,
    );
    final normalized = input.text.toLowerCase().trim().replaceAll('é', 'e');
    if (!contextRemoved &&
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

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(
      copilotControllerProvider(widget.profileId, routeId: widget.routeId),
    );
    final currentIds = widget.characters.map((c) => c.id).toSet();
    final isLocalSearch =
        !model.publicResults &&
        model.nameSearchActive &&
        model.matches != null &&
        model.localSearchSource != null;
    final matches = isLocalSearch
        ? ref
              .read(searchSavedCharactersUseCaseProvider)
              .execute(widget.characters, model.activeName, model.filter)
              .take(20)
              .toList()
        : model.publicResults
        ? model.matches
        : model.matches?.where((c) => currentIds.contains(c.id)).toList();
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
      } else if (model.message.contains('Comparación') &&
          matches?.length == 2) {
        final left = widget.characters.firstWhere(
          (c) => c.id == matches![0].id,
        );
        final right = widget.characters.firstWhere(
          (c) => c.id == matches![1].id,
        );
        summary = comparisonSummary(left, right);
      }
    }
    final displayMessage = contextChanging
        ? 'Actualizando contexto…'
        : membershipChanged
        ? matches.isEmpty
              ? '${model.localSearchSource} · No hay coincidencias en tus expedientes. Prueba otro nombre o explora el catálogo.'
              : '${model.localSearchSource} · ${matches.length} ${matches.length == 1 ? 'coincidencia' : 'coincidencias'} en tus expedientes locales.'
        : model.message;
    return Listener(
      onPointerDown: (_) => _interactionVersion++,
      child: ListView(
        padding: iosScrollPadding(
          context,
          const EdgeInsets.fromLTRB(20, 24, 20, 32),
          bottomBar: false,
        ),
        children: [
          Text(
            '¿Qué quieres investigar?',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Escribe un nombre para buscar en tu archivo o «Busca a Rick Sanchez» para consultar el catálogo público.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: input,
            focusNode: queryFocus,
            decoration: const InputDecoration(
              labelText: 'Consulta de investigación',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (_) => search(),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: model.loading || contextChanging ? null : search,
            icon: const Icon(Icons.search),
            label: const Text('Enviar consulta'),
          ),
          if (model.nameSearchActive || model.activeName.isNotEmpty)
            ExpansionTile(
              title: Text('Opciones · ${StatusFilter.label(model.filter)}'),
              children: [
                if (model.activeName.isNotEmpty || model.nameSearchActive)
                  TextFormField(
                    key: ValueKey('active-name-${model.surfaceRevision}'),
                    initialValue: model.activeName,
                    focusNode: nameFocus,
                    decoration: const InputDecoration(
                      labelText: 'Nombre activo',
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
                      DropdownMenuItem(value: 'alive', child: Text('Con vida')),
                      DropdownMenuItem(value: 'dead', child: Text('Fallecido')),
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
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                label: const Text('Buscar en mi archivo'),
                onPressed: () {
                  ref
                      .read(
                        copilotControllerProvider(
                          widget.profileId,
                          routeId: widget.routeId,
                        ).notifier,
                      )
                      .submit('archivo', widget.characters);
                },
              ),
              ActionChip(
                label: const Text('Comparar personajes'),
                onPressed: () {
                  if (input.text.trim().isEmpty) {
                    input.text = 'compara Rick Sanchez y Morty Smith';
                    queryFocus.requestFocus();
                    input.selection = TextSelection.collapsed(
                      offset: input.text.length,
                    );
                  } else {
                    setState(() => showComparisonExample = true);
                  }
                },
              ),
              ActionChip(
                label: const Text('Ver qué tengo sin conexión'),
                onPressed: () {
                  ref
                      .read(
                        copilotControllerProvider(
                          widget.profileId,
                          routeId: widget.routeId,
                        ).notifier,
                      )
                      .submit('preparación', widget.characters);
                },
              ),
            ],
          ),
          if (showComparisonExample)
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                label: const Text('Comparar Rick Sanchez y Morty Smith'),
                onPressed: () {
                  ref
                      .read(
                        copilotControllerProvider(
                          widget.profileId,
                          routeId: widget.routeId,
                        ).notifier,
                      )
                      .submit(
                        'compara Rick Sanchez y Morty Smith',
                        widget.characters,
                      );
                  setState(() => showComparisonExample = false);
                },
              ),
            ),
          IntelligenceSettings(profileId: widget.profileId),
          if (!contextRemoved && widget.contextLabel != null)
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
          if (!contextRemoved && widget.explorer != null) ...[
            Text(
              'Búsqueda: ${widget.explorer!.query.trim().isEmpty ? 'Todos los nombres' : widget.explorer!.query} · Estado: ${StatusFilter.label(widget.explorer!.status)}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                label: const Text('Ver resultados de esta búsqueda'),
                onPressed: () => ref
                    .read(
                      copilotControllerProvider(
                        widget.profileId,
                        routeId: widget.routeId,
                      ).notifier,
                    )
                    .showExplorerResults(
                      widget.explorer!.results,
                      ready: widget.explorer!.ready,
                    ),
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
                          setState(() => showSubjectFacts = !showSubjectFacts);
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
          if (model.loading)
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
          const SizedBox(height: 20),
          if (model.message !=
                  'Escribe un nombre para buscar en tus expedientes.' &&
              (contextChanging ||
                  matches == null ||
                  (matches.isEmpty && summary == null)))
            Text(displayMessage),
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
                  return DropdownButtonFormField<int>(
                    key: ValueKey('comparison-${model.surfaceRevision}-$first'),
                    initialValue: candidates.any((c) => c.id == chosen)
                        ? chosen
                        : null,
                    decoration: InputDecoration(
                      labelText: first
                          ? 'Primer personaje'
                          : 'Segundo personaje',
                    ),
                    items: [
                      for (final c in candidates)
                        DropdownMenuItem(
                          value: c.id,
                          child: Text(
                            '${c.name} · ${displayStatus(c.status)} · #${c.id}',
                            overflow: TextOverflow.ellipsis,
                          ),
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
                  );
                },
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => ref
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
            LocalResultSurface(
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
                if (current != null) {
                  _openResult(current);
                }
              },
            ),
        ],
      ),
    );
  }
}
