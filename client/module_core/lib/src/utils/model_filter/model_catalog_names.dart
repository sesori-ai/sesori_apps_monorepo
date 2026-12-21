import "package:sesori_shared/sesori_shared.dart";

/// Looks up what a harness's catalog calls its models.
extension ModelCatalogNames on List<ProviderInfo> {
  /// The catalog's display name for [model], or null when it does not list it.
  String? nameOf({required AgentModel model}) {
    for (final provider in this) {
      if (provider.id != model.providerID) continue;
      if (provider.models[model.modelID] case final listed?) return listed.name;
    }
    return null;
  }
}
