/// Conservative outbound guard: formatted identifiers count across punctuation.
/// The catalog's well-known C-137 designation is the sole numeric exception.
bool containsPrivateIdentifier(String value) {
  final classified = value
      .toLowerCase()
      .replaceAll(RegExp(r'\p{M}', unicode: true), '')
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');
  if (RegExp(
    r'\b(telefono|celular|perfil|nota|notas|usuario|direccion|correo)\b',
  ).hasMatch(classified)) {
    return true;
  }
  final withoutDesignation = value.replaceAll(
    RegExp(r'\bc[ -]?137\b', caseSensitive: false),
    'c',
  );
  return RegExp(r'\d').allMatches(withoutDesignation).length >= 2 ||
      RegExp(
        r'^\s*(?:(?:busca|buscar|muestrame)\s+(?:a\s+)?)?\d[\d .-]*[?.!]*\s*$',
        caseSensitive: false,
      ).hasMatch(withoutDesignation) ||
      RegExp(r'[@_/\\]').hasMatch(value);
}

bool validPublicCatalogQuery(String value) {
  final query = value.trim();
  if (query.isEmpty) return true;
  final normalized = query
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');
  return query.length <= 60 &&
      RegExp(r"^[\p{L}\p{M}0-9 .'-]+$", unicode: true).hasMatch(query) &&
      RegExp(r'\p{L}', unicode: true).hasMatch(query) &&
      !containsPrivateIdentifier(query) &&
      !RegExp(
        r'\b(mi|mis|telefono|celular|perfil|nota|notas|usuario|direccion|correo)\b',
        caseSensitive: false,
      ).hasMatch(normalized);
}
