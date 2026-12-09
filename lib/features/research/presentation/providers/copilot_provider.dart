import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/entities/character.dart';
import '../../domain/entities/intelligence_preferences.dart';
import '../../domain/entities/public_model_query.dart';
import '../../domain/entities/composition_input.dart';
import '../../domain/repositories/public_model_repository.dart';
import '../../domain/entities/public_catalog_safety.dart';
import 'composition_providers.dart';
import 'intelligence_settings_provider.dart';
import 'local_model_status_provider.dart';
import '../../domain/use_cases/interpret_copilot.dart';
import '../../domain/use_cases/research_use_cases.dart';
import 'research_providers.dart';
import '../models/character_source.dart';
import '../widgets/research_content.dart'
    show displayStatus, displaySpecies, displayCatalogName;

part 'copilot_provider.freezed.dart';
part 'copilot_provider.g.dart';

void invalidateCopilotForProfile(ProviderContainer container, int profileId) {
  final active = container
      .allProviders(family: copilotControllerProvider)
      .toList();
  for (final reference in active) {
    final provider = reference.provider;
    if (provider is CopilotControllerProvider &&
        (provider.argument as (int, {int routeId})).$1 == profileId) {
      reference.container.invalidate(provider);
    }
  }
}

String comparisonSummary(Character left, Character right) =>
    '${left.name}: ${displayStatus(left.status)}, ${displaySpecies(left.species)} · ${right.name}: ${displayStatus(right.status)}, ${displaySpecies(right.species)}';

/// Keep exact matches together while preserving partial-name exploration.
List<Character> preferExactNames(List<Character> candidates, String name) {
  final normalized = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.isEmpty) return candidates;
  final exact = candidates
      .where(
        (c) =>
            c.name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ') ==
            normalized,
      )
      .toList();
  return exact.isEmpty ? candidates : exact;
}

bool isExactCharacterName(Character character, String name) =>
    character.name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ') ==
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

List<Character> searchAstrolabioSaved(
  SearchSavedCharacters search,
  List<Character> characters,
  String name,
  String status,
) {
  final exact = characters
      .where(
        (c) =>
            isExactCharacterName(c, name) &&
            (status.isEmpty || c.status.toLowerCase() == status),
      )
      .toList();
  return exact.isNotEmpty
      ? exact.take(20).toList()
      : search.execute(characters, name, status);
}

String? verifiedStatusExplanation(String insight, List<Character> characters) {
  final statuses = characters
      .map((character) => character.status.toLowerCase())
      .toList();
  final known = statuses.every(
    (status) => status == 'alive' || status == 'dead',
  );
  return switch (insight) {
    'single_alive' when statuses.length == 1 && statuses.single == 'alive' =>
      '${characters.single.name} figura como vivo en el catálogo público.',
    'single_dead' when statuses.length == 1 && statuses.single == 'dead' =>
      '${characters.single.name} figura como fallecido en el catálogo público.',
    'single_unknown'
        when statuses.length == 1 && statuses.single == 'unknown' =>
      'El catálogo público no confirma el estado de ${characters.single.name}.',
    'same_alive'
        when statuses.length == 2 &&
            statuses.toSet().length == 1 &&
            statuses.first == 'alive' =>
      'Ambos personajes figuran como vivos en el catálogo público.',
    'same_dead'
        when statuses.length == 2 &&
            statuses.toSet().length == 1 &&
            statuses.first == 'dead' =>
      'Ambos personajes figuran como fallecidos en el catálogo público.',
    'different'
        when statuses.length == 2 && known && statuses.toSet().length == 2 =>
      'Sus estados son distintos: ${characters[0].name} figura como ${displayStatus(characters[0].status).toLowerCase()} y ${characters[1].name} como ${displayStatus(characters[1].status).toLowerCase()}.',
    'unknown' when statuses.length == 2 && !known =>
      'El catálogo no confirma el estado de al menos uno de los personajes.',
    _ => null,
  };
}

@riverpod
SearchSavedCharacters searchSavedCharactersUseCase(Ref ref) =>
    const SearchSavedCharacters();

@freezed
abstract class CopilotState with _$CopilotState {
  const factory CopilotState({
    @Default('') String filter,
    @Default('') String activeName,
    @Default(false) bool nameSearchActive,
    @Default(false) bool comparisonMode,
    @Default(false) bool comparisonResult,
    @Default('Escribe un nombre para buscar en tus expedientes.')
    String message,
    List<Character>? matches,
    @Default(0) int surfaceRevision,
    @Default(false) bool publicResults,
    @Default(false) bool loading,
    String? summary,
    String? localSearchSource,
    List<Character>? comparisonFirst,
    List<Character>? comparisonSecond,
    int? firstChoice,
    int? secondChoice,
    @Default(false) bool comparisonPublic,
    String? assistantExplanation,
  }) = _CopilotState;
}

@riverpod
class CopilotController extends _$CopilotController {
  bool get _localUnavailable {
    final status = ref.read(localModelStatusProvider).value;
    return status == 'ineligible' || status == 'unavailable';
  }

  final Object _routeOwner = Object();
  int _revision = 0;
  bool _generationActive = false;
  String? _lastQuery;
  bool _filterOverridden = false;
  bool _nameOverridden = false;
  @override
  CopilotState build(int profileId, {int routeId = 0}) {
    final router = ref.watch(routeCompositionProvider);
    ref.onDispose(() {
      _revision++;
      if (_generationActive) router.cancel(owner: _routeOwner);
    });
    return const CopilotState();
  }

  void setActiveName(String value) {
    _nameOverridden = true;
    if (_generationActive) {
      ref.read(routeCompositionProvider).cancel(owner: _routeOwner);
    }
    _generationActive = false;
    _revision++;
    state = state.copyWith(
      activeName: value,
      matches: null,
      summary: null,
      assistantExplanation: null,
      loading: false,
      publicResults: false,
    );
  }

  void clearResults() {
    if (_generationActive) {
      ref.read(routeCompositionProvider).cancel(owner: _routeOwner);
    }
    _generationActive = false;
    _revision++;
    _lastQuery = null;
    _filterOverridden = false;
    _nameOverridden = false;
    state = const CopilotState();
  }

  void setFilter(String value) {
    _filterOverridden = true;
    if (_generationActive) {
      ref.read(routeCompositionProvider).cancel(owner: _routeOwner);
    }
    _generationActive = false;
    _revision++;
    state = state.copyWith(
      filter: value,
      matches: null,
      summary: null,
      assistantExplanation: null,
      loading: false,
      publicResults: false,
      comparisonFirst: null,
      comparisonSecond: null,
      firstChoice: null,
      secondChoice: null,
    );
  }

  void _applyIntent(CopilotRequest request) {
    final search =
        request.intent == CopilotIntent.searchLocal ||
        request.intent == CopilotIntent.searchPublic;
    state = state.copyWith(
      comparisonMode: !search,
      comparisonResult: false,
      nameSearchActive: search,
      activeName: search ? request.name : '',
      // Status applies to searches, including a broad local search only.
      filter: search ? request.status : '',
    );
  }

  void search(String query, List<Character> characters) {
    _revision++;
    if (query.trim().isEmpty) {
      state = state.copyWith(
        matches: null,
        summary: null,
        publicResults: false,
        loading: false,
        message: 'Escribe un nombre para buscar en tus expedientes.',
      );
      return;
    }
    final matches = searchAstrolabioSaved(
      ref.read(searchSavedCharactersUseCaseProvider),
      characters,
      query,
      state.filter,
    );
    state = state.copyWith(
      matches: matches,
      summary: null,
      assistantExplanation: null,
      localSearchSource: 'Asistente por reglas',
      publicResults: false,
      loading: false,
      surfaceRevision: state.surfaceRevision + 1,
      message: matches.isEmpty
          ? 'Asistente por reglas · No hay coincidencias en tus expedientes. Prueba otro nombre o explora el catálogo.'
          : 'Asistente por reglas · ${matches.length} ${matches.length == 1 ? 'coincidencia' : 'coincidencias'} en tus expedientes locales.',
    );
  }

  void showExplorerResults(List<Character> results, {required bool ready}) {
    if (_generationActive) {
      ref.read(routeCompositionProvider).cancel(owner: _routeOwner);
    }
    _generationActive = false;
    _revision++;
    _lastQuery = null;
    _filterOverridden = false;
    _nameOverridden = false;
    state = state.copyWith(
      comparisonResult: false,
      activeName: '',
      filter: '',
      comparisonPublic: false,
      loading: false,
      matches: List.unmodifiable(results),
      publicResults: true,
      summary: null,
      nameSearchActive: false,
      comparisonMode: false,
      localSearchSource: null,
      comparisonFirst: null,
      comparisonSecond: null,
      firstChoice: null,
      secondChoice: null,
      assistantExplanation: null,
      surfaceRevision: state.surfaceRevision + 1,
      message: !ready
          ? 'No hay resultados visibles en Explorar en este momento.'
          : results.isEmpty
          ? 'No hay resultados en esta búsqueda.'
          : 'Asistente por reglas · Resultados visibles del catálogo',
    );
  }

  void subjectSummary(
    Character subject, [
    CharacterSource source = CharacterSource.publicCatalog,
  ]) {
    if (_generationActive) {
      ref.read(routeCompositionProvider).cancel(owner: _routeOwner);
    }
    _generationActive = false;
    _revision++;
    state = state.copyWith(
      comparisonResult: false,
      loading: false,
      matches: const [],
      publicResults: false,
      nameSearchActive: false,
      comparisonMode: false,
      localSearchSource: null,
      comparisonFirst: null,
      comparisonSecond: null,
      firstChoice: null,
      secondChoice: null,
      assistantExplanation: null,
      summary:
          '${subject.name}: ${displayStatus(subject.status)} · ${displaySpecies(subject.species)}. Origen: ${displayCatalogName(subject.origin)}. Ubicación: ${displayCatalogName(subject.location)}.',
      surfaceRevision: state.surfaceRevision + 1,
      message: 'Asistente por reglas · Resumen · ${source.label}',
    );
  }

  void subjectEpisodes(
    Character subject, [
    CharacterSource source = CharacterSource.publicCatalog,
  ]) {
    if (_generationActive) {
      ref.read(routeCompositionProvider).cancel(owner: _routeOwner);
    }
    _generationActive = false;
    _revision++;
    final episodes =
        subject.episodes
            .map((value) {
              final uri = Uri.tryParse(value);
              if (uri == null ||
                  uri.scheme != 'https' ||
                  uri.host != 'rickandmortyapi.com' ||
                  uri.hasQuery ||
                  uri.hasFragment ||
                  uri.pathSegments.length != 3 ||
                  uri.pathSegments[0] != 'api' ||
                  uri.pathSegments[1] != 'episode') {
                return null;
              }
              final number = int.tryParse(uri.pathSegments[2]);
              return number != null && number > 0 ? number : null;
            })
            .whereType<int>()
            .toSet()
            .toList()
          ..sort();
    state = state.copyWith(
      comparisonResult: false,
      loading: false,
      matches: const [],
      publicResults: false,
      nameSearchActive: false,
      comparisonMode: false,
      localSearchSource: null,
      comparisonFirst: null,
      comparisonSecond: null,
      firstChoice: null,
      secondChoice: null,
      assistantExplanation: null,
      summary: episodes.isEmpty
          ? '${subject.name}: no hay episodios verificables en esta ficha.'
          : '${subject.name} aparece en los episodios registrados en el catálogo, números: ${episodes.join(', ')}.',
      surfaceRevision: state.surfaceRevision + 1,
      message: 'Asistente por reglas · Episodios · ${source.label}',
    );
  }

  Future<void> submit(String query, List<Character> characters) async {
    if (_generationActive) {
      ref.read(routeCompositionProvider).cancel(owner: _routeOwner);
    }
    _generationActive = false;
    _revision++;
    state = state.copyWith(
      comparisonFirst: null,
      comparisonSecond: null,
      firstChoice: null,
      secondChoice: null,
      comparisonResult: false,
      assistantExplanation: null,
    );
    if (containsPrivateIdentifier(query)) {
      _lastQuery = null;
      _filterOverridden = false;
      _nameOverridden = false;
      state = state.copyWith(
        nameSearchActive: false,
        comparisonMode: true,
        activeName: '',
        filter: '',
        loading: false,
        matches: null,
        summary: null,
        publicResults: false,
        message: 'La consulta contiene un identificador privado. Prueba un nombre de personaje.',
      );
      return;
    }
    final normalizedQuery = query.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    if (_lastQuery != normalizedQuery) {
      _lastQuery = normalizedQuery;
      _filterOverridden = false;
      _nameOverridden = false;
    }
    final projected = PublicModelQuery.project(query);
    if (projected == null &&
        RegExp(
          r'catalogo publico',
        ).hasMatch(normalizedQuery.replaceAll('á', 'a').replaceAll('ú', 'u')) &&
        RegExp(r'\bentre\s+(rick|morty)\s+y\s+(rick|morty)\b')
            .hasMatch(normalizedQuery)) {
      state = state.copyWith(
        nameSearchActive: false,
        comparisonMode: true,
        activeName: '',
        filter: '',
        publicResults: false,
        loading: false,
        matches: null,
        summary: null,
        message: 'Indica los nombres completos o busca cada personaje para elegirlo.',
      );
      return;
    }
    if (projected != null && projected.names.length == 2) {
      _applyIntent(const CopilotRequest(CopilotIntent.compare));
      await _submitPublicModel(projected, characters);
      return;
    }
    if (projected != null && !_nameOverridden) {
      _applyIntent(
        CopilotRequest(
          CopilotIntent.searchPublic,
          name: projected.names.single,
          status: state.filter,
        ),
      );
      await _submitPublicModel(projected, characters, status: state.filter);
      return;
    }
    var request = projected != null
        ? CopilotRequest(
            CopilotIntent.searchPublic,
            name: state.activeName.trim(),
            status: state.filter,
          )
        : const InterpretCopilot().execute(query, state.filter);
    if (!request.statusQuestion &&
        (_filterOverridden || _nameOverridden) &&
        (request.intent == CopilotIntent.searchPublic ||
            request.intent == CopilotIntent.searchLocal)) {
      request = CopilotRequest(
        request.intent,
        name: _nameOverridden ? state.activeName.trim() : request.name,
        status: _filterOverridden ? state.filter : request.status,
      );
    }
    if (!request.statusQuestion &&
        _nameOverridden &&
        !validPublicCatalogQuery(request.name)) {
      state = state.copyWith(
        loading: false,
        matches: null,
        message: 'Prueba un nombre de personaje.',
      );
      return;
    }
    final overriddenName = state.activeName;
    final overriddenFilter = state.filter;
    _applyIntent(request);
    final currentMode = ref
        .read(intelligenceSettingsProvider(profileId))
        .value
        ?.mode;
    if (!request.statusQuestion &&
        (request.intent == CopilotIntent.unsupported ||
            currentMode == IntelligenceMode.local ||
            currentMode == null)) {
      final revision = ++_revision;
      final capturedRef = ref;
      var obsolete = false;
      final removeDispose = capturedRef.onDispose(() => obsolete = true);
      state = state.copyWith(
        loading: true,
        matches: null,
        summary: null,
        publicResults: false,
        message: 'Consultando el dispositivo…',
      );
      try {
        final preferences = await capturedRef.read(
          intelligenceSettingsProvider(profileId).future,
        );
        bool allowed() =>
            !obsolete && capturedRef.mounted && revision == _revision;
        if (!allowed()) return;
        final useLocal =
            !_localUnavailable &&
            (preferences.mode == IntelligenceMode.local ||
                (preferences.mode == IntelligenceMode.automatic &&
                    request.intent == CopilotIntent.unsupported));
        _generationActive = useLocal;
        final interpreted = !useLocal
            ? null
            : await capturedRef
                  .read(routeCompositionProvider)
                  .interpretLocal(
                    owner: _routeOwner,
                    preferences: preferences,
                    prompt: query,
                    allowed: allowed,
                  );
        if (revision == _revision) _generationActive = false;
        if (!allowed()) return;
        final preservesComparison =
            request.intent != CopilotIntent.compare ||
            (interpreted?.intent == CopilotIntent.compare &&
                interpreted!.name.trim().toLowerCase() ==
                    request.name.trim().toLowerCase() &&
                interpreted.secondName.trim().toLowerCase() ==
                    request.secondName.trim().toLowerCase());
        if (interpreted != null && preservesComparison) {
          final effective = interpreted.intent == CopilotIntent.searchLocal
              ? CopilotRequest(
                  interpreted.intent,
                  name: _nameOverridden
                      ? overriddenName.trim()
                      : interpreted.name,
                  status: _filterOverridden
                      ? overriddenFilter
                      : interpreted.status,
                )
              : interpreted;
          if (effective.intent == CopilotIntent.searchLocal ||
              effective.intent == CopilotIntent.readiness ||
              effective.intent == CopilotIntent.compare) {
            _applyIntent(effective);
          }
          final search = capturedRef.read(searchSavedCharactersUseCaseProvider);
          if (interpreted.intent == CopilotIntent.searchLocal) {
            final matches = searchAstrolabioSaved(
              search,
              characters,
              effective.name,
              effective.status,
            );
            state = state.copyWith(
              loading: false,
              matches: matches,
              publicResults: false,
              summary: null,
              localSearchSource: capturedRef.read(localComposerProvider).label,
              surfaceRevision: state.surfaceRevision + 1,
              message:
                  '${capturedRef.read(localComposerProvider).label} · ${matches.isEmpty ? 'No hay coincidencias en tus expedientes. Prueba otro nombre o estado.' : 'Expedientes locales'}',
            );
            return;
          }
          if (interpreted.intent == CopilotIntent.readiness) {
            state = state.copyWith(
              loading: false,
              matches: characters.take(20).toList(),
              publicResults: false,
              summary:
                  '${characters.length} ${characters.length == 1 ? 'expediente disponible' : 'expedientes disponibles'} en este dispositivo.',
              surfaceRevision: state.surfaceRevision + 1,
              message:
                  '${capturedRef.read(localComposerProvider).label} · Preparación local',
            );
            return;
          }
          if (interpreted.intent == CopilotIntent.compare) {
            _localComparison(effective, characters);
            state = state.copyWith(
              message:
                  '${capturedRef.read(localComposerProvider).label} · ${state.message}',
            );
            return;
          }
        }
      } catch (_) {
        if (obsolete || !capturedRef.mounted || revision != _revision) return;
      } finally {
        if (revision == _revision) _generationActive = false;
        removeDispose();
      }
    }
    if (request.intent == CopilotIntent.searchLocal) {
      if (request.name.isNotEmpty) {
        search(request.name, characters);
      } else {
        _revision++;
        final matches = ref
            .read(searchSavedCharactersUseCaseProvider)
            .execute(characters, '', state.filter)
            .take(20)
            .toList();
        state = state.copyWith(
          matches: matches,
          summary: null,
          localSearchSource: 'Asistente por reglas',
          publicResults: false,
          loading: false,
          surfaceRevision: state.surfaceRevision + 1,
          message: matches.isEmpty
              ? 'Asistente por reglas · No hay coincidencias en tus expedientes. Prueba otro estado o explora el catálogo.'
              : 'Asistente por reglas · Expedientes locales · hasta 20 resultados.',
        );
      }
      return;
    }
    if (request.intent == CopilotIntent.readiness) {
      _revision++;
      state = state.copyWith(
        matches: characters.take(20).toList(),
        publicResults: false,
        loading: false,
        summary:
            '${characters.length} ${characters.length == 1 ? 'expediente disponible' : 'expedientes disponibles'} en este dispositivo.',
        surfaceRevision: state.surfaceRevision + 1,
        message: 'Asistente por reglas · Preparación · Expedientes locales',
      );
      return;
    }
    if (request.intent == CopilotIntent.unsupported) {
      _revision++;
      state = state.copyWith(
        matches: null,
        summary: null,
        publicResults: false,
        loading: false,
        message: 'No entendí la solicitud. Busca un nombre, pide tus expedientes o una comparación.',
      );
      return;
    }
    final revision = ++_revision;
    final capturedRef = ref;
    var obsolete = false;
    void invalidate() {
      obsolete = true;
    }

    final removeDispose = capturedRef.onDispose(invalidate);
    state = state.copyWith(
      loading: true,
      matches: null,
      summary: null,
      assistantExplanation: null,
      publicResults: false,
      message: 'Consultando el catálogo público…',
    );
    final useCase = capturedRef.read(searchCatalogUseCaseProvider);
    try {
      final offline = await capturedRef.read(knownOfflineProvider)();
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      if (offline) {
        if (request.intent == CopilotIntent.compare) {
          _localComparison(request, characters);
        } else {
          final matches = searchAstrolabioSaved(
            capturedRef.read(searchSavedCharactersUseCaseProvider),
            characters,
            request.name,
            request.status,
          );
          state = state.copyWith(
            loading: false,
            matches: matches,
            publicResults: false,
            surfaceRevision: state.surfaceRevision + 1,
            localSearchSource: 'Sin conexión · Asistente por reglas',
            message: matches.isEmpty
                ? 'Sin conexión · Asistente por reglas · No hay coincidencias en tus expedientes. Prueba otro nombre o estado.'
                : request.statusQuestion && matches.length > 1
                ? 'Sin conexión · Expedientes locales · Hay varias fichas. Revisa el estado de cada una.'
                : 'Sin conexión · Asistente por reglas · mostrando expedientes locales.',
          );
        }
        return;
      }
      final first = await useCase.execute(request.name, request.status, 1);
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      if (request.intent == CopilotIntent.compare) {
        if (first.isLeft()) {
          _localComparison(request, characters);
          return;
        }
        final second = await useCase.execute(request.secondName, '', 1);
        if (obsolete || !capturedRef.mounted || revision != _revision) return;
        final a = first.fold((_) => null, (page) => page);
        final b = second.fold((_) => null, (page) => page);
        if (b == null) {
          _localComparison(request, characters);
          return;
        }
        final firstMatches = preferExactNames(
          a?.characters ?? [],
          request.name,
        );
        final secondMatches = preferExactNames(
          b.characters,
          request.secondName,
        );
        final firstResolved =
            a != null &&
            !a.hasNext &&
            firstMatches.length == 1 &&
            isExactCharacterName(firstMatches.single, request.name);
        final secondResolved =
            !b.hasNext &&
            secondMatches.length == 1 &&
            isExactCharacterName(secondMatches.single, request.secondName);
        if (firstResolved &&
            secondResolved &&
            firstMatches.single.id != secondMatches.single.id) {
          final matches = [firstMatches.single, secondMatches.single];
          final left = matches.first;
          final right = matches.last;
          state = state.copyWith(
            loading: false,
            publicResults: true,
            matches: matches,
            summary: comparisonSummary(left, right),
            comparisonResult: true,
            surfaceRevision: state.surfaceRevision + 1,
            message: 'Asistente por reglas · Comparación · API pública',
          );
          await _composePublicExplanation(
            matches,
            intent: 'compare',
            revision: revision,
          );
        } else {
          _offerComparison(
            firstMatches,
            secondMatches,
            true,
            firstResolved: firstResolved,
            secondResolved: secondResolved,
          );
        }
      } else {
        final page = first.fold((_) => null, (page) => page);
        if (page == null) {
          final matches = searchAstrolabioSaved(
            capturedRef.read(searchSavedCharactersUseCaseProvider),
            characters,
            request.name,
            request.status,
          );
          state = state.copyWith(
            loading: false,
            matches: matches,
            publicResults: false,
            surfaceRevision: state.surfaceRevision + 1,
            localSearchSource: 'Catálogo no disponible · Asistente por reglas',
            message: matches.isEmpty
                ? 'Catálogo no disponible · Asistente por reglas · No hay coincidencias en tus expedientes. Prueba otro nombre o estado.'
                : 'Catálogo no disponible · Asistente por reglas · mostrando expedientes locales.',
          );
        } else {
          final matches = preferExactNames(
            page.characters,
            request.name,
          ).take(20).toList();
          state = state.copyWith(
            loading: false,
            matches: matches,
            publicResults: true,
            summary: null,
            surfaceRevision: state.surfaceRevision + 1,
            message: matches.isEmpty
                ? 'Asistente por reglas · API pública · No hay coincidencias en el catálogo. Prueba otro nombre o estado.'
                : request.statusQuestion && (matches.length > 1 || page.hasNext)
                ? 'Catálogo público · Hay varias fichas. Revisa el estado de cada una${page.hasNext ? '; puede haber más resultados' : ''}.'
                : 'Asistente por reglas · API pública · primera página${page.hasNext ? " (hay más resultados)" : ""}.',
          );
          if (request.statusQuestion &&
              !page.hasNext &&
              matches.length == 1 &&
              isExactCharacterName(matches.single, request.name)) {
            await _composePublicExplanation(
              matches,
              intent: 'search',
              statusQuestion: true,
              revision: revision,
            );
          }
        }
      }
    } finally {
      removeDispose();
    }
  }

  Future<void> _submitPublicModel(
    PublicModelQuery query,
    List<Character> characters, {
    String status = '',
  }) async {
    final revision = ++_revision;
    final capturedRef = ref;
    var obsolete = false;
    final removeDispose = capturedRef.onDispose(() => obsolete = true);
    bool allowed() => !obsolete && capturedRef.mounted && revision == _revision;
    state = state.copyWith(
      loading: true,
      matches: null,
      summary: null,
      assistantExplanation: null,
      publicResults: false,
      message: 'Consultando el catálogo público…',
    );
    var fallbackReason = 'No se pudo usar Gemini';
    IntelligencePreferences? preferences;
    Future<void> fallback() async {
      if (!allowed()) return;
      final availablePreferences = preferences;
      if (!_localUnavailable &&
          availablePreferences != null &&
          (availablePreferences.mode == IntelligenceMode.automatic ||
              availablePreferences.mode == IntelligenceMode.local)) {
        _generationActive = true;
        CopilotRequest? interpreted;
        try {
          interpreted = await capturedRef
              .read(routeCompositionProvider)
              .interpretLocal(
                owner: _routeOwner,
                preferences: availablePreferences,
                prompt: query.text,
                allowed: allowed,
              );
        } catch (_) {
          // The rules path remains available if the native interpreter fails.
        }
        if (!allowed()) return;
        _generationActive = false;
        bool sameName(String actual, String expected) =>
            actual.trim().toLowerCase() == expected.toLowerCase();
        final label = capturedRef.read(localComposerProvider).label;
        if (interpreted?.intent == CopilotIntent.compare &&
            query.names.length == 2 &&
            sameName(interpreted!.name, query.names.first) &&
            sameName(interpreted.secondName, query.names.last)) {
          _localComparison(
            CopilotRequest(
              CopilotIntent.compare,
              name: query.names.first,
              secondName: query.names.last,
            ),
            characters,
          );
          state = state.copyWith(
            message:
                '$fallbackReason · $label · ${state.message.replaceFirst('Asistente por reglas · ', '')}',
          );
          return;
        }
        if (interpreted?.intent == CopilotIntent.searchLocal &&
            query.names.length == 1 &&
            sameName(interpreted!.name, query.names.single)) {
          state = state.copyWith(
            activeName: query.names.single,
            filter: status,
            nameSearchActive: true,
          );
          this.search(query.names.single, characters);
          state = state.copyWith(
            localSearchSource: '$fallbackReason · $label',
            message: state.matches!.isEmpty
                ? '$fallbackReason · $label · No hay coincidencias en tus expedientes. Prueba otro nombre o estado.'
                : '$fallbackReason · $label · Expedientes locales',
          );
          return;
        }
      }
      final search = capturedRef.read(searchSavedCharactersUseCaseProvider);
      final lists = query.names
          .map(
            (name) => searchAstrolabioSaved(search, characters, name, status),
          )
          .toList();
      if (lists.length == 2) {
        _localComparison(
          CopilotRequest(
            CopilotIntent.compare,
            name: query.names.first,
            secondName: query.names.last,
          ),
          characters,
        );
        state = state.copyWith(message: "$fallbackReason · ${state.message}");
        return;
      }
      final matches = lists.expand((items) => items).take(20).toList();
      state = state.copyWith(
        loading: false,
        matches: matches,
        publicResults: false,
        summary: null,
        localSearchSource: '$fallbackReason · Asistente por reglas',
        surfaceRevision: state.surfaceRevision + 1,
        message: matches.isEmpty
            ? '$fallbackReason · Asistente por reglas · No hay coincidencias en tus expedientes. Prueba otro nombre o estado.'
            : '$fallbackReason · Asistente por reglas · mostrando expedientes locales.',
      );
    }

    try {
      late final IntelligencePreferences loadedPreferences;
      try {
        loadedPreferences = await capturedRef.read(
          intelligenceSettingsProvider(profileId).future,
        );
      } catch (_) {
        fallbackReason =
            'No se pudo cargar cómo responde Astrolabio; vuelve a intentarlo';
        await fallback();
        return;
      }
      preferences = loadedPreferences;
      if (!allowed()) return;
      if (!loadedPreferences.cloudConsent ||
          (loadedPreferences.mode != IntelligenceMode.cloud &&
              loadedPreferences.mode != IntelligenceMode.automatic)) {
        fallbackReason = 'Elige En la nube para usar Gemini';
        await fallback();
        return;
      }
      if (!capturedRef.read(cloudConfiguredProvider)) {
        fallbackReason = 'Gemini no está disponible en esta aplicación';
        await fallback();
        return;
      }
      final offline = await capturedRef.read(knownOfflineProvider)();
      if (!allowed()) return;
      final online =
          !offline && await capturedRef.read(publicConnectivityProvider)();
      if (!allowed()) return;
      if (!online) {
        fallbackReason = offline ? 'Sin conexión' : 'Conexión sin confirmar';
        await fallback();
        return;
      }
      final search = capturedRef.read(searchCatalogUseCaseProvider);
      // Resolve all named entities before any model invocation. A paginated
      // result cannot establish uniqueness for the complete catalog.
      final verified = <String, Character>{};
      for (final name in query.names) {
        final response = await search.execute(name, '', 1);
        if (!allowed()) return;
        final page = response.fold((_) => null, (value) => value);
        if (page == null || page.hasNext) {
          await fallback();
          return;
        }
        final exact = page.characters
            .where((c) => c.name.toLowerCase() == name.toLowerCase())
            .toList();
        if (exact.length != 1 ||
            verified.values.any((c) => c.id == exact.single.id)) {
          await fallback();
          return;
        }
        verified[name] = exact.single;
      }
      Future<List<Character>?> read(String intent, List<String> names) async {
        if (!allowed() || !query.authorizes(intent, names)) {
          return null;
        }
        return names.map((name) => verified[name]!).toList();
      }

      _generationActive = true;
      final result = await capturedRef
          .read(routeCompositionProvider)
          .queryPublic(
            owner: _routeOwner,
            preferences: loadedPreferences,
            online: online,
            query: query,
            read: read,
            allowed: allowed,
          );
      if (!allowed()) return;
      if (result.result == null) {
        fallbackReason = switch (result.failure) {
          CloudFailure.permission => 'Gemini no pudo responder en este momento',
          CloudFailure.quota => 'Gemini alcanzó su límite; intenta más tarde',
          CloudFailure.timeout => 'Gemini tardó demasiado; intenta de nuevo',
          _ => 'Gemini no está disponible; inténtalo más tarde',
        };
        await fallback();
        return;
      }
      final modelResult = result.result!;
      if (!query.verifies(modelResult.characters, verified)) {
        await fallback();
        return;
      }
      final matches = modelResult.characters
          .where(
            (c) =>
                status.isEmpty ||
                c.status.toLowerCase() == status.toLowerCase(),
          )
          .toList();
      if (modelResult.plan.reverse) {
        matches.setAll(0, matches.reversed.toList());
      }
      final summary = query.names.length == 2 && matches.length == 2
          ? comparisonSummary(matches[0], matches[1])
          : matches.isNotEmpty && modelResult.plan.layout == 'summary'
          ? matches
                .map(
                  (c) =>
                      '${c.name}: ${displayStatus(c.status)}, ${displaySpecies(c.species)}',
                )
                .join(' · ')
          : null;
      state = state.copyWith(
        loading: false,
        matches: matches,
        publicResults: true,
        summary: summary,
        comparisonResult: query.names.length == 2 && matches.length == 2,
        surfaceRevision: state.surfaceRevision + 1,
        message: matches.isEmpty
            ? 'Gemini · nube · API pública · No hay coincidencias en el catálogo. Prueba otro nombre o estado.'
            : 'Gemini · nube · API pública',
      );
    } catch (_) {
      if (allowed()) {
        await fallback();
      }
    } finally {
      if (allowed()) _generationActive = false;
      removeDispose();
    }
  }

  Future<void> _composePublicExplanation(
    List<Character> characters, {
    required String intent,
    required int revision,
    bool statusQuestion = false,
  }) async {
    if (!state.publicResults || characters.isEmpty || characters.length > 2) {
      return;
    }
    final capturedRef = ref;
    final expected = characters
        .map((character) => '${character.id}:${character.status}')
        .toList();
    bool allowed([IntelligencePreferences? preferences]) =>
        capturedRef.mounted &&
        revision == _revision &&
        state.publicResults &&
        state.matches
                ?.map((character) => '${character.id}:${character.status}')
                .join('|') ==
            expected.join('|') &&
        (preferences == null ||
            capturedRef
                    .read(intelligenceSettingsProvider(profileId))
                    .asData
                    ?.value ==
                preferences);
    final input = CompositionInput.fromPublic(
      intent,
      characters,
      statusQuestion: statusQuestion,
    );
    if (input == null) return;
    _generationActive = true;
    try {
      final preferences = await capturedRef.read(
        intelligenceSettingsProvider(profileId).future,
      );
      if (!allowed(preferences) ||
          !preferences.cloudConsent ||
          (preferences.mode != IntelligenceMode.cloud &&
              preferences.mode != IntelligenceMode.automatic) ||
          !capturedRef.read(cloudConfiguredProvider)) {
        return;
      }
      final offline = await capturedRef.read(knownOfflineProvider)();
      if (!allowed(preferences) || offline) return;
      final online = await capturedRef.read(publicConnectivityProvider)();
      if (!allowed(preferences) || !online) return;
      final result = await capturedRef
          .read(routeCompositionProvider)
          .execute(
            owner: _routeOwner,
            preferences: preferences,
            publicData: true,
            online: true,
            input: input,
            allowed: () => allowed(preferences),
          );
      if (!allowed(preferences) || result == null) return;
      final explanation = verifiedStatusExplanation(
        result.plan.statusInsight,
        characters,
      );
      if (explanation == null) return;
      state = state.copyWith(
        assistantExplanation: explanation,
        message: '${state.message} · ${result.engine}',
      );
    } catch (_) {
      // The verified catalog result remains usable without an explanation.
    } finally {
      if (revision == _revision) _generationActive = false;
    }
  }

  void _localComparison(CopilotRequest request, List<Character> characters) {
    final search = ref.read(searchSavedCharactersUseCaseProvider);
    final a = searchAstrolabioSaved(search, characters, request.name, '');
    final b = searchAstrolabioSaved(search, characters, request.secondName, '');
    final firstResolved =
        a.length == 1 && isExactCharacterName(a.single, request.name);
    final secondResolved =
        b.length == 1 && isExactCharacterName(b.single, request.secondName);
    if (!firstResolved || !secondResolved || a.single.id == b.single.id) {
      _offerComparison(
        a,
        b,
        false,
        firstResolved: firstResolved,
        secondResolved: secondResolved,
      );
      return;
    }
    final left = a.single;
    final right = b.single;
    state = state.copyWith(
      loading: false,
      matches: [left, right],
      publicResults: false,
      summary: comparisonSummary(left, right),
      comparisonResult: true,
      surfaceRevision: state.surfaceRevision + 1,
      message: 'Asistente por reglas · Comparación · Expedientes locales',
    );
  }

  void _offerComparison(
    List<Character> first,
    List<Character> second,
    bool publicData, {
    bool firstResolved = false,
    bool secondResolved = false,
  }) {
    List<Character> distinct(List<Character> items) {
      final seen = <int>{};
      return items
          .where((character) => seen.add(character.id))
          .take(20)
          .toList();
    }

    final a = distinct(first), b = distinct(second);
    if (a.isEmpty || b.isEmpty) {
      state = state.copyWith(
        loading: false,
        matches: null,
        comparisonFirst: null,
        comparisonSecond: null,
        message: 'No encontré dos personajes. Especifica los nombres o busca cada uno.',
      );
      return;
    }
    if (a.length == 1 && b.length == 1 && a.single.id == b.single.id) {
      state = state.copyWith(
        loading: false,
        matches: null,
        summary: null,
        comparisonFirst: null,
        comparisonSecond: null,
        firstChoice: null,
        secondChoice: null,
        message: 'Elige dos personajes distintos para comparar.',
      );
      return;
    }
    state = state.copyWith(
      loading: false,
      matches: null,
      summary: null,
      comparisonFirst: a,
      comparisonSecond: b,
      firstChoice: firstResolved ? a.single.id : null,
      secondChoice: secondResolved ? b.single.id : null,
      comparisonPublic: publicData,
      surfaceRevision: state.surfaceRevision + 1,
      message:
          'Encontré varias fichas o nombres similares. Elige las que quieres comparar · ${publicData ? 'API pública, primera página' : 'Expedientes locales'}.',
    );
  }

  void chooseComparison({required bool first, required int id}) {
    final candidates = first ? state.comparisonFirst : state.comparisonSecond;
    if (candidates?.any((c) => c.id == id) != true) return;
    state = first
        ? state.copyWith(firstChoice: id)
        : state.copyWith(secondChoice: id);
  }

  void compareChoices(List<Character> currentLocal) {
    if (_generationActive) {
      ref.read(routeCompositionProvider).cancel(owner: _routeOwner);
    }
    _generationActive = false;
    final revision = ++_revision;
    final first = state.comparisonFirst
        ?.where((c) => c.id == state.firstChoice)
        .firstOrNull;
    final second = state.comparisonSecond
        ?.where((c) => c.id == state.secondChoice)
        .firstOrNull;
    if (first == null ||
        second == null ||
        first.id == second.id ||
        (!state.comparisonPublic &&
            (!currentLocal.any((c) => c.id == first.id) ||
                !currentLocal.any((c) => c.id == second.id)))) {
      state = state.copyWith(
        message: 'Elige dos personajes distintos que sigan disponibles.',
      );
      return;
    }
    final left = state.comparisonPublic
        ? first
        : currentLocal.firstWhere((c) => c.id == first.id);
    final right = state.comparisonPublic
        ? second
        : currentLocal.firstWhere((c) => c.id == second.id);
    state = state.copyWith(
      matches: [left, right],
      publicResults: state.comparisonPublic,
      comparisonFirst: null,
      comparisonSecond: null,
      firstChoice: null,
      secondChoice: null,
      summary: comparisonSummary(left, right),
      comparisonResult: true,
      surfaceRevision: state.surfaceRevision + 1,
      message:
          'Asistente por reglas · Comparación · ${state.comparisonPublic ? 'API pública' : 'Expedientes locales'}',
    );
    if (state.publicResults) {
      unawaited(
        _composePublicExplanation(
          [left, right],
          intent: 'compare',
          revision: revision,
        ),
      );
    }
  }

  void cancel() {
    if (_generationActive) {
      ref.read(routeCompositionProvider).cancel(owner: _routeOwner);
    }
    _generationActive = false;
    _revision++;
    state = state.copyWith(
      comparisonResult: false,
      loading: false,
      matches: null,
      summary: null,
      assistantExplanation: null,
      publicResults: false,
      message: 'Consulta cancelada.',
    );
  }
}
