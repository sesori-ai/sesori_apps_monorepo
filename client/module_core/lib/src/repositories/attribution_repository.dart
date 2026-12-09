import "package:injectable/injectable.dart";
import "package:meta/meta.dart";

import "../api/attribution_api.dart";
import "../foundation/models/product_analytics/attribution_event.dart";
import "../foundation/platform/attribution_claim_storage.dart";
import "../logging/logging.dart";
import "models/analytics_delivery_result.dart";

const _attributionDeliveryDeadline = Duration(seconds: 10);

@lazySingleton
class AttributionRepository._({
  required final AttributionApi _api,
  required final AttributionClaimStorage _claimStorage,
  required final Duration _deliveryDeadline,
}) {
  final Set<String> _claimedKeys = {};

  new({
    required AttributionApi api,
    required AttributionClaimStorage claimStorage,
  }) : this._(
         api: api,
         claimStorage: claimStorage,
         deliveryDeadline: _attributionDeliveryDeadline,
       );

  @visibleForTesting
  new withDeliveryDeadline({
    required AttributionApi api,
    required AttributionClaimStorage claimStorage,
    required Duration deliveryDeadline,
  }) : this._(api: api, claimStorage: claimStorage, deliveryDeadline: deliveryDeadline);

  bool get isReady => _api.isReady;

  Future<AnalyticsDeliveryResult> logEvent({required AttributionEvent event}) async {
    final claimKey = event.claimKey;
    if (claimKey == null) return await _deliver(event: event);
    if (_claimedKeys.contains(claimKey)) return AnalyticsDeliveryResult.acceptedBySdk;
    if (!_api.isReady) return AnalyticsDeliveryResult.failed;
    try {
      if (await _claimStorage.isClaimed(claimKey: claimKey)) {
        _claimedKeys.add(claimKey);
        return AnalyticsDeliveryResult.acceptedBySdk;
      }
    } on Object catch (error, stackTrace) {
      logw("Failed to read the attribution claim of ${event.name}", error, stackTrace);
      return AnalyticsDeliveryResult.failed;
    }
    // Held in memory while delivering, so a concurrent offer cannot send it
    // twice; persisted only once the SDK took it, so a failed delivery is
    // retried rather than lost.
    if (!_claimedKeys.add(claimKey)) return AnalyticsDeliveryResult.acceptedBySdk;
    final result = await _deliver(event: event);
    switch (result) {
      case AnalyticsDeliveryResult.acceptedBySdk:
        try {
          await _claimStorage.markClaimed(claimKey: claimKey);
        } on Object catch (error, stackTrace) {
          // Delivered: this run stays claimed; a restart may send it again.
          logw("Failed to persist the attribution claim of ${event.name}", error, stackTrace);
        }
      case AnalyticsDeliveryResult.failed || AnalyticsDeliveryResult.deferredUntilPreference:
        _claimedKeys.remove(claimKey);
    }
    return result;
  }

  Future<AnalyticsDeliveryResult> _deliver({required AttributionEvent event}) async {
    try {
      await _api.logEvent(event: event).timeout(_deliveryDeadline);
      return AnalyticsDeliveryResult.acceptedBySdk;
    } on Object catch (error, stackTrace) {
      logw("Failed to report attribution event (${event.name})", error, stackTrace);
      return AnalyticsDeliveryResult.failed;
    }
  }
}
