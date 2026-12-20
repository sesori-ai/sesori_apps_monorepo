import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/services/cli_host_update_check_adapter.dart";
import "package:sesori_bridge/src/updater/foundation/update_policy.dart";
import "package:sesori_bridge/src/updater/models/update_cycle_outcome.dart";
import "package:sesori_bridge/src/updater/services/update_lifecycle_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _FakeLifecycle() implements UpdateLifecycleService {
  String? pending;
  UpdateCycleOutcome outcome = const UpdateCycleNoNewerRelease();
  int runCount = 0;
  final StreamController<UpdateCycleOutcome> outcomeController = StreamController<UpdateCycleOutcome>.broadcast();

  @override
  Future<String?> pendingInstallVersion() async => pending;

  @override
  Future<UpdateCycleOutcome> runNow() async {
    runCount++;
    return outcome;
  }

  @override
  Stream<UpdateCycleOutcome> get outcomes => outcomeController.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeLifecycle lifecycle;
  var cleanExits = 0;

  setUp(() {
    lifecycle = _FakeLifecycle();
    cleanExits = 0;
  });

  CliHostUpdateCheckAdapter checkServiceWith({ManagedInstallBlocker? blocker, bool restartsOnCleanExit = false}) =>
      CliHostUpdateCheckAdapter(
        lifecycle: lifecycle,
        blocker: blocker,
        restartsOnCleanExit: restartsOnCleanExit,
        requestCleanExit: () async => cleanExits++,
      );

  group("restingStatus", () {
    test("names each blocker", () async {
      expect(
        await checkServiceWith(blocker: ManagedInstallBlocker.npmPackagePayload).restingStatus(),
        const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.npmPackagePayload),
      );
      expect(
        await checkServiceWith(blocker: ManagedInstallBlocker.notManagedInstall).restingStatus(),
        const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.notManagedInstall),
      );
    });

    test("reports a pending install, otherwise idle", () async {
      expect(await checkServiceWith().restingStatus(), const HostUpdateStatus.idle());
      lifecycle.pending = "1.2.0";
      expect(await checkServiceWith().restingStatus(), const HostUpdateStatus.installed(version: "1.2.0"));
    });
  });

  test("maps every cycle outcome, and only no newer release to up to date", () async {
    final cases = <UpdateCycleOutcome, HostUpdateStatus>{
      const UpdateCycleApplied(version: "1.2.0"): const HostUpdateStatus.installed(version: "1.2.0"),
      const UpdateCycleNoNewerRelease(): const HostUpdateStatus.upToDate(),
      const UpdateCycleLockBusy(): const HostUpdateStatus.failed(
        detail: "another update is already running on this computer",
      ),
      const UpdateCycleTransientFailure(reason: "offline"): const HostUpdateStatus.failed(detail: "offline"),
      const UpdateCycleCancelled(): const HostUpdateStatus.failed(detail: "the bridge is shutting down"),
      const UpdateCycleFailed(reason: "disk full"): const HostUpdateStatus.failed(detail: "disk full"),
    };
    for (final MapEntry(key: outcome, value: status) in cases.entries) {
      lifecycle.outcome = outcome;
      expect(await checkServiceWith().check(), status, reason: "$outcome");
    }
  });

  test("a background install signals a host change; other outcomes don't", () async {
    final checkService = checkServiceWith();
    var changes = 0;
    checkService.hostChanged.listen((_) => changes++);

    lifecycle.outcomeController
      ..add(const UpdateCycleNoNewerRelease())
      ..add(const UpdateCycleTransientFailure(reason: "offline"))
      ..add(const UpdateCycleApplied(version: "1.2.0"));
    await pumpEventQueue();

    expect(changes, 1);
  });

  group("restart", () {
    test("an install under a systemd unit that restarts is restartable and exits cleanly", () {
      fakeAsync((async) {
        lifecycle.pending = "1.2.0";
        final adapter = checkServiceWith(restartsOnCleanExit: true);
        HostUpdateStatus? resting;
        bool? accepted;
        adapter.restingStatus().then((status) => resting = status);
        adapter.restart().then((value) => accepted = value);
        async.flushMicrotasks();

        expect(resting, const HostUpdateStatus.installed(version: "1.2.0", restartable: true));
        expect(accepted, isTrue);
        // The 202 leaves before the exit.
        expect(cleanExits, 0);
        async.elapse(const Duration(seconds: 1));
        expect(cleanExits, 1);
      });
    });

    test("never restarts without such a unit or without an install", () {
      fakeAsync((async) {
        lifecycle.pending = "1.2.0";
        bool? withoutUnit;
        checkServiceWith().restart().then((value) => withoutUnit = value);
        lifecycle.pending = null;
        bool? withoutInstall;
        checkServiceWith(restartsOnCleanExit: true).restart().then((value) => withoutInstall = value);
        async.elapse(const Duration(seconds: 2));

        expect(withoutUnit, isFalse);
        expect(withoutInstall, isFalse);
        expect(cleanExits, 0);
      });
    });
  });
}
