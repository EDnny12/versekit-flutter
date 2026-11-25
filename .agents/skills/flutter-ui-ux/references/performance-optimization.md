# Flutter Performance Optimization

Motion examples use Flutter 3.50 APIs. On older supported SDKs, use the available platform accessibility signals and verify equivalent behavior; don't assume the two settings are identical.

Use the project's supported Flutter version and consult [Flutter performance best practices](https://docs.flutter.dev/perf/best-practices) and [UI performance](https://docs.flutter.dev/perf/ui-performance). Keep build methods cheap; create controllers, futures and subscriptions at the appropriate stable lifecycle boundary, update them when inputs change and dispose owned resources. Scope expensive rebuilds and use const for static configurations. Bound layouts and use lazy slivers for long collections; inspect extra intrinsic layout passes. Measure `saveLayer`, opacity, clips and backdrop filters: each can add rendering work, but removing them blindly can change visuals. Add repaint boundaries only when measured. Compare profile-mode UI and raster timelines before/after on the same representative physical device and scenario; use browser performance tools for web as applicable. No profile result should be inferred from static code.


## Contents

- [Rendering Performance](#rendering-performance)
- [List Performance](#list-performance)
- [Image Performance](#image-performance)
- [Animation Performance](#animation-performance)
- [Memory Management](#memory-management)
- [Performance Profiling](#performance-profiling)
- [Best Practices Summary](#best-practices-summary)

## Rendering Performance
Keep your app performing smoothly according to the device refresh rate.

### 1. Widget Rebuild Optimization
A small `setState()` that rebuilds a small `Column` is not inherently a performance problem — Flutter's `build()` methods are cheap by design, and rebuilding a handful of widgets on every counter increment is normal. Localizing rebuilds matters when a `setState()` would otherwise rebuild a genuinely large or expensive subtree (a long list, a complex layout, an expensive `CustomPaint`). Extract a widget when it creates a real rebuild boundary, enables reuse, or improves readability — not as a blanket rule that every static `Text` must live in its own class. Profile with DevTools before treating an ordinary build as expensive.

```dart
// Simple and fine as-is: the whole Column is cheap to rebuild.
class SimpleCounter extends StatefulWidget {
  const SimpleCounter({super.key});

  @override
  State<SimpleCounter> createState() => _SimpleCounterState();
}

class _SimpleCounterState extends State<SimpleCounter> {
  int _counter = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Count: $_counter'),
        const Text('Static text'), // Same immutable configuration can be reused
        ElevatedButton(
          onPressed: () => setState(() => _counter++),
          child: const Text('Increment'),
        ),
      ],
    );
  }
}

// Worth extracting once a sibling is genuinely expensive to rebuild (a large
// list, a complex chart, heavy CustomPaint) — not for plain Text/Button.
// `expensiveChild` is built once by a parent and passed in, so this widget's
// own setState-driven rebuilds never reconstruct it (the same "pass a
// pre-built child" technique AnimatedBuilder uses).
class CounterWithExpensiveSibling extends StatefulWidget {
  final Widget expensiveChild;

  const CounterWithExpensiveSibling({super.key, required this.expensiveChild});

  @override
  State<CounterWithExpensiveSibling> createState() =>
      _CounterWithExpensiveSiblingState();
}

class _CounterWithExpensiveSiblingState
    extends State<CounterWithExpensiveSibling> {
  int _counter = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Count: $_counter'),
        widget.expensiveChild, // Same instance every build; not rebuilt
        ElevatedButton(
          onPressed: () => setState(() => _counter++),
          child: const Text('Increment'),
        ),
      ],
    );
  }
}
```

### 2. Const Constructors
Use `const` for eligible static widget configurations where practical.
Ordinary widget allocation in `build()` is expected; this is a small
reuse/readability optimization, not a reason to fragment the widget tree.

```dart
// Valid, but creates equivalent immutable configurations each build.
Widget build(BuildContext context) {
  return Column(
    children: [
      Icon(Icons.add),
      Text('Hello'),
      SizedBox(height: 16),
      Padding(padding: EdgeInsets.all(8)),
    ],
  );
}

// Prefer this form when every argument is compile-time static.
Widget build(BuildContext context) {
  return const Column(
    children: [
      Icon(Icons.add),
      Text('Hello'),
      SizedBox(height: 16),
      Padding(padding: EdgeInsets.all(8)),
    ],
  );
}
```

### 3. RepaintBoundary
Isolate expensive repaints.

The repeating two-second animation below is illustrative profiling workload,
not a loading indicator or product motion prescription. Keep repetition only
when the product needs it, and retain the reduced-motion gate.

```dart
class ExpensiveWidget extends StatefulWidget {
  final Widget child;

  const ExpensiveWidget({super.key, required this.child});

  @override
  State<ExpensiveWidget> createState() => _ExpensiveWidgetState();
}

class _ExpensiveWidgetState extends State<ExpensiveWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(seconds: 2),
    vsync: this,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context)) {
      _controller
        ..stop()
        ..value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary( // Isolate repaints (validate need via profiling)
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: ExpensivePainter(_controller.value),
            child: child,
          );
        },
        // A real child supplies the paint bounds and is not rebuilt by
        // AnimatedBuilder. A childless/empty Container could be Size.zero.
        child: widget.child,
      ),
    );
  }
}

class ExpensiveList extends StatelessWidget {
  final List<Item> items;

  const ExpensiveList({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    // ListView.builder's underlying SliverChildBuilderDelegate already wraps
    // each item in a RepaintBoundary (addRepaintBoundaries defaults to true),
    // so a manual per-item RepaintBoundary here would be redundant.
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        return ExpensiveListItem(item: items[index]);
      },
    );
  }
}
```

Limit extra intrinsic passes on large grids; use bounded sizes or a representative fixed extent where appropriate. For a backdrop filter, clip to the intended region; for blurring a single child consider `ImageFiltered`. Diagnose bottlenecks first and optimize animation scope, layers or content while preserving intended visuals and feedback; some effects inherently need buffers. Change opacity, clipping or offscreen layers only where appearance and semantics remain correct, with a reduced-motion alternative that preserves state and feedback.

## List Performance
Optimize long lists efficiently.

### 1. ListView.builder vs ListView
Use a builder for long or dynamic lists. An eager `ListView(children: ...)` is
still appropriate for a small, finite collection.

```dart
// Eager: simple and valid when the collection is known to stay small.
class SmallFiniteListView extends StatelessWidget {
  final List<Item> items;

  const SmallFiniteListView({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: items.map((item) => ItemWidget(item: item)).toList(),
    );
  }
}

// Lazy: prefer for long or dynamic collections.
class LazyListView extends StatelessWidget {
  final List<Item> items;

  const LazyListView({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        return ItemWidget(item: items[index]);
      },
    );
  }
}
```

Keys are for stable widget/element identity, not a universal performance
optimization. Add a per-row key such as `ValueKey(item.id)` when rows can
reorder or move, or when local state must follow the logical item. Do not add
keys mechanically to a static list that does not need identity preservation.
For a builder whose order can change, also evaluate `findChildIndexCallback`
so an existing child can map to its new index.

### 2. Known Item Extents
Provide a fixed or representative extent only when every item truly shares
the same scroll-axis size.

```dart
class OptimizedListView extends StatelessWidget {
  final List<Item> items;

  const OptimizedListView({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: items.length,
      itemExtent: 80.0, // Fixed height for each item
      itemBuilder: (context, index) {
        return ItemWidget(item: items[index]);
      },
    );
  }
}

// Uniform height, measured from an independently supplied prototype instead
// of a hardcoded number. `prototypeItem` forces every child to the SAME
// scroll-axis extent as the prototype — it is not an optimization for lists
// whose items actually vary in height. Supplying the prototype separately
// also keeps an empty `items` collection safe.
class UniformHeightListView extends StatelessWidget {
  final List<Item> items;
  final Widget prototype;

  const UniformHeightListView({
    super.key,
    required this.items,
    required this.prototype,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: items.length,
      prototypeItem: prototype,
      itemBuilder: (context, index) {
        return ItemWidget(item: items[index]);
      },
    );
  }
}

// Genuinely variable-height items: omit itemExtent/prototypeItem entirely
// and let the framework measure each item as it builds. Only use
// itemExtentBuilder instead if the app can correctly compute each item's
// real extent up front (e.g., from already-known data), since an incorrect
// value causes misaligned scrolling/scroll-position jumps.
class VariableHeightListView extends StatelessWidget {
  final List<Item> items;

  const VariableHeightListView({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        return ItemWidget(item: items[index]);
      },
    );
  }
}
```

### 3. Slivers for Advanced Lists
Custom scrolling behavior.

```dart
class SliverListExample extends StatelessWidget {
  final List<Item> items;

  const SliverListExample({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 200,
          floating: true,
          flexibleSpace: FlexibleSpaceBar(
            title: Text('Sliver List'),
          ),
        ),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              return ItemWidget(item: items[index]);
            },
            childCount: items.length,
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: Text('End of list')),
        ),
      ],
    );
  }
}
```

## Image Performance
Optimize image loading and caching.

### 1. Image Optimization
Efficient image handling.

```dart
class OptimizedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  // Localized alternative text; null means decorative/redundant.
  final String? semanticLabel;
  // Localized status labels, supplied by presentation alongside the alt text.
  final String loadingLabel;
  final String errorLabel;

  const OptimizedImage({
    super.key,
    required this.imageUrl,
    required this.semanticLabel,
    required this.loadingLabel,
    required this.errorLabel,
    this.width,
    this.height,
  });

  int? _decodeDimension(double? logicalDimension, double devicePixelRatio) {
    if (logicalDimension == null ||
        !logicalDimension.isFinite ||
        logicalDimension <= 0) {
      return null;
    }
    return (logicalDimension * devicePixelRatio).ceil();
  }

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final colorScheme = Theme.of(context).colorScheme;
    final decodeWidth = _decodeDimension(width, devicePixelRatio);
    // Preserve supplied bounds and alternative text across all image states.
    return SizedBox(
      width: width,
      height: height,
      child: Semantics(
        label: semanticLabel,
        image: semanticLabel != null,
        // Keep child semantics so loading/error status remains accessible even
        // when the completed image is decorative.
        child: Image.network(
          imageUrl,
          width: width,
          height: height,
          // The outer node owns the image alternative; replacements expose
          // their own loading/error status semantics.
          excludeFromSemantics: true,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            final expectedBytes = loadingProgress.expectedTotalBytes;
            final progress = expectedBytes != null && expectedBytes > 0
                ? (loadingProgress.cumulativeBytesLoaded / expectedBytes)
                    .clamp(0.0, 1.0)
                    .toDouble()
                : null;
            return Center(
              child: CircularProgressIndicator(
                value: progress,
                semanticsLabel: loadingLabel,
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: colorScheme.surfaceContainerHighest,
              child: Icon(
                Icons.broken_image_outlined,
                color: colorScheme.onSurfaceVariant,
                semanticLabel: errorLabel,
              ),
            );
          },
          // Use one physical-pixel decode hint to preserve the source aspect
          // ratio. Prefer the width bound; use height when width is unknown.
          cacheWidth: decodeWidth,
          cacheHeight: decodeWidth == null
              ? _decodeDimension(height, devicePixelRatio)
              : null,
        ),
      ),
    );
  }
}
```

Because this indicator uses byte progress, `loadingBuilder` is appropriate;
Flutter may rebuild the image every frame while loading. For a static
placeholder that does not depend on progress, prefer `frameBuilder` to avoid
that cost ([Flutter API](https://api.flutter.dev/flutter/widgets/Image/loadingBuilder.html)).

If the project already depends on a network/disk image caching package,
inspect the pinned dependency and its current API before using it. Do not
introduce a third-party caching package solely because this reference contains
an example. Prefer built-in `Image.network` for the generic example.

### 2. Deliberate Cache Sizing
`NetworkImage` already participates in Flutter's shared, framework-managed `ImageCache` — a normal cached image is not a memory leak, and there's usually no need to track providers yourself or evict them on dispose. Where decode-size reduction is worth it, use one `cacheWidth` or `cacheHeight` hint based on a known logical display bound × device pixel ratio, not the raw logical dimension. On SDKs that support it, `Image.network` can instead interpret these hints as logical pixels with `useLogicalCacheSize: true`; do not multiply those hints by device pixel ratio yourself. Web ignores decode size hints. Verify visual quality and memory ([Image.network API](https://api.flutter.dev/flutter/widgets/Image/Image.network.html)). A single hint preserves the source aspect ratio; supplying both can distort it under the default exact resize policy ([Flutter API](https://api.flutter.dev/flutter/painting/ResizeImagePolicy.html)). A bound may exceed the image's actual painted size when fit or source aspect ratio limits it, so it is only an upper target; omit the hint if no useful display bound is known.

```dart
class ImageGallery extends StatelessWidget {
  final List<String> imageUrls;
  // Keep one localized label per URL; null explicitly marks that image as
  // decorative/redundant rather than leaving an unlabeled image semantic.
  final List<String?> semanticLabels;

  const ImageGallery({
    super.key,
    required this.imageUrls,
    required this.semanticLabels,
  }) : assert(imageUrls.length == semanticLabels.length);

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      itemCount: imageUrls.length,
      itemBuilder: (context, index) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
            final targetWidth = constraints.hasBoundedWidth && constraints.maxWidth > 0
                ? (constraints.maxWidth * devicePixelRatio).ceil()
                : null;
            return Image.network(
              imageUrls[index],
              semanticLabel: semanticLabels[index],
              excludeFromSemantics: semanticLabels[index] == null,
              // This example is width-driven, so one decode dimension keeps
              // the intrinsic aspect ratio while matching rendered width.
              fit: BoxFit.fitWidth,
              cacheWidth: targetWidth,
            );
          },
        );
      },
    );
  }
}
```

Evict an image from the cache only for a concrete reason — the content at the same URL changed, the data is known to be stale/corrupted, or an explicitly designed cache policy calls for it (`imageProvider.evict()`, or `PaintingBinding.instance.imageCache.evict(...)` for cache-wide policies). It is not routine widget disposal.

## Animation Performance
Smooth refresh-rate-aware animations.

If profiling shows an expensive static subtree being reconstructed on every
animation tick, move it outside the animated builder or pass it through the
builder's `child`; `ExpensiveWidget` above demonstrates that boundary. Do not
label an ordinary small rebuild a problem without profiling evidence.

### 1. Performance-Friendly Implicit Animation
For a visibility transition with focus, semantics, pointer and reduced-motion
handling, see [FadeInButton](animation-patterns.md#2-animatedopacity-with-interaction-gating).

## Memory Management
Prevent memory leaks and bloat.

### 1. Controller Management
Proper disposal of controllers.

```dart
class ProperControllerManagement extends StatefulWidget {
  const ProperControllerManagement({super.key});

  @override
  State<ProperControllerManagement> createState() =>
      _ProperControllerManagementState();
}

class _ProperControllerManagementState
    extends State<ProperControllerManagement>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late TextEditingController _textController;
  late ScrollController _scrollController;
  late PageController _pageController;
  bool _motionInitialized = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300), // Contextual heuristic
      vsync: this,
    );
    _textController = TextEditingController();
    _scrollController = ScrollController();
    _pageController = PageController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || MediaQuery.reduceMotionOf(context)) {
      // Resolve the illustrative, non-essential rotation immediately.
      _animationController.value = 1.0;
      _motionInitialized = true;
    } else if (!_motionInitialized) {
      _motionInitialized = true;
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    // Always dispose controllers
    _animationController.dispose();
    _textController.dispose();
    _scrollController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Transform.rotate(
              angle: _animationController.value * 2 * math.pi,
              child: child,
            );
          },
          child: const Icon(Icons.refresh),
        ),
        TextField(controller: _textController),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            itemCount: 100,
            itemBuilder: (context, index) {
              return ListTile(title: Text('Item $index'));
            },
          ),
        ),
        // PageView needs a bounded main-axis constraint — inside a Column it
        // must be wrapped (Expanded/Flexible/SizedBox), or it fails at
        // runtime with an unbounded-height error.
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: 3,
            itemBuilder: (context, index) {
              return Center(child: Text('Page $index'));
            },
          ),
        ),
      ],
    );
  }
}
```

## Performance Profiling

Flutter DevTools' Performance view, run against a **profile build on representative physical hardware**, is the default workflow for diagnosing jank — not a custom in-app monitor. Debug-mode frame timings do not represent release performance: debug builds carry extra assertions/checks and skip most compiler optimizations, so a build that looks janky in debug mode may be smooth in profile/release mode, and vice versa. Use `flutter run --profile` (or a profile build) and DevTools to see real frame build/raster times, find which widgets are rebuilding or repainting, and decide whether an optimization (`const`, `RepaintBoundary`, etc.) is actually justified before applying it.

Compare the UI and raster timelines before and after a change on the same representative physical device and scenario; investigate the slow thread rather than assuming rebuilds cause raster jank. Use browser performance tools for web where applicable.

Treat frame-budget targets as a function of the device's actual refresh rate rather than a universal "60fps": roughly 16.6ms per frame at 60Hz, roughly 8.3ms at 120Hz. Many modern phones run at 90Hz or 120Hz, so a build that hits 60fps can still show dropped frames on that hardware.

### Performance Overlay
A quick, low-fidelity, built-in check during development — useful for spotting obvious jank at a glance, but DevTools' Performance view gives far more detail.

```dart
class PerformanceApp extends StatelessWidget {
  const PerformanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      checkerboardRasterCacheImages: true, // Show raster cache
      checkerboardOffscreenLayers: true, // Show offscreen layers
      showPerformanceOverlay: true, // Show performance metrics
      home: const MyHomePage(),
    );
  }
}
```

## Best Practices Summary

### DO ✅
- Use `const` constructors for eligible static widgets where practical
- Implement `RepaintBoundary` only when profiling indicates a repaint bottleneck
- Use `ListView.builder` for long lists
- Dispose UI-owned controllers properly
- Right-size image decoding when a useful display bound is known
- Profile with Flutter DevTools regularly

### DON'T ❌
- Rebuild entire widget trees unnecessarily
- Create expensive non-widget resources or restart asynchronous work in `build()`
- Use regular `ListView` for long lists
- Forget to dispose controllers
- Load full-resolution images for thumbnails
- Ignore performance warnings

### Performance Checklist
- [ ] Eligible static widgets use `const` constructors where practical
- [ ] Repaint boundaries are added only where profiling proves isolation helps
- [ ] Lists use `builder` constructors
- [ ] Controllers properly disposed
- [ ] Decode hints and cache policy are deliberate and based on useful display bounds
- [ ] Animations run smoothly on physical devices
- [ ] Memory usage is stable
- [ ] No jank during scrolling
