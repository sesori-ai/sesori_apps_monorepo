import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /inbox/item/snooze`: the user put a question page or To-do
/// away until a time the app chose; it comes back unread then.
class SnoozeInboxItemHandler({required final InboxService _inbox})
    extends BodyRequestHandler<SnoozeInboxItemRequest, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/inbox/item/snooze",
        fromJson: SnoozeInboxItemRequest.fromJson,
      );

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required SnoozeInboxItemRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.id, label: "item id");
    final until = DateTime.fromMillisecondsSinceEpoch(body.until, isUtc: true);
    if (!await _inbox.snooze(kind: body.kind, id: body.id, until: until)) {
      throw buildErrorResponse(request: request, status: 404, message: "Inbox item not found.");
    }
    return const SuccessEmptyResponse();
  }
}
