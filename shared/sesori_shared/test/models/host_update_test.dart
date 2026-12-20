import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("HostUpdateStatus", () {
    test("every status round-trips through JSON", () {
      const statuses = [
        HostUpdateStatus.idle(),
        HostUpdateStatus.checking(),
        HostUpdateStatus.upToDate(),
        HostUpdateStatus.installed(version: "1.12.0"),
        HostUpdateStatus.installed(version: "1.12.0", restartable: true),
        HostUpdateStatus.systemManaged(),
        HostUpdateStatus.needsActionOnComputer(),
        HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.developmentBuild),
        HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.notManagedInstall),
        HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.npmPackagePayload),
        HostUpdateStatus.failed(detail: "a network error occurred"),
      ];
      for (final status in statuses) {
        expect(HostUpdateStatus.fromJson(status.toJson()), status);
      }
    });

    test("statuses and blockers use snake-case wire values", () {
      expect(const HostUpdateStatus.upToDate().toJson()["status"], "up_to_date");
      expect(const HostUpdateStatus.systemManaged().toJson()["status"], "system_managed");
      expect(const HostUpdateStatus.needsActionOnComputer().toJson()["status"], "needs_action_on_computer");
      expect(const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.npmPackagePayload).toJson(), {
        "status": "cannot_update",
        "reason": "npm_package_payload",
      });
    });

    test("an install from a bridge that doesn't say whether it restarts isn't restartable", () {
      expect(
        HostUpdateStatus.fromJson({"status": "installed", "version": "1.12.0"}),
        const HostUpdateStatus.installed(version: "1.12.0"),
      );
    });

    test("a status this client doesn't know reads as unknown", () {
      expect(HostUpdateStatus.fromJson({"status": "downloading"}), const HostUpdateStatus.unknown());
    });

    test("a blocker this client doesn't know reads as unknown", () {
      expect(
        HostUpdateStatus.fromJson({"status": "cannot_update", "reason": "read_only_volume"}),
        const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.unknown),
      );
    });
  });

  test("hostUpdate.changed round-trips through JSON", () {
    const event = SesoriSseEvent.hostUpdateChanged(status: HostUpdateStatus.installed(version: "1.12.0"));

    expect(event.toJson()["type"], "hostUpdate.changed");
    expect(SesoriSseEvent.fromJson(event.toJson()), event);
  });

  test("the update check control messages round-trip through JSON", () {
    const messages = [
      ControlMessage.checkForUpdates(),
      ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.ready),
      ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.upToDate),
      ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.systemManaged),
      ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.failed),
      ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.developmentBuild),
      ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.needsAuthorization),
    ];
    for (final message in messages) {
      expect(ControlMessage.fromJson(message.toJson()), message);
    }
    expect(const ControlMessage.checkForUpdates().toJson()["type"], "check_for_updates");
    expect(
      const ControlMessage.updateCheckFinished(result: DesktopUpdateCheckResult.upToDate).toJson(),
      {"type": "update_check_finished", "result": "up_to_date"},
    );
  });
}
