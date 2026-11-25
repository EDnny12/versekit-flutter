import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/character.dart';
import '../providers/composition_providers.dart';
import '../providers/portrait_provider.dart';
import '../providers/research_providers.dart';

class CharacterPortrait extends ConsumerWidget {
  const CharacterPortrait({
    super.key,
    required this.character,
    required this.width,
    required this.height,
  });
  final Character character;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(
      researchControllerProvider.select((state) {
        final value = state.value;
        final dossier = value?.saved
            .where((d) => d.character.id == character.id)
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
                  character: character.id,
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
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: BoxFit.cover,
        cacheWidth: decodeWidth,
        cacheHeight: decodeHeight,
        errorBuilder: (_, _, _) => placeholder(),
      );
    }
    if (ref.watch(publicConnectionProvider) == ConnectivityState.offline) {
      return placeholder();
    }
    if (character.id <= 0) {
      return placeholder();
    }
    return CachedNetworkImage(
      imageUrl: Uri.https(
        'rickandmortyapi.com',
        '/api/character/avatar/${character.id}.jpeg',
      ).toString(),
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
