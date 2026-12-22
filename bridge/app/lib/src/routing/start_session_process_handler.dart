import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show Log, PluginRefusalException, PluginSessionUnrestorableException;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/session_repository.dart";
import "../server/services/left_behind_process_service.dart";
import "request_handler.dart";

/// Handles `POST /session/process/start` — starts an idle session's harness
/// process without running a turn, so reads that need a live session, such
/// as its MCP servers, answer.
class StartSessionProcessHandler({
  required final SessionRepository _sessionRepository,
  required final LeftBehindProcessService _leftBehindProcesses,
}) extends BodyRequestHandler<SessionIdRequest, StartSessionProcessResponse> {
  this : super(method: HttpMethod.post, path: "/session/process/start", fromJson: SessionIdRequest.fromJson);

  @override
  Future<StartSessionProcessResponse> handle({required RelayRequest request, required SessionIdRequest body}) async {
    requireNonEmpty(request: request, value: body.sessionId, label: "session id");
    try {
      final session = await _sessionRepository.getStoredSession(sessionId: body.sessionId);
      if (session != null) {
        await _leftBehindProcesses.requireEnded(
          pluginId: session.pluginId,
          directory: session.worktreePath ?? session.directory,
        );
      }
      await _sessionRepository.startSessionProcess(sessionId: body.sessionId);
      return const StartSessionProcessResponse.started();
    } on PluginRefusalException catch (error, stackTrace) {
      Log.w("Session ${body.sessionId} cannot start its harness process", error, stackTrace);
      return StartSessionProcessResponse.refused(message: error.userFacingReason);
    } on PluginSessionUnrestorableException catch (error, stackTrace) {
      // The response carries only the plugin's reason for the user; the log
      // keeps the cause and any local detail, such as a missing folder's path.
      Log.w("Could not start the harness process of session ${body.sessionId}", error, stackTrace);
      return StartSessionProcessResponse.refused(message: error.message);
    }
  }
}
