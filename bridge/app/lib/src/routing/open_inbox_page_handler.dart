import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /inbox/page/open`: the user opened a question page, so
/// Sesori can no longer add questions to it.
class OpenInboxPageHandler({required final InboxService _inbox})
    extends BodyRequestHandler<OpenInboxPageRequest, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/inbox/page/open",
        fromJson: OpenInboxPageRequest.fromJson,
      );

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required OpenInboxPageRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.pageId, label: "page id");
    if (!await _inbox.openPage(pageId: body.pageId)) {
      throw buildErrorResponse(request: request, status: 404, message: "Page not found.");
    }
    return const SuccessEmptyResponse();
  }
}
