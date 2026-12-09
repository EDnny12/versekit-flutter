import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/repositories/findings_repository_impl.dart';
import '../../data/repositories/research_repository_impl.dart';
import '../../domain/entities/finding.dart';
import '../../domain/entities/character.dart';
import '../../domain/use_cases/finding_use_cases.dart';
import 'research_providers.dart';
part 'findings_provider.g.dart';

class _PhotoGuard {
  String? requestId;
  bool preserve = false;
  bool editorDisposed = false;
  bool transferSettled = false;
  int revision = 0;
  void protect(FindingPhotoRequest? request) {
    revision++;
    requestId = request?.id;
    preserve = true;
    transferSettled = false;
  }

  void release(FindingPhotoRequest? request) {
    if (preserve && requestId == request?.id) {
      revision++;
      requestId = null;
      preserve = false;
      transferSettled = false;
    }
  }

  void clear() {
    revision++;
    requestId = null;
    preserve = false;
    transferSettled = false;
  }
}

@Riverpod(retry: noRetry)
Future<FindingUseCases> findingUseCases(Ref ref) async {
  final local =
      await ref.watch(localRepositoryProvider.future) as LocalRepositoryImpl;
  return FindingUseCases(
    FindingsRepositoryImpl(local.source),
    FindingDeviceImpl(ImagePicker()),
  );
}

final findingRecoveryWorkProvider = Provider<Future<void> Function()>(
  (ref) => FindingDeviceImpl.recoverAtStartup,
);

final FutureProvider<void> findingRecoveryProvider =
    FutureProvider.autoDispose<void>((ref) async {
      final work = ref.watch(findingRecoveryWorkProvider)();
      final container = ref.container;
      try {
        await work.timeout(const Duration(seconds: 5));
      } on TimeoutException {
        // The native operation is not cancelled by timeout. A later commit must
        // refresh the profile-scoped views even if this provider was recreated.
        unawaited(
          work.then<void>((_) {
            try {
              container.invalidate(findingRecoveryProvider);
              container.invalidate(pendingFindingReservationProvider);
              container.invalidate(recoveredFindingCharacterProvider);
              container.invalidate(findingRecoveryErrorProvider);
            } on StateError {
              // The whole container may have been disposed in the meantime.
            }
          }, onError: (Object _, StackTrace _) {}),
        );
        rethrow;
      }
    }, retry: noRetry);

final pendingFindingReservationProvider = FutureProvider.autoDispose
    .family<FindingPhotoReservation?, int>((ref, profile) async {
      // Refresh after recovery changes, but do not wait for a native read
      // which can remain pending until the user discards the reservation.
      ref.watch(findingRecoveryProvider);
      return (await ref.watch(findingUseCasesProvider.future))
          .photoReservation(profile);
    }, retry: noRetry);

@Riverpod(retry: noRetry)
Future<List<Finding>> findingList(Ref ref, int profile) async =>
    (await ref.watch(findingUseCasesProvider.future)).list(profile);
@Riverpod(retry: noRetry)
Future<Uint8List?> findingPhoto(Ref ref, int profile, int id) async =>
    (await ref.watch(findingUseCasesProvider.future)).photo(profile, id);

@Riverpod(retry: noRetry)
Future<Character?> recoveredFindingCharacter(Ref ref, int profile) async {
  try {
    await ref.watch(findingRecoveryProvider.future);
  } catch (_) {
    // A timed-out pass can still commit later, or an older photo can exist.
  }
  return (await ref.watch(findingUseCasesProvider.future))
      .recoveredCharacter(profile);
}

final findingRecoveryErrorProvider = FutureProvider.autoDispose
    .family<Character?, int>((ref, profile) async {
      final recovery = ref.watch(findingRecoveryProvider.future);
      final useCases = ref.watch(findingUseCasesProvider.future);
      try {
        await recovery;
      } catch (_) {
        // An existing notice remains readable if another recovery fails.
      }
      return (await useCases).recoveryErrorCharacter(profile);
    });

@Riverpod(retry: noRetry)
class FindingEditorController extends _$FindingEditorController {
  static Object? _pickerToken;
  Object? _activePickerToken;
  _PhotoGuard _photoGuard = _PhotoGuard();
  int _generation = 0;
  bool _isCurrent(int generation) => generation == _generation && _allowed();
  bool _allowed() =>
      ref.mounted &&
      ref
          .read(researchControllerProvider.notifier)
          .effectsAllowed(epoch, profile);
  @override
  Future<FindingDraft> build(int profile, int epoch, int character) async {
    final guard = _PhotoGuard();
    _photoGuard = guard;
    var disposed = false;
    var initialized = false;
    int? operation;
    FindingUseCases? useCases;
    final container = ref.container;
    Future<void> refreshRecovery() async {
      try {
        container.invalidate(recoveredFindingCharacterProvider(profile));
        container.invalidate(pendingFindingReservationProvider(profile));
        container.invalidate(findingRecoveryProvider);
      } on StateError {
        // The container may have been disposed while cleanup was pending.
      }
    }

    Future<void> cancelAndRefresh({bool onlyUnreserved = false}) async {
      try {
        if (onlyUnreserved) {
          await useCases!.cancelIfUnreserved(operation!, profile);
        } else {
          await useCases!.cancel(operation!, profile);
        }
      } finally {
        await refreshRecovery();
      }
    }

    ref.onDispose(() {
      _generation++;
      disposed = true;
      guard.editorDisposed = true;
      if (operation != null) useCases?.releaseEditor(operation);
      if (initialized &&
          operation != null &&
          (!guard.preserve || guard.transferSettled)) {
        final onlyUnreserved = guard.preserve;
        Future<void>.microtask(
          () => cancelAndRefresh(onlyUnreserved: onlyUnreserved),
        ).catchError((Object _) {});
      } else if (guard.preserve) {
        Future<void>.microtask(refreshRecovery).catchError((Object _) {});
      }
    });
    final resolved = await ref.watch(findingUseCasesProvider.future);
    useCases = resolved;
    if (disposed || !_allowed()) return const FindingDraft();
    operation = await resolved.begin(profile);
    if (disposed || !_allowed()) {
      if (operation != null) await cancelAndRefresh(onlyUnreserved: true);
      return const FindingDraft();
    }
    if (operation != null) resolved.claimEditor(operation);
    Uint8List? photo;
    try {
      photo = operation == null
          ? null
          : await resolved.restorePhoto(operation, profile, character);
    } catch (_) {
      if (operation != null) resolved.releaseEditor(operation);
      if (operation != null) {
        try {
          await resolved.cancelIfUnreserved(operation, profile);
        } catch (_) {
          // Keep the original restoration error and any ambiguous reservation.
        }
      }
      await refreshRecovery();
      rethrow;
    }
    if (disposed || !_allowed()) {
      if (operation != null) resolved.releaseEditor(operation);
      // A transferred photo remains recoverable until a live editor receives it.
      if (operation != null && photo == null) {
        await cancelAndRefresh(onlyUnreserved: true);
      } else {
        await refreshRecovery();
      }
      return const FindingDraft();
    }
    FindingPhotoReservation? reservation;
    try {
      reservation = photo == null
          ? await resolved.photoReservation(profile)
          : null;
    } catch (_) {
      if (operation != null) resolved.releaseEditor(operation);
      if (operation != null && photo == null) {
        await cancelAndRefresh(onlyUnreserved: true);
      } else {
        await refreshRecovery();
      }
      rethrow;
    }
    if (disposed || !_allowed()) {
      if (operation != null) resolved.releaseEditor(operation);
      if (operation != null && photo == null) {
        await cancelAndRefresh(onlyUnreserved: true);
      } else {
        await refreshRecovery();
      }
      return const FindingDraft();
    }
    initialized = true;
    return FindingDraft(
      operation: operation,
      photo: photo,
      photoConflict: reservation,
      photoRecoveryBlocked: reservation != null,
      message: reservation != null
          ? 'Hay otra foto pendiente o recuperada. Reanúdala o descártala para seleccionar otra.'
          : photo != null
          ? 'Se recuperó la foto. Vuelve a obtener la ubicación.'
          : operation == null
          ? 'La sesión cambió. Vuelve a intentarlo.'
          : null,
    );
  }

  Future<void> locate() async {
    final generation = _generation;
    final current = state.value;
    if (current == null || current.busy || !_isCurrent(generation)) return;
    state = AsyncData(current.copyWith(busy: true));
    try {
      final useCases = await ref.read(findingUseCasesProvider.future);
      if (!_isCurrent(generation)) return;
      final result = await useCases.locate();
      if (_isCurrent(generation)) {
        state = AsyncData(state.value!.copyWith(position: result, busy: false));
      }
    } catch (e) {
      // Preserve an earlier fix only while access and the service remain valid.
      if (_isCurrent(generation) && state.value?.position != null) {
        await recheckLocation();
      }
      if (_isCurrent(generation)) {
        final current = state.value!;
        state = AsyncData(
          current.copyWith(
            busy: false,
            message: current.position == null && current.message != null
                ? current.message
                : e is FindingFailure
                ? e.message
                : 'No se pudo obtener la ubicación. Revisa los permisos y vuelve a intentarlo.',
          ),
        );
      }
    }
  }

  Future<void> pick(PhotoSource source, Character selected) async {
    final generation = _generation;
    final guard = _photoGuard;
    final container = ref.container;
    final current = state.value;
    if (current == null ||
        current.busy ||
        current.photoRecoveryBlocked ||
        !_isCurrent(generation) ||
        selected.id != character) {
      return;
    }
    if (_pickerToken != null) return;
    final token = Object();
    _pickerToken = token;
    _activePickerToken = token;
    state = AsyncData(current.copyWith(busy: true));
    var committingSelectedPhoto = false;
    int? protectionRevision;
    FindingUseCases? cleanupUseCases;
    try {
      final useCases = await ref.read(findingUseCasesProvider.future);
      cleanupUseCases = useCases;
      if (!_isCurrent(generation)) return;
      ref.invalidate(findingRecoveryProvider);
      await ref.read(findingRecoveryProvider.future);
      if (!_isCurrent(generation)) return;
      final operation = current.operation;
      final request = useCases.newPhotoRequest();
      if (operation != null) {
        guard.protect(request);
        protectionRevision = guard.revision;
      }
      final prepared =
          operation != null &&
          await useCases.preparePhoto(
            operation,
            profile,
            selected,
            request: request,
          );
      if (!prepared) {
        guard.release(request);
        if (!_isCurrent(generation) && operation != null) {
          await useCases.cancelIfUnreserved(operation, profile);
          return;
        }
        final conflict = await useCases.photoReservation(profile);
        if (_isCurrent(generation)) {
          state = AsyncData(
            state.value!.copyWith(
              busy: false,
              photoConflict: conflict,
              photoRecoveryBlocked: conflict != null,
              clearPhotoConflict: conflict == null,
              message: conflict == null
                  ? 'La sesión cambió. Vuelve a intentarlo.'
                  : 'Hay otra foto pendiente o recuperada. Reanúdala o descártala para seleccionar otra.',
            ),
          );
        }
        return;
      }
      // A successful preparation implies a non-null operation.
      final preparedOperation = operation;
      if (!_isCurrent(generation)) {
        // Nothing was launched; settle while preserving any previous photo.
        await useCases.finishPhoto(preparedOperation, null, request: request);
        guard.release(request);
        try {
          container.invalidate(recoveredFindingCharacterProvider(profile));
        } on StateError {
          // The container may have already been disposed.
        }
        return;
      }
      if (request != null) {
        state = AsyncData(state.value!.copyWith(activePhotoRequest: request));
      }
      Uint8List? result;
      try {
        result = await useCases.pick(source, request: request);
      } catch (_) {
        if (request == null) {
          final settled = await useCases.finishPhoto(preparedOperation, null);
          if (settled) {
            guard.release(request);
          }
        }
        rethrow;
      }
      committingSelectedPhoto = result != null;
      final accepted = await useCases.finishPhoto(
        preparedOperation,
        result,
        request: request,
      );
      if (!accepted) {
        guard.release(request);
        if (_isCurrent(generation) &&
            state.value?.activePhotoRequest == request) {
          state = AsyncData(
            state.value!.copyWith(
              busy: false,
              clearActivePhotoRequest: true,
              message:
                  'La selección ya no está activa. Puedes elegir otra foto.',
            ),
          );
        }
        return;
      }
      if (_isCurrent(generation)) {
        // Publish the committed bytes before releasing disposal protection.
        state = AsyncData(
          state.value!.copyWith(photo: result, message: state.value!.message),
        );
      } else {
        try {
          container.invalidate(recoveredFindingCharacterProvider(profile));
        } on StateError {
          // The container may have already been disposed.
        }
      }
      if (_isCurrent(generation) && state.value?.position != null) {
        await recheckLocation();
      }
      if (_isCurrent(generation)) {
        state = AsyncData(
          state.value!.copyWith(
            busy: false,
            clearActivePhotoRequest: true,
            message: state.value!.message,
          ),
        );
        guard.release(request);
      }
    } catch (e) {
      if (_isCurrent(generation)) {
        FindingPhotoReservation? conflict;
        var reservationUnavailable = false;
        try {
          final useCases = await ref.read(findingUseCasesProvider.future);
          conflict = await useCases.photoReservation(profile);
          if (!committingSelectedPhoto &&
              conflict != null &&
              conflict.operation == current.operation &&
              conflict.character == character &&
              !conflict.pending &&
              conflict.hasPhoto &&
              current.photo != null) {
            conflict = null;
            guard.clear();
          }
        } catch (_) {
          reservationUnavailable = true;
        }
        if (!_isCurrent(generation)) return;
        if (!committingSelectedPhoto &&
            conflict == null &&
            !reservationUnavailable) {
          guard.clear();
        }
        state = AsyncData(
          state.value!.copyWith(
            busy: false,
            clearActivePhotoRequest: true,
            photoConflict: conflict,
            photoRecoveryBlocked: conflict != null || reservationUnavailable,
            clearPhotoConflict: conflict == null,
            message: conflict != null || reservationUnavailable
                ? 'No se pudo recuperar la foto. Vuelve a intentarlo o descarta la selección anterior.'
                : e is FindingFailure
                ? e.message
                : 'No se pudo acceder a la foto. Revisa los permisos y vuelve a intentarlo.',
          ),
        );
      }
    } finally {
      if (identical(_pickerToken, token)) _pickerToken = null;
      if (identical(_activePickerToken, token)) _activePickerToken = null;
      // Once the picker attempt has ended, disposal can remove an unreserved
      // operation even if recovery resolved the reservation while we were live.
      if (guard.preserve && guard.revision == protectionRevision) {
        guard.transferSettled = true;
      }
      if (!_isCurrent(generation)) {
        if ((guard.editorDisposed || !_allowed()) &&
            current.operation != null &&
            cleanupUseCases != null) {
          try {
            await cleanupUseCases.cancelIfUnreserved(
              current.operation!,
              profile,
            );
          } catch (_) {
            // A failed cleanup must not discard an ambiguous reservation.
          }
        }
        try {
          container.invalidate(findingRecoveryProvider);
          container.invalidate(pendingFindingReservationProvider(profile));
          container.invalidate(recoveredFindingCharacterProvider(profile));
        } on StateError {
          // The container may have already been disposed.
        }
      }
    }
  }

  Future<void> retryPhotoRecovery() async {
    final generation = _generation;
    final guard = _photoGuard;
    final container = ref.container;
    final current = state.value;
    if (current == null ||
        current.busy ||
        !current.photoRecoveryBlocked ||
        !_isCurrent(generation)) {
      return;
    }
    state = AsyncData(current.copyWith(busy: true));
    FindingUseCases? cleanupUseCases;
    var transferProtected = false;
    try {
      ref.invalidate(findingRecoveryProvider);
      await ref.read(findingRecoveryProvider.future);
      if (!_isCurrent(generation)) return;
      final useCases = await ref.read(findingUseCasesProvider.future);
      cleanupUseCases = useCases;
      final reservation = await useCases.photoReservation(profile);
      if (!_isCurrent(generation)) return;
      Uint8List? photo;
      if (reservation != null &&
          !reservation.pending &&
          reservation.hasPhoto &&
          reservation.character == character &&
          current.operation != null) {
        // Disposal must not cancel the operation while ownership is moving.
        guard.protect(null);
        transferProtected = true;
        photo = await useCases.restorePhoto(
          current.operation!,
          profile,
          character,
        );
      }
      if (!_isCurrent(generation)) return;
      if (reservation == null) guard.clear();
      ref.invalidate(recoveredFindingCharacterProvider(profile));
      state = AsyncData(
        state.value!.copyWith(
          busy: false,
          photo: photo,
          photoConflict: photo == null ? reservation : null,
          photoRecoveryBlocked: photo == null && reservation != null,
          clearPhotoConflict: photo != null || reservation == null,
          message: photo != null
              ? 'Se recuperó la foto. Vuelve a obtener la ubicación.'
              : reservation == null
              ? 'Ya puedes elegir otra foto.'
              : 'La selección sigue pendiente. Vuelve a intentarlo o descártala.',
        ),
      );
      if (photo != null) guard.clear();
    } catch (_) {
      if (_isCurrent(generation)) {
        state = AsyncData(
          state.value!.copyWith(
            busy: false,
            message: 'No se pudo recuperar la foto. Vuelve a intentarlo o descarta la selección anterior.',
          ),
        );
      }
    } finally {
      if (transferProtected && guard.preserve) guard.transferSettled = true;
      if ((guard.editorDisposed || !_allowed()) &&
          current.operation != null &&
          cleanupUseCases != null) {
        try {
          await cleanupUseCases.cancelIfUnreserved(current.operation!, profile);
        } catch (_) {
          // A reservation or an uncertain database error must remain recoverable.
        }
        try {
          container.invalidate(pendingFindingReservationProvider(profile));
          container.invalidate(recoveredFindingCharacterProvider(profile));
        } on StateError {
          // The container may have been disposed while cleanup was pending.
        }
      }
    }
  }

  Future<void> discardActivePhoto(FindingPhotoRequest request) async {
    final generation = _generation;
    if (!_isCurrent(generation) || state.value?.activePhotoRequest != request) {
      return;
    }
    try {
      final useCases = await ref.read(findingUseCasesProvider.future);
      final reservation = await useCases.photoReservation(profile);
      if (!_isCurrent(generation) ||
          state.value?.activePhotoRequest != request) {
        return;
      }
      if (reservation == null || reservation.requestId != request.id) return;
      final discarded = await useCases.discardPhotoReservation(
        profile,
        reservation,
        preservePhoto: true,
      );
      if (!_isCurrent(generation) ||
          state.value?.activePhotoRequest != request) {
        return;
      }
      if (discarded) {
        _photoGuard.release(request);
        _generation++;
        if (identical(_pickerToken, _activePickerToken)) _pickerToken = null;
        _activePickerToken = null;
        state = AsyncData(
          state.value!.copyWith(
            busy: false,
            clearActivePhotoRequest: true,
            message: 'Ya puedes elegir otra foto.',
          ),
        );
      }
    } catch (_) {
      if (_isCurrent(generation)) {
        state = AsyncData(
          state.value!.copyWith(
            message: 'No se pudo descartar la selección. Vuelve a intentarlo.',
          ),
        );
      }
    }
  }

  Future<void> discardPhotoConflict(FindingPhotoReservation conflict) async {
    final generation = _generation;
    final current = state.value;
    if (current == null ||
        current.busy ||
        current.photoConflict != conflict ||
        !_isCurrent(generation)) {
      return;
    }
    state = AsyncData(current.copyWith(busy: true));
    final guard = _photoGuard;
    final container = ref.container;
    final wasProtected = guard.preserve;
    FindingUseCases? cleanupUseCases;
    var transferProtected = false;
    try {
      final useCases = await ref.read(findingUseCasesProvider.future);
      cleanupUseCases = useCases;
      if (!_isCurrent(generation)) return;
      final preserve = conflict.character == character && conflict.hasPhoto;
      if (preserve && current.operation != null) {
        guard.protect(null);
        transferProtected = true;
      }
      final discarded = await useCases.discardPhotoReservation(
        profile,
        conflict,
        preservePhoto: preserve,
      );
      Uint8List? photo;
      if (discarded && preserve && current.operation != null) {
        photo = await useCases.restorePhoto(
          current.operation!,
          profile,
          character,
        );
      }
      if (_isCurrent(generation)) {
        if (discarded || !wasProtected) {
          guard.clear();
        }
        ref.invalidate(recoveredFindingCharacterProvider(profile));
        state = AsyncData(
          state.value!.copyWith(
            busy: false,
            photo: photo,
            clearPhotoConflict: discarded,
            photoRecoveryBlocked: !discarded,
            message: discarded
                ? 'Ya puedes elegir otra foto.'
                : 'La selección cambió. Vuelve a intentarlo.',
          ),
        );
      }
    } catch (_) {
      if (_isCurrent(generation)) {
        state = AsyncData(
          state.value!.copyWith(
            busy: false,
            message: 'No se pudo descartar la selección. Vuelve a intentarlo.',
          ),
        );
      }
    } finally {
      if (transferProtected && guard.preserve) guard.transferSettled = true;
      if ((guard.editorDisposed || !_allowed()) &&
          current.operation != null &&
          cleanupUseCases != null) {
        try {
          await cleanupUseCases.cancelIfUnreserved(current.operation!, profile);
        } catch (_) {
          // Do not discard a reservation after an uncertain transfer.
        }
        try {
          container.invalidate(pendingFindingReservationProvider(profile));
          container.invalidate(recoveredFindingCharacterProvider(profile));
        } on StateError {
          // The container may have been disposed while cleanup was pending.
        }
      }
    }
  }

  Future<bool> recheckLocation({bool releaseBusy = false}) async {
    final generation = _generation;
    if (!_isCurrent(generation)) return false;
    final position = state.value?.position;
    if (position == null) {
      if (releaseBusy && state.value != null) {
        state = AsyncData(
          state.value!.copyWith(busy: false, message: state.value!.message),
        );
      }
      return false;
    }
    try {
      final useCases = await ref.read(findingUseCasesProvider.future);
      if (!_isCurrent(generation)) return false;
      await useCases.checkLocationAccess();
      if (!_isCurrent(generation)) return false;
      if (!identical(state.value?.position, position)) {
        if (releaseBusy && state.value != null) {
          state = AsyncData(
            state.value!.copyWith(busy: false, message: state.value!.message),
          );
        }
        return false;
      }
      return true;
    } catch (e) {
      if (_isCurrent(generation) &&
          identical(state.value?.position, position)) {
        state = AsyncData(
          state.value!.copyWith(
            clearPosition: true,
            busy: releaseBusy ? false : state.value!.busy,
            message: e is FindingFailure
                ? e.message
                : 'Revisa la ubicación y vuelve a obtenerla.',
          ),
        );
      } else if (_isCurrent(generation) && releaseBusy && state.value != null) {
        state = AsyncData(
          state.value!.copyWith(busy: false, message: state.value!.message),
        );
      }
      return false;
    }
  }

  Future<void> save(int character, String name) async {
    final generation = _generation;
    final current = state.value;
    if (current == null ||
        current.busy ||
        current.operation == null ||
        current.position == null ||
        current.photo == null ||
        current.photoRecoveryBlocked ||
        !_isCurrent(generation)) {
      return;
    }
    final container = ref.container;
    state = AsyncData(current.copyWith(busy: true));
    try {
      if (!await recheckLocation(releaseBusy: true) ||
          !_isCurrent(generation)) {
        return;
      }
      final useCases = await ref.read(findingUseCasesProvider.future);
      if (!_isCurrent(generation)) return;
      if (!identical(state.value?.position, current.position)) {
        state = AsyncData(
          state.value!.copyWith(
            busy: false,
            message:
                'La ubicación cambió. Revisa el hallazgo e inténtalo de nuevo.',
          ),
        );
        return;
      }
      final saved = await useCases.save(
        current.operation!,
        profile,
        character,
        name,
        current.position!,
        current.photo!,
      );
      if (saved) {
        try {
          container.invalidate(findingListProvider(profile));
        } on StateError {
          // The container can be disposed after the write finishes.
        }
      }
      if (_isCurrent(generation)) {
        state = AsyncData(
          state.value!.copyWith(
            busy: false,
            saved: saved,
            message: saved
                ? null
                : 'La sesión cambió. No se guardó el hallazgo.',
          ),
        );
      }
    } catch (_) {
      if (_isCurrent(generation)) {
        state = AsyncData(
          state.value!.copyWith(
            busy: false,
            message: 'No se pudo guardar el hallazgo. Inténtalo de nuevo.',
          ),
        );
      }
    }
  }
}
