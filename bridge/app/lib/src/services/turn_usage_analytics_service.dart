import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginTurnUsage;

import "../auth/token_refresher.dart";
import "../foundation/abortable_request.dart";
import "../repositories/product_analytics_repository.dart";

/// Counts the tokens of each ended turn, when this build may and the account
/// allows it at that moment.
///
/// A count that can't be sent right away is dropped for good: nothing is
/// queued, retried or remembered between turns, so a count dropped while
/// analytics was off can't be sent later.
class TurnUsageAnalyticsService({
  /// Whether the release jobs stamped this build as a stable release.
  required final bool _stableRelease,

  /// Whether this is an install Sesori ships: the managed one, or the one
  /// inside the desktop app.
  required final bool _officialInstall,
  required final String _appVersion,
  required final TokenRefresher _tokenRefresher,
  required final ProductAnalyticsRepository _repository,
}) {
  final AbortSignal _abortSignal = AbortSignal();

  /// Never throws, so a caller need not wait for it.
  Future<void> record({
    required String pluginId,
    required PluginTurnUsage usage,
    required DateTime endedAt,
  }) async {
    if (!_stableRelease || !_officialInstall || !_isReleaseVersion(_appVersion)) return;
    try {
      final accessToken = await _tokenRefresher.getAccessToken();
      if (!await _repository.isAllowed(accessToken: accessToken, abortSignal: _abortSignal)) return;
      await _repository.recordTurnUsage(
        pluginId: pluginId,
        usage: usage,
        endedAt: endedAt,
        appVersion: _appVersion,
        accessToken: accessToken,
        abortSignal: _abortSignal,
      );
    } on Object catch (error, stackTrace) {
      if (_abortSignal.isAborted) return;
      Log.w("[analytics] turn usage not sent", error, stackTrace);
    }
  }

  /// Aborts the calls in flight and drops their counts.
  void dispose() => _abortSignal.abort();
}

/// Internal builds carry a pre-release suffix.
bool _isReleaseVersion(String version) => RegExp(r"^\d+\.\d+\.\d+$").hasMatch(version);
