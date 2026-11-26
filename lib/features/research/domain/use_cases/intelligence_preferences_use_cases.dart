import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../entities/intelligence_preferences.dart';
import '../repositories/intelligence_preferences_repository.dart';

class GetIntelligencePreferences {
  const GetIntelligencePreferences(this.repository);
  final IntelligencePreferencesRepository repository;

  Future<Either<Failure, IntelligencePreferences>> execute(int profileId) =>
      repository
          .preferences(profileId)
          .then((result) => result.map(normalizeIntelligencePreferences));
}

class SetIntelligencePreferences {
  const SetIntelligencePreferences(this.repository);
  final IntelligencePreferencesRepository repository;

  Future<Either<Failure, void>> execute(
    int profileId,
    IntelligencePreferences preferences,
  ) => repository.setPreferences(
    profileId,
    normalizeIntelligencePreferences(preferences),
  );
}

IntelligencePreferences normalizeIntelligencePreferences(
  IntelligencePreferences value,
) {
  if (value.mode == IntelligenceMode.cloud && value.cloudConsent) {
    return value;
  }
  if (value.mode == IntelligenceMode.local) {
    return const IntelligencePreferences(mode: IntelligenceMode.local);
  }
  return const IntelligencePreferences(mode: IntelligenceMode.rules);
}
