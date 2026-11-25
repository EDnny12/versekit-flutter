---
name: flutter-apply-architecture-best-practices
description: Apply or review Feature-First Clean Architecture in Flutter using Riverpod code generation, Freezed, and explicit domain failure contracts. Use when structuring features, defining layer boundaries, or implementing their dependency and state flow.
metadata:
  last_modified: '2026-11-24'
---

# Feature-first Flutter architecture

Inspect the project and feature before choosing boundaries. Preserve established conventions, including any mandated use-case and DTO boundaries. Do not migrate unrelated features or add abstractions for hypothetical needs.

## Suggested greenfield app structure

Use this feature-first layout when the app has no folder conventions. It is this skill's convention for examples, and it gives a clear starting point for a new app. For a UI-first feature, begin with `lib/main.dart` and `lib/features/<feature_name>/presentation/screens/`. Add folders when files need them. Keep feature-specific widgets inside that feature. Put shared UI and configuration in `core`. Domain code can depend on pure shared contracts such as failures. Keep domain code independent of core UI and infrastructure.

```text
lib/
├── core/
│   ├── errors/              # Pure Dart shared failure contracts
│   ├── theme/
│   ├── router/
│   └── widgets/
└── features/
    └── feature_name/
        ├── data/
        │   ├── data_sources/
        │   ├── dto/
        │   └── repositories/
        ├── domain/
        │   ├── entities/
        │   ├── repositories/
        │   └── use_cases/
        └── presentation/
            ├── providers/
            ├── screens/
            └── widgets/
```

The domain repository folder holds contracts. The data repository folder holds their implementations. The tree is this skill's convention, not a required Flutter layout. Flutter's [architecture case study](https://docs.flutter.dev/app-architecture/case-study) also describes a hybrid package structure.

## Boundaries and ownership

- Keep domain entities, repository contracts, and expected failure types independent of Flutter, Riverpod, SDKs, and data/presentation implementations. Use domain models and an existing typed result such as `Either<Failure, Entity>` or a project-defined `Result`. `Result` is not a Dart SDK type.
- Validate real invariants at creation and action boundaries in production. Map known transport and payload failures at the data boundary. Keep technical diagnostics and localized copy outside domain contracts. Do not disguise programming errors as service failures or expose raw SDK messages as UI copy.
- Add use cases for business rules, reuse, or orchestration. Add separate DTOs when an external schema differs from the domain model or needs boundary validation. A presentation controller may call a domain repository contract directly when that fits the project. UI-only features need none of these layers.
- For application data consumed across features, keep one owning repository as the source of truth. Consumers use its stable public contract or pure domain types. Do not add repositories just to share UI or pure utilities.
- Keep composition and dependency wiring outside the domain. Preserve local feature ownership and put genuinely cross-cutting app code in the project's established shared module. Avoid peer presentation-layer dependencies, duplicate adapters, and centralization without a concrete shared need.
- Keep widgets focused on rendering and ephemeral UI state. Use Riverpod providers for dependency wiring in the project's established composition location. Split composition from a controller when shared ownership or boundary clarity warrants it. A small feature can keep its existing simple arrangement.

## Riverpod defaults

- With Riverpod code generation, use `Ref` for functional providers and generated Notifiers for state with actions. Use synchronous, future, or stream state as appropriate. Watch dependencies in `build` when changes should recompute state, and read dependencies at event time. A build can rerun on the same Notifier, so do not reassign `late final` fields there. Keep non-idempotent writes out of `build`. Generated providers auto-dispose by default. Use `keepAlive` only for a justified lifetime and dispose resources the provider owns.
- Give generated provider arguments and `.family` keys immutable values with stable `==` and `hashCode`; prefer scalars, records whose fields have value equality, or immutable value models. Avoid creating raw `List` keys, which use identity equality by default. See Riverpod's [family guidance](https://riverpod.dev/docs/concepts2/family).
- Keep `ref.watch` in the widget or subtree that needs the data, using `Consumer` when that narrows rebuilds. Use `select` on an immutable projection only when updates to unrelated fields matter; see [select guidance](https://riverpod.dev/docs/how_to/select).
- For manual async actions, capture the current `ref` as `capturedRef`, then register a synchronous obsolete guard with `capturedRef.onDispose` before the first `await` when supersession must take effect immediately, and check `capturedRef.mounted` before post-await access. Mark work obsolete before optional transport cancellation. Check for stale work before state writes, choose an explicit overlap policy, and cancel owned work where supported. Configure bounded retries only for known transient build failures.

## Freezed models

Preserve an existing app's Dart and Freezed versions and its code generation approach. For a new app that chooses Freezed, check the [stable releases](https://pub.dev/packages/freezed/versions) and prefer the latest stable version compatible with its SDK and dependency constraints. Freezed 4 requires Dart 3.13 or later. Dart 3.13+ supports native primary constructors.

With native primary constructors, use `var` or `final` on class-header declaring parameters to create fields. Omit those modifiers from in-body constructors, including `factory` constructors ([Dart parameter modifier restrictions](https://dart.dev/language/primary-constructors#parameter-modifier-restrictions), [Freezed primary constructors](https://pub.dev/packages/freezed#primary-constructors)).

For Freezed factory models, use `abstract class` or `sealed class`. Add a private constructor when generated implementations must inherit custom methods. Follow the project's existing constructor style. Where supported by its SDK and Freezed version, factory and native primary constructors are both valid options.

## Apply and validate

Use the repository's documented commands first. Otherwise, apply the relevant checks:

- [ ] When the project uses build_runner and generator inputs changed, run `dart run build_runner build` or the project's documented equivalent.
- [ ] Format changed Dart files with `dart format <paths>`.
- [ ] Analyze with `flutter analyze` or the repository's documented analyzer command.
- [ ] Test affected behavior with `flutter test <paths>` or the repository's documented test command, using synthetic fakes or provider overrides.
- [ ] Check relevant failure mapping, refresh and dependency/lifetime behavior, and overlapping actions when the feature uses them. Do not use a live backend for tests.

For a runnable generated Riverpod/Freezed feature, setup, bootstrap, and tests, read [the profile example](references/profile-example.md). It follows an established use-case/DTO convention.

Read [the Riverpod async reference](references/riverpod-async.md) when implementing async actions, cancellation or concurrency, retry or refetch behavior, error handling, or `.future`.

See [Flutter architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations), [conditional use cases](https://docs.flutter.dev/app-architecture/guide#data-access-with-use-cases), [dependency rule](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html), [Riverpod code generation](https://riverpod.dev/docs/concepts/about_code_generation), [Riverpod 3 migration](https://riverpod.dev/docs/3.0_migration), [Freezed](https://pub.dev/packages/freezed), and Flutter's [Result pattern](https://docs.flutter.dev/app-architecture/design-patterns/result).
