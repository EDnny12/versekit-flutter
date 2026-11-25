import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/intelligence/android_composer.dart';
import 'composition_providers.dart';
import 'research_providers.dart';

part 'local_model_status_provider.g.dart';

@Riverpod(retry: noRetry)
class LocalModelStatus extends _$LocalModelStatus {
  @override
  Future<String> build() async {
    try {
      return await ref.watch(localComposerProvider).status();
    } catch (_) {
      return 'unavailable';
    }
  }

  Future<void> prepare() async {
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
      await subscription?.cancel();
    }
  }
}
