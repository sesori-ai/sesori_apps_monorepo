import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /inbox/page/submit`: the user's answers to a question page.
/// Required questions may be left unanswered; the first submit wins.
class SubmitInboxPageHandler({required final InboxService _inbox})
    extends BodyRequestHandler<SubmitInboxPageRequest, PageSubmitResult> {
  this
    : super(
        method: HttpMethod.post,
        path: "/inbox/page/submit",
        fromJson: SubmitInboxPageRequest.fromJson,
      );

  @override
  Future<PageSubmitResult> handle({
    required RelayRequest request,
    required SubmitInboxPageRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.pageId, label: "page id");
    return switch (await _inbox.submitPage(pageId: body.pageId, answers: body.answers, note: body.note)) {
      final result? => result,
      null => throw buildErrorResponse(request: request, status: 404, message: "Page not found."),
    };
  }
}
