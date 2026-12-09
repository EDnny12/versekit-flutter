import 'dart:typed_data';

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/composition_providers.dart';
import '../providers/portrait_provider.dart';
import '../providers/research_providers.dart';

final _cachedPortraitBytesProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>((ref, url) async {
      try {
        final cached = await CachedNetworkImageProvider.defaultCacheManager
            .getFileFromCache(url);
        return await cached?.file.readAsBytes();
      } catch (_) {
        return null;
      }
    });

class CharacterPortrait extends ConsumerWidget {
  const CharacterPortrait({
    super.key,
    required this.characterId,
    required this.width,
    required this.height,
  });
  final int characterId;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(
      researchControllerProvider.select((state) {
        final value = state.value;
        final dossier = value?.saved
            .where((d) => d.character.id == characterId)
            .firstOrNull;
        return (
          profile: value?.profile?.id,
          savedAt: dossier?.savedAt,
          generation: dossier?.generation,
        );
      }),
    );
    final bytes =
        identity.generation != null &&
            identity.profile != null &&
            identity.savedAt != null
        ? ref
              .watch(
                portraitProvider((
                  profile: identity.profile!,
                  character: characterId,
                  savedAt: identity.savedAt!,
                  generation: identity.generation!,
                )),
              )
              .value
        : null;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final logicalWidth = width.isFinite
        ? width
        : MediaQuery.sizeOf(context).width;
    final decodeWidth = (logicalWidth * dpr).ceil().clamp(1, 1024);
    final decodeHeight = (height * dpr).ceil().clamp(1, 1024);
    Widget placeholder() => SizedBox(
      width: width,
      height: height,
      child: const ColoredBox(
        color: Color(0xff162431),
        child: Icon(Icons.person_outline),
      ),
    );
    Widget image(Uint8List data) => Image.memory(
      data,
      width: width,
      height: height,
      fit: BoxFit.cover,
      cacheWidth: decodeWidth,
      cacheHeight: decodeHeight,
      errorBuilder: (_, _, _) => placeholder(),
    );
    if (bytes != null) return image(bytes);
    if (characterId <= 0) return placeholder();
    final url = Uri.https(
      'rickandmortyapi.com',
      '/api/character/avatar/$characterId.jpeg',
    ).toString();
    if (ref.watch(publicConnectionProvider) == ConnectivityState.offline) {
      final cached = ref.watch(_cachedPortraitBytesProvider(url)).value;
      return cached == null ? placeholder() : image(cached);
    }
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      memCacheWidth: decodeWidth,
      memCacheHeight: decodeHeight,
      placeholder: (_, _) => placeholder(),
      errorBuilder: (_, _, _) => placeholder(),
    );
  }
}
