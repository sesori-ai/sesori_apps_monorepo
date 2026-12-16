import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /inbox/item/read`: the user read a question page or To-do,
/// or marked it unread.
class SetInboxItemReadHandler({required final InboxService _inbox})
    extends BodyRequestHandler<SetInboxItemReadRequest, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/inbox/item/read",
        fromJson: SetInboxItemReadRequest.fromJson,
      );

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required SetInboxItemReadRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.id, label: "item id");
    if (!await _inbox.setRead(kind: body.kind, id: body.id, read: body.read)) {
      throw buildErrorResponse(request: request, status: 404, message: "Inbox item not found.");
    }
    return const SuccessEmptyResponse();
  }
}
