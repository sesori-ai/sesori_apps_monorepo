import "package:sesori_shared/sesori_shared.dart";

import "../services/host_update_service.dart";
import "request_handler.dart";

/// Handles `GET /host-update`: where a client-started update check of this
/// computer stands. Bridges older than it answer 404.
class GetHostUpdateHandler({required final HostUpdateService _service}) extends GetRequestHandler<HostUpdateStatus> {
  this : super(path: "/host-update");

  @override
  Future<HostUpdateStatus> handle({required RelayRequest request}) => _service.currentStatus();
}

/// Handles `POST /host-update/check`: starts a check, or joins the one
/// running, and answers 202 with no body. A cached answer can finish before
/// this response arrives, so clients take the status only from
/// `hostUpdate.changed` and `GET /host-update`.
class CheckHostUpdateHandler({required final HostUpdateService _service}) extends RequestHandlerBase {
  this : super(method: HttpMethod.post, path: "/host-update/check");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    _service.startCheck();
    return RelayResponse(id: request.id, status: 202, headers: {}, body: null);
  }
}

/// Handles `POST /host-update/restart`: restarts a command-line bridge that
/// systemd brings back into its installed update. Answers 202 before the
/// bridge exits, and 409 where it can't restart.
class RestartHostUpdateHandler({required final HostUpdateService _service}) extends RequestHandlerBase {
  this : super(method: HttpMethod.post, path: "/host-update/restart");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async => RelayResponse(id: request.id, status: await _service.restart() ? 202 : 409, headers: {}, body: null);
}
