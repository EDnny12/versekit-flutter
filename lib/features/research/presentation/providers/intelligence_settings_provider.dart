import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/intelligence_preferences.dart';
import '../../domain/repositories/intelligence_preferences_repository.dart';
import '../../domain/use_cases/intelligence_preferences_use_cases.dart';
import 'research_providers.dart';
import 'copilot_provider.dart';

part 'intelligence_settings_provider.g.dart';

@Riverpod(retry: noRetry)
class IntelligenceSettings extends _$IntelligenceSettings {
  int _revision = 0;
  bool _updating = false;

  @override
  Future<IntelligencePreferences> build(int profileId) async {
    final repository = await ref.watch(localRepositoryProvider.future);
    if (repository is! IntelligencePreferencesRepository) {
      return const IntelligencePreferences();
    }
    return (await GetIntelligencePreferences(
      repository as IntelligencePreferencesRepository,
    ).execute(profileId)).fold((failure) => throw failure, (value) => value);
  }

  Future<void> savePreferences(IntelligencePreferences value) async {
    if (_updating) return;
    _updating = true;
    final capturedRef = ref;
    final revision = ++_revision;
    var obsolete = false;
    final removeDispose = capturedRef.onDispose(() => obsolete = true);
    // A change invalidates active work immediately, even if persistence fails.
    invalidateCopilotForProfile(capturedRef.container, profileId);
    state = const AsyncLoading();
    try {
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
      state = AsyncData(value);
    } catch (error, stackTrace) {
      if (!obsolete && capturedRef.mounted && revision == _revision) {
        state = AsyncError(error, stackTrace);
      }
    } finally {
      _updating = false;
      removeDispose();
    }
  }
}
