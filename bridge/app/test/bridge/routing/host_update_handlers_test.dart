import "package:sesori_bridge/src/routing/host_update_handlers.dart";
import "package:sesori_bridge/src/services/host_update_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_host_update_check_service.dart";
import "routing_test_helpers.dart";

void main() {
  late FakeHostUpdateCheckService checkService;
  late HostUpdateService service;

  setUp(() {
    checkService = FakeHostUpdateCheckService();
    service = HostUpdateService(checkService: checkService);
    addTearDown(service.dispose);
  });

  test("GET returns the current status", () async {
    checkService.resting = const HostUpdateStatus.installed(version: "1.2.0");
    final handler = GetHostUpdateHandler(service: service);
    final request = makeRequest("GET", "/host-update");
    expect(handler.canHandle(request), isTrue);

    final response = await handler.routeForTest(request);

    expect(response.status, 200);
    expect(
      HostUpdateStatus.fromJson(jsonDecodeMap(response.body ?? fail("missing body"))),
      const HostUpdateStatus.installed(version: "1.2.0"),
    );
  });

  test("POST starts a check and answers 202 with no status", () async {
    final emitted = <HostUpdateStatus>[];
    service.changes.listen(emitted.add);
    final handler = CheckHostUpdateHandler(service: service);
    final request = makeRequest("POST", "/host-update/check");
    expect(handler.canHandle(request), isTrue);

    final response = await handler.routeForTest(request);
    await pumpEventQueue();

    expect(response.status, 202);
    expect(response.body, isNull);
    expect(checkService.checkCount, 1);
    expect(emitted, [const HostUpdateStatus.checking(), const HostUpdateStatus.upToDate()]);
  });

  test("POST restart answers 202 where the bridge restarts, and 409 where it can't", () async {
    final handler = RestartHostUpdateHandler(service: service);
    final request = makeRequest("POST", "/host-update/restart");
    expect(handler.canHandle(request), isTrue);

    expect((await handler.routeForTest(request)).status, 409);
    checkService.restartAccepted = true;
    final accepted = await handler.routeForTest(request);
    expect(accepted.status, 202);
    expect(accepted.body, isNull);
  });
}
