import "dart:convert";

import "package:sesori_bridge/src/routing/desktop_update_handlers.dart";
import "package:sesori_bridge/src/services/desktop_update_restart_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_control_channel_client.dart";
import "routing_test_helpers.dart";

const DesktopUpdateVersion _update = DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: 4);

void main() {
  late FakeControlChannelClient client;
  late DesktopUpdateRestartService service;

  setUp(() {
    client = FakeControlChannelClient();
    service = DesktopUpdateRestartService(client: client);
    addTearDown(service.dispose);
  });

  DesktopUpdateOffer offerOf(RelayResponse response) =>
      DesktopUpdateOffer.fromJson(jsonDecodeMap(response.body ?? fail("missing body")));

  Future<RelayResponse> restart({required DesktopRestartTiming timing}) =>
      RestartDesktopToUpdateHandler(service: service).routeForTest(
        makeRequest(
          "POST",
          "/desktop-update/restart",
          body: jsonEncode(RestartToUpdateRequest(timing: timing).toJson()),
        ),
      );

  test("GET returns the current offer", () async {
    final handler = GetDesktopUpdateHandler(service: service);
    final request = makeRequest("GET", "/desktop-update");
    expect(handler.canHandle(request), isTrue);

    expect(offerOf(await handler.routeForTest(request)), const DesktopUpdateOffer.none());
    service.handleUpdateAvailability(ready: _update);
    final response = await handler.routeForTest(request);

    expect(response.status, 200);
    expect(offerOf(response), const DesktopUpdateOffer.ready(update: _update));
  });

  test("POST when idle returns the waiting offer", () async {
    service.handleUpdateAvailability(ready: _update);

    final response = await restart(timing: DesktopRestartTiming.whenIdle);

    expect(response.status, 200);
    expect(offerOf(response), const DesktopUpdateOffer.restartWhenIdle(update: _update, waitingFor: null));
  });

  test("POST now asks Desktop to restart", () async {
    service.handleUpdateAvailability(ready: _update);

    final response = await restart(timing: DesktopRestartTiming.now);

    expect(response.status, 200);
    expect(client.sentMessages, contains(const ControlMessage.restartToUpdate()));
  });

  test("POST without a ready update is a conflict", () async {
    final response = await restart(timing: DesktopRestartTiming.now);

    expect(response.status, 409);
    expect(client.sentFrames, isEmpty);
  });

  test("POST now while Desktop is unreachable is unavailable", () async {
    service.handleUpdateAvailability(ready: _update);
    client.throwOnSend = true;

    final response = await restart(timing: DesktopRestartTiming.now);

    expect(response.status, 503);
    expect(service.currentOffer, const DesktopUpdateOffer.ready(update: _update));
  });

  test("POST with an unknown timing is a bad request", () async {
    final response = await RestartDesktopToUpdateHandler(service: service).routeForTest(
      makeRequest("POST", "/desktop-update/restart", body: jsonEncode({"timing": "later"})),
    );

    expect(response.status, 400);
  });

  test("DELETE cancels a waiting restart without a body", () async {
    service.handleUpdateAvailability(ready: _update);
    await service.requestRestart(timing: DesktopRestartTiming.whenIdle);
    final handler = CancelDesktopRestartHandler(service: service);
    final request = makeRequest("DELETE", "/desktop-update/restart");
    expect(handler.canHandle(request), isTrue);
    expect(RestartDesktopToUpdateHandler(service: service).canHandle(request), isFalse);

    final response = await handler.routeForTest(request);

    expect(response.status, 200);
    expect(offerOf(response), const DesktopUpdateOffer.ready(update: _update));
  });
}
