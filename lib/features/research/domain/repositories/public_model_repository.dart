import '../entities/character.dart';
import '../entities/public_model_query.dart';

abstract interface class PublicModelRepository {
  Future<PublicModelResult?> queryPublic(
    PublicModelQuery query,
    Future<List<Character>?> Function(String intent, List<String> names) read,
    bool Function() allowed,
  );
}

/// A provider-neutral failure for one cloud generation.
enum CloudFailure { permission, quota, timeout, unavailable }

class CloudGenerationException implements Exception {
  const CloudGenerationException(this.failure);
  final CloudFailure failure;
}

class PublicQueryOutcome {
  const PublicQueryOutcome({this.result, this.failure});
  final PublicModelResult? result;
  final CloudFailure? failure;
}
