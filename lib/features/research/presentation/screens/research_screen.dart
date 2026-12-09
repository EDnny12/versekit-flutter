import '../../../../core/widgets/adaptive_loading_indicator.dart';

import 'dart:async';

import '../../../../core/errors/failure.dart';
import '../../../../core/widgets/local_notice.dart';
import '../../../../core/widgets/ios_header.dart';

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/research_providers.dart';
import '../providers/findings_provider.dart';
import '../providers/copilot_provider.dart';
import '../../domain/entities/research_models.dart';
import '../../domain/entities/character.dart';
import 'copilot_screen.dart';
import '../models/character_source.dart';
import 'login_screen.dart';
import 'detail_screen.dart';
import 'home_screen.dart';
import 'explore_screen.dart';
import 'resources_screen.dart';
import 'archive_screen.dart';
import 'profile_screen.dart';
import 'findings_screen.dart';

class ResearchApp extends ConsumerStatefulWidget {
  const ResearchApp({super.key});
  @override
  ConsumerState<ResearchApp> createState() => _ResearchAppState();
}

int _nextCopilotRouteId = 0;

class _ResearchAppState extends ConsumerState<ResearchApp> {
  int tab = 0;
  String resource = 'character';
  Timer? debounce;
  final searchFocus = FocusNode();
  final exploreScroll = ScrollController();
  final _notice = LocalNotice();
  bool _openingRecovery = false;
  bool _recoveryDismissFailed = false;
  bool _dismissingRecovery = false;
  bool _resolvingPhotoRecovery = false;
  bool _photoRecoveryActionFailed = false;
  Object? _continuing;
  PageRoute<void>? _detailRoute;
  int? _detailId;
  final _pendingDossierFeedback = <int, (bool, bool)>{};
  ResearchState get model => ref.read(researchControllerProvider).value!;
  Profile? get profile => model.profile;
  List<Dossier> get saved => model.saved;
  int get profileId => profile!.id;
  ResearchController get controller =>
      ref.read(researchControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    ref.listenManual(researchControllerProvider, (previous, next) {
      final before = previous?.value;
      final after = next.value;
      if (before?.profile?.id != after?.profile?.id || after == null) {
        _continuing = null;
        _notice.clear();
        _pendingDossierFeedback.clear();
        _recoveryDismissFailed = false;
        _dismissingRecovery = false;
        _resolvingPhotoRecovery = false;
        _photoRecoveryActionFailed = false;
      } else if (before != null && after.profile != null) {
        if (!before.signingOut && after.signingOut) {
          _continuing = null;
          _pendingDossierFeedback.clear();
          _resolvingPhotoRecovery = false;
          _photoRecoveryActionFailed = false;
        }
        for (final id in before.dossierWrites) {
          if (after.dossierWrites.contains(id)) continue;
          final feedback = (
            after.dossierFailures.containsKey(id),
            after.saved.any((dossier) => dossier.character.id == id),
          );
          if (after.signingOut) {
            _pendingDossierFeedback[id] = feedback;
          } else {
            _showDossierFeedback(id, feedback);
          }
        }
        if (before.signingOut && !after.signingOut) {
          for (final entry in _pendingDossierFeedback.entries) {
            _showDossierFeedback(entry.key, entry.value, append: true);
          }
          _pendingDossierFeedback.clear();
        }
      }
      if (next.value?.needsInitialSearch == true) {
        Future.microtask(() {
          if (mounted &&
              ref.read(researchControllerProvider).value?.needsInitialSearch ==
                  true) {
            unawaited(ref.read(researchControllerProvider.notifier).search());
          }
        });
      }
    }, fireImmediately: true);
  }

  void _showDossierFeedback(
    int id,
    (bool, bool) feedback, {
    bool append = false,
  }) {
    final (failed, saved) = feedback;
    if (failed && _detailId == id && _detailRoute?.isCurrent == true) return;
    _notice.show(
      context,
      failed
          ? 'No se pudo actualizar el expediente. Inténtalo de nuevo.'
          : saved
          ? 'Expediente guardado en este dispositivo.'
          : 'Expediente quitado.',
      append: append,
    );
  }

  @override
  void dispose() {
    debounce?.cancel();
    searchFocus.dispose();
    exploreScroll.dispose();
    _notice.clear();
    super.dispose();
  }

  void _queryChanged(String value) {
    controller.setQuery(value);
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 400), () {
      debounce = null;
      unawaited(_search());
    });
  }

  Future<void> _search({bool next = false}) {
    if (!next) {
      debounce?.cancel();
      debounce = null;
    }
    return controller.search(next: next);
  }

  Future<void> _signOut() async {
    final hadScheduledSearch = debounce?.isActive == true;
    debounce?.cancel();
    debounce = null;
    setState(() {
      tab = 0;
    });
    final id = profile?.id;
    _notice.clear();
    // Invalidate the turn synchronously, before the storage sign-out awaits.
    if (id != null) {
      invalidateCopilotForProfile(
        ProviderScope.containerOf(context, listen: false),
        id,
      );
    }
    final signOut = controller.signOut();
    final epoch = controller.effectEpoch;
    try {
      await signOut;
    } catch (_) {
      if (mounted && id != null && _effectsAllowed(epoch, id)) {
        if (hadScheduledSearch) unawaited(_search());
        _notice.show(
          context,
          'No se pudo cerrar el espacio local.',
          append: _notice.isVisible,
        );
      }
    }
  }

  bool _effectsAllowed(int epoch, int id) {
    return mounted && controller.effectsAllowed(epoch, id);
  }

  Future<void> _open(Character c, CharacterSource source) async {
    final current = ref.read(researchControllerProvider).value;
    if (current?.profile == null || current!.signingOut) return;
    final savedSubject = source == CharacterSource.savedArchive
        ? current.saved.where((d) => d.character.id == c.id).firstOrNull
        : null;
    if (source == CharacterSource.savedArchive && savedSubject == null) return;
    final character = savedSubject?.character ?? c;
    final id = current.profile!.id;
    final epoch = controller.effectEpoch;
    if (current.dossierFailures.containsKey(character.id)) {
      _notice.clear();
    }
    unawaited(
      controller.recordOpen(character).catchError((Object error) {
        if (mounted && _effectsAllowed(epoch, id)) {
          _notice.show(
            context,
            'No se pudo guardar la última ficha. Inténtalo de nuevo.',
          );
        }
      }),
    );
    Widget builder(BuildContext context) => DetailScreen(
      character: character,
      profileId: id,
      onCopilot: () {
        if (!_effectsAllowed(epoch, id)) return;
        final currentSaved = source == CharacterSource.savedArchive
            ? ref
                  .read(researchControllerProvider)
                  .value
                  ?.saved
                  .where((d) => d.character.id == character.id)
                  .firstOrNull
            : null;
        _openCopilot(
          subject: currentSaved?.character ?? character,
          subjectSource: source,
          savedSubject: currentSaved,
        );
      },
      onOpenRelated: (related) => _open(related, CharacterSource.publicCatalog),
    );
    final PageRoute<void> route =
        Theme.of(context).platform == TargetPlatform.iOS
        ? cupertino.CupertinoPageRoute<void>(builder: builder)
        : MaterialPageRoute<void>(builder: builder);
    final previousRoute = _detailRoute;
    final previousId = _detailId;
    _detailRoute = route;
    _detailId = character.id;
    await Navigator.of(context).push(route);
    if (identical(_detailRoute, route)) {
      _detailRoute = previousRoute?.isActive == true ? previousRoute : null;
      _detailId = _detailRoute == null ? null : previousId;
    }
  }

  void _openCopilot({
    Character? subject,
    CharacterSource? subjectSource,
    Dossier? savedSubject,
  }) {
    final activeProfileId = profile?.id;
    if (activeProfileId == null || model.signingOut) return;
    searchFocus.unfocus();
    final label =
        subject?.name ??
        switch (tab) {
          0 => 'Atlas',
          1 => 'Explorar',
          _ => 'Archivo',
        };
    final explorer = subject == null && tab == 1 && resource == 'character'
        ? ExplorerContext(
            query: model.query,
            status: model.status,
            ready: !model.loading && !model.error,
            results: !model.loading && !model.error
                ? model.results.where((c) => c.id > 0).toList()
                : const [],
          )
        : null;
    final routeId = ++_nextCopilotRouteId;
    final epoch = controller.effectEpoch;
    Widget builder(BuildContext context) => _panelShell(
      context,
      'Astrolabio',
      _CopilotTab(
        profileId: activeProfileId,
        epoch: epoch,
        routeId: routeId,
        onOpen: _open,
        contextLabel: label,
        subject: subject,
        subjectSource: subjectSource,
        savedSubject: savedSubject,
        explorer: explorer,
      ),
    );
    Navigator.of(context).push(
      Theme.of(context).platform == TargetPlatform.iOS
          ? cupertino.CupertinoPageRoute<void>(builder: builder)
          : MaterialPageRoute<void>(builder: builder),
    );
  }

  Future<void> _continue() async {
    if (_continuing != null) return;
    final id = profile?.id;
    if (id == null || model.signingOut) return;
    final token = Object();
    _continuing = token;
    final route = ModalRoute.of(context);
    final originTab = tab;
    try {
      await _continueOnce(id, token, route, originTab);
    } finally {
      if (identical(_continuing, token)) _continuing = null;
    }
  }

  bool _continueStillCurrent(
    int epoch,
    int id,
    Object token,
    ModalRoute<dynamic>? route,
    int originTab,
  ) =>
      identical(_continuing, token) &&
      _effectsAllowed(epoch, id) &&
      tab == originTab &&
      route?.isCurrent == true;

  Future<void> _continueOnce(
    int id,
    Object token,
    ModalRoute<dynamic>? route,
    int originTab,
  ) async {
    final epoch = controller.effectEpoch;
    final last = profile?.lastId;
    if (last == null) {
      setState(() {
        resource = 'character';
        tab = 1;
      });
      return;
    }
    final local = saved.where((e) => e.character.id == last).firstOrNull;
    if (local != null) {
      await _open(local.character, CharacterSource.savedArchive);
      return;
    }
    try {
      final c = await controller.getCharacter(last);
      if (_continueStillCurrent(epoch, id, token, route, originTab) &&
          c != null) {
        await _open(c, CharacterSource.publicCatalog);
      }
    } catch (_) {
      if (mounted &&
          _continueStillCurrent(epoch, id, token, route, originTab)) {
        setState(() => tab = 2);
        _notice.show(
          context,
          'No se pudo recuperar la ficha. Tus expedientes locales siguen disponibles.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shell = ref.watch(
      researchControllerProvider.select(
        (value) => (
          value.isLoading,
          value.hasError,
          value.value?.starting == true || value.value?.signingOut == true,
          value.value?.profile?.id,
        ),
      ),
    );
    if (shell.$1 || shell.$3 == true) {
      return const Scaffold(body: Center(child: AdaptiveLoadingIndicator()));
    }
    if (shell.$2) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No pudimos abrir el almacenamiento local.'),
              FilledButton(
                onPressed: () => ref
                    .read(researchControllerProvider.notifier)
                    .retryStartup(),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (profile == null) {
      return LoginScreen(
        onLogin: (p, code) async {
          try {
            await controller.signIn(p, code);
          } on Failure catch (failure) {
            if (failure.code == FailureCode.invalidCode ||
                failure.code == FailureCode.invalidInput) {
              rethrow;
            }
            if (context.mounted) {
              _notice.show(context, 'No se pudo abrir el espacio local.');
            }
          }
        },
      );
    }
    final compactExplore = MediaQuery.sizeOf(context).height < 500;
    final pages = [
      HomeScreen(
        onContinue: _continue,
        onCopilot: _openCopilot,
        onOpen: (character) => _open(character, CharacterSource.savedArchive),
        onNavigate: (i) => setState(() {
          if (i == 1) resource = 'character';
          tab = i;
        }),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (MediaQuery.viewInsetsOf(context).bottom == 0)
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                (compactExplore ? 4 : 24) +
                    (Theme.of(context).platform == TargetPlatform.iOS
                        ? MediaQuery.paddingOf(context).top +
                              iosToolbarHeight(context)
                        : 0),
                20,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!compactExplore) ...[
                    Text(
                      'Explorar',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                  ],
                  ResourceSelector(
                    value: resource,
                    onChanged: (value) => setState(() {
                      resource = value;
                      if (value != 'character') searchFocus.unfocus();
                    }),
                  ),
                ],
              ),
            ),
          if (MediaQuery.viewInsetsOf(context).bottom > 0 &&
              Theme.of(context).platform == TargetPlatform.iOS)
            SizedBox(
              height:
                  MediaQuery.paddingOf(context).top + iosToolbarHeight(context),
            ),
          Expanded(
            child: IndexedStack(
              index: const [
                'character',
                'episode',
                'location',
              ].indexOf(resource),
              children: [
                ExploreScreen(
                  onOpen: (character) =>
                      _open(character, CharacterSource.publicCatalog),
                  focusNode: searchFocus,
                  scrollController: exploreScroll,
                  onQueryChanged: _queryChanged,
                  onSearch: _search,
                  onCompactCopilot: _openCopilot,
                ),
                for (final kind in const ['episode', 'location'])
                  resource == kind
                      ? ResourcesScreen(key: ValueKey(kind), kind: kind)
                      : const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
      ArchiveScreen(
        onOpen: (character) => _open(character, CharacterSource.savedArchive),
        onExplore: () => setState(() {
          resource = 'character';
          tab = 1;
        }),
      ),
    ];
    final destinations = const [
      NavigationDestination(
        icon: Icon(Icons.hub_outlined),
        selectedIcon: Icon(Icons.hub),
        label: 'Atlas',
      ),
      NavigationDestination(
        icon: Icon(Icons.travel_explore),
        label: 'Explorar',
      ),
      NavigationDestination(
        icon: Icon(Icons.bookmark_outline),
        selectedIcon: Icon(Icons.bookmark),
        label: 'Archivo',
      ),
    ];
    void openPanel(Widget panel, String title) {
      Widget builder(BuildContext context) =>
          _panelShell(context, title, panel);
      Navigator.of(context).push(
        Theme.of(context).platform == TargetPlatform.iOS
            ? cupertino.CupertinoPageRoute<void>(builder: builder)
            : MaterialPageRoute<void>(builder: builder),
      );
    }

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Perfil',
          onPressed: () => openPanel(
            ProfileScreen(
              onSignOut: () {
                Navigator.of(context).pop();
                _signOut();
              },
            ),
            'Perfil',
          ),
          icon: const Icon(Icons.person_outline),
        ),
      ],
    );
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final media = MediaQuery.of(context);
    final activeProfileId = profileId;
    final wide = media.size.width - media.padding.horizontal >= 800;
    final body = SafeArea(
      top: !ios,
      bottom: !ios,
      child: Column(
        children: [
          Consumer(
            builder: (context, ref, _) {
              final recovery = ref.watch(findingRecoveryProvider);
              final reservation = ref
                  .watch(pendingFindingReservationProvider(activeProfileId))
                  .value;
              if (reservation == null ||
                  (!recovery.hasError && !reservation.pending)) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: EdgeInsets.only(
                  top: ios ? media.padding.top + iosToolbarHeight(context) : 0,
                ),
                child: MaterialBanner(
                  content: Text(
                    _photoRecoveryActionFailed
                        ? 'No se pudo descartar la selección. Inténtalo de nuevo.'
                        : 'No se pudo recuperar una foto pendiente.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: _resolvingPhotoRecovery
                          ? null
                          : () {
                              setState(
                                () => _photoRecoveryActionFailed = false,
                              );
                              ref.invalidate(findingRecoveryProvider);
                              ref.invalidate(
                                pendingFindingReservationProvider(
                                  activeProfileId,
                                ),
                              );
                            },
                      child: const Text('Reintentar'),
                    ),
                    TextButton(
                      onPressed: _resolvingPhotoRecovery
                          ? null
                          : () async {
                              final epoch = controller.effectEpoch;
                              final confirmed = ios
                                  ? await GlassDialog.show<bool>(
                                      context: context,
                                      title: 'Descartar selección',
                                      message: 'Se descartará la selección pendiente. Si existe una foto anterior, se conservará.',
                                      actions: [
                                        GlassDialogAction(
                                          label: 'Cancelar',
                                          onPressed: () => Navigator.of(
                                            context,
                                            rootNavigator: true,
                                          ).pop(false),
                                        ),
                                        GlassDialogAction(
                                          label: 'Descartar',
                                          onPressed: () => Navigator.of(
                                            context,
                                            rootNavigator: true,
                                          ).pop(true),
                                        ),
                                      ],
                                    )
                                  : await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text(
                                          'Descartar selección',
                                        ),
                                        content: const Text(
                                          'Se descartará la selección pendiente. Si existe una foto anterior, se conservará.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            child: const Text('Cancelar'),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            child: const Text('Descartar'),
                                          ),
                                        ],
                                      ),
                                    );
                              if (!mounted ||
                                  confirmed != true ||
                                  !_effectsAllowed(epoch, activeProfileId)) {
                                return;
                              }
                              setState(() => _resolvingPhotoRecovery = true);
                              try {
                                final useCases = await ref.read(
                                  findingUseCasesProvider.future,
                                );
                                if (!mounted ||
                                    !_effectsAllowed(epoch, activeProfileId)) {
                                  return;
                                }
                                final discarded = await useCases
                                    .discardPhotoReservation(
                                      activeProfileId,
                                      reservation,
                                      preservePhoto: reservation.hasPhoto,
                                    );
                                if (!mounted ||
                                    !_effectsAllowed(epoch, activeProfileId)) {
                                  return;
                                }
                                ref.invalidate(
                                  pendingFindingReservationProvider(
                                    activeProfileId,
                                  ),
                                );
                                ref.invalidate(findingRecoveryProvider);
                                ref.invalidate(
                                  recoveredFindingCharacterProvider(
                                    activeProfileId,
                                  ),
                                );
                                setState(() {
                                  _resolvingPhotoRecovery = false;
                                  _photoRecoveryActionFailed = !discarded;
                                });
                              } catch (_) {
                                if (!mounted ||
                                    !_effectsAllowed(epoch, activeProfileId)) {
                                  return;
                                }
                                setState(() {
                                  _resolvingPhotoRecovery = false;
                                  _photoRecoveryActionFailed = true;
                                });
                              }
                            },
                      child: const Text('Descartar'),
                    ),
                  ],
                ),
              );
            },
          ),
          Consumer(
            builder: (context, ref, _) {
              final recovered = ref
                  .watch(recoveredFindingCharacterProvider(activeProfileId))
                  .value;
              if (recovered == null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: EdgeInsets.only(
                  top: ios ? media.padding.top + iosToolbarHeight(context) : 0,
                ),
                child: MaterialBanner(
                  content: Text(
                    'Hay una foto recuperada para ${recovered.name}.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: _openingRecovery
                          ? null
                          : () async {
                              final id = activeProfileId;
                              final epoch = controller.effectEpoch;
                              if (!_effectsAllowed(epoch, id)) return;
                              setState(() {
                                _openingRecovery = true;
                              });
                              final route = ModalRoute.of(context);
                              final saved = await Navigator.of(context)
                                  .push<bool>(
                                    MaterialPageRoute<bool>(
                                      builder: (_) => FindingEditor(
                                        character: recovered,
                                        profile: id,
                                        epoch: epoch,
                                      ),
                                    ),
                                  );
                              if (!mounted) return;
                              ref.invalidate(
                                recoveredFindingCharacterProvider(id),
                              );
                              setState(() => _openingRecovery = false);
                              if (saved == true &&
                                  route?.isCurrent == true &&
                                  _effectsAllowed(epoch, id)) {
                                _notice.show(
                                  this.context,
                                  'Hallazgo guardado. Puedes verlo en Archivo → Hallazgos.',
                                );
                              }
                            },
                      child: const Text('Reanudar'),
                    ),
                  ],
                ),
              );
            },
          ),
          Consumer(
            builder: (context, ref, _) {
              final failed = ref
                  .watch(findingRecoveryErrorProvider(activeProfileId))
                  .value;
              if (failed == null) return const SizedBox.shrink();
              final recovered = ref
                  .watch(recoveredFindingCharacterProvider(activeProfileId))
                  .value;
              return Padding(
                padding: EdgeInsets.only(
                  top: ios && recovered == null
                      ? media.padding.top + iosToolbarHeight(context)
                      : 0,
                ),
                child: MaterialBanner(
                  content: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No se pudo recuperar la foto de ${failed.name}. Vuelve a seleccionarla.',
                      ),
                      if (_recoveryDismissFailed)
                        const Text(
                          'No se pudo descartar el aviso. Inténtalo de nuevo.',
                        ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: _dismissingRecovery
                          ? null
                          : () async {
                              final epoch = controller.effectEpoch;
                              setState(() => _dismissingRecovery = true);
                              try {
                                final useCases = await ref.read(
                                  findingUseCasesProvider.future,
                                );
                                await useCases.clearRecoveryError(
                                  activeProfileId,
                                );
                                if (!mounted ||
                                    !_effectsAllowed(epoch, activeProfileId)) {
                                  return;
                                }
                                ref.invalidate(
                                  findingRecoveryErrorProvider(activeProfileId),
                                );
                                setState(() {
                                  _dismissingRecovery = false;
                                  _recoveryDismissFailed = false;
                                });
                              } catch (_) {
                                if (!mounted ||
                                    !_effectsAllowed(epoch, activeProfileId)) {
                                  return;
                                }
                                setState(() {
                                  _dismissingRecovery = false;
                                  _recoveryDismissFailed = true;
                                });
                              }
                            },
                      child: const Text('Entendido'),
                    ),
                  ],
                ),
              );
            },
          ),
          Consumer(
            builder: (context, ref, _) {
              final failure = ref.watch(
                researchControllerProvider.select(
                  (value) => value.value?.contextFailure,
                ),
              );
              if (failure == null) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.only(
                  top: ios ? media.padding.top + iosToolbarHeight(context) : 0,
                ),
                child: MaterialBanner(
                  content: const Text('No se pudo guardar la búsqueda.'),
                  actions: [
                    TextButton(
                      onPressed: () => controller.retryContext(),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: Row(
              children: [
                if (!ios && wide)
                  NavigationRail(
                    scrollable: true,
                    selectedIndex: tab,
                    onDestinationSelected: (i) => setState(() => tab = i),
                    labelType: NavigationRailLabelType.all,
                    destinations: destinations
                        .map(
                          (d) => NavigationRailDestination(
                            icon: d.icon,
                            selectedIcon: d.selectedIcon,
                            label: Text(d.label),
                          ),
                        )
                        .toList(),
                  )
                else
                  const SizedBox.shrink(),
                Expanded(
                  child: IndexedStack(
                    index: tab,
                    children: [
                      for (var i = 0; i < pages.length; i++)
                        TickerMode(enabled: i == tab, child: pages[i]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (ios) {
      final reduced =
          MediaQuery.highContrastOf(context) ||
          GlassAccessibilityData.of(context).reduceTransparency;
      return GlassScaffold(
        extendBody: true,
        edgeFade: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: IosHeader(title: 'VerseKit', trailing: actions),
        bottomBar: reduced
            ? cupertino.CupertinoTabBar(
                currentIndex: tab,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                onTap: (i) => setState(() => tab = i),
                items: destinations
                    .map(
                      (d) =>
                          BottomNavigationBarItem(icon: d.icon, label: d.label),
                    )
                    .toList(),
              )
            : DefaultTextStyle(
                style: Theme.of(context).textTheme.labelMedium!
                    .copyWith(decoration: TextDecoration.none),
                child: GlassTabBar.bottom(
                  selectedIndex: tab,
                  onTabSelected: (i) => setState(() => tab = i),
                  tabs: destinations
                      .map((d) => GlassTab(icon: d.icon, label: d.label))
                      .toList(),
                ),
              ),
        body: Material(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: body,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('VerseKit'), actions: [actions]),
      body: body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              destinations: destinations,
            ),
    );
  }
}

class _CopilotTab extends ConsumerWidget {
  const _CopilotTab({
    required this.routeId,
    required this.profileId,
    required this.epoch,
    required this.onOpen,
    this.contextLabel,
    this.subject,
    this.subjectSource,
    this.savedSubject,
    this.explorer,
  });
  final int routeId;
  final int profileId;
  final int epoch;
  final String? contextLabel;
  final Character? subject;
  final CharacterSource? subjectSource;
  final Dossier? savedSubject;
  final ExplorerContext? explorer;
  final Future<void> Function(Character, CharacterSource) onOpen;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(
      researchControllerProvider.select(
        (state) => (
          state.value?.profile?.id,
          state.value?.saved ?? const [],
          state.value?.signingOut == true,
        ),
      ),
    );
    if (value.$1 != profileId ||
        value.$3 ||
        !ref
            .read(researchControllerProvider.notifier)
            .effectsAllowed(epoch, profileId)) {
      return const SizedBox.shrink();
    }
    Dossier? currentSavedSubject() {
      final current = ref.read(researchControllerProvider).value;
      if (current?.profile?.id != profileId ||
          current?.signingOut == true ||
          !ref
              .read(researchControllerProvider.notifier)
              .effectsAllowed(epoch, profileId)) {
        return null;
      }
      final saved = current?.saved ?? const [];
      return saved
          .where(
            (d) =>
                d.character.id == savedSubject?.character.id &&
                d.generation == savedSubject?.generation &&
                d.savedAt == savedSubject?.savedAt,
          )
          .firstOrNull;
    }

    final effectiveSubject = subjectSource == CharacterSource.savedArchive
        ? currentSavedSubject()?.character
        : subject;
    return CopilotScreen(
      profileId: value.$1!,
      routeId: routeId,
      contextLabel:
          subjectSource == CharacterSource.savedArchive &&
              effectiveSubject == null
          ? null
          : contextLabel?.isEmpty == true
          ? null
          : contextLabel,
      subject: effectiveSubject,
      resolveSubject: subjectSource == CharacterSource.savedArchive
          ? () => currentSavedSubject()?.character
          : null,
      subjectSource: subjectSource ?? CharacterSource.publicCatalog,
      onOpenSubject: (character) async {
        if (!ref
            .read(researchControllerProvider.notifier)
            .effectsAllowed(epoch, profileId)) {
          return;
        }
        if (subjectSource == CharacterSource.savedArchive) {
          final member = currentSavedSubject();
          if (member != null && member.character.id == character.id) {
            await onOpen(member.character, CharacterSource.savedArchive);
          }
        } else if (subject != null &&
            subject!.id == character.id &&
            subjectSource != null) {
          await onOpen(subject!, subjectSource!);
        }
      },
      explorer: explorer,
      key: ValueKey('copilot-${value.$1}-$routeId'),
      characters: value.$2.map((d) => d.character).toList(),
      onOpen: (character) async {
        final current = ref.read(researchControllerProvider).value;
        if (current?.profile?.id != value.$1 ||
            current?.signingOut == true ||
            !ref
                .read(researchControllerProvider.notifier)
                .effectsAllowed(epoch, profileId)) {
          return;
        }
        final result = ref.read(
          copilotControllerProvider(value.$1!, routeId: routeId),
        );
        if (result.publicResults &&
            result.matches?.any((c) => c.id == character.id) == true) {
          await onOpen(character, CharacterSource.publicCatalog);
          return;
        }
        final member = current!.saved
            .where((d) => d.character.id == character.id)
            .firstOrNull;
        if (member != null) {
          await onOpen(member.character, CharacterSource.savedArchive);
        }
      },
    );
  }
}

Widget _panelShell(BuildContext context, String title, Widget body) {
  if (Theme.of(context).platform != TargetPlatform.iOS) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: body,
    );
  }
  return GlassScaffold(
    extendBody: true,
    edgeFade: false,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    appBar: IosHeader(
      title: title,
      leading: IconButton(
        tooltip: 'Atrás',
        icon: const Icon(Icons.arrow_back_ios),
        onPressed: () => Navigator.of(context).pop(),
      ),
    ),
    body: Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: body,
    ),
  );
}
