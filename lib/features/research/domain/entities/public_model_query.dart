import 'character.dart';
import 'composition_plan.dart';
import 'public_catalog_safety.dart';

/// Only allowlisted words and canonical public entities can reach the model.
class PublicModelQuery {
  const PublicModelQuery._(this.text, this.names);
  final String text;
  final List<String> names;

  static PublicModelQuery? project(String input) {
    if (input.length > 120 || containsPrivateIdentifier(input)) return null;
    var text = input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u');
    if (!RegExp(r'\bcatalogo publico\b').hasMatch(text)) return null;
    text = text.replaceAll(RegExp(r'[¿?¡!,.:]'), ' ');
    final tokens = text
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    const vocabulary = {
      'en',
      'el',
      'del',
      'de',
      'la',
      'los',
      'las',
      'catalogo',
      'publico',
      'que',
      'cuales',
      'diferencias',
      'diferencia',
      'hay',
      'entre',
      'y',
      'con',
      'como',
      'son',
      'es',
      'ver',
      'muestra',
      'muestrame',
      'busca',
      'buscar',
      'compara',
      'comparar',
      'personaje',
      'personajes',
      'a',
      'rick',
      'morty',
      'summer',
      'beth',
      'jerry',
      'sanchez',
      'smith',
    };
    if (tokens.any((token) => !vocabulary.contains(token))) return null;
    const aliases = {
      'rick': 'Rick Sanchez',
      'morty': 'Morty Smith',
      'summer': 'Summer Smith',
      'beth': 'Beth Smith',
      'jerry': 'Jerry Smith',
    };
    final names = <String>[];
    for (final token in tokens) {
      final name = aliases[token];
      if (name != null && !names.contains(name)) names.add(name);
    }
    if (names.isEmpty || names.length > 2) return null;
    // Surnames may only accompany the matching given name.
    if (tokens.contains('sanchez') && !names.contains('Rick Sanchez') ||
        tokens.contains('smith') && !names.any((n) => n.endsWith(' Smith'))) {
      return null;
    }
    return PublicModelQuery._(tokens.join(' '), List.unmodifiable(names));
  }
}

class PublicModelResult {
  const PublicModelResult(this.characters, this.plan);
  final List<Character> characters;
  final CompositionPlan plan;
}
