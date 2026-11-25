# Flutter Theme Templates

These examples are Material-only. For new code on a compatible SDK use `import 'package:material_ui/material_ui.dart';` in each complete Dart file; apply them only to a Material shell. See [adaptive platform guidance](adaptive-platform.md) for Android Expressive variants and a separate Cupertino shell.

## Contents

- [Material Design 3 Themes](#material-design-3-themes)
- [Theme Mode Switching](#theme-mode-switching)
- [Responsive Adjustments Without Swapping Themes](#responsive-adjustments-without-swapping-themes)
- [Theme Usage Examples](#theme-usage-examples)

## Material Design 3 Themes
Modern Material You implementation.

### 1. Seeded Theme with Optional Dynamic ColorScheme
This snippet creates a seeded scheme unless the caller injects a
dynamic/system `ColorScheme`. It does not retrieve system dynamic colors;
obtain them through the project's platform integration outside this snippet
and inject the light/dark scheme with matching brightness. Card
elevation/radius, app bar `centerTitle`, navigation bar label styling, and a fully reconstructed
`TextTheme` are design-system decisions, not universal Material 3 defaults —
this generic foundation relies on M3's own component defaults instead of
reproducing them. Override a specific property only once the product's
design system deliberately diverges from the default for it (see "Brand
Theme" below for that kind of deliberate, semantic override).

```dart
class AppTheme {
  // `seedColor` is the product's brand seed color, supplied by the caller
  // rather than hardcoded here so this snippet has no undeclared identifiers.
  static ThemeData lightTheme({
    required Color seedColor,
    ColorScheme? dynamicColorScheme,
  }) {
    return _theme(
      seedColor: seedColor,
      brightness: Brightness.light,
      dynamicColorScheme: dynamicColorScheme,
    );
  }

  static ThemeData darkTheme({
    required Color seedColor,
    ColorScheme? dynamicColorScheme,
  }) {
    return _theme(
      seedColor: seedColor,
      brightness: Brightness.dark,
      dynamicColorScheme: dynamicColorScheme,
    );
  }

  static ThemeData _theme({
    required Color seedColor,
    required Brightness brightness,
    ColorScheme? dynamicColorScheme,
  }) {
    assert(
      dynamicColorScheme == null || dynamicColorScheme.brightness == brightness,
      'Injected ColorScheme brightness must match the requested theme.',
    );
    final colorScheme = dynamicColorScheme ??
        ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
    );
  }
}
```

To adjust a single typography role while keeping Material's default type
ramp for everything else, layer the change on the already-resolved
`ThemeData` with `copyWith` rather than reconstructing the whole
`TextTheme` (which would leave every other role `null`):

```dart
final base = AppTheme.lightTheme(seedColor: brandSeed);
final themed = base.copyWith(
  textTheme: base.textTheme.copyWith(
    titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
  ),
);
```

### 2. Brand Theme
Custom brand colors and styling.

> **Illustrative brand system only — not Material defaults.** Every color,
> radius, padding, and border below is a placeholder showing where an already
> documented product design system could be applied. Inspect or establish the
> real product tokens; do not copy these values into a new product.

Prefer deriving a coherent scheme from a seed and an appropriate
`DynamicSchemeVariant` when possible. `ColorScheme.fromSeed` permits role
overrides, but independently supplied colors do not automatically preserve the
generated scheme's coherence or accessibility. If exact brand requirements
need overrides, validate `primary/onPrimary`, `secondary/onSecondary`,
`tertiary/onTertiary`, their container roles, light/dark behavior, and contrast.
Valid, verified overrides are allowed; they are simply not a safe generic recipe.

```dart
class BrandTheme {
  // Illustrative seed only; replace it with the product's validated token.
  static const Color brandSeed = Color(0xFF2E7D32);

  static ThemeData lightBrandTheme() => _build(Brightness.light);

  static ThemeData darkBrandTheme() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: brandSeed,
      brightness: brightness,
    );
    final semanticColors = brightness == Brightness.light
        ? const _SemanticColors(
            success: Color(0xFF1B5E20),
            onSuccess: Color(0xFFFFFFFF),
            warning: Color(0xFFF9A825),
            onWarning: Color(0xFF1D1B00),
            info: Color(0xFF1565C0),
            onInfo: Color(0xFFFFFFFF),
          )
        : const _SemanticColors(
            success: Color(0xFFA5D6A7),
            onSuccess: Color(0xFF003909),
            warning: Color(0xFFFFE082),
            onWarning: Color(0xFF3E2E00),
            info: Color(0xFF90CAF9),
            onInfo: Color(0xFF003258),
          );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      // ThemeExtension is for semantic tokens ColorScheme does not already
      // represent, not a duplicate primary/secondary/background palette.
      extensions: [semanticColors],

      // Component themes
      filledButtonTheme: _brandFilledButton(),
      outlinedButtonTheme: _brandOutlinedButton(),
      textButtonTheme: _brandTextButton(),
      inputDecorationTheme: _brandInputDecoration(colorScheme),
    );
  }

  // FilledButton already reads fill/text/state colors from ColorScheme, so
  // this deliberate illustrative override changes only the
  // design-system-specific shape/padding rather than mechanically
  // flattening enabled/disabled/hover/focus colors.
  static FilledButtonThemeData _brandFilledButton() {
    return FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  static OutlinedButtonThemeData _brandOutlinedButton() {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  static TextButtonThemeData _brandTextButton() {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  // ThemeData.inputDecorationTheme expects InputDecorationThemeData;
  // InputDecorationTheme itself is the inherited widget, not the data class.
  static InputDecorationThemeData _brandInputDecoration(ColorScheme colorScheme) {
    return InputDecorationThemeData(
      filled: true,
      fillColor: colorScheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.error, width: 2),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }
}

// Product-semantic colors that Material ColorScheme does not model directly.
@immutable
class _SemanticColors extends ThemeExtension<_SemanticColors> {
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color info;
  final Color onInfo;

  const _SemanticColors({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.info,
    required this.onInfo,
  });

  @override
  _SemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? info,
    Color? onInfo,
  }) {
    return _SemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
    );
  }

  @override
  _SemanticColors lerp(ThemeExtension<_SemanticColors>? other, double t) {
    if (other is! _SemanticColors) return this;

    return _SemanticColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      info: Color.lerp(info, other.info, t)!,
      onInfo: Color.lerp(onInfo, other.onInfo, t)!,
    );
  }
}
```

## Theme Mode Switching

Flutter's own `ThemeMode` (`ThemeMode.light`, `ThemeMode.dark`, `ThemeMode.system`) passed to `MaterialApp.themeMode` is the supported way to switch between the `theme`/`darkTheme` pair shown above. Holding the current `ThemeMode` (and persisting the user's choice) is app state, not a UI/UX concern — store it with whatever state management the project already uses and rebuild `MaterialApp` with the new value. Avoid building a custom multi-theme system that swaps entire unrelated `ThemeData` objects (e.g., a "blue theme" / "green theme" picker); prefer a single coherent `ColorScheme` (light and dark) that reflects the product's actual design system.

## Responsive Adjustments Without Swapping Themes

Avoid swapping the entire `ThemeData` object based on width categories like "mobile/tablet/desktop" — that treats a hardware-shaped label as a visual design decision, and it's easy for the resulting theme trees to drift out of sync with each other over time. Keep one `ThemeData` (light and dark) that reflects the product's actual design system, and make individual widgets responsive to *available space* — via `LayoutBuilder` or `MediaQuery.sizeOf` — by adjusting their own padding, spacing, or type scale, not by rebuilding the theme.

```dart
class ArticleHeader extends StatelessWidget {
  const ArticleHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Respond to the space actually available to this widget rather
        // than a hardcoded device-category assumption.
        final isCompact = constraints.maxWidth < 600;
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 16 : 32,
            vertical: isCompact ? 12 : 24,
          ),
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        );
      },
    );
  }
}
```

## Theme Usage Examples

### 1. Access Theme in Widgets
Proper theme access patterns.

```dart
class ThemedWidget extends StatelessWidget {
  const ThemedWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Container(
      color: colorScheme.primary,
      child: Text(
        'Themed Text',
        style: textTheme.headlineMedium?.copyWith(
          color: colorScheme.onPrimary,
        ),
      ),
    );
  }
}

// Using custom theme extensions
class CustomThemedWidget extends StatelessWidget {
  const CustomThemedWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final semanticColors = Theme.of(context).extension<_SemanticColors>();

    return Container(
      color: semanticColors?.success ?? colorScheme.primaryContainer,
      child: Text(
        'Operation completed',
        style: TextStyle(
          color: semanticColors?.onSuccess ?? colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }
}
```

### 2. Theme Switching Animation
Flutter provides `AnimatedTheme` — an animated counterpart to `Theme` that smoothly interpolates and actually applies `ThemeData` changes to its descendants. Prefer it over a hand-rolled controller, which is easy to get wrong (e.g., animating an opacity/scale effect that never applies the new theme data at all).

The 300ms duration below is illustrative, not a universal Material 3 motion
value. Use the product's validated motion token and context.

```dart
class ThemedSection extends StatelessWidget {
  const ThemedSection({super.key, required this.data, required this.child});

  final ThemeData data;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedTheme(
      data: data,
      duration: const Duration(milliseconds: 300),
      child: child,
    );
  }
}
```
