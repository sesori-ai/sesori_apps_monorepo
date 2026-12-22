import "package:sesori_bridge/src/services/waiting_prompt_service.dart";
import "package:sesori_shared/sesori_shared.dart";

/// For benchmarks that send no prompts, so none ever waits.
class NoWaitingPrompts() implements WaitingPromptService {
  @override
  void observeMessage({required Message message}) {}

  @override
  Future<void> removeRead({required String sessionId}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
