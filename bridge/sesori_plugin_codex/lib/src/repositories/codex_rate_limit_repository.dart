import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/codex_app_server_api.dart";
import "../codex_app_server_client.dart";
import "mappers/codex_weekly_allowance_mapper.dart";

/// The login's plan rate limits, read over the current transport.
class CodexRateLimitRepository({
  required final CodexAppServerApi _appServerApi,
  required final CodexWeeklyAllowanceMapper _mapper,
}) {
  /// Null when the login has no weekly window, including logins without a
  /// ChatGPT plan, for which Codex answers with an error. Its errors carry no
  /// code that tells that apart from a real failure, so each one is logged in
  /// full; other failures reach the caller.
  Future<PluginWeeklyAllowance?> readWeeklyAllowance() async {
    try {
      final readStartedAt = DateTime.now().toUtc();
      return _mapper.fromReadResponse(response: await _appServerApi.readRateLimits(), readStartedAt: readStartedAt);
    } on CodexRpcException catch (error, stackTrace) {
      Log.w("[codex] rate limits unavailable", error, stackTrace);
      return null;
    }
  }
}
