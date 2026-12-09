import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/finding.dart';
import '../../domain/entities/character.dart';
import '../../domain/repositories/findings_repository.dart';
import '../data_sources/research_data_sources.dart';
import '../dto/character_dto.dart';

class FindingsRepositoryImpl implements FindingsRepository {
  const FindingsRepositoryImpl(this.source);
  final LocalDataSource source;
  @override
  Future<int?> begin(int profile) => source.beginFinding(profile);
  @override
  void claimEditor(int operation) => source.claimFindingEditor(operation);

  @override
  void releaseEditor(int operation) => source.releaseFindingEditor(operation);
  @override
  Future<void> cancelIfUnreserved(int operation, int profile) =>
      source.cancelUnreservedFinding(operation, profile);
  @override
  Future<void> cancel(int operation, int profile) async {
    await source.cancelFinding(operation, profile);
    FindingDeviceImpl._pendingIosBytes(source).remove(operation);
    if (Platform.isAndroid && source.onPhotoRetirementCommitted == null) {
      FindingDeviceImpl.scheduleRetirement(source);
    }
  }

  @override
  Future<bool> preparePhoto(
    int operation,
    int profile,
    Character character, {
    FindingPhotoRequest? request,
  }) async {
    final id = request?.id;
    if (id != null) {
      FindingDeviceImpl._protectedRequests.add(id);
    } else {
      FindingDeviceImpl._protectOperation(source, operation);
    }
    try {
      final prepared = await source.prepareFindingPhoto(
        operation,
        profile,
        character.id,
        CharacterDto.fromEntity(character).encode(),
        requestId: id,
      );
      if (!prepared) {
        if (id != null) {
          FindingDeviceImpl._protectedRequests.remove(id);
        } else {
          FindingDeviceImpl._releaseOperation(source, operation);
        }
      }
      return prepared;
    } catch (_) {
      if (id != null) FindingDeviceImpl._protectedRequests.remove(id);
      if (id == null) FindingDeviceImpl._releaseOperation(source, operation);
      rethrow;
    }
  }

  @override
  Future<Character?> recoveredCharacter(int profile) async {
    final snapshot = await source.recoveredFindingSnapshot(profile);
    return snapshot == null
        ? null
        : CharacterDto.fromJson(jsonDecode(snapshot) as Map<String, dynamic>)
              .toEntity();
  }

  @override
  Future<Character?> recoveryErrorCharacter(int profile) async {
    final snapshot = await source.findingRecoveryError(profile);
    return snapshot == null
        ? null
        : CharacterDto.fromJson(jsonDecode(snapshot) as Map<String, dynamic>)
              .toEntity();
  }

  @override
  Future<void> clearRecoveryError(int profile) =>
      source.clearFindingRecoveryError(profile);

  @override
  Future<FindingPhotoReservation?> photoReservation(int profile) async {
    final row = await source.findingPhotoReservation(profile);
    return row == null
        ? null
        : FindingPhotoReservation(
            operation: row['operation_id'] as int,
            character: row['character_id'] as int,
            requestId: row['request_id'] as String?,
            pending: row['pending'] == 1,
            hasPhoto: row['has_photo'] == 1,
          );
  }

  @override
  Future<bool> discardPhotoReservation(
    int profile,
    FindingPhotoReservation reservation, {
    required bool preservePhoto,
  }) async {
    final discarded = await source.discardFindingPhotoReservation(
      profile,
      reservation.operation,
      reservation.character,
      reservation.requestId,
      reservation.pending,
      preservePhoto: preservePhoto,
    );
    if (discarded && reservation.requestId == null) {
      FindingDeviceImpl._pendingIosBytes(source).remove(reservation.operation);
    }
    if (Platform.isAndroid && discarded) {
      final id = reservation.requestId;
      if (id != null) FindingDeviceImpl.releasePicker(id);
      if (source.onPhotoRetirementCommitted == null) {
        FindingDeviceImpl.scheduleRetirement(source);
      }
    }
    return discarded;
  }

  @override
  Future<bool> finishPhoto(
    int operation,
    Uint8List? photo, {
    FindingPhotoRequest? request,
  }) async {
    if (request == null) {
      if (photo != null) {
        FindingDeviceImpl._pendingIosBytes(source)[operation] = photo;
      }
      try {
        final accepted = await source.finishFindingPhoto(operation, photo);
        FindingDeviceImpl._pendingIosBytes(source).remove(operation);
        return accepted;
      } finally {
        FindingDeviceImpl._releaseOperation(source, operation);
      }
    } else {
      final bool accepted;
      try {
        accepted = await source.settleFindingPhotoRequest(request.id, photo);
      } finally {
        FindingDeviceImpl._protectedRequests.remove(request.id);
      }
      if (source.onPhotoRetirementCommitted == null) {
        FindingDeviceImpl.scheduleRetirement(source);
      }
      return accepted;
    }
  }

  @override
  Future<Uint8List?> restorePhoto(int operation, int profile, int character) =>
      source.restoreFindingPhoto(operation, profile, character);
  @override
  Future<bool> save(
    int operation,
    int profile,
    int character,
    String name,
    FindingPosition position,
    Uint8List photo,
  ) => source.saveFinding(
    operation,
    profile,
    character,
    name,
    position.latitude,
    position.longitude,
    position.recordedAt,
    photo,
  );
  @override
  Future<List<Finding>> list(int profile) async =>
      (await source.findings(profile))
          .map(
            (row) => Finding(
              id: row['id'] as int,
              characterId: row['character_id'] as int,
              characterName: row['character_name'] as String,
              latitude: row['latitude'] as double,
              longitude: row['longitude'] as double,
              recordedAt: DateTime.parse(row['recorded_at'] as String),
            ),
          )
          .toList();
  @override
  Future<Uint8List?> photo(int profile, int id) =>
      source.findingPhoto(profile, id);
}

class FindingDeviceImpl implements FindingDevice {
  FindingDeviceImpl(this.picker);
  final ImagePicker picker;
  static Object? _pickToken;
  static String? _pickRequestId;
  static final Set<String> _protectedRequests = {};
  static final Expando<Set<int>> _protectedOperations = Expando();
  // The picker cache can already be gone when SQLite rolls back. Keep the
  // bounded decoded result alive for a retry while this process remains alive.
  static final Expando<Map<int, Uint8List>> _iosBytes = Expando();
  static Map<int, Uint8List> _pendingIosBytes(LocalDataSource source) =>
      _iosBytes[source.db] ??= <int, Uint8List>{};
  static void _protectOperation(LocalDataSource source, int operation) {
    (_protectedOperations[source.db] ??= <int>{}).add(operation);
  }

  static void _releaseOperation(LocalDataSource source, int operation) {
    _protectedOperations[source.db]?.remove(operation);
  }

  static const _channel = MethodChannel('versekit/finding_photo');
  static final Map<String, Future<Map<String, Object?>?>> _recoveryReads = {};

  static Future<Map<String, Object?>?> _readRecovery(String id) {
    final active = _recoveryReads[id];
    if (active != null) return active;
    late final Future<Map<String, Object?>?> work;
    work = _channel
        .invokeMapMethod<String, Object?>('read', {'requestId': id})
        .whenComplete(() {
          if (identical(_recoveryReads[id], work)) _recoveryReads.remove(id);
        });
    _recoveryReads[id] = work;
    return work;
  }

  static void releasePicker(String id) {
    _protectedRequests.remove(id);
    if (_pickRequestId == id) {
      _pickToken = null;
      _pickRequestId = null;
    }
  }

  @override
  FindingPhotoRequest? newPhotoRequest() {
    if (!Platform.isAndroid) return null;
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return FindingPhotoRequest(
      '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  static final Expando<_RetirementDrain> _retirementDrains = Expando();

  static void scheduleRetirement(LocalDataSource source) {
    unawaited(
      retirePending(source).catchError((Object _) {
        // A later recovery retries the durable outbox.
      }),
    );
  }

  static Future<void> retirePending(LocalDataSource source) {
    final active = _retirementDrains[source];
    if (active != null) {
      active.again = true;
      return active.done;
    }
    final drain = _RetirementDrain();
    _retirementDrains[source] = drain;
    drain.done = _drainRetirements(source, drain);
    return drain.done;
  }

  static Future<void> _drainRetirements(
    LocalDataSource source,
    _RetirementDrain drain,
  ) async {
    try {
      do {
        drain.again = false;
        for (final id in await source.photoRequestsToRetire()) {
          releasePicker(id);
          // A retired UUID cannot be reused; forget a possibly hung read so
          // abandoned operations do not accumulate in the process.
          _recoveryReads.remove(id);
          try {
            await _channel.invokeMethod<void>('abandon', {'requestId': id});
            await source.photoRequestRetired(id);
          } on Exception {
            // Keep this ID in the durable outbox and attempt the remaining IDs.
          }
        }
      } while (drain.again);
    } finally {
      _retirementDrains[source] = null;
    }
  }

  static void enableRetirement(LocalDataSource source) {
    source.onPhotoRetirementCommitted = () => retirePending(source);
  }

  static Future<void> recoverAtStartup() => _recover();

  static Future<void> _recover() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final source = await LocalDataSource.open();
    if (Platform.isAndroid) {
      enableRetirement(source);
      await recoverAndroid(source);
      return;
    }
    await recoverPendingPhoto(
      source,
      ImagePicker(),
      retrieveLostData: Platform.isAndroid,
    );
  }

  static Future<void> recoverAndroid(
    LocalDataSource source, {
    Duration retryDelay = const Duration(seconds: 1),
  }) async {
    scheduleRetirement(source);
    if (_pickToken != null) return;
    final pending = await source.pendingFindingPhotoRequest();
    // Standalone callers without the post-commit hook still retire expiry.
    if (source.onPhotoRetirementCommitted == null) {
      scheduleRetirement(source);
    }
    if (pending == null) return;
    final id = pending['request_id'] as String?;
    if (id == null) {
      await source.failFindingPhotoRecovery(pending['operation_id'] as int);
      return;
    }
    if (_protectedRequests.contains(id)) return;
    Map<String, Object?>? result;
    for (var attempt = 0; attempt < 3; attempt++) {
      if (_pickToken != null || _protectedRequests.contains(id)) return;
      if (attempt > 0) {
        await Future<void>.delayed(retryDelay);
        if (_pickToken != null || _protectedRequests.contains(id)) return;
        final current = await source.pendingFindingPhotoRequest();
        if (current?['request_id'] != id) return;
      }
      result = await _readRecovery(id);
      if (result?['state'] != 'processing') break;
    }
    if (_protectedRequests.contains(id)) return;
    switch (result?['state']) {
      case 'photo':
        final photo = result?['photo'];
        if (photo is! Uint8List) {
          throw const FindingFailure('No se pudo recuperar la foto.');
        }
        await source.settleFindingPhotoRequest(id, photo);
      case 'cancelled':
        await source.settleFindingPhotoRequest(id, null);
      case 'error' || 'missing' || 'retired':
        await source.settleFindingPhotoRequest(id, null, failed: true);
      case 'queued' || 'started' || 'processing':
        throw const FindingFailure('La selección de foto sigue pendiente.');
      default:
        throw const FindingFailure('No se pudo recuperar la foto.');
    }
    if (source.onPhotoRetirementCommitted == null) {
      scheduleRetirement(source);
    }
  }

  static Future<void> recoverPendingPhoto(
    LocalDataSource source,
    ImagePicker picker, {
    bool retrieveLostData = true,
  }) async {
    final operation = await source.pendingFindingPhoto();
    if (!retrieveLostData) {
      _pendingIosBytes(source).removeWhere((id, _) => id != operation);
      if (operation != null &&
          !(_protectedOperations[source.db]?.contains(operation) ?? false)) {
        final bytes = _pendingIosBytes(source)[operation];
        await source.finishFindingPhoto(operation, bytes);
        _pendingIosBytes(source).remove(operation);
      }
      return;
    }
    // A legacy cache has no request identity and cannot be safely attributed.
    if (operation != null) await source.failFindingPhotoRecovery(operation);
  }

  @override
  Future<void> checkLocationAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const FindingFailure(
        'Activa la ubicación del dispositivo y vuelve a obtenerla.',
      );
    }
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.deniedForever) {
      throw const FindingFailure(
        'Permite la ubicación en los ajustes del dispositivo y vuelve a obtenerla.',
      );
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      throw const FindingFailure('Permite la ubicación y vuelve a obtenerla.');
    }
  }

  @override
  Future<FindingPosition> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const FindingFailure(
        'Activa la ubicación del dispositivo y vuelve a intentarlo.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const FindingFailure(
        'Permite la ubicación en los ajustes del dispositivo.',
      );
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      throw const FindingFailure(
        'Se necesita permiso de ubicación para registrar el hallazgo.',
      );
    }
    final value = await Geolocator.getCurrentPosition(
      locationSettings: Platform.isAndroid
          ? AndroidSettings(
              forceLocationManager: true,
              accuracy: LocationAccuracy.high,
              timeLimit: const Duration(seconds: 20),
            )
          : const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 20),
            ),
    );
    if (!value.latitude.isFinite ||
        !value.longitude.isFinite ||
        value.latitude.abs() > 90 ||
        value.longitude.abs() > 180) {
      throw const FindingFailure('No se obtuvo una ubicación válida.');
    }
    return FindingPosition(
      value.latitude,
      value.longitude,
      DateTime.now().toUtc(),
    );
  }

  @override
  Future<Uint8List?> pick(
    PhotoSource source, {
    FindingPhotoRequest? request,
  }) async {
    if (_pickToken != null) {
      throw const FindingFailure('Ya hay una selección de foto en curso.');
    }
    final token = Object();
    _pickToken = token;
    _pickRequestId = request?.id;
    try {
      if (request != null) {
        final accepted = await _channel.invokeMethod<bool>('launch', {
          'requestId': request.id,
          'issuedAt': request.issuedAt,
          'source': source == PhotoSource.camera ? 'camera' : 'gallery',
        });
        if (accepted != true) {
          throw const FindingFailure('No se pudo abrir el selector.');
        }
        while (true) {
          if (!identical(_pickToken, token)) {
            throw const FindingFailure('La selección de foto se canceló.');
          }
          final result = await _channel.invokeMapMethod<String, Object?>(
            'read',
            {'requestId': request.id},
          );
          if (!identical(_pickToken, token)) {
            throw const FindingFailure('La selección de foto se canceló.');
          }
          switch (result?['state']) {
            case 'photo':
              final bytes = result?['photo'];
              if (bytes is Uint8List) return bytes;
              throw const FindingFailure('No se pudo usar esta foto.');
            case 'cancelled':
              return null;
            case 'retired':
            case 'error':
            case 'missing':
              throw const FindingFailure(
                'No se pudo acceder a la foto. Vuelve a intentarlo.',
              );
            case 'queued':
            case 'started':
            case 'processing':
              await Future<void>.delayed(const Duration(seconds: 1));
            default:
              throw const FindingFailure('No se pudo acceder a la foto.');
          }
        }
      }
      final file = await picker.pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (file == null) return null;
      try {
        return await _readPhoto(file);
      } finally {
        if (Platform.isIOS) {
          try {
            await const MethodChannel('versekit/finding_photo_temporary')
                .invokeMethod<void>('remove', file.path);
          } on PlatformException {
            // The system can eventually purge an inaccessible temporary file.
          }
        }
      }
    } catch (_) {
      // A failed native request says nothing about whether a copy exists.
      // Release recovery protection, but keep the durable reservation intact.
      if (request != null) _protectedRequests.remove(request.id);
      rethrow;
    } finally {
      if (identical(_pickToken, token)) {
        _pickToken = null;
        _pickRequestId = null;
      }
    }
  }

  Future<Uint8List> _readPhoto(XFile file) async {
    if (await file.length() > 1536 * 1024) {
      throw const FindingFailure(
        'La foto es demasiado grande. Elige una menor de 1.5 MB.',
      );
    }
    final builder = BytesBuilder(copy: false);
    var size = 0;
    await for (final chunk in file.openRead()) {
      size += chunk.length;
      if (size > 1536 * 1024) {
        throw const FindingFailure(
          'La foto es demasiado grande. Elige una menor de 1.5 MB.',
        );
      }
      builder.add(chunk);
    }
    final bytes = builder.takeBytes();
    if (bytes.isEmpty) throw const FindingFailure('No se pudo usar esta foto.');
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        if (descriptor.width > 2048 || descriptor.height > 2048) {
          throw const FindingFailure(
            'La imagen es demasiado grande. Elige otra foto.',
          );
        }
        final scale =
            512 /
            (descriptor.width > descriptor.height
                ? descriptor.width
                : descriptor.height);
        final width = scale < 1
            ? (descriptor.width * scale).round().clamp(1, 512)
            : descriptor.width;
        final height = scale < 1
            ? (descriptor.height * scale).round().clamp(1, 512)
            : descriptor.height;
        final codec = await descriptor.instantiateCodec(
          targetWidth: width,
          targetHeight: height,
        );
        try {
          final frame = await codec.getNextFrame();
          try {
            final encoded = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (encoded == null || encoded.lengthInBytes > 1536 * 1024) {
              throw const FindingFailure('No se pudo usar esta foto.');
            }
            return encoded.buffer.asUint8List(
              encoded.offsetInBytes,
              encoded.lengthInBytes,
            );
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }
}

class _RetirementDrain {
  bool again = false;
  late Future<void> done;
}
