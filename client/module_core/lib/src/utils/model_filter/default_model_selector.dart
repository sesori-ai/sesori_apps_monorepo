import "package:sesori_shared/sesori_shared.dart";

/// Pure helper that selects a single representative [ProviderModel] from a
/// family or from a whole provider's [ProviderInfo.models] map.
///
/// When a plugin publishes a trustworthy [ProviderInfo.defaultModelID]
/// (and that model is available), [pickFromProvider] uses it. Plugins that
/// do not trust their backend default — OpenCode v1, whose per-provider API
/// default is frequently stale — omit the field so the selector falls through
/// to the date-based ranking below.
///
/// Absent a published default, ranking uses only signals already present in
/// the upstream data, so the same logic works for every provider without
/// per-provider knowledge:
///
/// 1. The model with the most recent [ProviderModel.releaseDate]. Models
///    without a release date sort last.
/// 2. On a tie (including two models without a date), the one listed first.
///    Plugins list their catalog strongest and newest first, and backends
///    such as Codex report no release dates, so catalog order is the only
///    signal left. Callers pass candidates in catalog order.
///
/// The "(latest)" marker in a model name is intentionally ignored as a
/// ranking signal. Providers may label an older model as "latest" (e.g.
/// `Claude Sonnet 4.5 (latest)` vs. a newer `Claude Sonnet 4.8`), so the
/// release date is a more reliable signal for picking the current default.
///
/// There is intentionally no "newer than X months" cutoff. Deprecated
/// models are already filtered out by [ProviderModel.isAvailable] in
/// `bridge/sesori_plugin_opencode/lib/src/provider_mapper.dart`, and a
/// hard cutoff can hide new models whose metadata is missing or stale.
class const DefaultModelSelector() {
  /// Selects the default model for a single family of [ProviderModel]s.
  ///
  /// Returns `null` only if [group] is empty.
  ProviderModel? pickFromFamily({required Iterable<ProviderModel> group}) {
    final list = group.where((m) => m.isAvailable).toList();
    if (list.isEmpty) return null;
    return _bestModel(list);
  }

  /// Selects a single default model across an entire provider.
  ///
  /// Prefer [defaultModelID] when it resolves to an available model. Otherwise
  /// groups [models] by family, picks the best model per family using
  /// [pickFromFamily], then returns the best of those representatives
  /// using the same ranking (newest release date, then catalog order).
  ///
  /// Returns `null` if [models] contains no available models.
  ProviderModel? pickFromProvider({
    required Map<String, ProviderModel> models,
    required String? defaultModelID,
  }) {
    if (defaultModelID != null) {
      final preferred = models[defaultModelID];
      if (preferred != null && preferred.isAvailable) return preferred;
    }

    // 1. Group by family, pick the best per family.
    final byFamily = <String, List<ProviderModel>>{};
    for (final m in models.values) {
      if (!m.isAvailable) continue;
      final family = m.family ?? m.id;
      (byFamily[family] ??= []).add(m);
    }
    if (byFamily.isEmpty) return null;

    // 2. Pick the best representative across all families using the same
    //    ranking as `pickFromFamily`. This avoids defaulting to an
    //    arbitrary alphabetically-first family when a newer model exists
    //    in another family.
    final representatives = byFamily.values
        .map((group) => pickFromFamily(group: group))
        .whereType<ProviderModel>()
        .toList();
    if (representatives.isEmpty) return null;
    return _bestModel(representatives);
  }

  /// Returns the best model from [candidates] using the standard ranking:
  /// newest release date, then the earliest in [candidates].
  ///
  /// [candidates] must be non-empty and contain only available models.
  ProviderModel _bestModel(List<ProviderModel> candidates) {
    assert(candidates.isNotEmpty, "_bestModel requires non-empty candidates");

    // A single pass that replaces the best only on a strictly newer date keeps
    // the earlier candidate on every tie, which a `List.sort` (not stable)
    // would not guarantee.
    var best = candidates.first;
    for (final candidate in candidates.skip(1)) {
      if (_isNewer(candidate: candidate, than: best)) best = candidate;
    }
    return best;
  }

  /// Whether [candidate] was released after [than]. A model without a release
  /// date is never newer, and every dated model is newer than an undated one.
  bool _isNewer({required ProviderModel candidate, required ProviderModel than}) {
    final candidateDate = candidate.releaseDate;
    if (candidateDate == null) return false;
    final thanDate = than.releaseDate;
    return thanDate == null || candidateDate.isAfter(thanDate);
  }
}
