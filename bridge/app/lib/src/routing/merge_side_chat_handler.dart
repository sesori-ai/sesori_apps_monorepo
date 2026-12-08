import "package:sesori_shared/sesori_shared.dart";

import "../services/side_chat_merge_service.dart";
import "request_handler.dart";

/// Handles `POST /session/side-chats/merge`. Answers once the merge is taken
/// on; the summary reaches the session afterwards.
class MergeSideChatHandler({required final SideChatMergeService _sideChatMergeService})
    extends BodyRequestHandler<MergeSideChatRequest, SuccessEmptyResponse> {
  this : super(method: HttpMethod.post, path: "/session/side-chats/merge", fromJson: MergeSideChatRequest.fromJson);

  @override
  Future<SuccessEmptyResponse> handle({required RelayRequest request, required MergeSideChatRequest body}) async {
    requireNonEmpty(request: request, value: body.sessionId, label: "session id");
    requireNonEmpty(request: request, value: body.sideChatId, label: "side chat id");
    await _sideChatMergeService.merge(request: body);
    return const SuccessEmptyResponse();
  }
}
