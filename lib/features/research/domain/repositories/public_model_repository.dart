import '../entities/character.dart';
import '../entities/public_model_query.dart';

abstract interface class PublicModelRepository {
  Future<PublicModelResult?> queryPublic(
    PublicModelQuery query,
    Future<List<Character>?> Function(String intent, List<String> names) read,
    bool Function() allowed,
  );
}
