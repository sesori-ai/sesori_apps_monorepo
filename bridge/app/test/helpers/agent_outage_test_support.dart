import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/services/agent_outage_service.dart";

/// Every agent works, on the computer's own login.
final class NoAgentOutages() implements AgentOutageService {
  /// The sessions whose outage a move ended.
  final List<String> forgotten = [];

  @override
  Future<void> forget({required String sessionId}) async => forgotten.add(sessionId);

  @override
  Future<({String account, String? outage})> statusOf({required SesoriAgent agent}) async =>
      (account: "the computer's own login", outage: null);

  @override
  Future<String?> messageWaits({required SesoriAgent agent}) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
