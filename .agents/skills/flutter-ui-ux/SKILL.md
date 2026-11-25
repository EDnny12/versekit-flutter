---
name: flutter-ui-ux
description: |
  Comprehensive Flutter UI/UX development skill for creating beautiful, responsive, accessible mobile interfaces with purposeful motion where needed. Use when user asks to:
  (1) Build Flutter UI components or screens
  (2) Implement animations and transitions
  (3) Design responsive layouts
  (4) Create custom widgets and themes
  (5) Optimize UI performance and accessibility
  Triggers: "create Flutter UI", "build Flutter screen", "Flutter animations", "responsive Flutter layout", "custom Flutter widgets", "Flutter theme design"
---

# Flutter UI/UX Development

Create beautiful, responsive, accessible Flutter applications with modern design patterns and purposeful motion where needed.

## Core Philosophy

**"Design-system-first, adaptive, accessible UI with purposeful motion"** - Focus on:

| Priority | Area | Purpose |
|----------|------|---------|
| 1 | Widget Composition | Reusable, maintainable UI components |
| 2 | Responsive Design | Adaptive layouts for all screen sizes |
| 3 | Animations | Smooth, purposeful transitions and micro-interactions |
| 4 | Custom Themes | Consistent, branded visual identity |
| 5 | Performance | Refresh-rate-aware smooth rendering and optimal resource usage |

## Design System & Consistency (Priority #1)

1. **Establish or Respect the Product Identity:** For existing projects, always inspect the existing `ThemeData`, color schemes, typography, and custom widgets before making changes, and extend them coherently. For new projects, establish a deliberate visual baseline (`ColorScheme`, typography hierarchy, spacing/radii, iconography, and core component patterns) before improvising styles screen-by-screen.
2. **Semantic M3 Variants over Mechanical Overrides:** Choose the component or variant (e.g., `Card()`, `Card.filled()`, `Card.outlined()`) that is semantically appropriate for the context and the design system. Avoid hacking default widgets with mechanical property overrides when a semantic variant already exists.
3. **Purposeful Motion:** Ensure correct visual feedback for interaction states (pressed, hovered, focused, disabled, loading). Implement custom motion only when it has a clear purpose. Respect user accessibility settings for custom or non-essential motion (on Flutter 3.50, check both `MediaQuery.disableAnimationsOf(context)` and `MediaQuery.reduceMotionOf(context)`; for older SDKs use supported platform signals), but do NOT manually rebuild standard Material components just to add reduced-motion logic if they already manage their states correctly.
4. **Avoid Decorative Emojis by Default:** Do NOT introduce emojis (✨, 🚀, 💡, 🎯, 🔥) simply to make an interface more expressive in structural UI elements (page titles, buttons, navigation, empty states, static labels). Emojis may be used when they are an intentional part of the product's identity, in user-generated content, in conversational responses, or when they serve a real semantic function.
5. **Context-Aware Flutter APIs:** Inspect the Flutter/Dart SDK version used by the project and prefer non-deprecated APIs supported by that version. Do not introduce APIs newer than the project's supported SDK solely to modernize syntax (e.g., use `color.withValues(alpha: ...)` instead of `color.withOpacity(...)` only if the project's SDK version supports it).
6. **Skill Examples are Principles, Not Recipes:** Examples in this document illustrate principles, not mandatory visual recipes. Do not reproduce example colors, radii, spacing, components, or styling mechanically; rely on the project's design system first.


## Platform Adaptation: iOS, iPadOS & Android

For compatible migrated projects import `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart` as appropriate; inspect pinned versions before migrating existing imports.

### OS Behavior Layer
Prefer Flutter's built-in platform adaptations for behaviors that belong to the operating system, such as scrolling physics, text editing/selection, platform back behavior, appropriate route transitions, system gestures, platform typography defaults, adaptive iconography, and haptic behavior where Flutter already handles them. Do not manually recreate native behavior when Flutter already provides a correct platform adaptation.

### Platform-Convention Control Layer
For controls or interaction patterns strongly learned from the operating system, evaluate the appropriate Material, Cupertino, or `.adaptive()` implementation. Examples include switches, sliders, progress indicators, dialogs/alerts, pickers, text input behavior, sheets/action sheets, and navigation controls. Do NOT convert the entire iOS UI to Cupertino mechanically. Use semantic intent and platform convention to choose the component.

### Product Identity/Content Layer
Preserve the product's design system, content hierarchy, brand colors, typography strategy, spacing system, and custom components across platforms unless there is a product requirement to diverge. "Feels native" must not mean "remove the product identity."

### iOS/iPadOS Interaction Guidance
- Preserve standard iOS hierarchical navigation expectations and edge-swipe back behavior.
- Do not introduce custom route/navigation behavior that accidentally disables familiar platform gestures unless explicitly required.
- Treat tab bars as navigation among top-level sections, not as generic action containers.
- Distinguish semantically between alerts, sheets, action sheets/confirmation choices, menus, and full-screen flows.
- Respect Safe Area/system UI insets.
- Ensure keyboard appearance/dismissal and text input behavior are appropriate for the platform.
- Prefer system/familiar gestures; custom gestures must not be the only way to perform an essential action.
- Use haptics purposefully and sparingly. Do not add haptics to every tap. Prefer platform/system behavior when already supplied.
- Support VoiceOver on iOS and TalkBack on Android.
- Support system text scaling / Dynamic Type behavior through Flutter's text scaling system and resilient layouts.
- Account for iPad/large-window layouts based on available space rather than device-name checks.

### Android / Material 3 Guidance
For new Android Material work, use Material 3 Expressive as the default design baseline where the pinned component APIs support it; preserve an established design system and semantic component choice. Expressive is component-specific, not a global switch; use baseline Material 3 where unsupported. See [adaptive platform guidance](references/adaptive-platform.md). For navigation and layouts, choose the appropriate navigation pattern based on information architecture and available space. Do not mechanically use the same bottom navigation layout at every width.

### Modern Visual Systems Policy
- If an existing project already uses a platform-specific visual package or abstraction, inspect its pinned version, project wrappers, documentation, and existing usage before adding new instances.
- For an existing project preserve its dependencies and conventions; do not add a package solely to imitate a platform when that conflicts with its design system or scope.
- Do not spread an iOS-specific visual language to Android/web automatically just because a package technically supports those platforms. Platform-specific styling remains a product/design decision.
- For iOS/iPadOS use Cupertino patterns and Liquid Glass for applicable navigation/control chrome. If installed, consult the optional `liquid-glass-widgets` skill; otherwise consult the [package documentation](https://pub.dev/packages/liquid_glass_widgets) for the pinned version. Specifically: Follow Apple's semantic intent where glass primarily forms a functional layer for navigation and controls rather than becoming the general content/background material. Avoid indiscriminate or nested glass effects. Respect Reduce Motion, Reduce Transparency, increased contrast, legibility, and performance. Profile shader-heavy implementations on physical devices.

For interaction intent, states, and recovery, use an existing UX Intent Spec when relevant; consult the optional `principles-ux-ui` skill if available. For final copy, use the project’s content conventions or optional `ux-writing` skill. Neither is a prerequisite for a straightforward UI task.

### Keyboard, desktop and web
Support visible focus and keyboard traversal for interactive controls; test the actual input devices and window sizes. Use `FocusTraversalGroup` where grouping improves traversal and `Shortcuts`/`Actions` for appropriate commands, respecting platform conventions and standard control behavior. See [Flutter adaptive input guidance](https://docs.flutter.dev/ui/adaptive-responsive/input).

## Development Workflow

Execute phases sequentially. Complete each before proceeding.

### Phase 1: Analyze Requirements

1. **Understand app structure** - Identify existing widgets, screens, and navigation
2. **Design system review** - Check existing themes, colors, and typography
3. **Platform considerations** - Note iOS/Android specific requirements
4. **Performance constraints** - Identify animation complexity and rendering needs

Output: UI requirements analysis with component breakdown.

### Phase 2: Design Widget Architecture

1. **Widget hierarchy planning** - Design composition tree
2. **Local state strategy** - Choose StatefulWidget vs StatelessWidget for ephemeral, presentation-only state (e.g., an expanded/collapsed flag, in-progress form input, animation status). Application/domain state management (auth, data fetched from a backend, cross-screen shared state) is out of scope for this skill — defer to the project's established architecture or an architecture-specific skill.
3. **Custom widget identification** - Plan reusable components
4. **Theme integration** - Define color schemes and typography

Output: Widget architecture diagram and component specifications.

### Phase 3: Implement Core UI

1. **Create base widgets** - Build foundational components
2. **Implement responsive layouts** - Use MediaQuery, LayoutBuilder, Flex/Expanded
3. **Add custom themes** - ThemeData, ColorScheme, TextThemes
4. **Integrate navigation** - Implement routing and transitions

**Widget Composition Patterns:**
```dart
// ✅ DO: Compose small, reusable widgets and choose semantic M3 variants
class CustomCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const CustomCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    // Choose the correct M3 variant semantically rather than overriding properties mechanically
    return Card.filled(
      child: Padding(padding: padding, child: child),
    );
  }
}

// Prefer const when the complete widget configuration is compile-time static.
const Icon(Icons.add)
```

### Phase 4: Evaluate and Add Purposeful Motion

Purposeful motion may be simple or richly choreographed; profile and optimize its implementation while preserving intended visuals, and provide a reduced-motion path that preserves state and feedback.

1. **Implicit animations** - AnimatedContainer, AnimatedOpacity
2. **Explicit animations** - AnimationController with Tween
3. **Hero animations** - Screen transitions with Hero widgets
4. **Interaction feedback** - Purposeful hover, focus, press, and loading states

**Animation Performance Rules:**
```dart
// When this explicit animation is justified, keep its static child outside
// the builder's per-tick work.
AnimatedBuilder(
  animation: controller,
  builder: (context, child) => Transform.rotate(
    angle: controller.value * 2 * math.pi,
    child: child, // Pass child to avoid rebuilding
  ),
  child: const Icon(Icons.refresh),
)
```

### Phase 5: Optimize and Test

Use checks proportional to the change:
- Run `flutter analyze` and targeted tests for changed behavior.
- Where applicable, exercise the [Accessibility Guideline API](https://docs.flutter.dev/ui/accessibility/accessibility-testing), screen readers, contrast and target sizes; check large text in constrained windows and relevant states.
- Test keyboard/focus and reduced-motion behavior when affected, including both supported motion signals.
- Profile relevant rendering or motion changes on representative physical hardware in profile mode, accounting for refresh rate; use browser tools for web.

## Quick Reference

### Responsive Design Patterns

| Technique | Use Case | Implementation |
|-----------|-----------|----------------|
| LayoutBuilder | Responsive layouts | `LayoutBuilder(builder: (context, constraints) => ...)` |
| MediaQuery | Screen info | `MediaQuery.sizeOf(context).width` |
| Flexible/Expanded | Flex layouts | `Flexible(child: ...)` or `Expanded(child: ...)` |
| AspectRatio | Fixed ratios | `AspectRatio(aspectRatio: 16/9, child: ...)` |

### Animation Types

These durations are contextual heuristics, not a universal Material 3 motion
recipe. Tune them to the product's design system, platform conventions,
content, accessibility settings, and testing.

| Type | Widget | Duration | Use Case |
|-------|---------|----------|----------|
| Fade | AnimatedOpacity | 200-300ms (Heuristic) | Show/hide content; gate interaction while hidden |
| Slide | SlideTransition | 250-350ms (Heuristic) | Screen transitions |
| Scale | AnimatedScale | 150-250ms (Heuristic) | Optional emphasis/press effect when explicitly called for by the design system |

### Custom Widget Examples

**Themed Button:**
```dart
// ✅ DO: Choose the right M3 button type based on hierarchy and rely on existing Themes
class ThemedPrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;

  const ThemedPrimaryButton({super.key, required this.text, this.onPressed});

  @override
  Widget build(BuildContext context) {
    // Rely first on the existing Theme or FilledButtonTheme inherited from the app.
    // Override colors, shape, or elevation ONLY when explicitly required by the design system.
    return FilledButton(
      onPressed: onPressed,
      child: Text(text),
    );
  }
}
```

**Responsive Card:**
```dart
class ResponsiveCard extends StatelessWidget {
  final Widget child;

  const ResponsiveCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 600) {
          return _buildWideLayout(child);
        } else {
          return _buildNarrowLayout(child);
        }
      },
    );
  }

  Widget _buildWideLayout(Widget child) {
    return Card.filled(
      margin: const EdgeInsets.all(16),
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );
  }

  Widget _buildNarrowLayout(Widget child) {
    return Card.filled(
      margin: const EdgeInsets.all(8),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}
```

## Resources

- **Platform shell, migration and adaptive semantics**: See [adaptive platform](references/adaptive-platform.md) for Android/iOS implementation and version constraints.
- **Widget patterns**: Load [widget patterns](references/widget-patterns.md) for composition, interaction and list examples.
- **Animation examples**: Load [animation patterns](references/animation-patterns.md) for motion, transitions and reduced-motion alternatives.
- **Theme templates**: Load [theme templates](references/theme-templates.md) when creating or extending themes.
- **Performance guide**: Load [performance optimization](references/performance-optimization.md) when diagnosing build, paint, list, image or motion costs.
- **App composition snippets**: See [app composition snippets](assets/app-template.md) when scaffolding a new screen or app shell (buttons, text fields, empty/loading states, a base screen wrapper, a list screen) — UI composition only, not an architecture guide.

## Technical Stack

- **Core Widgets**: StatelessWidget, StatefulWidget, InheritedWidget
- **Layout**: Row, Column, Stack, GridView, ListView
- **Animation**: AnimationController, Tween, AnimatedWidget
- **Themes**: ThemeData, ColorScheme, TextTheme
- **Navigation**: Navigator, MaterialPageRoute, Hero

## Accessibility (Required)

Always implement accessible UI patterns:
- **Text Scaling**: Build resilient layouts that remain usable when text grows. Use `MediaQuery.textScalerOf(context)` if explicit scaling information is required. Do not manually scale every `Text` widget; standard Flutter text responds automatically.
- **Contrast**: Respect high contrast preferences using `MediaQuery.highContrastOf(context)` where applicable.
- **Semantics**: Standard Material/Cupertino controls already expose correct semantics on their own — an `IconButton` is announced as a button, and its `tooltip` doubles as its accessible name. Prefer the control's own semantic properties (`tooltip`, `Text` labels, etc.) over wrapping it in `Semantics`.
- **Testing**: Test large text in narrow and short windows, including busy/error/empty states; verify custom-control roles and meaningful image alternatives across loading/error replacements. Check VoiceOver, TalkBack, contrast, and platform-appropriate tap targets. Use the Flutter Accessibility Guideline API when practical.

```dart
// A standard IconButton already exposes button semantics; its tooltip
// supplies the accessible name — no need to wrap it in Semantics.
IconButton(
  tooltip: 'Add item to cart',
  icon: const Icon(Icons.add_shopping_cart),
  onPressed: onAdd,
)
```

Reach for `Semantics` only for genuinely custom controls (e.g., a hand-built swipeable/draggable widget, a `CustomPaint`-based control) or when a framework widget's default semantics are insufficient for the specific context — not as a mechanical wrapper around standard Material/Cupertino controls that already describe themselves correctly.

## Performance Guidelines

- Profile first on representative physical devices to identify actual UI/raster/build bottlenecks before optimizing.
- Use `const` for eligible static widgets where practical; optimize rebuilds only when evidence shows meaningful cost.
- Prefer lazy loading (e.g., `ListView.builder`) for long lists.
- Optimize based on evidence and verify the improvement. Do not indiscriminately wrap everything in `RepaintBoundary` (lazy sliver delegates often insert them automatically).

## Official references

Checked 2026-11-24. Match APIs to the project's supported SDK; platform guidance and
sample values do not override the product's established design decisions.

- Flutter: [adaptive layouts](https://docs.flutter.dev/ui/adaptive-responsive/best-practices), [accessibility](https://docs.flutter.dev/ui/accessibility-and-internationalization/accessibility), [animation](https://docs.flutter.dev/ui/animations), [Reduce Motion API](https://api.flutter.dev/flutter/widgets/MediaQueryData/reduceMotion.html), [Remove Animations API](https://api.flutter.dev/flutter/widgets/MediaQueryData/disableAnimations.html), and [performance](https://docs.flutter.dev/perf/best-practices).
- [Material 3](https://m3.material.io/) — component roles, interaction, and visual guidance.
- Apple: [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/) and [adopting Liquid Glass](https://developer.apple.com/documentation/TechnologyOverviews/adopting-liquid-glass).
