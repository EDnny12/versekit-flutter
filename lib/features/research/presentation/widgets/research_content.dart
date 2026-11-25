import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/ios_header.dart';

import '../../domain/entities/character.dart';
import '../../domain/entities/research_models.dart';

Widget researchFrame(
  BuildContext context,
  String eyebrow,
  String title,
  List<Widget> children,
) => ListView(
  padding: iosScrollPadding(context, const EdgeInsets.fromLTRB(20, 24, 20, 32)),
  children: [
    Text(
      eyebrow.toUpperCase(),
      style: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        letterSpacing: 2,
        fontWeight: FontWeight.bold,
        fontSize: 11,
      ),
    ),
    const SizedBox(height: 8),
    Text(
      title,
      style: Theme.of(context).textTheme.headlineMedium
          ?.copyWith(fontWeight: FontWeight.bold),
    ),
    const SizedBox(height: 22),
    ...children,
  ],
);
Widget researchEmpty(
  BuildContext context,
  String title,
  String message,
  String action,
  VoidCallback onTap,
) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 30),
  child: Column(
    children: [
      const Icon(Icons.radar, size: 40),
      const SizedBox(height: 12),
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 14),
      TextButton(onPressed: onTap, child: Text(action)),
    ],
  ),
);
Widget characterTile(
  BuildContext context,
  Character c,
  List<Dossier> saved,
  void Function(Character) onOpen,
) => Card(
  child: ListTile(
    contentPadding: const EdgeInsets.all(10),
    leading: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        c.image,
        width: 58,
        height: 58,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox(
          width: 58,
          height: 58,
          child: Icon(Icons.person_outline),
        ),
      ),
    ),
    title: Text(c.name),
    subtitle: Text('${c.status} · ${c.species}'),
    trailing: Icon(
      saved.any((e) => e.character.id == c.id)
          ? Icons.bookmark
          : Icons.chevron_right,
    ),
    onTap: () => onOpen(c),
  ),
);
