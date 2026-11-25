// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'character_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CharacterDto _$CharacterDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('_CharacterDto', json, ($checkedConvert) {
      final val = _CharacterDto(
        id: $checkedConvert('id', (v) => (v as num).toInt()),
        name: $checkedConvert('name', (v) => v as String),
        status: $checkedConvert('status', (v) => v),
        species: $checkedConvert('species', (v) => v),
        type: $checkedConvert('type', (v) => v),
        gender: $checkedConvert('gender', (v) => v),
        origin: $checkedConvert('origin', (v) => v),
        location: $checkedConvert('location', (v) => v),
        image: $checkedConvert('image', (v) => v),
        episodes: $checkedConvert('episode', (v) => v as List<dynamic>),
      );
      return val;
    }, fieldKeyMap: const {'episodes': 'episode'});

Map<String, dynamic> _$CharacterDtoToJson(_CharacterDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'status': instance.status,
      'species': instance.species,
      'type': instance.type,
      'gender': instance.gender,
      'origin': instance.origin,
      'location': instance.location,
      'image': instance.image,
      'episode': instance.episodes,
    };
