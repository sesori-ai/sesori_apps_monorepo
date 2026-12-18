import "dart:async";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/disk_space_api.dart";
import "package:sesori_bridge/src/push/push_send_outcome.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/services/low_disk_space_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/user_notification_service.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriNotificationKind;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;
import "package:test/test.dart";

import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

const int _gib = 1024 * 1024 * 1024;

void main() {
  late AppDatabase db;
  late _Disk disk;
  late _Notices notices;
  late _Notifications notifications;
  late LowDiskSpaceService service;

  Future<void> checkAt({required int free}) async {
    disk.free = free;
    await service.check();
    await pumpEventQueue();
  }

  List<String> summaries() => [for (final sent in notices.sent) sent.notice.summary];

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profiles = await loadTestSesoriProfiles(database: db);
    final agents = await loadTestSesoriAgents(database: db);
    disk = _Disk();
    notices = _Notices();
    notifications = _Notifications();
    service = LowDiskSpaceService(
      disk: disk,
      path: "/Users/dev",
      profiles: profiles,
      agents: agents,
      notices: notices,
      notifications: notifications,
    );
    final profileId = (await profiles.createProfile(
      name: "A",
      orchestratorPluginId: "fake",
      orchestratorAccountId: null,
    )).id;
    await insertTestSession(
      db: db,
      sessionId: "sesori",
      backendSessionId: "backend-sesori",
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
    await agents.addAgent(
      profileId: profileId,
      role: SesoriAgentRole.orchestrator,
      name: "Sesori",
      label: null,
      sessionId: "sesori",
      pluginId: "fake",
    );
  });

  test("plenty of space sends nothing", () async {
    await checkAt(free: 40 * _gib);

    expect(notices.sent, isEmpty);
    expect(notifications.sent, isEmpty);
  });

  test("falling below the warning line tells Sesori once, after its turn, and not the phone", () async {
    await checkAt(free: 40 * _gib);
    await checkAt(free: 4 * _gib);
    await checkAt(free: 3 * _gib);

    expect(summaries(), ["Disk space low · 4.0 GiB free"]);
    expect(notices.sent.single.sessionId, "sesori");
    expect(notices.sent.single.timing, SessionNoticeTiming.afterTurn);
    expect(notifications.sent, isEmpty);
  });

  test("falling below the critical line tells Sesori and the phone once", () async {
    await checkAt(free: 4 * _gib);
    await checkAt(free: _gib ~/ 2);
    await checkAt(free: _gib ~/ 4);

    expect(summaries(), ["Disk space low · 4.0 GiB free", "Disk almost full · 0.5 GiB free"]);
    expect(notifications.sent, hasLength(1));
    expect(notifications.sent.single.caller.sessionId, "sesori");
    expect(notifications.sent.single.kind, SesoriNotificationKind.urgent);
  });

  test("a fall straight past both lines sends only the critical warning", () async {
    await checkAt(free: _gib ~/ 2);
    await checkAt(free: 3 * _gib);

    expect(summaries(), ["Disk almost full · 0.5 GiB free"]);
    expect(notifications.sent, hasLength(1));
  });

  test("a warning re-arms only once space recovers past its line plus the margin", () async {
    await checkAt(free: 4 * _gib);
    // Back above the line, but within the margin: no new warning on the next fall.
    await checkAt(free: 5 * _gib + _gib ~/ 4);
    await checkAt(free: 4 * _gib);
    expect(summaries(), hasLength(1));

    await checkAt(free: 6 * _gib);
    await checkAt(free: 4 * _gib);
    expect(summaries(), hasLength(2));
  });

  test("the critical warning re-arms on its own once space recovers past 1 GiB plus the margin", () async {
    await checkAt(free: _gib ~/ 2);
    await checkAt(free: 2 * _gib);
    await checkAt(free: _gib ~/ 2);

    expect(summaries(), ["Disk almost full · 0.5 GiB free", "Disk almost full · 0.5 GiB free"]);
    expect(notifications.sent, hasLength(2));
  });

  test("a failing read sends nothing and does not throw", () async {
    disk.error = const FormatException("bad df");
    await service.check();

    expect(notices.sent, isEmpty);
  });
}

class _Disk() implements DiskSpaceApi {
  int free = 0;
  Object? error;

  @override
  Future<int> freeBytes({required String path}) async {
    if (error case final error?) throw error;
    return free;
  }
}

class _Notices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> sent = [];

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    sent.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notifications() implements UserNotificationService {
  final List<({SesoriToolCaller caller, SesoriNotificationKind kind})> sent = [];

  @override
  Future<UserNotificationResult> notify({
    required SesoriToolCaller caller,
    required SesoriNotificationKind kind,
    required String title,
    required String body,
    required String reason,
  }) async {
    sent.add((caller: caller, kind: kind));
    return const UserNotificationFiled(outcome: PushSent(devices: 1));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
