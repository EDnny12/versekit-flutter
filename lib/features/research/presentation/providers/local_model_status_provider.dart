import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/intelligence/android_composer.dart';
import 'composition_providers.dart';
import 'research_providers.dart';

part 'local_model_status_provider.g.dart';

@Riverpod(keepAlive: true, retry: noRetry)
class LocalModelStatus extends _$LocalModelStatus {
  bool _preparing = false;
  bool get preparing => _preparing;
  int _statusRevision = 0;
  @override
  Future<String> build() async {
    try {
      return await ref.watch(localComposerProvider).status();
    } catch (_) {
      return 'unavailable';
    }
  }

  Future<void> refresh() async {
    if (_preparing) return;
    final revision = ++_statusRevision;
    try {
      final status = await ref.read(localComposerProvider).status();
      if (ref.mounted && !_preparing && revision == _statusRevision) {
        state = AsyncData(status);
      }
    } catch (_) {
      if (ref.mounted && !_preparing && revision == _statusRevision) {
        state = const AsyncData('unavailable');
      }
    }
  }

  Future<void> prepare() async {
    if (_preparing || !{'downloadable', 'failed'}.contains(state.value)) return;
    _preparing = true;
    _statusRevision++;
    final capturedRef = ref;
    state = const AsyncData('checking');
    final composer = capturedRef.read(localComposerProvider);
    final subscription = composer is AndroidComposer
        ? composer.downloadStates.listen((value) {
            if (capturedRef.mounted &&
                (value == 'downloading' ||
                    value == 'failed' ||
                    value == 'available')) {
              state = AsyncData(value);
            }
          }, onError: (_) {})
        : null;
    try {
      final status = await capturedRef.read(localComposerProvider).prepare();
      if (capturedRef.mounted) state = AsyncData(status);
    } catch (_) {
      if (capturedRef.mounted) state = const AsyncData('failed');
    } finally {
      _preparing = false;
      await subscription?.cancel();
    }
  }
}
