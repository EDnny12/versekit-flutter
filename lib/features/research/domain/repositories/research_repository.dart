import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../entities/character.dart';
import '../entities/research_models.dart';

abstract interface class CatalogRepository {
  Future<Either<Failure, CatalogPage>> search(
    String query,
    String status,
    int page,
  );
  Future<Either<Failure, Character>> get(int id);
}

/// Repository supplies authoritative persistent atlas slots in dossier reads.
abstract interface class AtlasSlotProjection {}

abstract interface class LocalRepository {
  Future<Either<Failure, Profile?>> activeProfile();
  Future<Either<Failure, Profile>> signIn(String phone);
  Future<Either<Failure, void>> signOut();
  Future<Either<Failure, void>> context(
    int profile, {
    String? query,
    String? status,
    int? lastId,
    String? lastName,
  });
  Future<Either<Failure, List<Dossier>>> dossiers(int profile);
  Future<Either<Failure, Dossier>> save(int profile, Character character);
  Future<Either<Failure, void>> remove(int profile, int character);
}
