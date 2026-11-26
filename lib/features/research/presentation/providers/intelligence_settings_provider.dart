import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/intelligence_preferences.dart';
import '../../domain/repositories/intelligence_preferences_repository.dart';
import '../../domain/use_cases/intelligence_preferences_use_cases.dart';
import 'research_providers.dart';
import 'copilot_provider.dart';

part 'intelligence_settings_provider.g.dart';

// Keep pending choices and serialized writes across route disposal.
@Riverpod(keepAlive: true)
class IntelligenceChoiceCoordinator extends _$IntelligenceChoiceCoordinator {
  final _choices = <int, IntelligencePreferences>{};
  final _writes = <int, Future<void>>{};

  @override
  int build() => 0;
}

@Riverpod(retry: noRetry)
class IntelligenceSettings extends _$IntelligenceSettings {
  int _revision = 0;

  @override
  Future<IntelligencePreferences> build(int profileId) async {
    if (ref
        .read(intelligenceChoiceCoordinatorProvider.notifier)
        ._choices
        .containsKey(profileId)) {
      throw const Failure(FailureCode.storage);
    }
    final repository = await ref.watch(localRepositoryProvider.future);
    if (repository is! IntelligencePreferencesRepository) {
      return const IntelligencePreferences(mode: IntelligenceMode.rules);
    }
    return (await GetIntelligencePreferences(
      repository as IntelligencePreferencesRepository,
    ).execute(profileId)).fold((failure) => throw failure, (value) => value);
  }

  Future<void> retry() async {
    final pending = ref
        .read(intelligenceChoiceCoordinatorProvider.notifier)
        ._choices[profileId];
    if (pending == null) {
      ref.invalidateSelf();
    } else {
      await savePreferences(pending);
    }
  }

  Future<void> savePreferences(IntelligencePreferences value) async {
    value = normalizeIntelligencePreferences(value);
    final capturedRef = ref;
    final coordinator = capturedRef.read(
      intelligenceChoiceCoordinatorProvider.notifier,
    );
    coordinator._choices[profileId] = value;
    final writes = coordinator._writes;
    final previousWrite = writes[profileId];
    final completed = Completer<void>();
    writes[profileId] = completed.future;
    final revision = ++_revision;
    var obsolete = false;
    final removeDispose = capturedRef.onDispose(() => obsolete = true);
    // A change invalidates active work immediately, even if persistence fails.
    invalidateCopilotForProfile(capturedRef.container, profileId);
    state = const AsyncLoading();
    try {
      if (previousWrite != null) await previousWrite;
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      final repository = await capturedRef.read(localRepositoryProvider.future);
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      if (repository is! IntelligencePreferencesRepository) {
        throw const Failure(FailureCode.storage);
      }
      final result = await SetIntelligencePreferences(
        repository as IntelligencePreferencesRepository,
      ).execute(profileId, value);
      if (obsolete || !capturedRef.mounted || revision != _revision) return;
      result.fold((failure) => throw failure, (_) {});
      coordinator._choices.remove(profileId);
      state = AsyncData(value);
    } catch (error, stackTrace) {
      if (!obsolete && capturedRef.mounted && revision == _revision) {
        state = AsyncError(error, stackTrace);
      }
    } finally {
      if (identical(writes[profileId], completed.future)) {
        writes.remove(profileId);
      }
      completed.complete();
      removeDispose();
    }
  }
}
