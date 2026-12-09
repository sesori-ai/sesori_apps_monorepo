import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /inbox/page/reject`: the user rejects a whole question page,
/// with an optional note, instead of answering it. Like `/question/reject`
/// for an agent's page, no answers are applied; the first settle wins.
class RejectInboxPageHandler({required final InboxService _inbox})
    extends BodyRequestHandler<RejectInboxPageRequest, PageSubmitResult> {
  this
    : super(
        method: HttpMethod.post,
        path: "/inbox/page/reject",
        fromJson: RejectInboxPageRequest.fromJson,
      );

  @override
  Future<PageSubmitResult> handle({
    required RelayRequest request,
    required RejectInboxPageRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.pageId, label: "page id");
    final PageSubmitResult? result;
    try {
      result = await _inbox.rejectPage(pageId: body.pageId, note: body.note);
    } on InboxRefusedException catch (error) {
      if (error.reason != InboxRefusal.noteTooLong) rethrow;
      throw buildErrorResponse(
        request: request,
        status: 400,
        message: "note is longer than ${InboxService.maxRejectNoteLength} characters.",
      );
    }
    return switch (result) {
      final result? => result,
      null => throw buildErrorResponse(request: request, status: 404, message: "Page not found."),
    };
  }
}
