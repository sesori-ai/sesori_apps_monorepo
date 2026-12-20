import "package:sesori_bridge/src/updater/api/systemd_unit_api.dart";
import "package:sesori_bridge/src/updater/repositories/systemd_restart_repository.dart";
import "package:test/test.dart";

import "../helpers/log_capture.dart";

const _systemService = "0::/system.slice/sesori-bridge.service\n";
const _userService = "0::/user.slice/user-1000.slice/user@1000.service/app.slice/sesori-bridge.service\n";

class _FakeSystemdUnitApi({required final String _cgroup, required final String? _restart}) implements SystemdUnitApi {
  final List<({String unit, bool userManager})> reads = [];

  @override
  Future<String> readOwnCgroup() async => _cgroup;

  @override
  Future<String?> readRestartSetting({required String unit, required bool userManager}) async {
    reads.add((unit: unit, userManager: userManager));
    return _restart;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<bool> restarts({
    String cgroup = _systemService,
    String? restart = "always",
    Map<String, String> environment = const {"INVOCATION_ID": "abc"},
    bool isLinux = true,
  }) => SystemdRestartRepository(
    api: _FakeSystemdUnitApi(cgroup: cgroup, restart: restart),
    environment: environment,
    isLinux: isLinux,
  ).restartsOnCleanExit();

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
      expect(await restarts(restart: value), answer, reason: value);
    }
  });

  test("an unknown Restart= value is reported and never offers a restart", () async {
    final logs = captureLogOutput();

    expect(await restarts(restart: "on-sunday"), isFalse);
    expect(logs.text, contains("Unknown systemd Restart= value 'on-sunday'"));
  });

  test("not under systemd, or not on Linux, never asks", () async {
    final api = _FakeSystemdUnitApi(cgroup: _systemService, restart: "always");

    expect(
      await SystemdRestartRepository(api: api, environment: const {}, isLinux: true).restartsOnCleanExit(),
      isFalse,
    );
    expect(
      await SystemdRestartRepository(
        api: api,
        environment: const {"INVOCATION_ID": "abc"},
        isLinux: false,
      ).restartsOnCleanExit(),
      isFalse,
    );
    expect(api.reads, isEmpty);
    expect(await restarts(environment: const {"NOTIFY_SOCKET": "/run/notify"}), isTrue);
  });

  test("reads a user unit from the user manager and a system unit from the system one", () async {
    final user = _FakeSystemdUnitApi(cgroup: _userService, restart: "always");
    await SystemdRestartRepository(
      api: user,
      environment: const {"INVOCATION_ID": "abc"},
      isLinux: true,
    ).restartsOnCleanExit();
    final system = _FakeSystemdUnitApi(cgroup: _systemService, restart: "always");
    await SystemdRestartRepository(
      api: system,
      environment: const {"INVOCATION_ID": "abc"},
      isLinux: true,
    ).restartsOnCleanExit();

    expect(user.reads.single, (unit: "sesori-bridge.service", userManager: true));
    expect(system.reads.single, (unit: "sesori-bridge.service", userManager: false));
  });

  test("any doubt about the unit answers no", () async {
    // A terminal session scope, a process in a sub-cgroup, and an unreadable setting.
    expect(await restarts(cgroup: "0::/user.slice/user-1000.slice/session-2.scope\n"), isFalse);
    expect(await restarts(cgroup: "0::/system.slice/sesori-bridge.service/worker\n"), isFalse);
    expect(await restarts(cgroup: "0::/user.slice/user-1000.slice/user@1000.service\n"), isFalse);
    expect(await restarts(restart: null), isFalse);
  });
}
