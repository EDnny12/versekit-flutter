# Flutter Widget Patterns

Motion examples use Flutter 3.50 APIs. On older supported SDKs, use the available platform accessibility signals and verify equivalent behavior; don't assume the two settings are identical.

Material-specific examples below use the project's Material imports; on a compatible migrated project use `package:material_ui/material_ui.dart`. See [adaptive platform guidance](adaptive-platform.md) before treating an adaptive constructor as behaviorally equivalent.

## Contents

- [Composition Patterns](#composition-patterns)
- [Layout Patterns](#layout-patterns)
- [Interaction Patterns](#interaction-patterns)
- [Performance Patterns](#performance-patterns)

## Composition Patterns

### 1. Builder Pattern
Use when you need context-dependent widgets or performance optimization.

```dart
// LayoutBuilder for responsive design — branch on available width, not a
// device-category assumption.
LayoutBuilder(
  builder: (context, constraints) {
    if (constraints.maxWidth > 600) {
      return _buildWideLayout();
    } else {
      return _buildNarrowLayout();
    }
  },
)
```

**FutureBuilder for async data** — create the `Future` once (e.g. in `initState`, or via a `late final` field initializer, which runs once per `State`), not inline inside `build()`. A `Future` constructed directly in `build()` is recreated — and the async work restarted — on every rebuild. Show a generic, user-facing error state on failure; log or report the actual technical error (`snapshot.error`) through the project's error/observability layer rather than displaying it to the user.

```dart
class UserProfileView extends StatefulWidget {
  const UserProfileView({super.key});

  @override
  State<UserProfileView> createState() => _UserProfileViewState();
}

class _UserProfileViewState extends State<UserProfileView> {
  late final Future<String> _dataFuture = _fetchData();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _dataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const CircularProgressIndicator();
        }
        if (snapshot.hasError) {
          // User-facing state only. Report snapshot.error through the
          // project's error/observability layer, not to the UI. Add a visible
          // retry only when the surrounding architecture provides one.
          return const Text("Couldn't load profile.");
        }
        return Text(snapshot.data ?? 'No data');
      },
    );
  }
}
```

### 2. Local State Pattern
Use `StatefulWidget` for state that's local and ephemeral to a widget (an expanded/collapsed flag, in-progress input, animation status). Cross-widget or cross-screen application state is an architecture concern — defer it to the project's established state management approach rather than introducing one here.

```dart
class CounterWidget extends StatefulWidget {
  const CounterWidget({super.key});

  @override
  State<CounterWidget> createState() => _CounterWidgetState();
}

class _CounterWidgetState extends State<CounterWidget> {
  int _counter = 0;

  void _increment() => setState(() => _counter++);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Count: $_counter'),
        FilledButton(
          onPressed: _increment,
          child: const Text('Increment'),
        ),
      ],
    );
  }
}
```

### 3. Custom Widget Pattern
Create reusable components by wrapping the semantically correct M3 variant, not by rebuilding a card's look from scratch. `Card()` (elevated), `Card.filled()`, and `Card.outlined()` already pick up `CardThemeData` from the app's theme — reach for one of those instead of a `Container` + `BoxDecoration` + manual `BoxShadow` recipe, and let the theme (not a per-widget default) decide elevation.

```dart
class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    // Card.filled() reads its color/shape from the app's CardThemeData;
    // override elevation/color here only if this card is a deliberate
    // exception to the design system, not as a default.
    return Card.filled(
      child: Padding(padding: padding, child: child),
    );
  }
}
```

## Layout Patterns

### 1. Responsive Grid
Adapt column count to the space actually available to the grid, not a hardware-category guess. The 600/840 cutoffs below mirror Material 3's compact/medium/expanded window size classes and are a documented starting point — justify or adjust them against the app's actual content and information architecture rather than treating them as universal law.

`GridView.count(children: ...)` is appropriate here because this pattern takes
a small, finite collection that is already built. For long or dynamic
collections, use a lazy `GridView.builder` or sliver builder API instead.

```dart
class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final int compactColumns;
  final int mediumColumns;
  final int expandedColumns;

  const ResponsiveGrid({
    super.key,
    required this.children,
    this.compactColumns = 1,
    this.mediumColumns = 2,
    this.expandedColumns = 3,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        int columns;
        if (constraints.maxWidth < 600) {
          columns = compactColumns;
        } else if (constraints.maxWidth < 840) {
          columns = mediumColumns;
        } else {
          columns = expandedColumns;
        }

        return GridView.count(
          crossAxisCount: columns,
          children: children,
        );
      },
    );
  }
}
```

### 2. Expandable Section
For ordinary expandable/collapsible content, prefer Flutter's
`ExpansionTile` instead of recreating its controller, arrow, focus,
interaction, and semantics behavior. Its accessibility behavior is
platform-adaptive in the current Flutter SDK. Build a custom version only
when the product needs behavior `ExpansionTile` cannot provide.

```dart
class ExpandableSection extends StatelessWidget {
  final Widget title;
  final Widget content;
  final bool initiallyExpanded;

  const ExpandableSection({
    super.key,
    required this.title,
    required this.content,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: title,
      initiallyExpanded: initiallyExpanded,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: content,
        ),
      ],
    );
  }
}
```

## Interaction Patterns

### 1. Swipeable List Item
`Dismissible` provides the framework's standard drag/dismiss mechanics. Essential or destructive actions still need a visible/focusable alternative, and the resulting semantics must be tested with VoiceOver and TalkBack. A swipe is not discoverable for everyone (including screen reader and switch-control users), so never make it the only way to trigger an essential action.

```dart
class DismissibleListItem extends StatelessWidget {
  final Widget child;
  final Object itemKey;
  final VoidCallback onDismissed;
  final VoidCallback onDeletePressed; // Accessible alternative to swiping

  const DismissibleListItem({
    super.key,
    required this.child,
    required this.itemKey,
    required this.onDismissed,
    required this.onDeletePressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final localizations = MaterialLocalizations.of(context);
    return Dismissible(
      key: ValueKey(itemKey),
      direction: DismissDirection.endToStart,
      background: ColoredBox(
        color: colorScheme.errorContainer,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Icon(Icons.delete_outline, color: colorScheme.onErrorContainer),
          ),
        ),
      ),
      onDismissed: (_) => onDismissed(),
      child: ListTile(
        title: child,
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: localizations.deleteButtonTooltip,
          onPressed: onDeletePressed,
        ),
      ),
    );
  }
}
```

### 2. Pull to Refresh
`RefreshIndicator.adaptive` is a valid lightweight adaptive option. On iOS and
macOS it changes the progress indicator to `CupertinoActivityIndicator`, but
its scrollable behavior still differs from `CupertinoSliverRefreshControl`.
If native Cupertino sliver refresh behavior is a product requirement,
evaluate `CupertinoSliverRefreshControl` inside a compatible
`CustomScrollView` instead of treating `.adaptive()` as identical. A wrapper
that adds its own `AnimationController` without changing the interaction only
adds state that can drift out of sync.

```dart
class RefreshableItemList extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final List<Item> items;

  const RefreshableItemList({
    super.key,
    required this.onRefresh,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: ListView.builder(
        // Allows pull-to-refresh even when the collection is empty or too
        // short to fill the viewport.
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: items.length,
        itemBuilder: (context, index) => ItemWidget(item: items[index]),
      ),
    );
  }
}
```

## Performance Patterns

### 1. ListView Optimization
Efficient list rendering with builders.

```dart
class OptimizedListView extends StatelessWidget {
  final List<Item> items;

  const OptimizedListView({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    // Keys preserve identity; they are not a universal performance tweak.
    // This simple example keeps a stable order and its rows own no local
    // state, so it does not add keys mechanically. If rows reorder/move or
    // state must follow an item, add ValueKey(item.id) to the row and
    // evaluate ListView.builder's findChildIndexCallback.
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        return _buildItem(items[index]);
      },
    );
  }

  Widget _buildItem(Item item) {
    return Card(
      child: ListTile(
        title: Text(item.title),
        subtitle: Text(item.description),
        // Use const for static widgets
        leading: const Icon(Icons.article),
      ),
    );
  }
}
```

### 2. RepaintBoundary (Only when proven necessary by profiling)
`RepaintBoundary` isolates *repaint* work — it stops a subtree's paint output from being re-recorded when a sibling/ancestor repaints — it does not prevent widget *rebuilds* (`build()` still runs on `setState`/state changes regardless). Add it only where DevTools profiling shows an actual repaint bottleneck.

For a measured repaint isolation example with an `AnimatedBuilder` child and
reduced-motion handling, see [performance optimization](performance-optimization.md#3-repaintboundary).
