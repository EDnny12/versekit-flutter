# Adaptive Flutter platform implementation

Use the existing product design system and pinned compatible SDK/package versions first. Flutter 3.47 introduced opt-in standalone `material_ui` and `cupertino_ui`; SDK design-library imports were deprecated in Flutter 3.50. Migrating dependencies or replacing a working design system is a separate decision. Standalone localizations are decoupled: add the relevant package delegates and supported locales for the app, and inspect each mixed legacy dependency. Compatibility bridges are transitional and propagate only their documented themes/localizations, not arbitrary interoperability. See [Flutter's migration guide](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui).

For new Android Material designs use M3 Expressive as the default baseline where supported. In `material_ui` 1.11.1, `IconButtonThemeData` and `ElevatedButtonThemeData` accept `variant: StyleVariant.material3Expressive`; this is not a global theme switch. Preserve each existing theme's `style` when constructing replacement theme data (these two data classes have no `copyWith` in 1.11.1). Keep baseline M3 for unsupported components, and choose Filled, Elevated, Text and other variants by semantic role, not by Expressive availability. Consider `Springs.standardDefaultSpatial` from `material_ui` 1.11.1 for purposeful motion where supported, respect reduced motion, and preserve standard control behavior. Verify the current [package changelog](https://pub.dev/packages/material_ui/changelog).

For iOS/iPadOS use standalone Cupertino patterns for platform navigation and controls. Where a design calls for Apple-style glass, apply `liquid_glass_widgets` to functional navigation/control layers, keeping content legible and generally opaque, following [Apple materials guidance](https://developer.apple.com/design/human-interface-guidelines/materials) and the optional `liquid-glass-widgets` skill when installed, or the [package documentation](https://pub.dev/packages/liquid_glass_widgets) for the pinned version. Inspect the actual pinned version, device and renderer; avoid nested shader-heavy content and profile representative devices. The package's iOS 26/27 presets are explicit choices, not automatic OS detection. Respect Reduce Motion, actual Reduce Transparency and increased contrast with a readable non-glass fallback. In 1.20.0, automatic transparency behavior uses `MediaQuery.highContrastOf` as a proxy, not the real Reduce Transparency setting; when an actual platform signal is available, pass it through `GlassAccessibilityScope`. Do not claim the proxy detects that setting. Consult the [package README](https://pub.dev/packages/liquid_glass_widgets) for quality/backend fallback and APIs.

## Choosing adaptation

Share domain state, callbacks and content across platform shells. Use `.adaptive` only after checking its resolved platform behavior and semantics in the installed version. In material_ui 1.11.1, adaptive circular progress renders an iOS activity indicator, partially revealed for a non-null value, but its label/value semantics are not passed through. Provide localized status and percentage semantics independently, and exclude duplicate visual semantics. `RefreshIndicator.adaptive` adapts its spinner but does not become `CupertinoSliverRefreshControl`; use the latter in a sliver scroll view when that interaction is needed. Do not assume `Switch.adaptive` resolves to Cupertino in every package version. For platform-specific dialogs, pickers, text fields or navigation, use the appropriate control when adaptive behavior falls short.

Respond to available window constraints with `LayoutBuilder`; use specific `MediaQuery` getters for system data. Preserve state across resizing and keep business behavior shared. Test narrow/short windows, large text, keyboard and focus, safe areas, screen readers, Android system and predictive back, iOS edge-swipe back and platform-specific refresh/progress semantics. Prefer supported routes and `PopScope` when back interception is needed; see [predictive back](https://docs.flutter.dev/release/breaking-changes/android-predictive-back), [platform adaptations](https://docs.flutter.dev/ui/adaptive-responsive/platform-adaptations) and [adaptive best practices](https://docs.flutter.dev/ui/adaptive-responsive/best-practices).

## Standalone Android/iOS shell

This complete illustrative `main.dart` uses Flutter 3.50.1, `material_ui` 1.11.1, `cupertino_ui` 1.1.7 and `liquid_glass_widgets` 1.20.0. Add compatible packages to a new example project, not automatically to an existing app. Android gets component-specific Expressive themes; other non-iOS platforms retain baseline Material. iOS uses a glass navigation bar above shared opaque content. The glass package still depends on SDK Cupertino: its README asks a standalone Cupertino app to use the deprecated-as-transitional bridge until that dependency migrates. Remove the bridge when no legacy consumer needs it. Production apps must supply localized strings/delegates and real transparency signal/fallback policy; this demo does not detect that setting.

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;
import 'package:cupertino_ui/cupertino_ui.dart' as c;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    await glass.LiquidGlassWidgets.initialize();
    runApp(glass.LiquidGlassWidgets.wrap(child: const PlatformApp()));
  } else {
    runApp(const PlatformApp());
  }
}

class PlatformApp extends StatelessWidget {
  const PlatformApp({super.key, this.reduceTransparency = false});

  // Inject an actual platform accessibility signal when available.
  final bool reduceTransparency;

  @override
  Widget build(BuildContext context) {
    final isApple = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    if (isApple) {
      return c.CupertinoApp(
        // Transitional bridge for the package's SDK-Cupertino dependency.
        builder: (context, child) =>
            // ignore: deprecated_member_use
            c.CupertinoUiCompatibilityBridge(child: child!),
        home: Builder(
          builder: (context) {
            if (reduceTransparency || MediaQuery.highContrastOf(context)) {
              return const c.CupertinoPageScaffold(
                navigationBar: c.CupertinoNavigationBar(
                  middle: Text('Home'),
                  backgroundColor: c.CupertinoColors.systemBackground,
                  automaticBackgroundVisibility: false,
                  enableBackgroundFilterBlur: false,
                ),
                child: SafeArea(child: SharedContent()),
              );
            }
            return glass.GlassScaffold(
              appBar: glass.GlassAppBar(title: const Text('Home')),
              body: const SharedContent(),
            );
          },
        ),
      );
    }
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return m.MaterialApp(
      theme: _materialTheme(android, Brightness.light),
      darkTheme: _materialTheme(android, Brightness.dark),
      home: m.Scaffold(
        appBar: m.AppBar(title: const Text('Home')),
        body: const SharedContent(),
      ),
    );
  }

  m.ThemeData _materialTheme(bool android, Brightness brightness) =>
      m.ThemeData(
        brightness: brightness,
        useMaterial3: true,
        iconButtonTheme: m.IconButtonThemeData(
          variant: android
              ? m.StyleVariant.material3Expressive
              : m.StyleVariant.material3,
        ),
        elevatedButtonTheme: m.ElevatedButtonThemeData(
          variant: android
              ? m.StyleVariant.material3Expressive
              : m.StyleVariant.material3,
        ),
      );
}

class SharedContent extends StatelessWidget {
  const SharedContent({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: constraints.maxWidth < 600 ? 360 : 560,
        ),
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Shared content'),
        ),
      ),
    ),
  );
}
```

The example selects a non-glass Cupertino shell for an injected transparency signal or high contrast; extend that policy for device/backend limitations. It does not implement platform-channel detection or subscribe to signal changes. Keep state above platform/width branches if it must survive a branch change.
