import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/foundation/control_channel_client.dart";
import "package:sesori_bridge/src/services/desktop_update_restart_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/fake_control_channel_client.dart";

const DesktopUpdateVersion _update = DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: null);
const DesktopUpdateVersion _newerUpdate = DesktopUpdateVersion(version: "1.11.1", internalBuildNumber: null);
const Duration _idleWindow = DesktopUpdateRestartService.idleWindow;

const _impact = RestartImpact(
  commandCount: 1,
  commandNames: ["npm run dev"],
  subAgentCount: 0,
  subAgentsResumable: true,
  requestCount: 0,
  secretCount: 0,
  scheduledJobCount: 0,
  scheduledJobNames: [],
  unseenPluginIds: [],
  agentTurnRunning: false,
);

void main() {
  group("DesktopUpdateRestartService", () {
    late FakeControlChannelClient client;
    late DesktopUpdateRestartService service;
    late List<DesktopUpdateOffer> changes;
    late List<Object> announced;

    setUp(() {
      client = FakeControlChannelClient();
      service = DesktopUpdateRestartService(client: client);
      changes = [];
      service.changes.listen(changes.add);
      announced = [];
      service.changes.listen(announced.add);
      service.idleRestarts.listen(announced.add);
    });

    int restartsSent() => client.sentMessages.whereType<ControlRestartToUpdate>().length;

    test("starts with no offer and follows Desktop's ready update", () {
      fakeAsync((async) {
        expect(service.currentOffer, const DesktopUpdateOffer.none());

        service.handleUpdateAvailability(ready: _update);
        service.handleUpdateAvailability(ready: _update);
        service.handleUpdateAvailability(ready: null);
        async.flushMicrotasks();

        expect(changes, const [DesktopUpdateOffer.ready(update: _update), DesktopUpdateOffer.none()]);
      });
    });

    test("tells Desktop what a restart stops, and that it can't before the bridge is composed", () async {
      await service.handleRestartImpactRequest(id: "early");
      service.provideRestartImpact(impact: () async => _impact);
      await service.handleRestartImpactRequest(id: "ready");
      service.provideRestartImpact(impact: () => Future.error(StateError("no list")));
      await service.handleRestartImpactRequest(id: "failed");

      expect(client.sentMessages, const [
        ControlMessage.restartImpactResponse(id: "early", impact: null),
        ControlMessage.restartImpactResponse(id: "ready", impact: _impact),
        ControlMessage.restartImpactResponse(id: "failed", impact: null),
      ]);
    });

    test("a restart without a ready update is refused", () {
      expect(
        () => service.requestRestart(timing: DesktopRestartTiming.now),
        throwsA(isA<DesktopUpdateNotReadyException>()),
      );
      expect(
        () => service.requestRestart(timing: DesktopRestartTiming.whenIdle),
        throwsA(isA<DesktopUpdateNotReadyException>()),
      );
      expect(client.sentFrames, isEmpty);
    });

    test("now sends restart_to_update and keeps the offer ready", () {
      service.handleUpdateAvailability(ready: _update);

      final offer = service.requestRestart(timing: DesktopRestartTiming.now);

      expect(restartsSent(), 1);
      expect(offer, const DesktopUpdateOffer.ready(update: _update));
    });

    test("now with the channel down propagates and leaves a pending request waiting", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        client.throwOnSend = true;

        expect(
          () => service.requestRestart(timing: DesktopRestartTiming.now),
          throwsA(isA<ControlChannelNotConnectedException>()),
        );
        expect(service.currentOffer, const DesktopUpdateOffer.restartWhenIdle(update: _update));

        client.throwOnSend = false;
        async.elapse(_idleWindow);
        expect(restartsSent(), 1);
      });
    });

    test("when idle with nothing running restarts after the idle window from the request", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        service.handleProjectsSummary(summary: _summary(running: 0, idle: 0));
        async.elapse(const Duration(hours: 1));

        final offer = service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        expect(offer, const DesktopUpdateOffer.restartWhenIdle(update: _update));

        async.elapse(_idleWindow - const Duration(seconds: 1));
        expect(restartsSent(), 0);
        async.elapse(const Duration(seconds: 1));
        expect(restartsSent(), 1);
        expect(service.currentOffer, const DesktopUpdateOffer.ready(update: _update));
        // Clients learn the restart was sent before the offer reads ready again.
        expect(announced.skip(announced.length - 2), [_update, const DesktopUpdateOffer.ready(update: _update)]);
      });
    });

    test("running activity resets the idle clock and the last session finishing starts it fresh", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        service.handleProjectsSummary(summary: _summary(running: 1, idle: 0));
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.elapse(_idleWindow * 2);
        expect(restartsSent(), 0);

        service.handleProjectsSummary(summary: _summary(running: 0, idle: 0));
        async.elapse(const Duration(minutes: 10));
        service.handleProjectsSummary(summary: _summary(running: 1, idle: 0));
        async.elapse(const Duration(minutes: 10));
        service.handleProjectsSummary(summary: _summary(running: 0, idle: 0));
        async.elapse(const Duration(minutes: 10));
        // A summary that changes nothing keeps the running clock.
        service.handleProjectsSummary(summary: _summary(running: 0, idle: 0));
        async.elapse(_idleWindow - const Duration(minutes: 10) - const Duration(seconds: 1));
        expect(restartsSent(), 0);

        async.elapse(const Duration(seconds: 1));
        expect(restartsSent(), 1);
      });
    });

    test("an idle session that is not running does not hold the clock", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        service.handleProjectsSummary(summary: _summary(running: 0, idle: 2));
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);

        async.elapse(_idleWindow);
        expect(restartsSent(), 1);
      });
    });

    test("cancel returns to ready and stops the clock", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);

        final offer = service.cancelPendingRestart();
        async.elapse(_idleWindow * 2);

        expect(offer, const DesktopUpdateOffer.ready(update: _update));
        expect(restartsSent(), 0);
        expect(announced.whereType<DesktopUpdateVersion>(), isEmpty);
      });
    });

    test("cancel without a pending request changes nothing", () {
      expect(service.cancelPendingRestart(), const DesktopUpdateOffer.none());
      service.handleUpdateAvailability(ready: _update);
      expect(service.cancelPendingRestart(), const DesktopUpdateOffer.ready(update: _update));
    });

    test("a newer update while a request waits keeps it waiting with the new version", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.elapse(const Duration(minutes: 10));

        service.handleUpdateAvailability(ready: _newerUpdate);
        expect(service.currentOffer, const DesktopUpdateOffer.restartWhenIdle(update: _newerUpdate));

        async.elapse(const Duration(minutes: 5));
        expect(restartsSent(), 1);
        expect(service.currentOffer, const DesktopUpdateOffer.ready(update: _newerUpdate));
      });
    });

    test("losing the ready update clears a waiting request and its clock", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);

        service.handleUpdateAvailability(ready: null);
        async.elapse(_idleWindow * 2);

        expect(service.currentOffer, const DesktopUpdateOffer.none());
        expect(restartsSent(), 0);
        service.handleUpdateAvailability(ready: _update);
        expect(service.currentOffer, const DesktopUpdateOffer.ready(update: _update));
      });
    });

    test("a fired clock whose send fails still returns to ready", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        client.throwOnSend = true;

        async.elapse(_idleWindow);
        async.flushMicrotasks();

        expect(service.currentOffer, const DesktopUpdateOffer.ready(update: _update));
        expect(changes.last, const DesktopUpdateOffer.ready(update: _update));
        expect(announced.whereType<DesktopUpdateVersion>(), isEmpty, reason: "nothing was sent");
      });
    });

    test("dispose stops a waiting clock", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);

        service.dispose();
        async.elapse(_idleWindow * 2);

        expect(restartsSent(), 0);
      });
    });
  });
}

SesoriProjectsSummary _summary({required int running, required int idle}) => SesoriProjectsSummary(
  projects: [
    ProjectActivitySummary(
      id: "project",
      activeSessions: [
        for (var index = 0; index < running; index++)
          ActiveSession(
            id: "running-$index",
            mainAgentRunning: true,
            lastUserActivityAt: null,
            updatedAt: null,
            sending: null,
          ),
        for (var index = 0; index < idle; index++)
          ActiveSession(
            id: "idle-$index",
            awaitingInput: true,
            lastUserActivityAt: null,
            updatedAt: null,
            sending: null,
          ),
      ],
    ),
  ],
);
