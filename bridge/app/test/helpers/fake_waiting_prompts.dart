import "package:sesori_bridge/src/repositories/models/waiting_prompt.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/waiting_prompt_repository.dart";
import "package:sesori_bridge/src/services/waiting_prompt_service.dart";

import "test_chat_history.dart";

/// A real [WaitingPromptService] whose rows live in memory, for tests about
/// something else.
WaitingPromptService createTestWaitingPromptService({required SessionRepository sessions}) => WaitingPromptService(
  repository: _InMemoryWaitingPromptRepository(),
  sessions: sessions,
  chatHistory: createTestChatHistory().service,
);

class _InMemoryWaitingPromptRepository() implements WaitingPromptRepository {
  final Map<(String, String), WaitingPrompt> _prompts = {};

  @override
  Future<WaitingPrompt?> get({required String sessionId, required String promptId}) async => null;

  @override
  Future<List<WaitingPrompt>> getAll() async => _prompts.values.toList();

  @override
  Future<void> add({required WaitingPrompt prompt}) async => _prompts[(prompt.sessionId, prompt.promptId)] = prompt;

  @override
  Future<void> setState({
    required String sessionId,
    required String promptId,
    required WaitingPromptState state,
  }) async {}

  @override
  Future<void> remove({required String sessionId, required String promptId}) async =>
      _prompts.remove((sessionId, promptId));

  @override
  Future<void> removeSession({required String sessionId}) async =>
      _prompts.removeWhere((key, _) => key.$1 == sessionId);
}
