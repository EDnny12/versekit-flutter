# Flutter Animation Patterns

Motion examples use Flutter 3.50 APIs. On older supported SDKs, use the available platform accessibility signals and verify equivalent behavior; don't assume the two settings are identical.

Durations, curves, and distances in these snippets are illustrative unless
they come from the product's documented motion tokens. They are not a
universal Material 3 motion recipe; validate them in context and honor reduced
motion for custom or non-essential effects.

## Contents

- [Implicit Animations](#implicit-animations)
- [Explicit Animations](#explicit-animations)
- [Physics Animations](#physics-animations)
- [Hero Animations](#hero-animations)
- [Performance Tips](#performance-tips)

## Implicit Animations
Simple animations with minimal code.

### 1. AnimatedContainer
Smooth property transitions.

```dart
class AnimatedCard extends StatefulWidget {
  final bool isSelected;
  final Widget child;

  const AnimatedCard({super.key, required this.isSelected, required this.child});

  @override
  State<AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<AnimatedCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    // Sourced from the app's ColorScheme rather than hardcoded greys/black
    // so this card inherits the product's design system (light and dark).
    final colorScheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200), // Heuristic, tune to context
        curve: Curves.easeInOut,
        width: _isHovered ? 200 : 180,
        height: _isHovered ? 120 : 100,
        decoration: BoxDecoration(
          color: widget.isSelected
            ? colorScheme.primaryContainer
            : (_isHovered ? colorScheme.surfaceContainerHigh : colorScheme.surfaceContainerLow),
          borderRadius: BorderRadius.circular(_isHovered ? 16 : 8),
          boxShadow: _isHovered
            ? [BoxShadow(color: colorScheme.shadow.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 4))]
            : null,
        ),
        child: widget.child,
      ),
    );
  }
}
```

### 2. AnimatedOpacity with Interaction Gating
Use a fade only when the product deliberately calls for that reveal. The
parent owns visibility so this widget does not hide an arbitrary timer in its
lifecycle. Zero opacity does not stop hit testing, so the hidden state must
also gate pointer interaction, keyboard focus, and semantics. The duration
below is a contextual heuristic, and reduced motion resolves the visibility
change immediately; this is not a universal animated-button recipe.

```dart
class FadeInButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isVisible;

  const FadeInButton({
    super.key,
    required this.text,
    required this.onPressed,
    required this.isVisible,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context);
    return ExcludeFocus(
      excluding: !isVisible,
      child: ExcludeSemantics(
        excluding: !isVisible,
        child: IgnorePointer(
          ignoring: !isVisible,
          child: AnimatedOpacity(
            opacity: isVisible ? 1.0 : 0.0,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: ElevatedButton(
              onPressed: onPressed,
              child: Text(text),
            ),
          ),
        ),
      ),
    );
  }
}
```

## Explicit Animations
Fine-grained control with AnimationController.

### 1. Custom Tween Animation
Controlled property animation.

A hand-rolled `AnimationController` here is easy to get wrong: recomputing the tween's `begin` from `_controller.value` and then calling `forward(from: _controller.value)` breaks once the controller sits at `1.0` after a completed run (a later update would try to animate from `1.0` again). `TweenAnimationBuilder<double>` is the simpler, correct fit for "animate to a new target value whenever the input changes" — it automatically continues from the currently displayed value to the new target, with no controller lifecycle to manage.

```dart
class AnimatedProgress extends StatelessWidget {
  final double progress; // Expected range: 0.0..1.0
  final Color? color; // Falls back to ColorScheme.primary when null
  final Duration duration;
  final String semanticsLabel; // Localized, task-specific accessible name

  const AnimatedProgress({
    super.key,
    required this.progress,
    required this.semanticsLabel,
    this.color,
    this.duration = const Duration(milliseconds: 800),
  }) : assert(progress >= 0.0 && progress <= 1.0, 'progress must be within 0.0..1.0');

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? Theme.of(context).colorScheme.primary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context);
    return TweenAnimationBuilder<double>(
      // Re-triggers whenever `progress` changes; animates from whatever
      // value is currently displayed, not from `begin` — so this is correct
      // even if `progress` changes again mid-animation.
      tween: Tween<double>(begin: 0.0, end: progress),
      duration: reduceMotion ? Duration.zero : duration,
      curve: Curves.easeInOutCubic,
      builder: (context, value, child) {
        // Prefer the framework indicator over a custom-painted bar: it owns
        // progress semantics, text-direction behavior, and M3 defaults. The
        // surrounding layout/design system decides its width and thickness.
        return LinearProgressIndicator(
          value: value,
          color: resolvedColor,
          semanticsLabel: semanticsLabel,
        );
      },
    );
  }
}
```

### 2. Staggered Animation
Sequential animations with delays. The 1200ms total below is illustrative and
contextual, not a Material 3 duration prescription; use the product's motion
tokens and resolve immediately when reduced motion is requested.

```dart
class StaggeredAnimationDemo extends StatefulWidget {
  final List<Widget> children;

  const StaggeredAnimationDemo({super.key, required this.children});

  @override
  State<StaggeredAnimationDemo> createState() => _StaggeredAnimationDemoState();
}

class _StaggeredAnimationDemoState extends State<StaggeredAnimationDemo>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Animation<double>> _animations;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _animations = _buildAnimations(widget.children.length);
  }

  List<Animation<double>> _buildAnimations(int itemCount) {
    return List.generate(itemCount, (index) {
      // Spread start times across the first half of the controller's run so
      // each item's own half-length animation always ends by t=1.0,
      // regardless of how many items there are (Interval requires
      // 0.0 <= begin <= end <= 1.0).
      final start = itemCount > 1 ? (index / itemCount) * 0.5 : 0.0;
      final end = (start + 0.5).clamp(0.0, 1.0).toDouble();
      return Tween<double>(
        begin: 0.0,
        end: 1.0,
      ).chain(CurveTween(
        curve: Interval(start, end, curve: Curves.easeOutCubic),
      )).animate(_controller);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context)) {
      _controller.value = 1.0;
    } else if (!_started) {
      _controller.forward();
    }
    _started = true;
  }

  @override
  void didUpdateWidget(covariant StaggeredAnimationDemo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.children.length == widget.children.length) return;

    // build() runs immediately after didUpdateWidget, so recreate the list
    // before it indexes the new child count. No setState call is needed.
    _animations = _buildAnimations(widget.children.length);
    if (MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        widget.children.length,
        (index) => AnimatedBuilder(
          animation: _animations[index],
          builder: (context, child) {
            final value = _animations[index].value;
            final isVisible = value > 0.0;
            return ExcludeFocus(
              excluding: !isVisible,
              child: ExcludeSemantics(
                excluding: !isVisible,
                child: IgnorePointer(
                  ignoring: !isVisible,
                  child: Transform.translate(
                    offset: Offset(0, 50 * (1 - value)),
                    child: Opacity(opacity: value, child: child),
                  ),
                ),
              ),
            );
          },
          child: widget.children[index],
        ),
      ),
    );
  }
}
```

## Physics Animations
Realistic motion with physics simulation.

### 1. Spring Animation
Material/Cupertino buttons already provide press feedback (ripple, state
layer, or opacity change) on their own — reach for a custom spring/bounce
effect only when a design explicitly calls for it on a non-standard tappable
element, not as a default wrapper for every button. This only needs a tap,
so it's built on `InkWell` (not a bare `GestureDetector`) to keep ripple
feedback, focus, and keyboard activation — reserve raw `GestureDetector` for
cases that genuinely need pan/drag/multi-touch recognition, like
`DraggableCard` below. `InkWell` requires an ancestor `Material`; this example
documents and asserts that precondition instead of inserting another
`Material` that could interfere with the product's surface/ink hierarchy.

Check both platform motion signals for this non-essential effect. Re-evaluate them when settings change so an in-flight effect returns to its resting state.

```dart
class SpringButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;

  const SpringButton({super.key, required this.child, required this.onPressed});

  @override
  State<SpringButton> createState() => _SpringButtonState();
}

class _SpringButtonState extends State<SpringButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 500),
    vsync: this,
  );
  late final Animation<double> _scaleAnimation = Tween<double>(
    begin: 1.0,
    end: 0.95,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticIn));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context)) {
      _controller.value = 0;
    }
  }

  void _handleTap() {
    if (!(MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context))) {
      _controller.forward().then((_) => _controller.reverse());
    }
    widget.onPressed();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    assert(debugCheckHasMaterial(context));
    // InkWell provides interaction, but this custom control also needs a role.
    // The child supplies its accessible name (for an icon, provide a label).
    return Semantics(
      button: true,
      child: InkWell(
        onTap: _handleTap,
        child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: child,
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}
```

### 2. Draggable Card
Manual drag tracking during the gesture, then an animated snap-back or, for
`withCompletion`, fling-off on release. If the card is only ever dismissed,
prefer `Dismissible` instead of hand-rolling this. With no completion
callback, this example is non-essential direct manipulation/repositioning. If
the drag invokes an action, use the `withCompletion` constructor, which
requires the localized label for a visible, focusable button that performs
the same action; use `repositioning` only when no essential action occurs.
This keeps the gesture from becoming the only path. Test custom
gesture behavior with VoiceOver, TalkBack, keyboard/focus navigation, Switch
Control, and other assistive technologies relevant to the product.

```dart
class DraggableCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onSwipeComplete;
  final String? alternativeActionLabel;

  const DraggableCard.repositioning({
    super.key,
    required this.child,
  }) : onSwipeComplete = null,
       alternativeActionLabel = null;

  const DraggableCard.withCompletion({
    super.key,
    required this.child,
    required VoidCallback onSwipeComplete,
    required String alternativeActionLabel,
  }) : onSwipeComplete = onSwipeComplete,
       alternativeActionLabel = alternativeActionLabel;

  @override
  State<DraggableCard> createState() => _DraggableCardState();
}

class _DraggableCardState extends State<DraggableCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 300),
    vsync: this,
  );
  Animation<Offset>? _snapAnimation;
  Offset _dragOffset = Offset.zero;
  Offset? _pendingTarget;
  bool _pendingDismiss = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.reduceMotionOf(context);
    if (reduce && _pendingTarget != null) {
      _controller.stop();
      _dragOffset = _pendingTarget!;
      _pendingTarget = null;
      _snapAnimation = null;
      final complete = _pendingDismiss;
      _pendingDismiss = false;
      if (complete) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onSwipeComplete?.call();
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handlePanStart(DragStartDetails details) {
    // A new drag interrupts any in-flight snap animation. Sync _dragOffset
    // to wherever the card is currently rendered, then stop the controller
    // (default stop(canceled: true) means the old forward().then() below
    // never fires) so build() reads _dragOffset again, not a stale snap.
    if (_snapAnimation != null) {
      _dragOffset = _snapAnimation!.value;
      _snapAnimation = null;
      _pendingTarget = null;
      _pendingDismiss = false;
      _controller.stop();
    }
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    // Actually move the card with the finger during the drag.
    setState(() => _dragOffset += details.delta);
  }

  void _handlePanEnd(DragEndDetails details) {
    final horizontalVelocity = details.velocity.pixelsPerSecond.dx;
    final flungFast = horizontalVelocity.abs() > 300;
    final draggedFar = _dragOffset.dx.abs() > 120;
    final canDismiss = widget.onSwipeComplete != null;
    final dismiss = canDismiss && (flungFast || draggedFar);
    final direction = flungFast ? horizontalVelocity.sign : _dragOffset.dx.sign;
    final offscreenDistance =
        MediaQuery.sizeOf(context).width + _dragOffset.dx.abs();
    final target = dismiss
        ? Offset(
            direction < 0 ? -offscreenDistance : offscreenDistance,
            _dragOffset.dy,
          )
        : Offset.zero;

    if (MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context)) {
      // Reduced motion: resolve immediately instead of animating a
      // non-essential snap-back/fling.
      setState(() => _dragOffset = target);
      if (dismiss) widget.onSwipeComplete?.call();
      return;
    }

    final snap = Tween<Offset>(begin: _dragOffset, end: target)
        .chain(CurveTween(curve: Curves.easeOutCubic))
        .animate(_controller);
    setState(() {
      _snapAnimation = snap;
      _pendingTarget = target;
      _pendingDismiss = dismiss;
    });
    _controller
      ..reset()
      ..forward().then((_) {
        if (!mounted) return;
        setState(() {
          _dragOffset = target; // Keep offset in sync with the rendered end state
          _snapAnimation = null; // Done animating; build() reads _dragOffset again
          _pendingTarget = null;
          _pendingDismiss = false;
        });
        if (dismiss) widget.onSwipeComplete?.call();
      });
  }

  @override
  Widget build(BuildContext context) {
    final draggable = GestureDetector(
      // Make the full layout bounds draggable even when the child contains
      // transparent or otherwise non-hit-testable regions.
      behavior: HitTestBehavior.opaque,
      onPanStart: _handlePanStart,
      onPanUpdate: _handlePanUpdate,
      onPanEnd: _handlePanEnd,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final offset = _snapAnimation?.value ?? _dragOffset;
          return Transform.translate(offset: offset, child: child);
        },
        child: widget.child,
      ),
    );

    final completion = widget.onSwipeComplete;
    if (completion == null) return draggable;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        draggable,
        TextButton(
          onPressed: completion,
          child: Text(widget.alternativeActionLabel!),
        ),
      ],
    );
  }
}
```

## Hero Animations

Verify optional shared-element flights under reduced motion; if the host does not suppress the flight, use [HeroMode](https://api.flutter.dev/flutter/widgets/HeroMode-class.html) with `enabled: false` while preserving navigation.
Screen transitions with shared elements.

### 1. Hero Navigation
Smooth transitions between screens. The source and destination `Hero` should
wrap the same (or a genuinely matching) subtree — here, just the product
image on both screens — rather than a whole card on one side and a single
image on the other; mismatched subtrees make for a jarring shared-element
transition unless the example is specifically demonstrating a custom
`flightShuttleBuilder`.

```dart
// First screen
class ProductListScreen extends StatelessWidget {
  final List<Product> products;

  const ProductListScreen({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Products')),
      body: ListView.builder(
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          return ListTile(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProductDetailScreen(product: product),
                ),
              );
            },
            leading: Hero(
              tag: 'product_${product.id}',
              child: Image.network(
                product.imageUrl,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                // Product name is already the adjacent ListTile title.
                excludeFromSemantics: true,
              ),
            ),
            title: Text(product.name),
          );
        },
      ),
    );
  }
}

// Second screen
class ProductDetailScreen extends StatelessWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'product_${product.id}',
                child: Image.network(
                  product.imageUrl,
                  fit: BoxFit.cover,
                  // The same product is named in the destination content.
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  SizedBox(height: 8),
                  Text(product.description),
                  // ... more content
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

### 2. Scale-Fade Entrance Transition
This is **not** a Hero/shared-element transition, despite the similar visual
polish — it only scales and fades a widget in on mount; it doesn't match tags
or fly between two routes. Use it for local "pop in" reveals (a newly added
list item, a dialog's content). For an actual Hero transition with a custom
in-flight appearance, customize `Hero.flightShuttleBuilder` on the `Hero`
widgets themselves rather than building a separate widget.

```dart
class ScaleFadeEntrance extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const ScaleFadeEntrance({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 600),
  });

  @override
  State<ScaleFadeEntrance> createState() => _ScaleFadeEntranceState();
}

class _ScaleFadeEntranceState extends State<ScaleFadeEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: widget.duration,
    vsync: this,
  );
  late final Animation<double> _scaleAnimation = Tween<double>(
    begin: 0.8,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
  late final Animation<double> _fadeAnimation = Tween<double>(
    begin: 0.0,
    end: 1.0,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
  ));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // MediaQuery isn't safe to read in initState, so the entrance is
    // triggered here instead. Re-evaluate reduced motion when inherited
    // settings change so an in-flight non-essential entrance resolves
    // immediately if the user enables that preference.
    if (MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context)) {
      _controller.value = 1.0;
      _started = true;
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant ScaleFadeEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final opacity = _fadeAnimation.value;
        final isVisible = opacity > 0.0;
        return ExcludeFocus(
          excluding: !isVisible,
          child: ExcludeSemantics(
            excluding: !isVisible,
            child: IgnorePointer(
              ignoring: !isVisible,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Opacity(opacity: opacity, child: child),
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
```

## Performance Tips

### 1. Optimized Animations
Keep motion purposeful and profile before adding boundaries. For the shared
`AnimatedBuilder` child and measured repaint isolation example, see
[performance optimization](performance-optimization.md#3-repaintboundary).

### 2. Animation Curves
Choose appropriate easing functions.

```dart
// Common curves and their use cases
final curves = {
  'ease': Curves.ease, // Gentle acceleration and deceleration
  'easeIn': Curves.easeIn, // Slow start, fast end
  'easeOut': Curves.easeOut, // Fast start, slow end
  'easeInOut': Curves.easeInOut, // Slow start and end, fast middle
  'bounceIn': Curves.bounceIn, // Bouncy entrance
  'elasticOut': Curves.elasticOut, // Elastic exit
  'fastOutSlowIn': Curves.fastOutSlowIn, // Material design
};
```

## Animation lifecycle reference

[CurvedAnimation](https://api.flutter.dev/flutter/animation/CurvedAnimation/CurvedAnimation.html)
registers a status listener on its parent; [dispose](https://api.flutter.dev/flutter/animation/CurvedAnimation/dispose.html)
removes it. If replacing curves while retaining the controller, dispose the old curves.
For repeated one-direction mappings, `Tween.chain(CurveTween(...)).animate(controller)`
avoids owning a separate listener-bearing curve, as in the stagger and drag examples.
