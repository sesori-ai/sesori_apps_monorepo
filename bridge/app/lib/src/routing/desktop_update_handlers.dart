import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/control_channel_client.dart";
import "../services/desktop_update_restart_service.dart";
import "request_handler.dart";

/// Handles `GET /desktop-update`: what this Desktop-supervised bridge offers
/// about Desktop's ready update. Registered only in supervised mode, so other
/// bridges answer 404.
class GetDesktopUpdateHandler({required final DesktopUpdateRestartService _service})
    extends GetRequestHandler<DesktopUpdateOffer> {
  this : super(path: "/desktop-update");

  @override
  Future<DesktopUpdateOffer> handle({required RelayRequest request}) async => _service.currentOffer;
}

/// Handles `POST /desktop-update/restart`: restarts Desktop into its ready
/// update now or once idle. Answers 409 without a ready update and 503 when a
/// "now" request can't reach Desktop.
class RestartDesktopToUpdateHandler({required final DesktopUpdateRestartService _service})
    extends BodyRequestHandler<RestartToUpdateRequest, DesktopUpdateOffer> {
  this : super(method: HttpMethod.post, path: "/desktop-update/restart", fromJson: RestartToUpdateRequest.fromJson);

  @override
  Future<DesktopUpdateOffer> handle({required RelayRequest request, required RestartToUpdateRequest body}) async {
    try {
      return await _service.requestRestart(timing: body.timing);
    } on DesktopUpdateNotReadyException {
      throw buildErrorResponse(request: request, status: 409, message: "no Desktop update is ready");
    } on ControlChannelNotConnectedException catch (error, stackTrace) {
      Log.w("POST ${request.path}: Sesori Desktop is not reachable", error, stackTrace);
      throw buildErrorResponse(request: request, status: 503, message: "Sesori Desktop is not reachable");
    }
  }
}

/// Handles `DELETE /desktop-update/restart`: cancels a pending "when idle"
/// restart and returns the resulting offer.
class CancelDesktopRestartHandler({required final DesktopUpdateRestartService _service}) extends RequestHandlerBase {
  this : super(method: HttpMethod.delete, path: "/desktop-update/restart");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async => buildOkJsonResponse(request: request, body: _service.cancelPendingRestart());
}
