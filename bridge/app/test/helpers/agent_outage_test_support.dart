import "package:sesori_bridge/src/repositories/models/agent_outage.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/services/agent_outage_service.dart";

/// Every agent works, on the computer's own login, unless [listed] says otherwise.
final class NoAgentOutages() implements AgentOutageService {
  /// The sessions whose outage a move ended.
  final List<String> forgotten = [];

  /// The outages [outageOf] answers with, by session.
  final Map<String, AgentOutage> listed = {};

  @override
  Future<AgentOutage?> outageOf({required SesoriAgent agent}) async => listed[agent.sessionId];

  @override
  void noteModelPicked() {}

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
