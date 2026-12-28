import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/check_in_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/in_memory_bridge_settings_api.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late WorkListRepository work;
  late BridgeSettingsRepository settings;
  late _GatedNotices notices;
  late CheckInService service;
  late DateTime now;
  late SesoriAgent seo;
  late SesoriAgent billing;

  Future<void> addSession({required String sessionId}) => insertTestSession(
    db: db,
    sessionId: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "fake",
    projectId: "/scratch",
    isDedicated: false,
    createdAt: 1,
    worktreePath: null,
    baseBranch: null,
    baseCommit: null,
    agent: null,
    agentModel: null,
  );

  Future<void> useSettings({
    int cadenceMinutes = 60,
    CheckInQuietHours? quietHours,
    int dailyCheckInCap = 24,
  }) async {
    await settings.updateCheckIns(
      checkIns: CheckInSettings(
        cadenceMinutes: cadenceMinutes,
        quietHours: quietHours,
        dailyCheckInCap: dailyCheckInCap,
      ),
    );
  }

  /// Runs a pass at [at] and lets its deliveries finish.
  Future<void> passAt(DateTime at) async {
    now = at;
    await service.runDue();
    await pumpEventQueue();
  }

  List<String> checkedIn() => [for (final sent in notices.sent) sent.sessionId];

  /// The guidance of the check-in [sessionId] got last.
  String guidanceOf({required String sessionId}) =>
      notices.sent.lastWhere((sent) => sent.sessionId == sessionId).notice.guidance;

  /// Adds an item named [name] to the list of [sessionId], last changed at
  /// [at], blocked there on [until] when given.
  Future<WorkItem> addItem({
    required String sessionId,
    required String name,
    required DateTime at,
    WorkUnblock? until,
    String? inboxItemId,
  }) async {
    final item = await work.add(
      sessionId: sessionId,
      draft: WorkItemDraft(
        name: name,
        summary: "A long summary",
        details: null,
        subtasks: const [],
        dutyId: null,
        inboxItemId: inboxItemId,
      ),
      now: at,
    );
    if (until == null) return item;
    final blocked = item.copyWith(
      state: WorkItemState.blocked(
        block: WorkBlock(reason: "Waits for $name", blockedAt: at, until: until),
      ),
    );
    await work.put(sessionId: sessionId, item: blocked);
    return blocked;
  }

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    // Local time: quiet hours and the daily count follow the computer's clock.
    now = DateTime(2026, 12, 8, 9);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    work = WorkListRepository(dao: SesoriToolRecordDao(database: db));
    settings = await loadTestBridgeSettings(config: null);
    addTearDown(settings.dispose);
    notices = _GatedNotices();
    service = CheckInService(
      profiles: profiles,
      agents: agents,
      work: work,
      settings: settings,
      notices: notices,
      clock: Clock(() => now),
    );

    for (final (name, orchestratorSessionId, agentName, agentSessionId) in [
      ("A", "sesori-a", "SEO", "seo"),
      ("B", "sesori-b", "Billing", "billing"),
    ]) {
      final profile = await profiles.createProfile(
        name: name,
        orchestratorPluginId: "fake",
        orchestratorAccountId: null,
      );
      await addSession(sessionId: orchestratorSessionId);
      await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.orchestrator,
        name: "Sesori",
        label: null,
        sessionId: orchestratorSessionId,
        pluginId: "fake",
      );
      await addSession(sessionId: agentSessionId);
      final agent = await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.agent,
        name: agentName,
        label: null,
        sessionId: agentSessionId,
        pluginId: "fake",
      );
      if (name == "A") {
        seo = agent;
      } else {
        billing = agent;
      }
    }
  });

  test("each orchestrator checks in after the turn, one cadence after the bridge first saw it", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);

    await passAt(DateTime(2026, 12, 8, 9));
    expect(notices.sent, isEmpty);
    await passAt(DateTime(2026, 12, 8, 9, 59));
    expect(notices.sent, isEmpty);

    await passAt(DateTime(2026, 12, 8, 10));
    expect(checkedIn(), unorderedEquals(["sesori-a", "sesori-b"]));
    final sent = notices.sent.first;
    expect(sent.timing, SessionNoticeTiming.afterTurn);
    expect(sent.notice.summary, "Sesori checks in on its own");
    expect(sent.notice.detail, const SesoriNotice.checkIn());
    expect(sent.notice.guidance, contains("the next check-in is around 11:00"));
    expect(
      sent.notice.guidance,
      allOf(
        contains("Compare where each project stands with its success-<project> skill and name the biggest gap."),
        contains("Give the work to an existing agent when one fits; propose a new agent or duty on a question page"),
        contains("don't propose again what the user declined or a waiting page asks"),
        contains("For a project with no success skill yet, propose one on that page."),
      ),
    );

    await passAt(DateTime(2026, 12, 8, 10, 30));
    expect(notices.sent, hasLength(2));
    await passAt(DateTime(2026, 12, 8, 11));
    expect(notices.sent, hasLength(4));
  });

  test("two profiles and the work loop share one daily cap, which starts over at local midnight", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null, dailyCheckInCap: 3);
    await passAt(DateTime(2026, 12, 8, 9));

    await passAt(DateTime(2026, 12, 8, 10));
    expect(checkedIn(), unorderedEquals(["sesori-a", "sesori-b"]));
    expect(service.allowAutoWake(), isTrue);
    expect(service.allowAutoWake(), isFalse);

    await passAt(DateTime(2026, 12, 8, 23));
    expect(notices.sent, hasLength(2));

    await passAt(DateTime(2026, 12, 9, 0, 1));
    expect(notices.sent, hasLength(4));
    expect(service.allowAutoWake(), isTrue);
    expect(service.allowAutoWake(), isFalse);
  });

  test("the check-in that uses the cap says so, and a cap lowered below today's count holds everything", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null, dailyCheckInCap: 2);
    await passAt(DateTime(2026, 12, 8, 9));

    await passAt(DateTime(2026, 12, 8, 10));
    expect(notices.sent.last.notice.guidance, contains("today's check-ins are used up"));

    await useSettings(cadenceMinutes: 60, quietHours: null, dailyCheckInCap: 1);
    expect(service.allowAutoWake(), isFalse);
    await passAt(DateTime(2026, 12, 8, 11));
    expect(notices.sent, hasLength(2));
  });

  test("quiet hours hold check-ins and work-loop wakes until they end", () async {
    await useSettings(
      cadenceMinutes: 60,
      quietHours: const CheckInQuietHours(startMinute: 20 * 60, endMinute: 8 * 60),
    );
    await passAt(DateTime(2026, 12, 8, 18));

    await passAt(DateTime(2026, 12, 8, 21));
    await passAt(DateTime(2026, 12, 9, 7, 59));
    expect(notices.sent, isEmpty);
    expect(service.isQuietHours(), isTrue);
    expect(service.allowAutoWake(), isFalse);

    await passAt(DateTime(2026, 12, 9, 8));
    expect(notices.sent, hasLength(2));
    expect(service.allowAutoWake(), isTrue);
  });

  test("the next check-in it names moves past the quiet hours", () async {
    await useSettings(
      cadenceMinutes: 120,
      quietHours: const CheckInQuietHours(startMinute: 20 * 60, endMinute: 8 * 60),
    );
    await passAt(DateTime(2026, 12, 8, 17));

    await passAt(DateTime(2026, 12, 8, 19));
    expect(notices.sent.first.notice.guidance, contains("the next check-in is around 08:00"));
  });

  test("a profile has at most one check-in waiting, and one that waited into quiet hours is not sent", () async {
    await useSettings(
      cadenceMinutes: 60,
      quietHours: const CheckInQuietHours(startMinute: 20 * 60, endMinute: 8 * 60),
    );
    await passAt(DateTime(2026, 12, 8, 17));
    final busy = notices.gate = Completer<void>();

    await passAt(DateTime(2026, 12, 8, 18));
    await passAt(DateTime(2026, 12, 8, 19));
    expect(notices.waiting, 2);

    now = DateTime(2026, 12, 8, 20, 30);
    busy.complete();
    await pumpEventQueue();
    expect(notices.sent, isEmpty);
    expect(notices.outcomes, [SessionNoticeOutcome.nothingToSend, SessionNoticeOutcome.nothingToSend]);
  });

  test("work-loop wakes keep out of quiet hours and share the daily cap, with no cadence", () async {
    await useSettings(
      cadenceMinutes: 60,
      quietHours: const CheckInQuietHours(startMinute: 20 * 60, endMinute: 8 * 60),
      dailyCheckInCap: 3,
    );

    now = DateTime(2026, 12, 8, 21);
    expect(service.allowAutoWake(), isFalse);

    now = DateTime(2026, 12, 9, 9);
    expect(service.allowAutoWake(), isTrue);
    expect(service.allowAutoWake(), isTrue);
    expect(service.allowAutoWake(), isTrue);
    expect(service.allowAutoWake(), isFalse);
  });

  test("with every list moving, the check-in says so and asks to leave the lists alone", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);
    await addItem(sessionId: seo.sessionId, name: "Fresh work", at: DateTime(2026, 12, 8, 6));
    await addItem(
      sessionId: seo.sessionId,
      name: "Fresh wait",
      at: DateTime(2026, 12, 8, 9),
      until: WorkUnblock.links(
        links: [WorkLink.time(at: DateTime(2026, 12, 9), resolution: null)],
      ),
    );
    await passAt(DateTime(2026, 12, 8, 9));

    await passAt(DateTime(2026, 12, 8, 10));
    final guidance = guidanceOf(sessionId: "sesori-a");
    expect(guidance, contains("All work lists are moving"));
    expect(guidance, contains("Leave the lists alone."));
    expect(guidance, isNot(contains("list_agents")));
    expect(guidance, isNot(contains("Fresh")));
  });

  test("the digest names stalled agents, blocks that wait on Sesori and stale blocks, Sesori's own last", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);
    final at = DateTime(2026, 12, 8, 10);
    // Profile A: SEO's open work moved within 6 hours, so SEO is not stalled.
    await addItem(sessionId: seo.sessionId, name: "Old open work", at: at.subtract(const Duration(hours: 9)));
    final decides = await addItem(
      sessionId: seo.sessionId,
      name: "Pick a CDN",
      at: at.subtract(const Duration(hours: 2)),
      until: const WorkUnblock.sesoriDecides(),
    );
    final stale = await addItem(
      sessionId: seo.sessionId,
      name: "Quiet wait",
      at: at.subtract(const Duration(hours: 25)),
      until: WorkUnblock.links(links: [WorkLink.time(at: DateTime(2026, 12, 20), resolution: null)]),
    );
    await addItem(
      sessionId: seo.sessionId,
      name: "Moving wait",
      at: at.subtract(const Duration(hours: 25)),
      until: WorkUnblock.links(
        links: [
          WorkLink.time(at: DateTime(2026, 12, 20), resolution: null),
          WorkLink.time(
            at: at.subtract(const Duration(hours: 3)),
            resolution: WorkLinkResolution(
              outcome: WorkLinkOutcome.reached,
              resolvedAt: at.subtract(const Duration(hours: 3)),
              detail: null,
            ),
          ),
        ],
      ),
    );
    final own = await addItem(
      sessionId: "sesori-a",
      name: "Report to the user",
      at: at.subtract(const Duration(days: 2)),
      until: WorkUnblock.links(links: [WorkLink.time(at: DateTime(2026, 12, 20), resolution: null)]),
    );
    // Profile B: Billing's open work stood still for 7 hours.
    await addItem(sessionId: billing.sessionId, name: "Invoices", at: at.subtract(const Duration(hours: 7)));
    await passAt(DateTime(2026, 12, 8, 9));

    await passAt(at);
    final lines = guidanceOf(sessionId: "sesori-a").split("\n").where((line) => line.startsWith("- ")).toList();
    final later = DateTime(2026, 12, 20).toIso8601String();
    expect(lines, [
      "- SEO's (agent_id: ${seo.id}) “Pick a CDN” (id: ${decides.id}), blocked since 2026-12-08 08:00: Waits for Pick a CDN (Sesori decides)",
      "- SEO's (agent_id: ${seo.id}) “Quiet wait” (id: ${stale.id}), blocked since 2026-12-07 09:00: Waits for Quiet wait (waiting on the time $later: waiting)",
      "- your “Report to the user” (id: ${own.id}), blocked since 2026-12-06 10:00: Waits for Report to the user (waiting on the time $later: waiting)",
    ]);
    expect(guidanceOf(sessionId: "sesori-a"), contains("Open a work list (list_work, get_work_item) only for what"));

    final billingLines = guidanceOf(sessionId: "sesori-b").split("\n").where((line) => line.startsWith("- "));
    expect(billingLines, [
      "- Billing (agent_id: ${billing.id}) has 1 open, unblocked item, and its list has not changed since 2026-12-08 03:00.",
    ]);
  });

  test("a digest line folds a multiline refusal note into one cut line", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);
    final note = "Can't get the keys.\n${"More context. " * 40}The end.";
    await addItem(
      sessionId: seo.sessionId,
      name: "Set up keys",
      at: DateTime(2026, 12, 8, 8),
      until: WorkUnblock.links(
        links: [
          WorkLink.todo(
            todoId: "todo-1",
            title: "Keys",
            resolution: WorkLinkResolution(
              outcome: WorkLinkOutcome.cantDo,
              resolvedAt: DateTime(2026, 12, 8, 8, 30),
              detail: note,
            ),
          ),
        ],
      ),
    );
    await passAt(DateTime(2026, 12, 8, 9));

    await passAt(DateTime(2026, 12, 8, 10));
    final lines = guidanceOf(sessionId: "sesori-a").split("\n").where((line) => line.startsWith("- ")).toList();
    expect(lines, hasLength(1));
    expect(lines.single, contains("(Sesori decides after To-do “Keys”: can't do: Can't get the keys. More context."));
    expect(lines.single, endsWith("…)"));
    expect(lines.single, isNot(contains("The end.")));
  });

  test("a paused agent's open work is left out of the digest", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);
    await addItem(sessionId: billing.sessionId, name: "Invoices", at: DateTime(2026, 12, 7));
    await agents.setPause(
      agentId: billing.id,
      pause: SesoriAgentPause(
        pausedAt: DateTime(2026, 12, 7),
        reason: "Waiting on the user",
        pausedBy: SesoriAgentPauser.self,
      ),
    );
    await passAt(DateTime(2026, 12, 8, 9));

    await passAt(DateTime(2026, 12, 8, 10));
    expect(guidanceOf(sessionId: "sesori-b"), contains("All work lists are moving"));
  });

  test("the digest names every answer unsettled for 6 hours first, Sesori's own and blocked ones too", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);
    final at = DateTime(2026, 12, 8, 10);
    final own = await addItem(
      sessionId: "sesori-a",
      name: "The user did “Sign”",
      at: at.subtract(const Duration(hours: 7)),
      inboxItemId: "todo-1",
    );
    final waiting = await addItem(
      sessionId: seo.sessionId,
      name: "The user answered “Launch”",
      at: at.subtract(const Duration(hours: 6)),
      until: const WorkUnblock.sesoriDecides(),
      inboxItemId: "page-1",
    );
    await addItem(
      sessionId: seo.sessionId,
      name: "The user did “Pay”",
      at: at.subtract(const Duration(hours: 5)),
      inboxItemId: "todo-2",
    );
    await passAt(DateTime(2026, 12, 8, 9));
    await passAt(at);

    final lines = guidanceOf(sessionId: "sesori-a").split("\n").where((line) => line.startsWith("- ")).toList();
    final waitingLine =
        "- SEO's (agent_id: ${seo.id}) “The user answered “Launch”” (id: ${waiting.id}), about question page or To-do "
        "page-1, not settled since 2026-12-08 04:00.";
    final ownLine =
        "- your “The user did “Sign”” (id: ${own.id}), about question page or To-do todo-1, not settled since "
        "2026-12-08 03:00.";
    expect(lines.take(2), unorderedEquals([waitingLine, ownLine]));
    expect(lines.join("\n"), isNot(contains("todo-2")));
  });

  test("the digest lists at most 15 lines and counts the rest", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);
    for (var index = 0; index < 17; index++) {
      await addItem(
        sessionId: seo.sessionId,
        name: "Decision $index",
        at: DateTime(2026, 12, 8, 8),
        until: const WorkUnblock.sesoriDecides(),
      );
    }
    await passAt(DateTime(2026, 12, 8, 9));

    await passAt(DateTime(2026, 12, 8, 10));
    final lines = guidanceOf(sessionId: "sesori-a").split("\n").where((line) => line.startsWith("- ")).toList();
    expect(lines, hasLength(16));
    expect(lines.last, "- and 2 more");
  });

  test("new settings apply from the next pass", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);
    await passAt(DateTime(2026, 12, 8, 9));

    final committed = await service.updateSettings(
      settings: const CheckInSettings(cadenceMinutes: 30, quietHours: null, dailyCheckInCap: 5),
    );
    expect(committed?.cadenceMinutes, 30);
    await passAt(DateTime(2026, 12, 8, 9, 30));
    expect(notices.sent, hasLength(2));
  });

  test("settings out of bounds are refused and change nothing", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);

    final committed = await service.updateSettings(
      settings: const CheckInSettings(cadenceMinutes: 1, quietHours: null, dailyCheckInCap: 5),
    );
    expect(committed, isNull);
    expect(settings.currentSettings.checkIns.cadenceMinutes, 60);
  });
}

/// Builds and sends each notice at once, or, while [gate] is set, once it
/// completes, as a busy orchestrator's turn ends.
class _GatedNotices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> sent = [];
  final List<SessionNoticeOutcome> outcomes = [];
  Completer<void>? gate;
  int waiting = 0;

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    if (gate case final gate?) {
      waiting++;
      await gate.future;
      waiting--;
    }
    final notice = await build();
    final outcome = notice == null ? SessionNoticeOutcome.nothingToSend : SessionNoticeOutcome.sent;
    if (notice != null) sent.add((sessionId: sessionId, notice: notice, timing: timing));
    outcomes.add(outcome);
    return outcome;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
