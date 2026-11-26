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

  Future<void> save(int profileId, IntelligencePreferences value) {
    _choices[profileId] = value;
    final previous = _writes[profileId];
    late final Future<void> work;
    work = () async {
      if (previous != null) {
        try {
          await previous;
        } catch (_) {
          /* The next choice still applies. */
        }
      }
      final repository = await ref.read(localRepositoryProvider.future);
      if (repository is! IntelligencePreferencesRepository) {
        throw const Failure(FailureCode.storage);
      }
      final result = await SetIntelligencePreferences(
        repository as IntelligencePreferencesRepository,
      ).execute(profileId, value);
      result.fold((failure) => throw failure, (_) {});
      if (identical(_writes[profileId], work)) _choices.remove(profileId);
    }();
    _writes[profileId] = work;
    work.whenComplete(() {
      if (identical(_writes[profileId], work)) _writes.remove(profileId);
    }).ignore();
    return work;
  }
}

@Riverpod(retry: noRetry)
class IntelligenceSettings extends _$IntelligenceSettings {
  int _revision = 0;

  @override
  Future<IntelligencePreferences> build(int profileId) async {
    final coordinator = ref.read(
      intelligenceChoiceCoordinatorProvider.notifier,
    );
    final pending = coordinator._writes[profileId];
    if (pending != null) await pending;
    if (coordinator._choices.containsKey(profileId)) {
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
    final revision = ++_revision;
    var obsolete = false;
    final removeDispose = capturedRef.onDispose(() => obsolete = true);
    invalidateCopilotForProfile(capturedRef.container, profileId);
    final work = coordinator.save(profileId, value);
    state = const AsyncLoading();
    try {
      await work;
      if (!obsolete && capturedRef.mounted && revision == _revision) {
        state = AsyncData(value);
      }
    } catch (error, stackTrace) {
      if (!obsolete && capturedRef.mounted && revision == _revision) {
        state = AsyncError(error, stackTrace);
      }
    } finally {
      removeDispose();
    }
  }
}
