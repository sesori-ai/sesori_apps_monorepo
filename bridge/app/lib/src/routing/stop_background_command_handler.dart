import "package:sesori_shared/sesori_shared.dart";

import "../repositories/session_repository.dart";
import "request_handler.dart";

/// Handles `POST /session/background-command/stop` — stops one background
/// command of a root session and leaves its turn and other background work
/// alone. A command that already ended answers stopped; a harness refusal
/// answers with the plugin's sentence for the user.
class StopBackgroundCommandHandler({required final SessionRepository _sessionRepository})
    extends BodyRequestHandler<StopBackgroundCommandRequest, StopBackgroundCommandResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/session/background-command/stop",
        fromJson: StopBackgroundCommandRequest.fromJson,
      );

  @override
  Future<StopBackgroundCommandResponse> handle({
    required RelayRequest request,
    required StopBackgroundCommandRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.sessionId, label: "session id");
    requireNonEmpty(request: request, value: body.commandId, label: "command id");
    return await _sessionRepository.stopBackgroundCommand(sessionId: body.sessionId, commandId: body.commandId);
  }
}
