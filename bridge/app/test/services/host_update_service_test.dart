import "dart:async";

import "package:sesori_bridge/src/services/host_update_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/fake_host_update_check_service.dart";

void main() {
  late FakeHostUpdateCheckService checkService;
  late HostUpdateService service;
  late List<HostUpdateStatus> emitted;

  setUp(() {
    checkService = FakeHostUpdateCheckService();
    service = HostUpdateService(checkService: checkService);
    emitted = [];
    service.changes.listen(emitted.add);
  });

  tearDown(() => service.dispose());

  test("reports the resting status before any check", () async {
    expect(await service.currentStatus(), const HostUpdateStatus.idle());

    checkService.resting = const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.notManagedInstall);
    expect(
      await service.currentStatus(),
      const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.notManagedInstall),
    );
  });

  test("emits checking, then the outcome, and keeps the outcome", () async {
    final answer = Completer<HostUpdateStatus>();
    checkService.onCheck = () => answer.future;

    service.startCheck();
    await pumpEventQueue();
    expect(emitted, [const HostUpdateStatus.checking()]);
    expect(await service.currentStatus(), const HostUpdateStatus.checking());

    answer.complete(const HostUpdateStatus.upToDate());
    await pumpEventQueue();
    expect(emitted, [const HostUpdateStatus.checking(), const HostUpdateStatus.upToDate()]);
    expect(await service.currentStatus(), const HostUpdateStatus.upToDate());
  });

  test("a second check while one runs joins it", () async {
    final answer = Completer<HostUpdateStatus>();
    checkService.onCheck = () => answer.future;

    service.startCheck();
    service.startCheck();
    await pumpEventQueue();
    service.startCheck();
    answer.complete(const HostUpdateStatus.upToDate());
    await pumpEventQueue();

    expect(checkService.checkCount, 1);
    expect(emitted, [const HostUpdateStatus.checking(), const HostUpdateStatus.upToDate()]);
  });

  test("a blocked or already installed host reports that without checking", () async {
    for (final resting in const [
      HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.npmPackagePayload),
      HostUpdateStatus.installed(version: "1.2.0"),
    ]) {
      checkService.resting = resting;
      emitted.clear();
      service.startCheck();
      await pumpEventQueue();

      expect(emitted, [const HostUpdateStatus.checking(), resting]);
      expect(await service.currentStatus(), resting);
    }
    expect(checkService.checkCount, 0);
  });

  test("a pending install outranks an older outcome", () async {
    checkService.onCheck = () async => const HostUpdateStatus.upToDate();
    service.startCheck();
    await pumpEventQueue();

    checkService.resting = const HostUpdateStatus.installed(version: "1.2.0");
    expect(await service.currentStatus(), const HostUpdateStatus.installed(version: "1.2.0"));
  });

  test("a check that throws ends as failed", () async {
    checkService.onCheck = () async => throw StateError("boom");

    service.startCheck();
    await pumpEventQueue();

    expect(emitted.last, isA<HostUpdateFailed>());
    expect(await service.currentStatus(), isA<HostUpdateFailed>());
  });

  test("a change the host made on its own is published", () async {
    checkService.resting = const HostUpdateStatus.installed(version: "1.3.0");
    checkService.emitHostChange();
    await pumpEventQueue();

    expect(emitted, [const HostUpdateStatus.installed(version: "1.3.0")]);
  });
}
