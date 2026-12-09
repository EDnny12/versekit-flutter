---
name: flutter-apply-architecture-best-practices
description: Apply or review Feature-First Clean Architecture in Flutter using Riverpod code generation, Freezed, and explicit domain failure contracts. Use when structuring features, defining layer boundaries, or implementing their dependency and state flow.
metadata:
  last_modified: '2026-11-24'
---

# Feature-First Clean Architecture with Riverpod & Freezed

Use this architecture as a consistent project convention: features own their presentation, domain, and data code; business actions cross a use-case boundary; dependencies point toward the domain. It is a general Flutter architecture, independent of any particular product or backend.

Keep the chosen boundaries without adding abstractions for hypothetical needs. Flutter's architecture recommendations are adaptable: use cases and separate API/domain models are conditional recommendations, while this skill deliberately adopts them for features with business/data behavior. A simple UI-only feature does not need repositories, DTOs, or empty use-case classes. Preserve established project conventions outside the requested change.

## Contents

- [Compatibility and Setup](#compatibility-and-setup)
- [UI Layer (Presentation)](#ui-layer-presentation)
- [Domain Layer](#domain-layer)
- [Data Layer](#data-layer)
- [Project Structure](#project-structure)
- [Workflow](#workflow)
- [Example Feature](#example-feature)

## Compatibility and Setup

The example was verified on 2026-09-06 with Flutter 3.47.2 / Dart 3.13.2, Riverpod and flutter_riverpod 3.4.3, riverpod_annotation 4.0.7, riverpod_generator 4.0.9, Freezed 4.0.1, freezed_annotation 3.1.0, fpdart 1.2.0, json_serializable 6.14.1, and json_annotation 4.12.0. These are a verification baseline, not an instruction to upgrade every project. Check its SDK and dependency constraints before changing versions; runtime, annotation, and generator packages do not necessarily share a version number.

- Runtime dependencies: `flutter_riverpod`, `riverpod_annotation`, `freezed_annotation`, `fpdart`, and `json_annotation` when imported directly.
- Development dependencies: `riverpod_generator`, `freezed`, `json_serializable`, and `build_runner`; `flutter_test` for widget/provider tests.
- For a new app choosing Freezed, check [stable releases](https://pub.dev/packages/freezed/versions) and prefer the latest stable version compatible with its SDK and dependency constraints (`Freezed 4` requires `Dart 3.13+`).
- Use `Ref` for generated functional providers. The old generated `SomeProviderRef` types were removed in Riverpod 3.
- For the Freezed factory-constructor pattern, use `abstract class` for a data model or `sealed class` for a union, adding `const Model._();` when the class defines custom getters/methods that generated implementations must inherit. `Dart 3.13+` also supports native primary constructors: use `var` or `final` on class-header declaring parameters to create fields, and omit those modifiers from in-body constructors including `factory` constructors ([Dart parameter modifier restrictions](https://dart.dev/language/primary-constructors#parameter-modifier-restrictions), [Freezed primary constructors](https://pub.dev/packages/freezed#primary-constructors)). Follow the project's existing constructor style; both factory models and native primary constructors are valid where supported.
- Regenerate `.g.dart` / `.freezed.dart` after source changes; never edit generated files manually. Use the existing app shell (`MaterialApp` or `CupertinoApp`) with a root `ProviderScope` ([Riverpod containers](https://riverpod.dev/docs/concepts2/containers)), and preserve the project's existing Material/Cupertino imports (`package:flutter/material.dart` or standalone `package:material_ui/material_ui.dart` / `package:cupertino_ui/cupertino_ui.dart` on migrated Flutter 3.47–3.50+ apps following [Material UI migration](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui)).

See the official [Riverpod migration guide](https://riverpod.dev/docs/3.0_migration) and [Freezed documentation](https://pub.dev/packages/freezed). Riverpod code generation is a deliberate choice here because this stack already uses generators for models and JSON.

## UI Layer (Presentation)

- **Screens**: Put route pages in `presentation/screens/`, retaining an existing feature's convention when maintaining it.
- **Widgets**: Keep business rules and data access out of widgets. Use ordinary widgets for components that only receive data/callbacks; use `ConsumerWidget` / `ConsumerStatefulWidget` where they consume providers. Keep `ref.watch` in the widget or subtree that needs the data, using `Consumer` when that narrows rebuilds; use `.select` (or `.selectAsync` between async providers) on immutable projections only when updates to unrelated fields matter ([select guidance](https://riverpod.dev/docs/how_to/select)). Keep animations, controllers, focus, simple navigation, and other ephemeral UI state local. Send business actions to the relevant Notifier.
- **Providers**: Use `@riverpod` functions for read-only/derived values and generated Notifiers for state with public actions. Return `T` for synchronous state, `Future<T>` / `FutureOr<T>` for asynchronous state, or `Stream<T>` for observed data; do not make synchronous state asynchronous without a reason. Give generated provider arguments and `.family` keys immutable values with stable `==` and `hashCode` (scalars, records of value-equal fields, or immutable value models); avoid creating raw `List` keys that use identity equality ([family guidance](https://riverpod.dev/docs/concepts2/family)). UI controllers call domain use cases, not concrete repositories or data sources.
- **Dependency injection**: Constructor-inject repository/data-source dependencies. Provider factories wire implementations to domain contracts. Use `ref.watch` in `build()` to track dependencies and capture them in local variables for that computation. `build()` can run again on the same Notifier: never assign a `late final` field on every build. Use `ref.read` for event-time access. If changing a command dependency must invalidate in-flight work, also watch that dependency in `build()`; reading it only during an event does not subscribe to changes. A stored object reference does not guarantee freshness or a particular lifetime.
- **Reads and refreshes**: Keep writes and other non-idempotent actions out of `build()`, which can rerun or retry. For a simple reload, prefer `ref.invalidateSelf()` in a Notifier (or `ref.invalidateSelf(asReload: true)` when a hard reload with a fresh retry budget is intended) or `ref.invalidate(provider)` from the UI. Let Riverpod own the asynchronous build result, including discarding obsolete results. Invalidation does not itself cancel the underlying network request. If the UI needs to await completion, consume the refreshed provider's `.future` and handle failures at that boundary.
- **Manual asynchronous actions**: When an action really needs to assign state after an `await`, capture `capturedRef` and required dependencies before the first `await`. Register a synchronous local obsolete guard with `capturedRef.onDispose` before the first `await` when supersession must take effect immediately on invalidation before the scheduled rebuild (marking obsolete before optional transport cancellation), unregister per-action disposal callbacks in `finally`, and never write provider state from disposal callbacks. Check both the obsolete guard and `capturedRef.mounted` before post-await state/ref access; the Notifier's current `ref` may belong to a newer build. Separately choose a concurrency policy suited to the action (reject duplicates, serialize, or discard superseded results); a mounted check alone does not order concurrent responses. Keep command progress/error separate from loaded page data when replacing the whole page would lose useful state.
- **Lifetimes**: Code-generated providers auto-dispose by default. Keep that default for parameterized page state. Use `@Riverpod(keepAlive: true)` only for dependencies whose intended lifetime requires it, such as an app-wide cache, and dispose owned clients/subscriptions with `ref.onDispose`. Retaining a field does not make a dependency app-wide.
- **Domain failures and AsyncValue**: Unwrap `Either` with `.fold()` at the presentation boundary. In `build()`, Riverpod already catches thrown failures; in manual actions, `AsyncValue.guard` can convert them into state but does not solve cancellation or concurrency. Throw the original `Failure` when it implements `Exception`, or a typed wrapper that preserves it. Preserve machine-readable codes; map them to localized UI messages. Do not render raw exceptions or SDK messages.
- **Retry**: Riverpod 3 retries failed provider computations by default. Configure retry for fallible asynchronous providers so only known transient failures are retried, with a bound. Business rejections, invalid input, invalid payloads, and programming errors should not be retried automatically. A method calling `AsyncValue.guard` is not automatically retried by this provider-build mechanism.
- **Rendering**: `.when()` / `.maybeWhen()` and Dart pattern matching are valid. With `.when()`, explicitly choose refresh behavior: `AsyncValue.when` defaults to `skipLoadingOnRefresh: true` and `skipLoadingOnReload: false` ([AsyncValueExtensions.when](https://pub.dev/documentation/riverpod/latest/riverpod/AsyncValueExtensions/when.html)). Show progress and prevent duplicate UI actions when needed. Errors observed through `AsyncValue` preserve their original type. When using try/catch, synchronous failed-provider reads can throw `ProviderException` (exported by `package:flutter_riverpod/misc.dart`), while `.future` can propagate the original failure or `ProviderDisposedException` (introduced in Riverpod 3.5.0; also exported by `package:flutter_riverpod/misc.dart`) if a provider is disposed while loading with no backing future remaining ([Riverpod changelog](https://pub.dev/packages/riverpod/changelog#350---2026-11-06)); handle the actual boundary contract.

See [AsyncNotifier.build](https://pub.dev/documentation/riverpod/latest/riverpod/AsyncNotifier/build.html), [automatic disposal](https://riverpod.dev/docs/concepts2/auto_dispose), and [automatic retry](https://riverpod.dev/docs/concepts2/retry).

## Domain Layer

Keep the domain independent of Flutter, Riverpod, database/network SDKs, and data/presentation implementations. Pure Dart utilities such as `freezed_annotation` and `fpdart` are deliberate dependencies in this stack.

- **Entities**: Use immutable business models. Keep JSON and persistence schemas outside them. Add methods/getters when real domain behavior belongs there, using a private Freezed constructor as needed. A private constructor or `isValid` getter alone does not enforce invariants. Validate actual invariants at creation/action boundaries, including updates; do not rely on debug-only assertions for production validation or invent behavior merely to avoid an "anemic" label.
- **Repository contracts**: Declare abstract interfaces in `domain/repositories/`. Expose domain entities and failures, not DTOs or SDK objects. Use `Either<Failure, T>` as this stack's example convention for expected fallible results—a project-defined `Result` (see Flutter's [Result pattern](https://docs.flutter.dev/app-architecture/design-patterns/result); `Result` is not a Dart SDK type) is also valid when that is the project's convention—wrapped in `Future` or `Stream` when appropriate. For streams, define how source errors are mapped and how subscriptions end. `Either` makes failure explicit but cannot force callers to consume it or prevent unchecked Dart exceptions.
- **Use cases**: Keep business operations behind concrete, single-responsibility use-case classes. They validate input and orchestrate domain behavior/repository access. A small forwarding use case is acceptable for a consistent boundary; do not add generic base use cases, parameter wrappers, or interfaces for every class without an actual need. Local UI actions do not need use cases.
- **Failures**: Use stable codes or typed variants for expected failures. Put shared failures in a pure Dart part of `core`; feature-specific failures can remain in that feature's domain. Add metadata only when consumers need it. Keep technical diagnostics and localized copy out of domain contracts.

These conventions implement the [Clean Architecture dependency rule](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html); they are not a claim that every Flutter application needs identical layers. See [Flutter's architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations).

## Data Layer

- **DTOs**: Represent the external schema with Freezed and JSON serialization; map to domain entities through `toEntity()` or a focused mapper. For untrusted JSON, use checked deserialization or explicit boundary validation. `@JsonSerializable(checked: true)` wraps field-conversion problems in `CheckedFromJsonException`; also validate top-level JSON shape and actual business invariants where needed. Structural parsing does not validate business rules.
- **Data sources**: Wrap concrete clients/database APIs. Keep SDK-specific models and response handling here; expose DTOs or raw data consumed only inside the data layer. An injected client or a small function seam is enough when an extra interface adds no value.
- **Repositories**: Implement domain contracts, coordinate data sources, and map DTOs to entities. Add caching, synchronization, or multiple sources only when required. Share the same intended repository instance when multiple features need a common source of truth.
- **Error mapping**: Map known transport, decoding, and service exceptions to `Left(Failure(...))` inside the data layer. Avoid a blanket `on Exception` that calls everything a server failure. Do not catch every `Error` to conceal programming defects; handle malformed external data at its parsing boundary. Preserve original exceptions/stack traces through the app's existing diagnostics when needed, without using their string representation as user-facing text. Unexpected defects may propagate to the normal error-reporting boundary; document/test expected failures instead of promising an exception-free API.

See [checked JSON deserialization](https://pub.dev/documentation/json_annotation/latest/json_annotation/JsonSerializable/checked.html) and [Dart error handling](https://dart.dev/language/error-handling).

## Project Structure

Create only directories/components a feature actually uses. Shared code belongs in `core` when it is truly shared; domain code may import pure shared contracts, not `core` UI or infrastructure. For application data consumed across features, keep one owning repository as the source of truth—consumers use its stable public contract or pure domain types rather than another feature's concrete data implementation; do not add repositories just to share UI or pure utilities, and avoid peer presentation-layer dependencies.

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

Provider factories are composition code: they may import concrete data implementations to wire the graph, while controllers depend on use cases. For a small feature they can share a provider file, as below. Split wiring into a dedicated file only when size, shared ownership, or boundary clarity warrants it; keep Riverpod out of the domain either way.

## Workflow

1. Inspect the feature's existing conventions, dependencies, and required behavior. Define entities, expected failures, and repository contracts.
2. Implement the use cases needed by its business operations, then DTOs, data sources, and repository implementations for actual external data.
3. Wire dependencies with generated providers. Choose synchronous/asynchronous/stream state, provider lifetimes, and retry behavior to match the operation.
4. Implement screens and reusable widgets. Keep loading, refresh, errors, and user actions consistent with the controller's state.
5. Check the repository's documented validation commands first; otherwise run `dart run build_runner build` (when generator inputs change), `dart format <paths>`, `flutter analyze`, and `flutter test <paths>`. Test meaningful behavior: domain validation, DTO/error mapping, refresh, dependency changes, disposal during a request, and overlapping operations when supported, using synthetic fakes/overrides and no live backend.

## Example Feature

The following files form one small `user` feature. All path comments are relative to the package root, so the imports match the tree. The data-source callback is a runnable demo seam, not an additional architecture layer. Replace its demo body with the real data adapter and map that SDK's expected exceptions in the data layer. The example handles missing users, malformed payloads, and timeouts without depending on a specific backend.

### Domain

```dart
// lib/core/errors/failures.dart
enum FailureCode { invalidInput, notFound, network, invalidData }

final class Failure implements Exception {
  const Failure(this.code);

  final FailureCode code;
}
```

```dart
// lib/features/user/domain/entities/user_entity.dart
import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_entity.freezed.dart';

@freezed
abstract class UserEntity with _$UserEntity {
  const factory UserEntity({
    required String id,
    required String name,
    required String email,
  }) = _UserEntity;
}
```

```dart
// lib/features/user/domain/repositories/user_repository.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/user_entity.dart';

abstract interface class UserRepository {
  Future<Either<Failure, UserEntity>> getUser(String id);
}
```

```dart
// lib/features/user/domain/use_cases/get_user_use_case.dart
import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/user_entity.dart';
import '../repositories/user_repository.dart';

class GetUserUseCase {
  const GetUserUseCase(this._repository);

  final UserRepository _repository;

  Future<Either<Failure, UserEntity>> execute(String id) async {
    if (id.trim().isEmpty) {
      return const Left(Failure(FailureCode.invalidInput));
    }
    return _repository.getUser(id);
  }
}
```

### Data

```dart
// lib/features/user/data/dto/user_dto.dart
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/user_entity.dart';

part 'user_dto.freezed.dart';
part 'user_dto.g.dart';

@freezed
abstract class UserDto with _$UserDto {
  const UserDto._();

  // Freezed forwards this annotation to the generated class.
  // ignore: invalid_annotation_target
  @JsonSerializable(checked: true)
  const factory UserDto({
    required String id,
    required String name,
    required String email,
  }) = _UserDto;

  factory UserDto.fromJson(Map<String, dynamic> json) =>
      _$UserDtoFromJson(json);

  UserEntity toEntity() => UserEntity(id: id, name: name, email: email);
}
```

```dart
// lib/features/user/data/data_sources/user_remote_data_source.dart
import '../dto/user_dto.dart';

class UserRemoteDataSource {
  const UserRemoteDataSource(this._loadJson);

  // null means the user does not exist; failures remain exceptions here.
  final Future<Map<String, dynamic>?> Function(String id) _loadJson;

  Future<UserDto?> fetchUser(String id) async {
    final json = await _loadJson(id);
    return json == null ? null : UserDto.fromJson(json);
  }
}
```

```dart
// lib/features/user/data/repositories/user_repository_impl.dart
import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:json_annotation/json_annotation.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/user_repository.dart';
import '../data_sources/user_remote_data_source.dart';

class UserRepositoryImpl implements UserRepository {
  const UserRepositoryImpl(this._dataSource);

  final UserRemoteDataSource _dataSource;

  @override
  Future<Either<Failure, UserEntity>> getUser(String id) async {
    try {
      final dto = await _dataSource.fetchUser(id);
      if (dto == null) return const Left(Failure(FailureCode.notFound));
      return Right(dto.toEntity());
    } on CheckedFromJsonException {
      return const Left(Failure(FailureCode.invalidData));
    } on FormatException {
      return const Left(Failure(FailureCode.invalidData));
    } on TimeoutException {
      return const Left(Failure(FailureCode.network));
    }
  }
}
```

### Presentation and dependency wiring

```dart
// lib/features/user/presentation/providers/user_providers.dart
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/failures.dart';
import '../../data/data_sources/user_remote_data_source.dart';
import '../../data/repositories/user_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/user_repository.dart';
import '../../domain/use_cases/get_user_use_case.dart';

part 'user_providers.g.dart';

@riverpod
UserRemoteDataSource userRemoteDataSource(Ref ref) {
  return UserRemoteDataSource((id) async {
    // Demo adapter. Replace with the application's data-source integration.
    return {'id': id, 'name': 'John Doe', 'email': 'john.doe@example.com'};
  });
}

@riverpod
UserRepository userRepository(Ref ref) {
  return UserRepositoryImpl(ref.watch(userRemoteDataSourceProvider));
}

@riverpod
GetUserUseCase getUserUseCase(Ref ref) {
  return GetUserUseCase(ref.watch(userRepositoryProvider));
}

Duration? retryProfile(int retryCount, Object error) {
  if (retryCount >= 2 ||
      error is! Failure ||
      error.code != FailureCode.network) {
    return null;
  }
  return Duration(milliseconds: 200 * (1 << retryCount));
}

@Riverpod(retry: retryProfile)
class Profile extends _$Profile {
  @override
  Future<UserEntity> build(String userId) async {
    final useCase = ref.watch(getUserUseCaseProvider);
    final result = await useCase.execute(userId);
    return result.fold((failure) => throw failure, (user) => user);
  }

  // Riverpod owns the new build result and discards obsolete completions.
  // This schedules a reload; it does not return a completion Future.
  void refreshProfile() => ref.invalidateSelf();
}
```

The refresh action deliberately delegates to Riverpod instead of assigning `state` after an asynchronous gap. This example needs no stored use-case field, mounted checks, or request counters. A functional provider plus UI invalidation is also sufficient when a feature has no Notifier actions.

```dart
// lib/features/user/presentation/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../providers/user_providers.dart';

// Use the app's localization system for these presentation messages.
String profileErrorMessage(Object error) => switch (error) {
  Failure(code: FailureCode.invalidInput) => 'Choose a valid user.',
  Failure(code: FailureCode.notFound) => 'This user could not be found.',
  Failure(code: FailureCode.network) => 'Could not connect. Try again.',
  Failure(code: FailureCode.invalidData) => 'Could not read this profile.',
  _ => 'Could not load this profile. Try again.',
};

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(profileProvider(userId));

    void refresh() {
      ref.read(profileProvider(userId).notifier).refreshProfile();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('User Profile')),
      body: profileState.when(
        // This small screen intentionally shows a spinner for every reload.
        skipLoadingOnRefresh: false,
        data: (user) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(user.name, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(user.email),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: refresh, child: const Text('Refresh')),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(profileErrorMessage(error)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: refresh, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
```
