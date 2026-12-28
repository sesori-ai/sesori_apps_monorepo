import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /inbox/page/return`: the user sends a question page back to
/// refine, or with some of its answers, and gets it back later. A page changed
/// since they loaded it, or sent back already, is refused.
class ReturnInboxPageHandler({required final InboxService _inbox})
    extends BodyRequestHandler<ReturnInboxPageRequest, PageSubmitResult> {
  this
    : super(
        method: HttpMethod.post,
        path: "/inbox/page/return",
        fromJson: ReturnInboxPageRequest.fromJson,
      );

  @override
  Future<PageSubmitResult> handle({
    required RelayRequest request,
    required ReturnInboxPageRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.pageId, label: "page id");
    final PageSubmitResult? result;
    try {
      result = await _inbox.returnPage(
        pageId: body.pageId,
        revision: body.revision,
        answers: body.answers,
        note: body.note,
      );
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
