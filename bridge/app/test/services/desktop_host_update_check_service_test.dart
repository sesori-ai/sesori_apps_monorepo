import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/services/desktop_host_update_check_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/fake_control_channel_client.dart";

void main() {
  late FakeControlChannelClient client;
  late DesktopHostUpdateCheckService checkService;

  setUp(() {
    client = FakeControlChannelClient();
    checkService = DesktopHostUpdateCheckService(client: client);
  });

  test("rests at idle", () async {
    expect(await checkService.restingStatus(), const HostUpdateStatus.idle());
  });

  test("asks Desktop to check and maps every answer", () async {
    const cases = <DesktopUpdateCheckResult, HostUpdateStatus>{
      DesktopUpdateCheckResult.ready: HostUpdateStatus.idle(),
      DesktopUpdateCheckResult.upToDate: HostUpdateStatus.upToDate(),
      DesktopUpdateCheckResult.systemManaged: HostUpdateStatus.systemManaged(),
      DesktopUpdateCheckResult.developmentBuild: HostUpdateStatus.cannotUpdate(
        reason: HostUpdateBlocker.developmentBuild,
      ),
      DesktopUpdateCheckResult.needsAuthorization: HostUpdateStatus.needsActionOnComputer(),
      DesktopUpdateCheckResult.failed: HostUpdateStatus.failed(detail: "Sesori Desktop couldn't check for updates"),
    };
    for (final MapEntry(key: result, value: status) in cases.entries) {
      client.sentFrames.clear();
      final check = checkService.check();
      await pumpEventQueue();
      expect(client.sentMessages, const [ControlMessage.checkForUpdates()]);

      checkService.handleCheckFinished(result: result);
      expect(await check, status, reason: "$result");
    }
  });

  test("fails at once when Desktop isn't reachable", () async {
    client.throwOnSend = true;

    expect(await checkService.check(), const HostUpdateStatus.failed(detail: "couldn't reach Sesori Desktop"));
  });

  test("fails when Desktop never answers", () {
    fakeAsync((async) {
      final checkService = DesktopHostUpdateCheckService(client: client);
      HostUpdateStatus? status;
      unawaited(checkService.check().then((value) => status = value));
      async.elapse(DesktopHostUpdateCheckService.answerTimeout - const Duration(seconds: 1));
      expect(status, isNull);

      async.elapse(const Duration(seconds: 1));
      expect(status, const HostUpdateStatus.failed(detail: "Sesori Desktop didn't answer the update check"));
    });
  });

  test("an answer nobody waits for is ignored", () {
    checkService.handleCheckFinished(result: DesktopUpdateCheckResult.upToDate);
  });
}
