import 'dart:typed_data';

abstract interface class PortraitRepository {
  Future<Uint8List?> portrait(int profile, int character, int generation);
  Future<bool> downloadPortrait(int profile, int character, int generation);
}
