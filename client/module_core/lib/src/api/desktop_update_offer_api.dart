import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// The routes through which a Desktop-supervised bridge offers to restart
/// Sesori Desktop into the update it has already verified. Other bridges, and
/// ones that predate the routes, answer each with a bare 404.
@lazySingleton
class DesktopUpdateOfferApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<DesktopUpdateOffer>> getOffer() =>
      _client.get("/desktop-update", fromJson: DesktopUpdateOffer.fromJson, computer: const ConnectedComputer());

  /// Answers 409 when Desktop has no update ready, and 503 when a "now"
  /// request can't reach Desktop.
  Future<ApiResponse<DesktopUpdateOffer>> requestRestart({
    required OnlyComputer computer,
    required DesktopRestartTiming timing,
  }) => _client.post(
    "/desktop-update/restart",
    body: RestartToUpdateRequest(timing: timing),
    fromJson: DesktopUpdateOffer.fromJson,
    computer: computer,
  );

  /// Withdraws a pending "when idle" request.
  Future<ApiResponse<DesktopUpdateOffer>> cancelPendingRestart({required OnlyComputer computer}) =>
      _client.delete("/desktop-update/restart", fromJson: DesktopUpdateOffer.fromJson, computer: computer);
}
