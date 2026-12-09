import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failure.dart';
import '../entities/character.dart';
import '../entities/research_models.dart';
import '../repositories/research_repository.dart';

class SearchCatalog {
  const SearchCatalog(this.repository);
  final CatalogRepository repository;
  Future<Either<Failure, CatalogPage>> execute(
    String query,
    String status,
    int page, {
    Future<void>? abort,
  }) => repository is AbortableCatalogRepository
      ? (repository as AbortableCatalogRepository).searchAbortable(
          query,
          status,
          page,
          abort,
        )
      : repository.search(query, status, page);
}

class GetCharacter {
  const GetCharacter(this.repository);
  final CatalogRepository repository;
  Future<Either<Failure, Character>> execute(int id, {Future<void>? abort}) =>
      repository is AbortableCatalogRepository
      ? (repository as AbortableCatalogRepository).getAbortable(id, abort)
      : repository.get(id);
}

class GetActiveProfile {
  const GetActiveProfile(this.repository);
  final LocalRepository repository;
  Future<Either<Failure, Profile?>> execute() => repository.activeProfile();
}

const demoCode = '2468';

class SignIn {
  const SignIn(this.repository);
  final LocalRepository repository;
  Future<Either<Failure, Profile>> execute(String phone, String code) {
    if (code.trim() != demoCode) {
      return Future.value(const Left(Failure(FailureCode.invalidCode)));
    }
    final normalized = normalizePhone(phone);
    return normalized == null
        ? Future.value(const Left(Failure(FailureCode.invalidInput)))
        : repository.signIn(normalized);
  }
}

class SignOut {
  const SignOut(this.repository);
  final LocalRepository repository;
  Future<Either<Failure, void>> execute() => repository.signOut();
}

class SaveContext {
  const SaveContext(this.repository);
  final LocalRepository repository;
  Future<Either<Failure, void>> execute(
    int profile, {
    String? query,
    String? status,
    int? lastId,
    String? lastName,
  }) => repository.context(
    profile,
    query: query,
    status: status,
    lastId: lastId,
    lastName: lastName,
  );
}

class GetDossiers {
  const GetDossiers(this.repository);
  final LocalRepository repository;
  Future<Either<Failure, List<Dossier>>> execute(int profile) =>
      repository.dossiers(profile);
}

class SaveDossier {
  const SaveDossier(this.repository);
  final LocalRepository repository;
  Future<Either<Failure, Dossier>> execute(int profile, Character character) =>
      repository.save(profile, character);
}

class RemoveDossier {
  const RemoveDossier(this.repository);
  final LocalRepository repository;
  Future<Either<Failure, AtlasPromotion?>> execute(
    int profile,
    int character,
  ) => repository.remove(profile, character);
}

class SearchSavedCharacters {
  const SearchSavedCharacters();

  List<Character> execute(
    List<Character> characters,
    String query,
    String status,
  ) {
    final name = query.trim().toLowerCase();
    return characters
        .where(
          (character) =>
              character.name.toLowerCase().contains(name) &&
              (status.isEmpty || character.status.toLowerCase() == status),
        )
        .take(20)
        .toList();
  }
}
