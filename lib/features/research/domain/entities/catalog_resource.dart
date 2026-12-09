sealed class CatalogResource {
  const CatalogResource(this.id, this.name);
  final int id;
  final String name;
}

class EpisodeResource extends CatalogResource {
  const EpisodeResource(super.id, super.name, this.episode, this.airDate);
  final String episode, airDate;
}

class LocationResource extends CatalogResource {
  const LocationResource(super.id, super.name, this.type, this.dimension);
  final String type, dimension;
}

class ResourcePage {
  const ResourcePage(this.items, this.hasNext);
  final List<CatalogResource> items;
  final bool hasNext;
}
