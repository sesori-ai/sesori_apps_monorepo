import "dart:async";
import "dart:io";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/disk_space_api.dart";
import "package:sesori_bridge/src/push/push_dispatcher.dart";
import "package:sesori_bridge/src/push/push_send_outcome.dart";
import "package:sesori_bridge/src/repositories/disk_space_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/low_disk_space_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/user_notification_service.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriNotificationKind;
import "package:test/test.dart";

import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

const int _gib = 1024 * 1024 * 1024;

void main() {
  late AppDatabase db;
  late SesoriProfileRepository profiles;
  late SesoriAgentRepository agents;
  late _Disk disk;
  late _Notices notices;
  late _Notifications notifications;
  late LowDiskSpaceService service;

  Future<void> checkAt({required int free, int total = 500 * _gib}) async {
    disk
      ..free = free
      ..total = total;
    await service.check();
    await pumpEventQueue();
  }

  List<String> summaries() => [for (final sent in notices.sent) sent.notice.summary];

  Future<void> addOrchestrator() async {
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
  }

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    disk = _Disk();
    notices = _Notices();
    notifications = _Notifications();
    service = LowDiskSpaceService(
      disk: disk,
      profiles: profiles,
      agents: agents,
      notices: notices,
      notifications: notifications,
    );
  });

  test("a fall with no orchestrator yet stays pending until one exists", () async {
    await checkAt(free: _gib ~/ 2);
    expect(notices.sent, isEmpty);
    expect(notifications.sent, isEmpty);

    await addOrchestrator();
    await checkAt(free: _gib ~/ 2);

    expect(summaries(), ["Disk almost full · 0.5 GiB free"]);
    expect(notifications.sent, hasLength(1));
  });

  group("with an orchestrator", () {
    setUp(addOrchestrator);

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
      expect(notices.sent.last.notice.guidance, contains("Sesori told the user's phone."));
      expect(notifications.sent, hasLength(1));
    });

    test("the critical notice says when the phone alert reached no device", () async {
      notifications.outcome = const PushNotDelivered(reason: PushUndeliveredReason.noDevice);

      await checkAt(free: _gib ~/ 2);

      final guidance = notices.sent.single.notice.guidance;
      expect(guidance, isNot(contains("told the user's phone")));
      expect(guidance, contains("phone alert reached no device (noDevice)"));
    });

    test("a phone alert that failed to send is sent again at the next check, then not again", () async {
      notifications.outcome = const PushNotDelivered(reason: PushUndeliveredReason.pushError);
      await checkAt(free: _gib ~/ 2);
      expect(notices.sent.single.notice.guidance, contains("phone alert failed to send"));

      notifications.outcome = const PushSent(devices: 1);
      await checkAt(free: _gib ~/ 2);
      await checkAt(free: _gib ~/ 2);

      expect(notifications.sent, hasLength(2));
      expect(notices.sent, hasLength(1));
    });

    test("a To-do insert failing on the full disk still pushes the phone and tells Sesori", () async {
      final push = _Push();
      service = LowDiskSpaceService(
        disk: disk,
        profiles: profiles,
        agents: agents,
        notices: notices,
        notifications: UserNotificationService(
          agents: agents,
          todos: _UnusedTodos(),
          inbox: _FullDiskInbox(),
          push: push,
        ),
      );

      await checkAt(free: _gib ~/ 2);

      expect(push.titles, ["Disk almost full"]);
      expect(summaries(), ["Disk almost full · 0.5 GiB free"]);
      expect(notices.sent.single.notice.guidance, contains("Sesori told the user's phone."));
    });

    test("a small disk warns at a tenth of its size and goes critical at a fiftieth", () async {
      const total = 10 * _gib;
      await checkAt(free: 3 * _gib, total: total);
      expect(notices.sent, isEmpty);

      await checkAt(free: total ~/ 10 - 1, total: total);
      expect(summaries(), ["Disk space low · 1.0 GiB free"]);
      expect(notifications.sent, isEmpty);

      await checkAt(free: total ~/ 50 - 1, total: total);
      expect(summaries().last, "Disk almost full · 0.2 GiB free");
      expect(notifications.sent, hasLength(1));
    });

    test("both notices have Sesori ask before removing a worktree", () async {
      await checkAt(free: 4 * _gib);
      await checkAt(free: _gib ~/ 2);

      expect(notices.sent, hasLength(2));
      for (final sent in notices.sent) {
        expect(sent.notice.guidance, contains("Never remove a worktree, or anything else, without asking"));
        expect(sent.notice.guidance, contains("ask the user first, with a list"));
      }
    });

    test("a fall straight past both lines sends only the critical warning", () async {
      await checkAt(free: _gib ~/ 2);
      await checkAt(free: 3 * _gib);

      expect(summaries(), ["Disk almost full · 0.5 GiB free"]);
      expect(notifications.sent, hasLength(1));
    });

    test("a queued low warning is dropped once the fall goes critical", () async {
      notices.hold = true;
      await checkAt(free: 4 * _gib);
      await checkAt(free: _gib ~/ 2);
      await notices.release();

      expect(summaries(), ["Disk almost full · 0.5 GiB free"]);
    });

    test("queued warnings are dropped once space recovers before they are delivered", () async {
      notices.hold = true;
      await checkAt(free: 4 * _gib);
      await checkAt(free: _gib ~/ 2);
      await checkAt(free: 20 * _gib);
      await notices.release();

      expect(notices.sent, isEmpty);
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
  });
}

class _Disk() implements DiskSpaceRepository {
  int free = 0;
  int total = 500 * _gib;
  Object? error;

  @override
  String get homePath => "/Users/dev";

  @override
  Future<DiskSpace> homeSpace() async {
    if (error case final error?) throw error;
    return (freeBytes: free, totalBytes: total);
  }
}

/// Delivers at once, or, while [hold] is set, once [release] runs, as an
/// after-turn notice waits for the turn to end.
class _Notices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> sent = [];
  final List<Completer<void>> _held = [];
  bool hold = false;

  Future<void> release() async {
    for (final held in _held) {
      held.complete();
    }
    _held.clear();
    await pumpEventQueue();
  }

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    if (hold) {
      final held = Completer<void>();
      _held.add(held);
      await held.future;
    }
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    sent.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notifications() implements UserNotificationService {
  final List<String> sent = [];
  PushSendOutcome outcome = const PushSent(devices: 1);

  @override
  Future<PushSendOutcome> notifyFromBridge({
    required String profileId,
    required String alertKey,
    required String title,
    required String body,
  }) async {
    sent.add(profileId);
    return outcome;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Push() implements PushDispatcher {
  final List<String> titles = [];

  @override
  Future<PushSendOutcome> sendAgentNotification({
    required String todoId,
    required SesoriNotificationKind kind,
    required String? agentId,
    required String senderName,
    required String title,
    required String body,
  }) async {
    titles.add(title);
    return const PushSent(devices: 1);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fails every write, as SQLite does with SQLITE_FULL.
class _FullDiskInbox() implements InboxService {
  @override
  Future<Todo> fileBridgeAlertTodo({
    required String profileId,
    required String title,
    required String details,
  }) async => throw const FileSystemException("database or disk is full");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedTodos() implements TodoRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
