import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show listEquals, mapEquals;

import '../../domain/entities/character.dart';
import 'character_portrait.dart';

const _portraitSize = 64.0;
const _nodeHalfWidth = 55.0;
const _nodeTopOffset = 36.0;

/// A static collection map. Each spoke denotes membership, not a relationship.
class AtlasMap extends StatefulWidget {
  const AtlasMap({
    super.key,
    required this.characters,
    required this.onOpen,
    this.selectedId,
    this.portraitReadyIds = const {},
    this.slots = const {},
    this.onViewportPointer,
  });
  final List<Character> characters;
  final int? selectedId;
  final Set<int> portraitReadyIds;
  final Map<int, int> slots;
  final void Function(PointerEvent event, bool down)? onViewportPointer;
  final void Function(Character) onOpen;
  @override
  State<AtlasMap> createState() => _AtlasMapState();
}

class _AtlasMapState extends State<AtlasMap> {
  final transform = TransformationController();
  Size? viewport;
  Size? canvasSize;
  List<Offset> positions = const [];
  final Map<int, GlobalKey> nodeKeys = {};
  bool membershipNeedsFraming = false;

  @override
  void didUpdateWidget(covariant AtlasMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = {
      for (final c in oldWidget.characters) c.id: oldWidget.slots[c.id],
    };
    final current = {
      for (final c in widget.characters) c.id: widget.slots[c.id],
    };
    nodeKeys.removeWhere((id, _) => !current.containsKey(id));
    if (!mapEquals(previous, current)) membershipNeedsFraming = true;
  }

  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  void reset() {
    final view = viewport, canvas = canvasSize;
    if (view == null || canvas == null) return;
    transform.value = Matrix4.identity()
      ..translateByDouble(
        (view.width - canvas.width) / 2,
        (view.height - canvas.height) / 2,
        0,
        1,
      );
    _frameVisibleNode();
  }

  void _frameVisibleNode() {
    final view = viewport;
    if (view == null || positions.isEmpty) return;
    final visible = Offset.zero & view;
    final bounds = <Rect>[];
    for (var i = 0; i < positions.length; i++) {
      final render = nodeKeys[widget.characters[i].id]?.currentContext
          ?.findRenderObject();
      if (render is RenderBox && render.hasSize) {
        bounds.add(
          (positions[i] - const Offset(_nodeHalfWidth, _nodeTopOffset)) &
              render.size,
        );
      }
    }
    if (bounds.isEmpty) return;
    final scale = math.sqrt(
      math.pow(transform.value.storage[0], 2) +
          math.pow(transform.value.storage[1], 2),
    );
    if (bounds.any((rect) {
      final node = MatrixUtils.transformRect(transform.value, rect);
      return node.left >= visible.left &&
          node.top >= visible.top &&
          node.right <= visible.right &&
          node.bottom <= visible.bottom;
    })) {
      return;
    }
    final node = bounds.first;
    final fitScale = math
        .min(
          scale,
          math.min(view.width / node.width, view.height / node.height),
        )
        .clamp(.7, 2.5);
    transform.value = Matrix4.identity()
      ..translateByDouble(view.width / 2, view.height / 2, 0, 1)
      ..scaleByDouble(fitScale, fitScale, fitScale, 1)
      ..translateByDouble(-node.center.dx, -node.center.dy, 0, 1);
  }

  void zoom(double factor) {
    final view = viewport;
    if (view == null) return;
    final current = math.sqrt(
      math.pow(transform.value.storage[0], 2) +
          math.pow(transform.value.storage[1], 2),
    );
    final next = (current * factor).clamp(.7, 2.5);
    final ratio = next / current;
    final center = Offset(view.width / 2, view.height / 2);
    transform.value = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(ratio, ratio, ratio, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1)
      ..multiply(transform.value);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Listener(
        onPointerDown: (event) => widget.onViewportPointer?.call(event, true),
        onPointerUp: (event) => widget.onViewportPointer?.call(event, false),
        onPointerCancel: (event) =>
            widget.onViewportPointer?.call(event, false),
        child: Container(
          height: widget.characters.isEmpty ? 240 : 350,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const RadialGradient(
              center: Alignment(-.15, -.2),
              radius: 1.15,
              colors: [Color(0xff203945), Color(0xff0b1621), Color(0xff09111b)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xff29404b)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final textHeight = MediaQuery.textScalerOf(context).scale(30);
              final spacing = math.max(1.0, (95 + textHeight) / 125);
              final size = Size(
                math.max(constraints.maxWidth, 900 * spacing),
                math.max(390, 900 * spacing),
              );
              final view = Size(constraints.maxWidth, constraints.maxHeight);
              if (viewport != view || canvasSize != size) {
                viewport = view;
                canvasSize = size;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) reset();
                });
              }
              final center = Offset(size.width / 2, size.height / 2 + 2);
              Offset position(int slot) {
                final inner = slot < 5;
                const order = [0, 1, 4, 2, 3];
                final angle = -math.pi / 2 + 2 * math.pi * order[slot % 5] / 5;
                final radius = (inner ? 140.0 : 350.0) * spacing;
                return center +
                    Offset(math.cos(angle) * radius, math.sin(angle) * radius);
              }

              positions = List.generate(
                widget.characters.length,
                (index) => position(
                  widget.slots[widget.characters[index].id] ?? index,
                ),
              );
              if (membershipNeedsFraming) {
                membershipNeedsFraming = false;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _frameVisibleNode();
                });
              }
              return Stack(
                children: [
                  IgnorePointer(
                    ignoring: widget.characters.isEmpty,
                    child: InteractiveViewer(
                      transformationController: transform,
                      minScale: .7,
                      maxScale: 2.5,
                      constrained: false,
                      boundaryMargin: const EdgeInsets.all(300),
                      child: SizedBox(
                        width: size.width,
                        height: size.height,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _Rails(center, positions, spacing),
                              ),
                            ),
                            for (var i = 0; i < positions.length; i++)
                              Positioned(
                                left: positions[i].dx - _nodeHalfWidth,
                                top: positions[i].dy - _nodeTopOffset,
                                width: 2 * _nodeHalfWidth,
                                child: _Node(
                                  key: nodeKeys.putIfAbsent(
                                    widget.characters[i].id,
                                    GlobalKey.new,
                                  ),
                                  character: widget.characters[i],
                                  portraitReady: widget.portraitReadyIds
                                      .contains(widget.characters[i].id),
                                  selected:
                                      widget.characters[i].id ==
                                      widget.selectedId,
                                  onTap: () =>
                                      widget.onOpen(widget.characters[i]),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
      if (widget.characters.isNotEmpty)
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Alejar',
              onPressed: () => zoom(.8),
              icon: const Icon(Icons.remove),
            ),
            IconButton(
              tooltip: 'Centrar atlas',
              onPressed: reset,
              icon: const Icon(Icons.center_focus_strong),
            ),
            IconButton(
              tooltip: 'Acercar',
              onPressed: () => zoom(1.25),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
    ],
  );
}

class _Node extends StatelessWidget {
  const _Node({
    super.key,
    required this.character,
    required this.onTap,
    required this.selected,
    required this.portraitReady,
  });
  final Character character;
  final VoidCallback onTap;
  final bool selected;
  final bool portraitReady;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    excludeSemantics: true,
    selected: selected,
    button: true,
    onTap: onTap,
    label:
        'Abrir ${character.name}, texto sin conexión, ${portraitReady ? 'retrato guardado' : 'retrato pendiente'}',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xff87ddca)
                        .withValues(alpha: selected ? .35 : .16),
                    blurRadius: selected ? 18 : 10,
                  ),
                ],
                border: Border.all(
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: CharacterPortrait(
                  characterId: character.id,
                  width: _portraitSize,
                  height: _portraitSize,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              portraitReady ? 'Retrato listo' : 'Retrato pendiente',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            Text(
              character.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ),
    ),
  );
}

class _Rails extends CustomPainter {
  const _Rails(this.center, this.positions, this.spacing);
  final Offset center;
  final List<Offset> positions;
  final double spacing;
  @override
  void paint(Canvas canvas, Size size) {
    final guide = Paint()
      ..color = const Color(0x774b727b)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final radius in [140.0, 350.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: radius * 2 * spacing,
          height: radius * 2 * spacing,
        ),
        guide,
      );
    }
    final star = Paint()..color = const Color(0x8895b5bb);
    for (var i = 0; i < 32; i++) {
      final x = (i * 97 % 521).toDouble() / 521 * size.width;
      final y = (i * 173 % 509).toDouble() / 509 * size.height;
      canvas.drawCircle(Offset(x, y), i % 7 == 0 ? 1.4 : .7, star);
    }
    final spoke = Paint()
      ..color = const Color(0x885d8a91)
      ..strokeWidth = 1;
    for (final point in positions) {
      canvas.drawLine(center, point, spoke);
    }
    final mark = Paint()
      ..color = const Color(0xffa4ded1)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, 8, mark);
    canvas.drawLine(
      center + const Offset(-14, 0),
      center + const Offset(-4, 0),
      mark,
    );
    canvas.drawLine(
      center + const Offset(4, 0),
      center + const Offset(14, 0),
      mark,
    );
    canvas.drawLine(
      center + const Offset(0, -14),
      center + const Offset(0, -4),
      mark,
    );
    canvas.drawLine(
      center + const Offset(0, 4),
      center + const Offset(0, 14),
      mark,
    );
  }

  @override
  bool shouldRepaint(_Rails oldDelegate) =>
      oldDelegate.center != center ||
      oldDelegate.spacing != spacing ||
      !listEquals(oldDelegate.positions, positions);
}
