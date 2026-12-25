import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginTurnUsage;
import "package:sesori_shared/sesori_shared.dart" show Harness;

import "../api/models/product_analytics_preference_response.dart";
import "../api/models/record_harness_turn_usage_request.dart";
import "../api/sesori_server_api.dart";
import "../foundation/abortable_request.dart";
import "mappers/product_analytics_mapper.dart";

/// The account's product analytics choice and the events the bridge records.
///
/// A value neither side should produce is only logged, never reported from the
/// user's computer: with an unknown preference nobody knows whether analytics
/// is allowed. CI catches both cases instead.
class ProductAnalyticsRepository({
  required final SesoriServerApi _api,
  required final PlatformOs _platform,
}) {
  final AbortSignal _abortSignal = AbortSignal();

  /// Whether the account [accessToken] belongs to allows product analytics now.
  Future<bool> isAllowed({required String accessToken}) async {
    final response = await _api.getProductAnalyticsPreference(accessToken: accessToken, abortSignal: _abortSignal);
    switch (response.preference) {
      case ProductAnalyticsPreference.enabled:
        return true;
      case ProductAnalyticsPreference.disabled:
        return false;
      case ProductAnalyticsPreference.unknown:
        Log.e("[analytics] unknown product analytics preference; sending nothing");
        return false;
    }
  }

  Future<void> recordTurnUsage({
    required String pluginId,
    required PluginTurnUsage usage,
    required DateTime endedAt,
    required String appVersion,
    required String accessToken,
  }) async {
    final harness = Harness.values.asNameMap()[pluginId];
    if (harness == null) {
      Log.e("[analytics] unknown harness plugin $pluginId; its turns are not counted");
      return;
    }
    final analyticsHarness = harness.toProductAnalytics();
    if (analyticsHarness == null) return;
    await _api.recordProductEvent(
      request: RecordHarnessTurnUsageRequest(
        platform: _platform.toProductAnalytics(),
        appVersion: appVersion,
        occurredAtMicros: endedAt.microsecondsSinceEpoch,
        params: usage.toProductAnalytics(harness: analyticsHarness),
      ),
      accessToken: accessToken,
      abortSignal: _abortSignal,
    );
  }

  /// Aborts the calls in flight and refuses later ones.
  void dispose() => _abortSignal.abort();
}
