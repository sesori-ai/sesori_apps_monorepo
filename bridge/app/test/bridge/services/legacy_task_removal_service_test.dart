import "dart:async";
import "dart:convert";

import "package:sesori_bridge/src/api/database/daos/legacy_task_removal_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/legacy_task_removal_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/services/legacy_task_removal_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  late AppDatabase db;
  late _Notices notices;
  late Map<String, String> orchestrators;
  late LegacyTaskRemovalService service;

  setUp(() async {
    db = createTestDatabase();
    notices = _Notices();
    orchestrators = {};
    service = LegacyTaskRemovalService(
      removals: LegacyTaskRemovalRepository(dao: LegacyTaskRemovalDao(database: db)),
      agents: _Agents(orchestrators: orchestrators),
      notices: notices,
    );
  });

  tearDown(() => db.close());

  Future<String> profile({required String name, required bool hasOrchestrator}) async {
    final profiles = await loadTestSesoriProfiles(database: db);
    final created = await profiles.createProfile(name: name, orchestratorPluginId: "codex");
    if (hasOrchestrator) orchestrators[created.id] = "orchestrator-$name";
    return created.id;
  }

  Future<void> removed({required String profileId, required String name, required TaskSchedule schedule}) =>
      db.customStatement(
        "INSERT INTO legacy_task_removals (profile_id, task_id, name, schedule_json, time_zone) VALUES (?, ?, ?, ?, ?)",
        [profileId, "task-$name", name, jsonEncode(schedule.toJson()), "Europe/Bucharest"],
      );

  Future<int> pending() async =>
      (await db.customSelect("SELECT COUNT(*) AS c FROM legacy_task_removals").getSingle()).read<int>("c");

  test("tells each profile once which tasks were removed, then forgets them", () async {
    final main = await profile(name: "main", hasOrchestrator: true);
    final work = await profile(name: "work", hasOrchestrator: true);
    await profile(name: "empty", hasOrchestrator: true);
    const daily = TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0));
    await removed(profileId: main, name: "Triage", schedule: daily);
    await removed(
      profileId: main,
      name: "Digest",
      schedule: const TaskSchedule.weekdays(time: TaskTimeOfDay(hour: 17, minute: 30)),
    );
    await removed(profileId: work, name: "Triage", schedule: daily);

    await service.resumePending();

    expect(notices.delivered.map((delivery) => delivery.sessionId).toList()..sort(), [
      "orchestrator-main",
      "orchestrator-work",
    ]);
    final toMain = notices.delivered.firstWhere((delivery) => delivery.sessionId == "orchestrator-main");
    expect(toMain.timing, SessionNoticeTiming.afterTurn);
    expect(toMain.notice.summary, contains("removed 2 scheduled tasks"));
    expect(toMain.notice.summary, contains("“Digest”, Monday to Friday at 17:30 (Europe/Bucharest)"));
    expect(toMain.notice.summary, contains("“Triage”, daily at 09:00 (Europe/Bucharest)"));
    expect(toMain.notice.guidance, contains("create_duty"));
    expect(await pending(), 0);

    // A second start has nothing left to tell.
    await service.resumePending();
    expect(notices.delivered, hasLength(2));
  });

  test("a notice not yet sent is sent at the next start", () async {
    final main = await profile(name: "main", hasOrchestrator: true);
    await removed(
      profileId: main,
      name: "Triage",
      schedule: const TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
    );
    notices.sends = false;

    await service.resumePending();
    expect(await pending(), 1);

    notices.sends = true;
    await service.resumePending();
    expect(notices.delivered, hasLength(1));
    expect(await pending(), 0);
  });

  test("a profile without an orchestrator is never told, and its removals go", () async {
    final lost = await profile(name: "lost", hasOrchestrator: false);
    await removed(
      profileId: lost,
      name: "Triage",
      schedule: const TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
    );

    await service.resumePending();

    expect(notices.delivered, isEmpty);
    expect(await pending(), 0);
  });
}

class _Agents({required final Map<String, String> orchestrators}) implements SesoriAgentRepository {
  @override
  Future<SesoriAgent?> orchestratorOf({required String profileId}) async => switch (orchestrators[profileId]) {
    final sessionId? => SesoriAgent(
      id: "agent-$profileId",
      profileId: profileId,
      role: SesoriAgentRole.orchestrator,
      name: "Sesori",
      label: null,
      sessionId: sessionId,
      pluginId: "codex",
      pause: null,
      createdAt: DateTime.utc(2026),
    ),
    null => null,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Sends at once, recording what it sent; while [sends] is false, every
/// send is lost before it is recorded.
class _Notices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> delivered = [];
  bool sends = true;

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    if (!sends) return SessionNoticeOutcome.skippedInactive;
    delivered.add((sessionId: sessionId, notice: notice, timing: timing));
    await onSent?.call();
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
