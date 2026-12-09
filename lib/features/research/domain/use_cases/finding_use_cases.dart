import 'dart:typed_data';

import '../entities/finding.dart';
import '../entities/character.dart';
import '../repositories/findings_repository.dart';

class FindingUseCases {
  const FindingUseCases(this.repository, this.device);
  final FindingsRepository repository;
  final FindingDevice device;
  Future<int?> begin(int profile) => repository.begin(profile);
  void claimEditor(int operation) => repository.claimEditor(operation);
  void releaseEditor(int operation) => repository.releaseEditor(operation);
  Future<void> cancel(int operation, int profile) =>
      repository.cancel(operation, profile);
  Future<void> cancelIfUnreserved(int operation, int profile) =>
      repository.cancelIfUnreserved(operation, profile);
  Future<bool> preparePhoto(
    int operation,
    int profile,
    Character character, {
    FindingPhotoRequest? request,
  }) =>
      repository.preparePhoto(operation, profile, character, request: request);
  Future<Character?> recoveredCharacter(int profile) =>
      repository.recoveredCharacter(profile);
  Future<Character?> recoveryErrorCharacter(int profile) =>
      repository.recoveryErrorCharacter(profile);
  Future<void> clearRecoveryError(int profile) =>
      repository.clearRecoveryError(profile);
  Future<FindingPhotoReservation?> photoReservation(int profile) =>
      repository.photoReservation(profile);
  Future<bool> discardPhotoReservation(
    int profile,
    FindingPhotoReservation reservation, {
    required bool preservePhoto,
  }) => repository.discardPhotoReservation(
    profile,
    reservation,
    preservePhoto: preservePhoto,
  );
  Future<bool> finishPhoto(
    int operation,
    Uint8List? photo, {
    FindingPhotoRequest? request,
  }) => repository.finishPhoto(operation, photo, request: request);
  Future<Uint8List?> restorePhoto(int operation, int profile, int character) =>
      repository.restorePhoto(operation, profile, character);
  Future<bool> save(
    int operation,
    int profile,
    int character,
    String name,
    FindingPosition position,
    Uint8List photo,
  ) => repository.save(operation, profile, character, name, position, photo);
  Future<List<Finding>> list(int profile) => repository.list(profile);
  Future<Uint8List?> photo(int profile, int id) =>
      repository.photo(profile, id);
  Future<void> checkLocationAccess() => device.checkLocationAccess();
  Future<FindingPosition> locate() => device.locate();
  FindingPhotoRequest? newPhotoRequest() => device.newPhotoRequest();
  Future<Uint8List?> pick(PhotoSource source, {FindingPhotoRequest? request}) =>
      device.pick(source, request: request);
}
