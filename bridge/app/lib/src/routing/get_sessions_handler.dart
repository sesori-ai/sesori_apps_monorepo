import "package:sesori_shared/sesori_shared.dart";

import "../repositories/hidden_session_repository.dart";
import "../repositories/session_repository.dart";
import "../services/session_view_service.dart";
import "request_handler.dart";

/// Handles `GET /sessions` — returns sessions for a given project.
///
/// Reads the durable catalog and applies bridge-owned enrichment. Sessions
/// the bridge runs for itself are left out.
class GetSessionsHandler({
  required final SessionRepository _sessionRepository,
  required final SessionViewService _sessionViews,
  required final HiddenSessionRepository _hidden,
}) extends BodyRequestHandler<SessionListRequest, SessionListResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/sessions",
        fromJson: SessionListRequest.fromJson,
      );

  @override
  Future<SessionListResponse> handle({
    required RelayRequest request,
    required SessionListRequest body,
  }) async {
    final projectId = requireNonEmpty(request: request, value: body.projectId, label: "project id");

    return SessionListResponse(
      items: await _sessionViews.enrichMany(
        sessions: [
          for (final session in await _sessionRepository.getSessionsForProject(
            projectId: projectId,
            start: body.start,
            limit: body.limit,
          ))
            if (!_hidden.isHidden(sessionId: session.id)) session,
        ],
      ),
    );
  }
}
