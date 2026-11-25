import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../entities/intelligence_preferences.dart';

abstract interface class IntelligencePreferencesRepository {
  Future<Either<Failure, IntelligencePreferences>> preferences(int profileId);
  Future<Either<Failure, void>> setPreferences(
    int profileId,
    IntelligencePreferences preferences,
  );
}
