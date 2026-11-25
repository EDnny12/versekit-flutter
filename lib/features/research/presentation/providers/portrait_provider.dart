import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/repositories/portrait_repository.dart';
import 'composition_providers.dart';
import 'research_providers.dart';

part 'portrait_provider.g.dart';

typedef PortraitKey = ({
  int profile,
  int character,
  String savedAt,
  int generation,
});

@riverpod
Future<Uint8List?> portrait(Ref ref, PortraitKey key) async {
  final repository = await ref.watch(localRepositoryProvider.future);
  if (repository is! PortraitRepository) return null;
  return (repository as PortraitRepository).portrait(
    key.profile,
    key.character,
    key.generation,
  );
}

@Riverpod(keepAlive: true)
Future<bool> Function(PortraitKey) portraitDownloads(Ref ref) => (key) async {
  try {
    if (await ref.read(knownOfflineProvider)() || !ref.mounted) return false;
    final repository = await ref.read(localRepositoryProvider.future);
    if (repository is! PortraitRepository || !ref.mounted) return false;
    final saved = await (repository as PortraitRepository).downloadPortrait(
      key.profile,
      key.character,
      key.generation,
    );
    if (saved && ref.mounted) {
      ref.invalidate(portraitProvider(key));
      if (ref.read(researchControllerProvider).value?.profile?.id ==
          key.profile) {
        ref
            .read(researchControllerProvider.notifier)
            .markPortraitReady(
              key.profile,
              key.character,
              key.savedAt,
              key.generation,
            );
      }
    }
    return saved;
  } catch (_) {
    // Portraits are optional; saved text remains usable.
    return false;
  }
};
