enum CharacterSource {
  savedArchive,
  publicCatalog;

  String get label => switch (this) {
    CharacterSource.savedArchive => 'Expediente guardado',
    CharacterSource.publicCatalog => 'Catálogo público',
  };
}
