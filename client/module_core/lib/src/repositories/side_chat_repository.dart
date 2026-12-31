import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/side_chat_api.dart";
import "../capabilities/server_connection/request_computer.dart";

/// A session's side chats, stored on the bridge. The wire models are already
/// the domain models, so nothing is mapped here.
@lazySingleton
class SideChatRepository({required final SideChatApi _api}) {
  /// The session's side chats, newest first by their last answer.
  Future<ApiResponse<SideChatListResponse>> listSideChats({
    required OnlyComputer computer,
    required String sessionId,
  }) => _api.listSideChats(computer: computer, sessionId: sessionId);

  /// Asks [question] in the side chat [sideChatId], or in a new one when it
  /// is null. The bridge stores the exchange only when it answers.
  Future<ApiResponse<AskSideQuestionResponse>> askSideQuestion({
    required OnlyComputer computer,
    required String sessionId,
    required String? sideChatId,
    required String question,
  }) => _api.askSideQuestion(
    computer: computer,
    request: AskSideQuestionRequest(sessionId: sessionId, sideChatId: sideChatId, question: question),
  );

  /// Sends a summary of the side chat [sideChatId] into its session as a
  /// Sesori notice. The bridge summarizes and delivers it after answering.
  Future<ApiResponse<SuccessEmptyResponse>> mergeSideChat({
    required OnlyComputer computer,
    required String sessionId,
    required String sideChatId,
  }) => _api.mergeSideChat(
    computer: computer,
    request: MergeSideChatRequest(sessionId: sessionId, sideChatId: sideChatId),
  );
}
