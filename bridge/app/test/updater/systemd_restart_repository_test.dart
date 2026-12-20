import "package:sesori_bridge/src/updater/api/systemd_unit_api.dart";
import "package:sesori_bridge/src/updater/repositories/systemd_restart_repository.dart";
import "package:test/test.dart";

import "../helpers/log_capture.dart";

const _ownPid = 4242;
const _systemService = "0::/system.slice/sesori-bridge.service\n";
const _userService = "0::/user.slice/user-1000.slice/user@1000.service/app.slice/sesori-bridge.service\n";

String _show({
  String restart = "always",
  String remainAfterExit = "no",
  String preventExitStatus = "",
  int mainPid = _ownPid,
}) =>
    "Restart=$restart\nRemainAfterExit=$remainAfterExit\n"
    "RestartPreventExitStatus=$preventExitStatus\nMainPID=$mainPid\n";

class _FakeSystemdUnitApi({
  required final bool _startedBySystemd,
  required final String _cgroup,
  required final SystemctlShowOutput _output,
}) implements SystemdUnitApi {
  final List<({String unit, bool userManager, List<String> properties})> shows = [];

  @override
  bool get startedBySystemd => _startedBySystemd;

  @override
  int get ownPid => _ownPid;

  @override
  Future<String> readOwnCgroup() async => _cgroup;

  @override
  Future<SystemctlShowOutput> showUnit({
    required String unit,
    required bool userManager,
    required List<String> properties,
  }) async {
    shows.add((unit: unit, userManager: userManager, properties: properties));
    return _output;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  _FakeSystemdUnitApi api({
    bool startedBySystemd = true,
    String cgroup = _systemService,
    String? show,
    int exitCode = 0,
    String stderr = "",
  }) => _FakeSystemdUnitApi(
    startedBySystemd: startedBySystemd,
    cgroup: cgroup,
    output: (exitCode: exitCode, stdout: show ?? _show(), stderr: stderr),
  );

  Future<bool> restarts(_FakeSystemdUnitApi api) => SystemdRestartRepository(api: api).restartsOnCleanExit();

  test("restarts on a clean exit only for always and on-success", () async {
    final expected = <String, bool>{
      "always": true,
      "on-success": true,
      "no": false,
      "on-failure": false,
      "on-abnormal": false,
      "on-watchdog": false,
      "on-abort": false,
    };
    for (final MapEntry(key: value, value: answer) in expected.entries) {
      expect(
        await restarts(api(show: _show(restart: value))),
        answer,
        reason: value,
      );
    }
  });

  test("an unknown Restart= value is reported and never offers a restart", () async {
    final logs = captureLogOutput();

    expect(await restarts(api(show: _show(restart: "on-sunday"))), isFalse);
    expect(logs.text, contains("Unknown systemd Restart= value 'on-sunday'"));
  });

  test("RemainAfterExit=yes keeps the unit active after the exit, so it never restarts", () async {
    expect(await restarts(api(show: _show(remainAfterExit: "yes"))), isFalse);
  });

  test("an unknown RemainAfterExit= value is reported and never offers a restart", () async {
    final logs = captureLogOutput();

    expect(await restarts(api(show: _show(remainAfterExit: "maybe"))), isFalse);
    expect(logs.text, contains("Unknown systemd RemainAfterExit= value 'maybe'"));
  });

  test("a Restart= value that doesn't restart on a clean exit is logged with the unit", () async {
    final logs = captureLogOutput();

    expect(await restarts(api(show: _show(restart: "on-failure"))), isFalse);
    expect(logs.text, contains("sesori-bridge.service has Restart=on-failure"));
  });

  test("RemainAfterExit=yes is logged with the unit", () async {
    final logs = captureLogOutput();

    expect(await restarts(api(show: _show(remainAfterExit: "yes"))), isFalse);
    expect(logs.text, contains("sesori-bridge.service has RemainAfterExit=yes"));
  });

  test("exit status 0 in RestartPreventExitStatus is logged with the unit and the value", () async {
    final logs = captureLogOutput();

    expect(await restarts(api(show: _show(preventExitStatus: "1 0 SIGTERM"))), isFalse);
    expect(logs.text, contains("sesori-bridge.service has RestartPreventExitStatus=1 0 SIGTERM"));
  });

  test("a bridge that isn't the unit's main process never restarts it", () async {
    // Such as a bridge started from a shell inside a tmux or code-server service.
    expect(await restarts(api(show: _show(mainPid: 77))), isFalse);
    expect(await restarts(api(show: _show(mainPid: 0))), isFalse);
  });

  test("exit status 0 in RestartPreventExitStatus never offers a restart", () async {
    expect(await restarts(api(show: _show(preventExitStatus: "0"))), isFalse);
    expect(await restarts(api(show: _show(preventExitStatus: "1 0 SIGTERM"))), isFalse);
    expect(await restarts(api(show: _show(preventExitStatus: "1 SIGTERM"))), isTrue);
  });

  test("a failed systemctl is logged with its exit code and output, and answers no", () async {
    final logs = captureLogOutput();

    expect(await restarts(api(exitCode: 1, stderr: "Failed to connect to bus: No medium found")), isFalse);
    expect(logs.text, contains("exited 1: Failed to connect to bus: No medium found"));
  });

  test("a process systemd didn't start never asks", () async {
    final notSystemd = api(startedBySystemd: false);

    expect(await restarts(notSystemd), isFalse);
    expect(notSystemd.shows, isEmpty);
  });

  test("asks the user manager for a user unit and the system one for a system unit", () async {
    final user = api(cgroup: _userService);
    final system = api();
    await restarts(user);
    await restarts(system);

    expect(user.shows.single.unit, "sesori-bridge.service");
    expect(user.shows.single.userManager, isTrue);
    expect(system.shows.single.userManager, isFalse);
    expect(system.shows.single.properties, ["Restart", "RemainAfterExit", "RestartPreventExitStatus", "MainPID"]);
  });

  test("any doubt about the unit answers no", () async {
    // A terminal session scope, a process in a sub-cgroup, and the user manager itself.
    expect(await restarts(api(cgroup: "0::/user.slice/user-1000.slice/session-2.scope\n")), isFalse);
    expect(await restarts(api(cgroup: "0::/system.slice/sesori-bridge.service/worker\n")), isFalse);
    expect(await restarts(api(cgroup: "0::/user.slice/user-1000.slice/user@1000.service\n")), isFalse);
  });
}
