# Runnable profile example

This example follows a project convention requiring use cases and DTOs. For a smaller feature whose project conventions permit direct repository access, the controller can call the domain repository directly. Add these boundaries when they serve the feature. Paths in the named code blocks are relative to the package root. The demo uses synthetic data only.

The example was verified with Flutter 3.50.1, Dart 3.14.0, flutter_riverpod/Riverpod 3.5.0, riverpod_annotation 4.0.8, riverpod_generator 4.0.10, Freezed 4.0.3, freezed_annotation 3.1.0, fpdart 1.2.0, json_serializable 6.15.2, json_annotation 4.12.0, build_runner 2.17.1, material_ui 1.11.1, flutter_lints 6.0.0. Use these versions to reproduce the example. Follow the dependency constraints of an existing app. The standalone Material package follows Flutter's [Material UI migration](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui). Keep existing app imports consistent with that app.

Run `flutter create --empty --no-pub architecture_skill_audit` and enter the resulting directory. Replace its `pubspec.yaml` with the YAML below. Save each Dart block to the path in its first comment (the comments may remain). Run `flutter pub get`, `dart run build_runner build`, `dart format lib test`, `flutter analyze`, then `flutter test`. Generated files are outputs, not hand-edited sources. Run the app with `flutter run` on a configured target.

```yaml
name: architecture_skill_audit
environment:
  sdk: ^3.14.0
dependencies:
  flutter:
    sdk: flutter
  material_ui: 1.11.1
  flutter_riverpod: 3.5.0
  riverpod_annotation: 4.0.8
  freezed_annotation: 3.1.0
  fpdart: 1.2.0
  json_annotation: 4.12.0
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: 6.0.0
  riverpod_generator: 4.0.10
  freezed: 4.0.3
  json_serializable: 6.15.2
  build_runner: 2.17.1
```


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
  void refreshProfile() => ref.invalidateSelf(asReload: true);
}
```

In Riverpod 3.5.0 this hard reload also starts a fresh retry budget. Its UI uses the reload rendering flag. The refresh action deliberately delegates to Riverpod instead of assigning `state` after an asynchronous gap. This example needs no stored use-case field, mounted checks, or request counters. A functional provider plus UI invalidation is also sufficient when a feature has no Notifier actions.

```dart
// lib/features/user/presentation/screens/profile_screen.dart
import 'package:material_ui/material_ui.dart';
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
        // The hard reload intentionally shows a spinner.
        skipLoadingOnReload: false,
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

## Bootstrap

```dart
// lib/main.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/user/presentation/screens/profile_screen.dart';

void main() => runApp(const ProviderScope(child: ExampleApp()));

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) =>
      const MaterialApp(home: ProfileScreen(userId: '123'));
}
```

## Synthetic tests

The override replaces the demo adapter. Tests never contact a backend. They exercise validation, mapping, retry budgets, the invalidation gap, obsolete results, disposal and a widget refresh. A pending underlying Future can complete after disposal. The separate no-backing-result case checks `ProviderDisposedException`. See Riverpod [3.5.0 element disposal](https://github.com/rrousselGit/riverpod/blob/riverpod-v3.5.0/packages/riverpod/lib/src/core/element.dart).

```dart
// test/profile_test.dart
import 'dart:async';

import 'package:architecture_skill_audit/core/errors/failures.dart';
import 'package:architecture_skill_audit/features/user/data/data_sources/user_remote_data_source.dart';
import 'package:architecture_skill_audit/features/user/presentation/providers/user_providers.dart';
import 'package:architecture_skill_audit/features/user/presentation/screens/profile_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

class GuardedAction extends Notifier<int> {
  @override
  int build() => 0;

  Future<(bool, bool)> save(Future<void> pending) async {
    final currentRef = ref;
    var obsolete = false;
    final removeListener = currentRef.onDispose(() => obsolete = true);
    try {
      await pending;
      final mounted = currentRef.mounted;
      if (obsolete || !mounted) return (false, mounted);
      state = 1;
      return (true, mounted);
    } finally {
      removeListener();
    }
  }

  void reload() => ref.invalidateSelf();
}

final guardedActionProvider = NotifierProvider<GuardedAction, int>(
  GuardedAction.new,
);

void main() {
  const validUser = {
    'id': '123',
    'name': 'Example Person',
    'email': 'example@example.com',
  };

  ProviderContainer makeContainer(
    Future<Map<String, dynamic>?> Function(String) load,
  ) => ProviderContainer.test(
    overrides: [
      userRemoteDataSourceProvider.overrideWith(
        (ref) => UserRemoteDataSource(load),
      ),
    ],
  );

  test('upstream synchronous failures can reach async state wrapped', () async {
    final failing = Provider<int>(
      (ref) => throw const Failure(FailureCode.invalidData),
    );
    final dependent = FutureProvider<int>((ref) async => ref.watch(failing));
    final container = ProviderContainer.test(retry: (_, _) => null);
    final sub = container.listen(dependent, (_, _) {});
    addTearDown(sub.close);
    await expectLater(
      container.read(dependent.future),
      throwsA(isA<ProviderException>()),
    );
    expect(container.read(dependent).error, isA<ProviderException>());
  });

  test('rejects empty ID without reading the adapter', () async {
    var calls = 0;
    final container = makeContainer((_) async {
      calls++;
      return validUser;
    });
    await expectLater(
      container.read(profileProvider(' ').future),
      throwsA(
        isA<Failure>().having((e) => e.code, 'code', FailureCode.invalidInput),
      ),
    );
    expect(calls, 0);
  });

  test('maps missing user and does not retry', () async {
    var calls = 0;
    final container = makeContainer((_) async {
      calls++;
      return null;
    });
    await expectLater(
      container.read(profileProvider('123').future),
      throwsA(
        isA<Failure>().having((e) => e.code, 'code', FailureCode.notFound),
      ),
    );
    expect(calls, 1);
  });

  test('maps malformed fields and does not retry', () async {
    var calls = 0;
    final container = makeContainer((_) async {
      calls++;
      return {'id': 123};
    });
    await expectLater(
      container.read(profileProvider('123').future),
      throwsA(
        isA<Failure>().having((e) => e.code, 'code', FailureCode.invalidData),
      ),
    );
    expect(calls, 1);
  });

  test(
    'invalidation makes an in-flight command obsolete immediately',
    () async {
      final container = ProviderContainer.test();
      final subscription = container.listen(guardedActionProvider, (_, _) {});
      addTearDown(subscription.close);
      final notifier = container.read(guardedActionProvider.notifier);
      final pending = Completer<void>();
      final result = notifier.save(pending.future);
      pending.complete();
      notifier.reload();
      expect(await result, (false, true));
      expect(container.read(guardedActionProvider), 0);
    },
  );

  test('hard reload starts a fresh retry budget', () async {
    var calls = 0;
    final container = makeContainer((_) async {
      calls++;
      if (calls <= 2 || calls == 4) throw TimeoutException('synthetic');
      return validUser;
    });
    final provider = profileProvider('123');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    expect((await container.read(provider.future)).name, 'Example Person');
    expect(calls, 3);
    container.read(provider.notifier).refreshProfile();
    expect((await container.read(provider.future)).name, 'Example Person');
    expect(calls, 5);
  });

  test('retries mapped timeouts twice', () async {
    var calls = 0;
    final container = makeContainer((_) async {
      calls++;
      if (calls <= 2) throw TimeoutException('synthetic');
      return validUser;
    });
    final provider = profileProvider('123');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    expect((await container.read(provider.future)).name, 'Example Person');
    expect(calls, 3);
  });

  test('a superseded result cannot replace the refreshed result', () async {
    final requests = <Completer<Map<String, dynamic>?>>[];
    final container = makeContainer((_) {
      final request = Completer<Map<String, dynamic>?>();
      requests.add(request);
      return request.future;
    });
    final provider = profileProvider('123');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    container.read(provider.notifier).refreshProfile();
    final refreshed = container.read(provider.future);
    expect(requests, hasLength(2));
    requests[1].complete({...validUser, 'name': 'Refreshed'});
    expect((await refreshed).name, 'Refreshed');
    requests[0].complete({...validUser, 'name': 'Obsolete'});
    await Future<void>.delayed(Duration.zero);
    expect(container.read(provider).requireValue.name, 'Refreshed');
  });

  test(
    'disposing the profile can leave its existing future to complete',
    () async {
      final pending = Completer<Map<String, dynamic>?>();
      final container = ProviderContainer(
        overrides: [
          userRemoteDataSourceProvider.overrideWith(
            (ref) => UserRemoteDataSource((_) => pending.future),
          ),
        ],
      );
      final provider = profileProvider('123');
      container.listen(provider, (_, _) {});
      final future = container.read(provider.future);
      container.dispose();
      pending.complete(validUser);
      expect(
        (await future.timeout(const Duration(seconds: 2))).name,
        'Example Person',
      );
    },
  );

  test('disposal while loading with no backing future raises ProviderDisposedException', () async {
    final container = ProviderContainer();
    final provider = FutureProvider<int>(
      (ref) => const AsyncLoading<int>().requireValue,
    );
    final subscription = container.listen(provider.future, (_, _) {});
    final future = subscription.read();
    final result = expectLater(
      future,
      throwsA(isA<ProviderDisposedException>()),
    );
    container.dispose();
    await result;
  });

  testWidgets('loads and refreshes the profile', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userRemoteDataSourceProvider.overrideWith(
            (ref) => UserRemoteDataSource((_) async {
              calls++;
              return {...validUser, 'name': 'Name $calls'};
            }),
          ),
        ],
        child: const MaterialApp(home: ProfileScreen(userId: '123')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Name 1'), findsOneWidget);
    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('Name 2'), findsOneWidget);
  });
}
```
