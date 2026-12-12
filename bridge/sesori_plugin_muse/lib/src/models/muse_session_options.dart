class const MuseCatalogOption({
  required final String value,
  required final String name,
  required final String? description,
});

class MuseSessionConfigSnapshot({
  required final String? modelConfigId,
  required List<MuseCatalogOption> models,
  required final String? currentModelValue,
  required final String? thoughtLevelConfigId,
  required List<MuseCatalogOption> thoughtLevels,
  required final String? currentThoughtLevelValue,
}) {
  final List<MuseCatalogOption> models = List.unmodifiable(models);
  final List<MuseCatalogOption> thoughtLevels = List.unmodifiable(thoughtLevels);
}

/// The ACP config options Muse sessions carry, by their ACP category.
enum MuseConfigOptionKind({required final String category}) {
  model(category: "model"),
  thoughtLevel(category: "thought_level"),
}
