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
    const completeNames = {
      'rick sanchez': 'Rick Sanchez',
      'morty smith': 'Morty Smith',
      'summer smith': 'Summer Smith',
      'beth smith': 'Beth Smith',
      'jerry smith': 'Jerry Smith',
    };
    final names = <String>[];
    final consumed = <int>{};
    for (var i = 0; i + 1 < tokens.length; i++) {
      final name = completeNames['${tokens[i]} ${tokens[i + 1]}'];
      if (name != null) {
        if (names.contains(name)) return null;
        names.add(name);
        consumed.addAll([i, i + 1]);
        i++;
      }
    }
    const entityTokens = {
      'rick',
      'morty',
      'summer',
      'beth',
      'jerry',
      'sanchez',
      'smith',
    };
    if (names.isEmpty ||
        names.length > 2 ||
        tokens.indexed.any(
          (entry) =>
              entityTokens.contains(entry.$2) && !consumed.contains(entry.$1),
        )) {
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
