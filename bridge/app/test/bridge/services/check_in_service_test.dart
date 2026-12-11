import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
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

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    // Local time: quiet hours and the daily count follow the computer's clock.
    now = DateTime(2026, 12, 8, 9);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    settings = await loadTestBridgeSettings(config: null);
    addTearDown(settings.dispose);
    notices = _GatedNotices();
    service = CheckInService(
      profiles: profiles,
      agents: agents,
      settings: settings,
      notices: notices,
      clock: Clock(() => now),
    );

    for (final (name, orchestratorSessionId, agentName, agentSessionId) in [
      ("A", "sesori-a", "SEO", "seo"),
      ("B", "sesori-b", "Billing", "billing"),
    ]) {
      final profile = await profiles.createProfile(name: name, orchestratorPluginId: "fake");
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
        contains("Propose the agent or duty that closes it on a question page, or give the work to an existing agent."),
        contains("For a project with no success skill yet, propose one on that page."),
      ),
    );

    await passAt(DateTime(2026, 12, 8, 10, 30));
    expect(notices.sent, hasLength(2));
    await passAt(DateTime(2026, 12, 8, 11));
    expect(notices.sent, hasLength(4));
  });

  test("two profiles and their agents share one daily cap, which starts over at local midnight", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null, dailyCheckInCap: 3);
    await passAt(DateTime(2026, 12, 8, 9));

    await passAt(DateTime(2026, 12, 8, 10));
    expect(checkedIn(), unorderedEquals(["sesori-a", "sesori-b"]));
    expect(await service.allowProactive(sessionId: seo.sessionId), isTrue);
    expect(await service.allowProactive(sessionId: billing.sessionId), isFalse);

    await passAt(DateTime(2026, 12, 8, 23));
    expect(notices.sent, hasLength(2));

    await passAt(DateTime(2026, 12, 9, 0, 1));
    expect(notices.sent, hasLength(4));
    expect(await service.allowProactive(sessionId: billing.sessionId), isTrue);
    expect(await service.allowProactive(sessionId: seo.sessionId), isFalse);
  });

  test("the check-in that uses the cap says so, and a cap lowered below today's count holds everything", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null, dailyCheckInCap: 2);
    await passAt(DateTime(2026, 12, 8, 9));

    await passAt(DateTime(2026, 12, 8, 10));
    expect(notices.sent.last.notice.guidance, contains("today's check-ins are used up"));

    await useSettings(cadenceMinutes: 60, quietHours: null, dailyCheckInCap: 1);
    expect(await service.allowProactive(sessionId: seo.sessionId), isFalse);
    await passAt(DateTime(2026, 12, 8, 11));
    expect(notices.sent, hasLength(2));
  });

  test("only agent wake-ups are limited: the orchestrator's and other sessions' pass and use nothing", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null, dailyCheckInCap: 1);

    expect(await service.allowProactive(sessionId: "sesori-a"), isTrue);
    expect(await service.allowProactive(sessionId: "plain"), isTrue);
    expect(await service.allowProactive(sessionId: seo.sessionId), isTrue);
    expect(await service.allowProactive(sessionId: billing.sessionId), isFalse);
  });

  test("quiet hours hold check-ins and agent wake-ups until they end", () async {
    await useSettings(
      cadenceMinutes: 60,
      quietHours: const CheckInQuietHours(startMinute: 20 * 60, endMinute: 8 * 60),
    );
    await passAt(DateTime(2026, 12, 8, 18));

    await passAt(DateTime(2026, 12, 8, 21));
    await passAt(DateTime(2026, 12, 9, 7, 59));
    expect(notices.sent, isEmpty);
    expect(await service.allowProactive(sessionId: seo.sessionId), isFalse);

    await passAt(DateTime(2026, 12, 9, 8));
    expect(notices.sent, hasLength(2));
    expect(await service.allowProactive(sessionId: seo.sessionId), isTrue);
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

  test("an agent wakes at most once per cadence, and not while it is paused", () async {
    await useSettings(cadenceMinutes: 60, quietHours: null);

    expect(await service.allowProactive(sessionId: seo.sessionId), isTrue);
    now = DateTime(2026, 12, 8, 9, 59);
    expect(await service.allowProactive(sessionId: seo.sessionId), isFalse);
    now = DateTime(2026, 12, 8, 10);
    expect(await service.allowProactive(sessionId: seo.sessionId), isTrue);

    await agents.setPause(
      agentId: billing.id,
      pause: SesoriAgentPause(pausedAt: DateTime.utc(2026, 12, 8, 8), reason: "Waiting on a To-do"),
    );
    expect(await service.allowProactive(sessionId: billing.sessionId), isFalse);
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
    expect(await service.allowProactive(sessionId: seo.sessionId), isTrue);
    expect(service.allowAutoWake(), isFalse);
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
