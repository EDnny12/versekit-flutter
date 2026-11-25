import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/character.dart';
import '../../domain/entities/research_models.dart';
import '../providers/research_providers.dart';
import '../widgets/research_content.dart';
import 'detail_screen.dart';

class RelatedCharactersScreen extends ConsumerStatefulWidget {
  const RelatedCharactersScreen({
    super.key,
    required this.name,
    required this.profileId,
  });
  final String name;
  final int profileId;

  @override
  ConsumerState<RelatedCharactersScreen> createState() =>
      _RelatedCharactersScreenState();
}

class _RelatedCharactersScreenState
    extends ConsumerState<RelatedCharactersScreen> {
  late Future<CatalogPage?> result;
  late final int epoch;
  @override
  void initState() {
    super.initState();
    epoch = ref.read(researchControllerProvider.notifier).effectEpoch;
    result = _search();
  }

  Future<CatalogPage?> _search() async {
    try {
      final response = await ref
          .read(searchCatalogUseCaseProvider)
          .execute(widget.name, '', 1);
      return response.fold<CatalogPage?>((_) => null, (page) => page);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(researchControllerProvider).value;
    if (state?.profile?.id != widget.profileId ||
        !ref
            .read(researchControllerProvider.notifier)
            .effectsAllowed(epoch, widget.profileId)) {
      return const Scaffold(
        body: Center(child: Text('Este espacio ya no está activo.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text('Explorar ${widget.name}')),
      body: FutureBuilder<CatalogPage?>(
        future: result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final page = snapshot.data;
          if (page == null) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => result = _search()),
                child: const Text('No se pudo buscar. Reintentar'),
              ),
            );
          }
          if (page.characters.isEmpty) {
            return const Center(child: Text('No hay coincidencias.'));
          }
          return ListView(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Coincidencias del catálogo público; compartir nombre no implica parentesco.',
                ),
              ),
              for (final Character character in page.characters)
                characterTile(context, character, state?.saved ?? const [], (
                  c,
                ) {
                  if (ref.read(researchControllerProvider).value?.profile?.id !=
                      widget.profileId) {
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DetailScreen(
                        character: c,
                        profileId: widget.profileId,
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
