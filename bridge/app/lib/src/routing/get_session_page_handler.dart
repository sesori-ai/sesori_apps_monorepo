import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/session_page_cursor.dart";
import "../repositories/scheduled_task_repository.dart";
import "../repositories/session_repository.dart";
import "../services/session_view_service.dart";
import "request_handler.dart";

/// Handles `POST /sessions/page` — one page of root sessions across the
/// visible projects, newest first (pinned sessions first when the request
/// asks for it), with the counts behind each chip.
///
/// An unknown or hidden project lists nothing rather than answering 404, so a
/// 404 from this route always means a bridge that predates it.
class GetSessionPageHandler({
  required final SessionRepository _sessionRepository,
  required final ScheduledTaskRepository _scheduledTasks,
  required final SessionViewService _sessionViews,
}) extends BodyRequestHandler<SessionPageRequest, SessionPageResponse> {
  static const int maxLimit = 1000;

  this
    : super(
        method: HttpMethod.post,
        path: "/sessions/page",
        fromJson: SessionPageRequest.fromJson,
      );

  @override
  Future<SessionPageResponse> handle({
    required RelayRequest request,
    required SessionPageRequest body,
  }) async {
    if (body.limit < 0 || body.limit > maxLimit) {
      throw buildErrorResponse(request: request, status: 400, message: "limit must be between 0 and $maxLimit");
    }
    if (body.projectId case final projectId?) {
      requireNonEmpty(request: request, value: projectId, label: "project id");
    }
    if (body.query case final query? when searchWords(query: query).isEmpty) {
      throw buildErrorResponse(request: request, status: 400, message: "blank query");
    }
    final cursor = switch (body.cursor) {
      null => null,
      final encoded =>
        SessionPageCursor.tryParse(encoded: encoded) ??
            (throw buildErrorResponse(request: request, status: 400, message: "invalid cursor")),
    };

    final page = await _sessionRepository.getSessionPage(
      mode: body.mode,
      pinnedFirst: body.pinnedFirst,
      projectId: body.projectId,
      query: body.query,
      filter: body.filter,
      cursor: cursor,
      limit: body.limit,
      recurringTaskIds: await _scheduledTasks.recurringTaskIds(),
    );
    return SessionPageResponse(
      items: await _sessionViews.enrichMany(sessions: page.items),
      nextCursor: page.nextCursor?.encode(),
      counts: page.counts,
    );
  }
}
