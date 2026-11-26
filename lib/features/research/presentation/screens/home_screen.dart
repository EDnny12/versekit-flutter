import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/ios_header.dart';
import '../../domain/entities/character.dart';
import '../providers/composition_providers.dart';
import '../providers/research_providers.dart';
import '../widgets/atlas_map.dart';
import '../widgets/character_portrait.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    required this.onContinue,
    required this.onNavigate,
    required this.onOpen,
  });
  final VoidCallback onContinue;
  final void Function(int) onNavigate;
  final void Function(Character) onOpen;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  int? selectedId;
  final Map<int, PointerDeviceKind> _mapPointers = {};
  final Set<PointerDeviceKind> _pageDragDevices = {};
  Set<PointerDeviceKind> _configuredDragDevices = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _configuredDragDevices = ScrollConfiguration.of(context).dragDevices
        .toSet();
    _pageDragDevices
      ..clear()
      ..addAll(_configuredDragDevices)
      ..removeAll(_mapPointers.values);
  }

  void _mapPointer(PointerEvent event, bool down) {
    // The map listener receives pointer down before the ancestor Scrollable.
    // Mutating this shared set rejects that pointer synchronously, even if
    // several moves arrive before the next frame. InteractiveViewer is separate.
    if (down) {
      _mapPointers[event.pointer] = event.kind;
      _pageDragDevices.remove(event.kind);
    } else {
      final kind = _mapPointers.remove(event.pointer);
      if (kind != null &&
          !_mapPointers.containsValue(kind) &&
          _configuredDragDevices.contains(kind)) {
        _pageDragDevices.add(kind);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(publicConnectionProvider.notifier).refresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _mapPointers.clear();
      _pageDragDevices
        ..clear()
        ..addAll(_configuredDragDevices);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(researchControllerProvider).value;
    final saved = [...?state?.saved]
      ..sort((a, b) {
        final left = a.atlasSlot, right = b.atlasSlot;
        if (left != null && right != null) return left.compareTo(right);
        if (left != null) return -1;
        if (right != null) return 1;
        return a.character.id.compareTo(b.character.id);
      });
    final connection = ref.watch(publicConnectionProvider);
    final phone = state?.profile?.phone ?? '';
    final entries = saved.take(10).toList();
    final portraits = saved.where((d) => d.hasPortrait).length;
    final lastSaved = saved
        .where((item) => item.character.id == state?.profile?.lastId)
        .firstOrNull;
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context)
          .copyWith(dragDevices: _pageDragDevices),
      child: ListView(
        key: const ValueKey('atlas-scroll'),
        padding: iosScrollPadding(
          context,
          const EdgeInsets.fromLTRB(20, 24, 20, 32),
        ),
        children: [
          const SizedBox(height: 6),
          Text(
            'Atlas',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            '${saved.length} ${saved.length == 1 ? 'expediente' : 'expedientes'} · ${phone.length >= 4 ? maskPhone(phone) : 'Espacio local'}',
          ),
          if (saved.isNotEmpty)
            Text(
              '${saved.length} con texto sin conexión · $portraits con retrato guardado',
            ),
          Text(switch (connection) {
            ConnectivityState.offline => 'Sin conexión',
            ConnectivityState.confirmed => 'Conexión confirmada',
            ConnectivityState.unknown => 'Conexión sin confirmar',
          }, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 18),
          if (saved.isEmpty) ...[
            AtlasMap(characters: const [], onOpen: widget.onOpen),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.hub_outlined, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'Tu atlas está vacío',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Guarda personajes para reunirlos aquí y consultar sus datos sin conexión.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => widget.onNavigate(1),
                      child: const Text('Explorar personajes'),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            AtlasMap(
              characters: entries.map((e) => e.character).toList(),
              selectedId: selectedId,
              onViewportPointer: _mapPointer,
              slots: {
                for (final entry in entries)
                  if (entry.atlasSlot != null)
                    entry.character.id: entry.atlasSlot!,
              },
              portraitReadyIds: entries
                  .where((d) => d.hasPortrait)
                  .map((d) => d.character.id)
                  .toSet(),
              onOpen: (character) {
                setState(() => selectedId = character.id);
                widget.onOpen(character);
              },
            ),
            if (saved.length > entries.length)
              Text('Se muestran ${entries.length} de ${saved.length}'),
            Text(
              'Líneas: personajes guardados en tu archivo.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => widget.onNavigate(2),
              icon: const Icon(Icons.list),
              label: Text('Ver todos en Archivo (${saved.length})'),
            ),
          ],
          if (state?.profile?.lastId != null) ...[
            const SizedBox(height: 12),
            if (lastSaved != null)
              Card(
                child: ListTile(
                  leading: ClipOval(
                    child: CharacterPortrait(
                      characterId: lastSaved.character.id,
                      width: 48,
                      height: 48,
                    ),
                  ),
                  title: Text(lastSaved.character.name),
                  subtitle: const Text('Última ficha · archivo local'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onContinue,
                ),
              )
            else
              Card(
                child: ListTile(
                  leading: ClipOval(
                    child: CharacterPortrait(
                      characterId: state!.profile!.lastId!,
                      width: 48,
                      height: 48,
                    ),
                  ),
                  title: Text(
                    state.profile?.lastName ?? 'Continuar última ficha',
                  ),
                  subtitle: const Text('Ficha no guardada · requiere conexión'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onContinue,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
