# Flutter App Template

These composition examples are Material-only; use the [adaptive platform shell](../references/adaptive-platform.md) for Android and iOS. On a compatible migrated project use standalone `package:material_ui/material_ui.dart` imports; preserve the existing project imports and pinned versions otherwise.

> This is a UI/UX skill asset: it shows widget/screen composition patterns only. It does not establish application architecture — state management, networking, persistence, dependency injection, and domain modeling belong to the project's established architecture or an architecture-specific skill. Don't introduce those patterns merely to implement UI.

## Contents

- [Basic App Structure](#basic-app-structure)
- [Responsive Layout](#responsive-layout)
- [Widget Templates](#widget-templates)
- [Screen Templates](#screen-templates)
- [Usage Example](#usage-example)

## Basic App Structure
Illustrative composition snippet — `HomeScreen`/`DetailScreen` are the
project's own screens, not defined here. `MyApp` takes `ThemeData` directly
rather than referencing a specific theme-builder contract (see
`references/theme-templates.md` for one way to build `theme`/`darkTheme`);
this keeps the snippet decoupled from any one theme implementation instead
of inventing a placeholder brand color just to make it compile.
The bare `ThemeData(useMaterial3: true)` values below are autonomous
scaffold/demo fallbacks only; production code should inject the product's
established light and dark design-system themes.

```dart
// main.dart
import 'package:material_ui/material_ui.dart';

import 'app/screens/home_screen.dart';
import 'app/screens/detail_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.theme, this.darkTheme});

  final ThemeData? theme;
  final ThemeData? darkTheme;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter App',
      debugShowCheckedModeBanner: false,
      theme: theme ?? ThemeData(useMaterial3: true),
      darkTheme: darkTheme ?? ThemeData(useMaterial3: true, brightness: Brightness.dark),
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
      routes: {
        '/detail': (context) => const DetailScreen(),
      },
    );
  }
}
```

## Responsive Layout

`ResponsiveLayout` plugs into `MaterialApp.home` (or anywhere else a widget
needs to branch on available width) the same way `HomeScreen` does above —
it doesn't need its own separate app/theme bootstrap.

```dart
// app/widgets/responsive_layout.dart
import 'package:material_ui/material_ui.dart';

// Named after available width, not a device category — a widget wrapped in
// a sidebar or split view can land in the "compact" branch even on a large
// device. Breakpoints follow Material 3's window size classes as a
// reference point; adjust them to the app's actual information architecture.
class ResponsiveLayout extends StatelessWidget {
  final Widget compact;
  final Widget? medium;
  final Widget? expanded;

  const ResponsiveLayout({
    super.key,
    required this.compact,
    this.medium,
    this.expanded,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840 && expanded != null) {
          return expanded!;
        } else if (constraints.maxWidth >= 600 && medium != null) {
          return medium!;
        } else {
          return compact;
        }
      },
    );
  }
}
```

```dart
// Usage: e.g. as MyApp's home, alongside the theme setup shown above.
home: const ResponsiveLayout(
  compact: HomeScreen(),
  medium: HomeScreen(),
  expanded: HomeScreen(),
),
```

## Widget Templates
Common reusable widgets.

```dart
// app/widgets/custom_button.dart
import 'package:material_ui/material_ui.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isLoading;
  final String loadingSemanticsLabel;
  final double? width;
  final double? height;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    required this.loadingSemanticsLabel,
    this.isLoading = false,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      // A minimum, not a fixed, height/width: the button must stay at least
      // this tall for a valid tap target. Supplying `width` intentionally
      // fixes the width via equal min/max constraints, so leave it null unless
      // the design system requires a width that has been tested with large
      // text and localized labels. Height can still grow with the content.
      constraints: BoxConstraints(
        minHeight: height ?? 48,
        minWidth: width ?? 0,
        maxWidth: width ?? double.infinity,
      ),
      // FilledButton is the semantic M3 choice for a primary action and
      // already reads its colors from ColorScheme — no manual overrides.
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? Builder(
                // Read the resolved disabled foreground from inside the
                // button instead of forcing enabled colors onto a disabled
                // control. This keeps the progress indicator aligned with
                // the project's FilledButtonTheme and contrast decisions.
                builder: (context) {
                  final foreground = DefaultTextStyle.of(context).style.color;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: loadingSemanticsLabel,
                          valueColor: foreground == null
                              ? null
                              : AlwaysStoppedAnimation<Color>(foreground),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Keep the visible label so the disabled/busy button
                      // retains a meaningful accessible name. Supply a
                      // localized, context-specific progress semantics label.
                      Flexible(child: Text(text)),
                    ],
                  );
                },
              )
            : Text(text),
      ),
    );
  }
}

```

```dart
// app/widgets/custom_text_field.dart
import 'package:material_ui/material_ui.dart';

class CustomTextField extends StatelessWidget {
  final String? label;
  final String? hint;
  final String? errorText;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  const CustomTextField({
    super.key,
    this.label,
    this.hint,
    this.errorText,
    this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    // Borders, radii, focused/error colors, and padding come from the
    // project's InputDecorationTheme (see theme-templates.md) — only
    // properties genuinely specific to this field are set here.
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
      ),
    );
  }
}

```

```dart
// app/widgets/loading_widget.dart
import 'package:material_ui/material_ui.dart';

// semanticsLabel must convey the visible message and any relevant progress.
class LoadingWidget extends StatelessWidget {
  final String? message;
  final String semanticsLabel;
  final double? size;

  const LoadingWidget({
    super.key,
    this.message,
    required this.semanticsLabel,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          semanticsLabel, // Supply localized status, and percentage when known.
      liveRegion: true,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: size,
              height: size,
              // Flutter maps this to CupertinoActivityIndicator on iOS/macOS
              // and a Material circular indicator on other platforms.
              child: const ExcludeSemantics(
                child: CircularProgressIndicator.adaptive(),
              ),
            ),
            if (message != null) ...[
              SizedBox(height: 16),
              ExcludeSemantics(
                child: Text(
                  message!,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
```

```dart
// app/widgets/empty_state_widget.dart
import 'package:material_ui/material_ui.dart';

class EmptyStateWidget extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  final IconData? icon;

  const EmptyStateWidget({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    // An empty state isn't a disabled control — use the semantic
    // "de-emphasized but still legible" surface/text roles instead of
    // ThemeData.disabledColor, and keep the title at normal emphasis since
    // it's the primary message here.
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // Center when there is room; let large text and short windows scroll.
    // A minimum height also works when embedded in an existing scroll view.
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.hasBoundedHeight ? constraints.maxHeight : 0,
            ),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon!,
                      size: 64,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    title,
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (action != null) ...[
                    const SizedBox(height: 24),
                    action!,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
```

## Screen Templates
Common screen patterns.

```dart
// app/screens/base_screen.dart
import 'package:material_ui/material_ui.dart';

class BaseScreen extends StatelessWidget {
  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final bool showAppBar;
  final bool applySafeArea;

  const BaseScreen({
    super.key,
    required this.body,
    this.title,
    this.actions,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.showAppBar = true,
    this.applySafeArea = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showAppBar
          ? AppBar(
              title: title != null ? Text(title!) : null,
              actions: actions,
            )
          : null,
      // SafeArea is opt-in, not a mandatory rule. `true` is a reasonable
      // default for this wrapper's common case (an ordinary content
      // screen), but pass applySafeArea: false when the screen has its own
      // inset handling, shows edge-to-edge content behind a transparent or
      // absent app bar, or already sits above a bottomNavigationBar that
      // reserves its own safe area at the bottom.
      body: applySafeArea ? SafeArea(child: body) : body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}

```

```dart
// app/screens/list_screen.dart
import 'package:material_ui/material_ui.dart';
import 'base_screen.dart';
import '../widgets/loading_widget.dart';

class ListScreen<T> extends StatelessWidget {
  final List<T> items;
  // itemBuilder receives the resolved tap callback and decides whether/how
  // to wire it up (e.g. ListTile.onTap) — ListScreen itself never wraps the
  // returned widget in its own InkWell/GestureDetector, since the row may
  // already own interactive controls of its own, and nesting a second
  // tappable region around them would fight over gestures and semantics.
  final Widget Function(BuildContext context, T item, VoidCallback? onTap) itemBuilder;
  final String? title;
  final void Function(T item)? onItemTap;
  // The caller must choose copy/action appropriate to the actual empty-state
  // type; a generic list cannot know whether this is first use, no results,
  // a cleared state, or a normal informational state.
  final Widget emptyState;
  final bool isLoading;
  final String loadingSemanticsLabel;

  const ListScreen({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.title,
    this.onItemTap,
    required this.emptyState,
    this.isLoading = false,
    required this.loadingSemanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    return BaseScreen(
      title: title,
      body: isLoading
          ? LoadingWidget(semanticsLabel: loadingSemanticsLabel)
          : items.isEmpty
              ? emptyState
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final onTap =
                        onItemTap != null ? () => onItemTap!(item) : null;
                    return itemBuilder(context, item, onTap);
                  },
                ),
    );
  }
}
```

## Usage Example
Composing the templates above with local, ephemeral widget state only — no
app-wide state management. A real screen would delegate authentication, data
fetching, and persistence to the project's architecture layer and only pass
the resulting data/callbacks into these widgets.

```dart
// main.dart
import 'package:material_ui/material_ui.dart';

import 'app/widgets/custom_button.dart';
import 'app/screens/base_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // theme/darkTheme omitted here for brevity — see "Basic App Structure"
    // above for wiring in the project's own ThemeData.
    return MaterialApp(
      title: 'Template App',
      // A synthetic English fixture; inject localized strings in a real app.
      home: const HomeScreen(savingLabel: 'Saving changes'),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.savingLabel});

  final String savingLabel;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Local, ephemeral presentation state only (Phase 2 of the main skill).
  bool _isSaving = false;

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);
    // Delegate the actual save to the project's data/service layer.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    return BaseScreen(
      title: 'Home',
      body: Center(
        child: CustomButton(
          text: 'Save',
          isLoading: _isSaving,
          // Inject this from the app’s localization layer.
          loadingSemanticsLabel: widget.savingLabel,
          onPressed: _handleSave,
        ),
      ),
    );
  }
}
```
