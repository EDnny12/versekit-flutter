import 'package:freezed_annotation/freezed_annotation.dart';

import 'character.dart';

part 'research_models.freezed.dart';

typedef AtlasPromotion = ({int characterId, int slot});

@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    required int id,
    required String phone,
    @Default('') String query,
    @Default('') String status,
    int? lastId,
    String? lastName,
  }) = _Profile;
}

@freezed
abstract class Dossier with _$Dossier {
  const factory Dossier({
    required Character character,
    required String savedAt,
    int? generation,
    @Default(false) bool hasPortrait,
    int? atlasSlot,
  }) = _Dossier;
}

@freezed
abstract class CatalogPage with _$CatalogPage {
  const factory CatalogPage({
    required List<Character> characters,
    required bool hasNext,
  }) = _CatalogPage;
}
