# Local skill routing

Before implementation, compare the task with every installed directory under
`.agents/skills` and read the `SKILL.md` files that materially apply. The skill
catalog is guidance, not authority to widen scope, add dependencies, or migrate
architecture. `.agents/skills` is canonical for Codex; `.claude/skills` contains
Claude aliases and some standalone skills. `skills-lock.json` records verified
upstream provenance where available; locally installed skills missing from the
lock remain part of the catalog and must still be considered.

## UI, product, and content

| Skill | Use when |
| --- | --- |
| `flutter-ui-ux` | Building or changing Flutter screens, widgets, themes, responsive behavior, animation, or UI performance. |
| `principles-ux-ui` | Making product interaction, information architecture, usability, accessibility, or UX research decisions. |
| `liquid-glass-widgets` | Using or reviewing the installed Liquid Glass widget package. |
| `ux-writing` | Writing or reviewing interface labels, errors, empty states, onboarding, and other product copy. |
| `flutter-build-responsive-layout` | Choosing constraints and responsive behavior for different windows or devices. |
| `flutter-fix-layout-issues` | Fixing Flutter overflow or unbounded-constraint errors. |
| `flutter-add-widget-preview` | Adding or updating interactive widget previews. |

Use `flutter-ui-ux` for Flutter UI implementation. Use `principles-ux-ui` when
interaction intent, usability, accessibility reasoning, or other product UX
decisions are in scope. Add the narrower skills above when their work applies.
Widget test and integration test skills below apply when those forms of testing
are needed.

## A2UI and Genkit (planned Flutter/Dart packages)

| Skill | Use when |
| --- | --- |
| `a2ui` | Implementing or reviewing A2UI protocol versioning, messages, catalogs, rendering, or the Flutter widget boundary. Read current package documentation; do not infer protocol details from memory. |
| `developing-genkit-dart` | Implementing Genkit Dart SDK use, flows, structured outputs, tools, model providers, or Flutter/client integration. Check the installed skill’s version guidance and select an in-scope provider. |

The planned renderer packages are [`a2ui_flutter`](https://pub.dev/packages/a2ui_flutter)
and [`a2ui_core`](https://pub.dev/packages/a2ui_core). `a2ui_agent` is optional
only if app-side agent code must generate A2UI protocol messages without another
adapter. Genkit Dart is a separate package: [`genkit`](https://pub.dev/packages/genkit).
Do not add these dependencies until a task authorizes that implementation.
When connecting Genkit output to Flutter A2UI, use both skills and validate
message handling with synthetic fixtures and mocked providers. Genkit's skill
may discuss Firebase provider integrations; those references do not authorize
Firebase or backend services in this app.

## Architecture, data, and integration

| Skill | Use when |
| --- | --- |
| `flutter-apply-architecture-best-practices` | Changing business logic, app state, data boundaries, or feature architecture. |
| `flutter-implement-json-serialization` | Adding or changing hand-written JSON model serialization. |
| `flutter-setup-declarative-routing` | Configuring route-based navigation or deep links. |
| `flutter-setup-localization` | Adding localization infrastructure. |
| `flutter-use-http-package` | Making HTTP requests with the Dart `http` package. |
| `dart-use-path-package` | Handling filesystem paths portably. |
| `dart-setup-ffi-assets` | Building and packaging native FFI assets. |
| `dart-use-ffigen` | Generating FFI bindings with ffigen. |
| `dart-build-cli-app` | Building a Dart command-line application. |

## Tests and quality

| Skill | Use when |
| --- | --- |
| `dart-add-unit-test` | Writing Dart unit tests. |
| `flutter-add-widget-test` | Writing Flutter widget tests for rendering or interaction. |
| `flutter-add-integration-test` | Adding end-to-end Flutter integration tests. |
| `dart-generate-test-mocks` | Generating Mockito test doubles. |
| `dart-collect-coverage` | Collecting LCOV coverage. |
| `dart-run-static-analysis` | Running or interpreting Dart static analysis. |
| `dart-fix-runtime-errors` | Diagnosing an active Dart/Flutter runtime stack trace. |

## Dart language and package maintenance

| Skill | Use when |
| --- | --- |
| `dart-resolve-package-conflicts` | Resolving incompatible pub package constraints. |
| `dart-migrate-to-checks-package` | Migrating matcher-based tests to `package:checks`. |
| `dart-use-pattern-matching` | Refactoring Dart logic with pattern matching or destructuring. |
| `dart-use-primary-constructors` | Applying or migrating to Dart primary constructors. |
| `dart-use-doc-examples` | Embedding and filtering examples in Dart API docs. |
| `dart-write-documentation` | Writing Dart API documentation comments. |
| `ai-prompt-engineering-best-practices` | Designing or auditing prompts, structured outputs, or prompt-injection defenses. |
