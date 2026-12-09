import 'dart:typed_data';

class Finding {
  const Finding({
    required this.id,
    required this.characterId,
    required this.characterName,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
  });
  final int id, characterId;
  final String characterName;
  final double latitude, longitude;
  final DateTime recordedAt;
}

class FindingPosition {
  const FindingPosition(this.latitude, this.longitude, this.recordedAt);
  final double latitude, longitude;
  final DateTime recordedAt;
}

enum PhotoSource { camera, gallery }

class FindingPhotoRequest {
  const FindingPhotoRequest(this.id, this.issuedAt);
  final String id;
  final int issuedAt;
}

class FindingPhotoReservation {
  const FindingPhotoReservation({
    required this.operation,
    required this.character,
    required this.pending,
    required this.hasPhoto,
    this.requestId,
  });
  final int operation;
  final int character;
  final bool pending;
  final bool hasPhoto;
  final String? requestId;
}

class FindingDraft {
  const FindingDraft({
    this.operation,
    this.position,
    this.photo,
    this.busy = false,
    this.message,
    this.saved = false,
    this.photoConflict,
    this.photoRecoveryBlocked = false,
    this.activePhotoRequest,
  });
  final int? operation;
  final FindingPosition? position;
  final Uint8List? photo;
  final bool busy, saved, photoRecoveryBlocked;
  final FindingPhotoReservation? photoConflict;
  final FindingPhotoRequest? activePhotoRequest;
  final String? message;
  FindingDraft copyWith({
    int? operation,
    FindingPosition? position,
    Uint8List? photo,
    bool? busy,
    String? message,
    bool? saved,
    bool clearPosition = false,
    FindingPhotoReservation? photoConflict,
    bool? photoRecoveryBlocked,
    bool clearPhotoConflict = false,
    FindingPhotoRequest? activePhotoRequest,
    bool clearActivePhotoRequest = false,
  }) => FindingDraft(
    operation: operation ?? this.operation,
    position: clearPosition ? null : position ?? this.position,
    photo: photo ?? this.photo,
    busy: busy ?? this.busy,
    message: message,
    saved: saved ?? this.saved,
    photoConflict: clearPhotoConflict
        ? null
        : photoConflict ?? this.photoConflict,
    photoRecoveryBlocked: photoRecoveryBlocked ?? this.photoRecoveryBlocked,
    activePhotoRequest: clearActivePhotoRequest
        ? null
        : activePhotoRequest ?? this.activePhotoRequest,
  );
}

class FindingFailure implements Exception {
  const FindingFailure(this.message);
  final String message;
}
