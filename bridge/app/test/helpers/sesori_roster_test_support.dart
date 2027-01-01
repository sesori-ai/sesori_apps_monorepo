import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_agent_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_message.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";

/// The Sesori profiles stored in [database].
Future<SesoriProfileRepository> loadTestSesoriProfiles({required AppDatabase database}) => SesoriProfileRepository.load(
  dao: SesoriProfileDao(database: database),
  clock: clock,
);

/// The Sesori orchestrators and agents stored in [database].
Future<SesoriAgentRepository> loadTestSesoriAgents({required AppDatabase database}) => SesoriAgentRepository.load(
  dao: SesoriAgentDao(database: database),
  clock: clock,
);

/// A roster that knows only the sessions in [roles], for tests that need no
/// stored profile.
class const FakeSesoriAgents({
  final Map<String, SesoriAgentRole> roles = const {},
  final Set<String> retired = const {},
}) implements SesoriAgentRepository {
  @override
  bool isPivotSession({required String sessionId}) => roles.containsKey(sessionId);

  @override
  bool get hasPivotSessions => roles.isNotEmpty;

  @override
  SesoriAgentRole? roleOfSession({required String sessionId}) => roles[sessionId];

  @override
  bool isRetiredPivotSession({required String sessionId}) => retired.contains(sessionId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A message store that holds only [byId], for tests that store no
/// conversation.
class const FakeSesoriMessages({final Map<String, SesoriMessage> byId = const {}}) implements SesoriMessageRepository {
  @override
  Future<SesoriMessage?> messageById({required String messageId}) async => byId[messageId];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A roster that knows only which sessions are Sesori's, and which belong to
/// retired and to paused agents.
final class RetiredSessionAgents() implements SesoriAgentRepository {
  @override
  final Set<String> pivotSessionIds = {};
  final Set<String> retiredSessionIds = {};
  final Set<String> pausedSessionIds = {};

  /// Sessions of agents that still wait for their opening notice.
  final Set<String> openingSessionIds = {};

  @override
  SesoriAgentRole? roleOfSession({required String sessionId}) =>
      pivotSessionIds.contains(sessionId) ? SesoriAgentRole.orchestrator : SesoriAgentRole.agent;

  @override
  Future<bool> awaitsOpeningNotice({required String sessionId}) async => openingSessionIds.contains(sessionId);

  @override
  Future<bool> isPausedSession({required String sessionId}) async => pausedSessionIds.contains(sessionId);

  @override
  Future<bool> isRetiredSession({required String sessionId}) async => retiredSessionIds.contains(sessionId);

  @override
  bool isPivotSession({required String sessionId}) => pivotSessionIds.contains(sessionId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
