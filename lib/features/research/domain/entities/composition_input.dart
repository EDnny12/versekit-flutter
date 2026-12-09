import 'character.dart';

/// Constructed only from a successful public catalog response. The original
/// user prompt and private archive membership are never part of the cloud input.
class CompositionInput {
  CompositionInput._(this.intent, this.question, this.facts, this.count);
  final String intent;
  final String question;
  final List<Map<String, String>> facts;
  final int count;

  static CompositionInput? fromPublic(
    String intent,
    List<Character> characters, {
    bool statusQuestion = false,
  }) {
    if ((intent != 'search' && intent != 'compare') ||
        characters.isEmpty ||
        characters.length > 20) {
      return null;
    }
    final selected = characters.take(intent == 'compare' ? 2 : 1).toList();
    if (selected.length != (intent == 'compare' ? 2 : 1)) return null;
    final facts = <Map<String, String>>[];
    for (final character in selected) {
      final name = character.name.trim();
      // Catalog text remains untrusted. Only short, plain names and a fixed
      // status enum are used; arbitrary text cannot become model instructions.
      if (name.length > 60 || !RegExp(r"^[A-Za-z0-9 .'-]+$").hasMatch(name)) {
        return null;
      }
      final status = character.status.toLowerCase();
      if (!const {'alive', 'dead', 'unknown'}.contains(status)) return null;
      facts.add({'name': name, 'status': status});
    }
    final question = intent == 'compare'
        ? 'Compara a ${facts[0]['name']} y ${facts[1]['name']} del catálogo público.'
        : statusQuestion
        ? 'Explica brevemente el estado confirmado de ${facts[0]['name']} en el catálogo público.'
        : 'Busca personajes del catálogo público como ${facts[0]['name']}.';
    return CompositionInput._(intent, question, facts, characters.length);
  }
}
