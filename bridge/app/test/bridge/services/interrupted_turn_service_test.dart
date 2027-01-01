import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/interrupted_turn_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";

void main() {
  late AppDatabase db;
  late SessionInterruptionRepository interruptions;
  late RecordingInterruptionMutations mutations;
  late TestChatHistory history;
  late _HistorySessions historySessions;
  final earlierRun = DateTime.utc(2026, 11, 15, 10);
  final thisRun = DateTime.utc(2026, 11, 15, 11);

  setUp(() async {
    db = createTestDatabase();
    interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
    mutations = RecordingInterruptionMutations();
    history = createTestChatHistory(
      interruptions: interruptions,
      mutations: mutations,
      sessionRepository: historySessions = _HistorySessions(),
    );
    for (final sessionId in ["idle", "missing", "busy", "empty"]) {
      await insertTestSessionInDirectory(
        db: db,
        sessionId: sessionId,
        pluginId: "codex",
        projectId: "p1",
        directory: "/repo",
      );
      await interruptions.markRunning(sessionId: sessionId, at: earlierRun);
    }
    for (final sessionId in ["idle", "missing", "busy"]) {
      for (final (index, createdAt) in [(1, 100), (2, 200)]) {
        await history.service.captureMessage(
          sessionId: sessionId,
          message: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "$sessionId-m$index",
            sessionID: sessionId,
            agent: null,
            time: MessageTime(created: createdAt, completed: null),
          ),
        );
      }
    }
  });

  tearDown(() => db.close());

  InterruptedTurnService service({required _Statuses sessions}) => InterruptedTurnService(
    interruptions: interruptions,
    sessions: sessions,
    chatHistory: history.service,
    mutations: mutations,
    clock: Clock.fixed(thisRun),
  );

  test("records the turns the plugin no longer runs and adopts the one it does", () async {
    final sessions = _Statuses(
      statuses: {
        "idle": const SessionStatus.idle(),
        "busy": const SessionStatus.busy(since: 1),
        "empty": const SessionStatus.idle(),
      },
      finishedAt: const {},
    );

    final cutOff = await service(sessions: sessions).resolve(pluginId: "codex");

    // "empty" has no message to anchor an interruption, yet its turn was cut.
    expect(cutOff, {"idle", "missing", "empty"});
    final recorded = await interruptions.readMany(sessionIds: {"idle", "missing", "busy", "empty"});
    expect(
      {for (final MapEntry(:key, :value) in recorded.entries) key: (value.afterMessageId, value.acknowledged)},
      {"idle": ("idle-m2", false), "missing": ("missing-m2", false)},
    );
    expect(mutations.updated, unorderedEquals(["idle", "missing"]));
    // The busy turn now belongs to this run; no row is left over.
    expect(await interruptions.readLeftovers(pluginId: "codex", startedBefore: thisRun), isEmpty);
    final running = await interruptions.readLeftovers(
      pluginId: "codex",
      startedBefore: thisRun.add(const Duration(seconds: 1)),
    );
    expect([for (final row in running) (row.sessionId, row.startedAt)], [("busy", thisRun)]);

    // Its answer is read once it ends, though nobody opened the chat meanwhile.
    historySessions.read.clear();
    history.service
      ..reimportAfterTurn(sessionId: "idle")
      ..reimportAfterTurn(sessionId: "busy");
    await history.service.drain();
    expect(historySessions.read, {"busy"});
  });

  test("a turn its harness finished meanwhile is over, and one it can't vouch for was cut off", () async {
    final sessions = _Statuses(
      statuses: {"busy": const SessionStatus.busy(since: 1)},
      finishedAt: {
        "idle": earlierRun.add(const Duration(seconds: 20)),
        // The turn before the one that was running.
        "missing": earlierRun.subtract(const Duration(seconds: 20)),
        // Still running, whatever the turn before it did.
        "busy": earlierRun.add(const Duration(seconds: 20)),
      },
    );

    final cutOff = await service(sessions: sessions).resolve(pluginId: "codex");

    expect(cutOff, {"missing", "empty"});
    expect((await interruptions.readMany(sessionIds: {"idle", "missing", "busy", "empty"})).keys, ["missing"]);
    expect(mutations.updated, ["missing"]);
    expect(await interruptions.hasRunningTurn(sessionId: "idle"), isFalse);
    expect(await interruptions.hasRunningTurn(sessionId: "busy"), isTrue);
    await history.service.drain();
    expect(historySessions.read, contains("idle"), reason: "its answer is read at once");
  });

  test("a turn whose end cannot be read was cut off, as before", () async {
    final sessions = _Statuses(statuses: const {}, finishedAt: null);

    expect(await service(sessions: sessions).resolve(pluginId: "codex"), {"idle", "missing", "busy", "empty"});
    expect(mutations.updated, unorderedEquals(["idle", "missing", "busy"]));
  });

  test("keeps every row when the plugin's statuses cannot be read", () async {
    expect(await service(sessions: _Statuses(statuses: null, finishedAt: const {})).resolve(pluginId: "codex"), isNull);

    expect(await interruptions.readMany(sessionIds: {"idle", "missing", "busy", "empty"}), isEmpty);
    expect(await interruptions.readLeftovers(pluginId: "codex", startedBefore: thisRun), hasLength(4));
    expect(mutations.updated, isEmpty);
  });
}

/// Records which sessions' history is looked up, and knows none of them.
final class _HistorySessions() implements SessionRepository {
  final Set<String> read = {};

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async {
    read.add(sessionId);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The plugin's statuses and the times it says its newest turns finished at,
/// or a failed read when null.
final class _Statuses({
  required final Map<String, SessionStatus>? statuses,
  required final Map<String, DateTime>? finishedAt,
}) implements SessionRepository {
  @override
  Future<Map<String, SessionStatus>> getPluginSessionStatuses({required String pluginId}) async =>
      statuses ?? (throw StateError("plugin unavailable"));

  @override
  Future<DateTime?> newestTurnFinishedAt({required String sessionId}) async =>
      (finishedAt ?? (throw StateError("session unreadable")))[sessionId];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
