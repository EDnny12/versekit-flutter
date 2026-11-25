import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/character.dart';

part 'character_dto.freezed.dart';
part 'character_dto.g.dart';

@freezed
abstract class CharacterDto with _$CharacterDto {
  const CharacterDto._();

  // ignore: invalid_annotation_target
  @JsonSerializable(checked: true)
  const factory CharacterDto({
    required int id,
    required String name,
    Object? status,
    Object? species,
    Object? type,
    Object? gender,
    Object? origin,
    Object? location,
    Object? image,
    @JsonKey(name: 'episode') required List<dynamic> episodes,
  }) = _CharacterDto;

  factory CharacterDto.fromJson(Map<String, dynamic> json) =>
      _$CharacterDtoFromJson(_validate(json));

  factory CharacterDto.fromEntity(Character c) => CharacterDto(
    id: c.id,
    name: c.name,
    status: c.status,
    species: c.species,
    type: c.type,
    gender: c.gender,
    origin: {'name': c.origin},
    location: {'name': c.location},
    image: c.image,
    episodes: c.episodes,
  );

  Character toEntity() {
    String field(Object? value) =>
        value is String && value.isNotEmpty ? value : 'Desconocido';
    String nested(Object? value) => value is Map && value['name'] is String
        ? value['name'] as String
        : 'Desconocido';
    return Character(
      id: id,
      name: name,
      status: field(status),
      species: field(species),
      type: field(type),
      gender: field(gender),
      origin: nested(origin),
      location: nested(location),
      image: image is String ? image as String : '',
      episodes: episodes.whereType<String>().toList(),
    );
  }

  String encode() => jsonEncode(toJson());
}

Map<String, dynamic> _validate(Map<String, dynamic> json) {
  if (json['id'] is! int) throw const FormatException('Invalid character id');
  return json;
}
