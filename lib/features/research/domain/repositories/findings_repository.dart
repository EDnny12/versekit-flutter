import 'dart:typed_data';

import '../entities/finding.dart';
import '../entities/character.dart';

abstract interface class FindingsRepository {
  Future<int?> begin(int profile);
  void claimEditor(int operation);
  void releaseEditor(int operation);
  Future<void> cancel(int operation, int profile);
  Future<void> cancelIfUnreserved(int operation, int profile);
  Future<bool> preparePhoto(
    int operation,
    int profile,
    Character character, {
    FindingPhotoRequest? request,
  });
  Future<bool> finishPhoto(
    int operation,
    Uint8List? photo, {
    FindingPhotoRequest? request,
  });
  Future<Uint8List?> restorePhoto(int operation, int profile, int character);
  Future<Character?> recoveredCharacter(int profile);
  Future<Character?> recoveryErrorCharacter(int profile);
  Future<void> clearRecoveryError(int profile);
  Future<FindingPhotoReservation?> photoReservation(int profile);
  Future<bool> discardPhotoReservation(
    int profile,
    FindingPhotoReservation reservation, {
    required bool preservePhoto,
  });
  Future<bool> save(
    int operation,
    int profile,
    int character,
    String name,
    FindingPosition position,
    Uint8List photo,
  );
  Future<List<Finding>> list(int profile);
  Future<Uint8List?> photo(int profile, int id);
}

abstract interface class FindingDevice {
  FindingPhotoRequest? newPhotoRequest();
  Future<void> checkLocationAccess();
  Future<FindingPosition> locate();
  Future<Uint8List?> pick(PhotoSource source, {FindingPhotoRequest? request});
}
