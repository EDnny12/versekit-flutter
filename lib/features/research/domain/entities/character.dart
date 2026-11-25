import 'package:freezed_annotation/freezed_annotation.dart';

part 'character.freezed.dart';

@freezed
abstract class Character with _$Character {
  const factory Character({
    required int id,
    required String name,
    required String status,
    required String species,
    required String type,
    required String gender,
    required String origin,
    required String location,
    required String image,
    required List<String> episodes,
  }) = _Character;
}

String? normalizePhone(String input) {
  final trimmed = input.trim();
  if (!RegExp(r'^\+?[0-9 ()-]+$').hasMatch(trimmed)) return null;
  var digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
  final hasPlus = trimmed.startsWith('+');
  final hasInternationalPrefix = !hasPlus && digits.startsWith('00');
  if (hasInternationalPrefix) digits = digits.substring(2);
  // Only unprefixed ten-digit numbers default to Mexico.
  if (!hasPlus && !hasInternationalPrefix && digits.length == 10) {
    digits = '52$digits';
  }
  final minimumLength = hasPlus || hasInternationalPrefix ? 4 : 11;
  if (digits.length < minimumLength ||
      digits.length > 15 ||
      digits.startsWith('0')) {
    return null;
  }
  return '+$digits';
}

String maskPhone(String phone) => '•••• ${phone.substring(phone.length - 4)}';
