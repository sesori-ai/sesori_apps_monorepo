import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/foundation/control_channel_client.dart";
import "package:sesori_bridge/src/listeners/desktop_update_restart_poll_listener.dart";
import "package:sesori_bridge/src/services/desktop_update_restart_service.dart";
import "package:sesori_bridge/src/services/restart_impact_service.dart";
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

const _nothing = RestartImpact(
  commandCount: 0,
  commandNames: [],
  subAgentCount: 0,
  subAgentsResumable: true,
  requestCount: 0,
  secretCount: 0,
  scheduledJobCount: 0,
  scheduledJobNames: [],
  unseenPluginIds: [],
  agentTurnRunning: false,
);

/// A harness that can't tell about its commands is open and idle.
const RestartHold _cursorOpen = (
  impact: _nothing,
  sessionCount: 0,
  silentPluginIds: ["cursor"],
  activityIncomplete: false,
  turnEndUnrecorded: false,
);
final RestartHold _cursorWorks = (
  impact: _nothing.copyWith(unseenPluginIds: ["cursor"]),
  sessionCount: 0,
  silentPluginIds: ["cursor"],
  activityIncomplete: false,
  turnEndUnrecorded: false,
);
const _waitsForCursor = RestartWait(
  impact: _nothing,
  sessionCount: 0,
  quietPluginIds: ["cursor"],
  activityUnavailable: false,
);

RestartHold _holds({
  RestartImpact impact = _nothing,
  int sessionCount = 0,
  bool activityIncomplete = false,
  bool turnEndUnrecorded = false,
}) => (
  impact: impact,
  sessionCount: sessionCount,
  silentPluginIds: const [],
  activityIncomplete: activityIncomplete,
  turnEndUnrecorded: turnEndUnrecorded,
);

void main() {
  group("DesktopUpdateRestartService", () {
    late FakeControlChannelClient client;
    late DesktopUpdateRestartService service;
    late List<DesktopUpdateOffer> changes;
    late List<DesktopUpdateOffer> offers;
    late List<Object> announced;
    late RestartHold hold;

    setUp(() {
      client = FakeControlChannelClient();
      service = DesktopUpdateRestartService(client: client);
      hold = _cursorOpen;
      service.provideRestartHold(hold: () async => hold);
      changes = [];
      service.changes.listen(changes.add);
      offers = [];
      service.offerBroadcasts.listen(offers.add);
      announced = [];
      service.changes.listen(announced.add);
      service.idleRestarts.listen(announced.add);
    });

    int restartsSent() => client.sentMessages.whereType<ControlRestartToUpdate>().length;

    // The recurring re-check is owned by the poll listener. Tests that rely on
    // the periodic look start it inside their fakeAsync zone so its timer runs
    // under fakeAsync control.
    void startPolling() => DesktopUpdateRestartPollListener(service: service).start();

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
      service = DesktopUpdateRestartService(client: client);
      await service.handleRestartImpactRequest(id: "early");
      service.provideRestartHold(hold: () async => _holds(impact: _impact));
      await service.handleRestartImpactRequest(id: "ready");
      service.provideRestartHold(hold: () => Future.error(StateError("no list")));
      await service.handleRestartImpactRequest(id: "failed");

      expect(client.sentMessages, const [
        ControlMessage.restartImpactResponse(id: "early", wait: null),
        ControlMessage.restartImpactResponse(
          id: "ready",
          wait: RestartWait(impact: _impact, sessionCount: 0, quietPluginIds: [], activityUnavailable: false),
        ),
        ControlMessage.restartImpactResponse(id: "failed", wait: null),
      ]);
    });

    test("tells Desktop what a when idle request would wait for, without starting its quiet window", () {
      fakeAsync((async) {
        RestartWait? answered() {
          service.handleRestartImpactRequest(id: "ask");
          async.flushMicrotasks();
          return client.sentMessages.whereType<ControlRestartImpactResponse>().last.wait;
        }

        hold = _holds(sessionCount: 1);
        expect(answered()?.sessionCount, 1);
        expect(answered()?.holdsNothing, isFalse);

        // A secret doesn't hold it up.
        hold = _holds(impact: _nothing.copyWith(secretCount: 1));
        expect(answered()?.holdsNothing, isTrue);

        hold = _cursorOpen;
        expect(answered(), _waitsForCursor);
        // Nobody watched Cursor since that answer, so the request starts over.
        async.elapse(_idleWindow);
        expect(answered(), _waitsForCursor);
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.flushMicrotasks();
        expect(restartsSent(), 0);
      });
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

    test("now sends restart_to_update and keeps the offer ready", () async {
      service.handleUpdateAvailability(ready: _update);

      final offer = await service.requestRestart(timing: DesktopRestartTiming.now);

      expect(restartsSent(), 1);
      expect(offer, const DesktopUpdateOffer.ready(update: _update));
    });

    test("now with the channel down propagates and leaves a pending request waiting", () {
      fakeAsync((async) {
        startPolling();
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.flushMicrotasks();
        client.throwOnSend = true;

        expect(
          () => service.requestRestart(timing: DesktopRestartTiming.now),
          throwsA(isA<ControlChannelNotConnectedException>()),
        );
        expect(
          service.currentOffer,
          const DesktopUpdateOffer.restartWhenIdle(update: _update, waitingFor: _waitsForCursor),
        );

        client.throwOnSend = false;
        async.elapse(_idleWindow);
        expect(restartsSent(), 1);
      });
    });

    test("when idle with nothing to lose restarts at once, also into an agent's turn and a secret", () {
      fakeAsync((async) {
        hold = _holds(impact: _nothing.copyWith(agentTurnRunning: true, secretCount: 1));
        service.handleUpdateAvailability(ready: _update);

        DesktopUpdateOffer? answer;
        service.requestRestart(timing: DesktopRestartTiming.whenIdle).then((offer) => answer = offer);
        async.flushMicrotasks();

        expect(restartsSent(), 1);
        expect(answer, const DesktopUpdateOffer.ready(update: _update));
        expect(service.currentOffer, answer);
        // Clients learn the restart was sent before the offer reads ready again.
        expect(announced.skip(announced.length - 2), [_update, const DesktopUpdateOffer.ready(update: _update)]);
      });
    });

    test("waits for whatever a restart would lose and says so", () {
      fakeAsync((async) {
        startPolling();
        for (final holding in [
          _holds(impact: _impact),
          _holds(impact: _nothing.copyWith(subAgentCount: 1)),
          _holds(impact: _nothing.copyWith(requestCount: 1)),
          _holds(impact: _nothing.copyWith(scheduledJobCount: 1)),
          _holds(sessionCount: 1),
        ]) {
          final before = restartsSent();
          hold = holding;
          service.handleUpdateAvailability(ready: _update);
          service.requestRestart(timing: DesktopRestartTiming.whenIdle);
          async.elapse(const Duration(days: 2));

          expect(restartsSent(), before, reason: "$holding");
          expect(
            service.currentOffer,
            DesktopUpdateOffer.restartWhenIdle(
              update: _update,
              waitingFor: RestartWait(
                impact: holding.impact,
                sessionCount: holding.sessionCount,
                quietPluginIds: const [],
                activityUnavailable: holding.activityIncomplete,
              ),
            ),
          );

          hold = _holds();
          async.elapse(DesktopUpdateRestartService.checkInterval);
          expect(restartsSent(), before + 1, reason: "$holding");
        }
      });
    });

    test("a harness that can't tell about its commands must be quiet for the idle window", () {
      fakeAsync((async) {
        startPolling();
        service.handleUpdateAvailability(ready: _update);
        async.elapse(const Duration(hours: 1));
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.elapse(const Duration(minutes: 10));

        // A turn shorter than the check interval starts the window again.
        hold = _cursorWorks;
        service.handleActivityChanged();
        async.elapse(const Duration(seconds: 5));
        hold = _cursorOpen;
        service.handleActivityChanged();

        async.elapse(_idleWindow - const Duration(seconds: 1));
        expect(restartsSent(), 0);
        expect(
          service.currentOffer,
          const DesktopUpdateOffer.restartWhenIdle(update: _update, waitingFor: _waitsForCursor),
        );
        async.elapse(DesktopUpdateRestartService.checkInterval);
        expect(restartsSent(), 1);
      });
    });

    test("Desktop's own request waits too, and the offer snapshot is broadcast", () {
      fakeAsync((async) {
        service.handleRestartWhenIdle();
        async.flushMicrotasks();
        // Only the seeded initial none; a request without a ready update emits nothing more.
        expect(offers, const [DesktopUpdateOffer.none()], reason: "no update is ready");

        hold = _holds(impact: _impact);
        service.handleUpdateAvailability(ready: _update);
        service.handleRestartWhenIdle();
        async.flushMicrotasks();
        expect(offers.last, service.currentOffer);
        expect(service.currentOffer, isA<DesktopUpdateOfferRestartWhenIdle>());

        // A reconnected Desktop reports its update again, so the snapshot is
        // re-broadcast even though the offer is unchanged.
        final count = offers.length;
        service.handleUpdateAvailability(ready: _update);
        async.flushMicrotasks();
        expect(offers.skip(count), [service.currentOffer]);
      });
    });

    test("a subscriber that attaches after an offer was emitted still gets the latest", () {
      fakeAsync((async) {
        service.handleUpdateAvailability(ready: _update);
        async.flushMicrotasks();

        // The notifier can subscribe after Desktop's connection-time report; the
        // replay means it still receives the current offer, not nothing.
        final late = <DesktopUpdateOffer>[];
        service.offerBroadcasts.listen(late.add);
        async.flushMicrotasks();

        expect(late, const [DesktopUpdateOffer.ready(update: _update)]);
      });
    });

    test("a report after dispose does not throw", () async {
      await service.dispose();
      expect(() => service.handleUpdateAvailability(ready: _update), returnsNormally);
    });

    test("a turn end that is never recorded holds the restart only for a moment", () {
      fakeAsync((async) {
        hold = _holds(turnEndUnrecorded: true);
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);

        async.elapse(const Duration(seconds: 4));
        expect(restartsSent(), 0);
        async.elapse(const Duration(seconds: 2));
        expect(restartsSent(), 1);
      });
    });

    test("a turn that starts while the end of another is being recorded keeps the request waiting", () {
      fakeAsync((async) {
        hold = _holds(turnEndUnrecorded: true);
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.elapse(const Duration(seconds: 1));

        hold = _holds(sessionCount: 1);
        async.elapse(const Duration(seconds: 10));
        expect(restartsSent(), 0);

        hold = _holds();
        service.handleActivityChanged();
        async.flushMicrotasks();
        expect(restartsSent(), 1);
      });
    });

    test("a check that fails or hangs keeps the request waiting", () {
      fakeAsync((async) {
        startPolling();
        service.provideRestartHold(hold: () => Future.error(StateError("no list")));
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.elapse(const Duration(minutes: 1));
        service.provideRestartHold(hold: () => Completer<RestartHold>().future);
        async.elapse(const Duration(minutes: 1));
        expect(restartsSent(), 0);

        service.provideRestartHold(hold: () async => _holds());
        async.elapse(DesktopUpdateRestartService.checkInterval * 2);
        expect(restartsSent(), 1);
      });
    });

    test("an activity read that could not be established keeps the request waiting", () {
      fakeAsync((async) {
        startPolling();
        hold = _holds(activityIncomplete: true);
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.elapse(const Duration(days: 2));
        expect(restartsSent(), 0);
        // The wait names the unreadable activity, not an empty quiet window.
        expect(
          service.currentOffer,
          const DesktopUpdateOffer.restartWhenIdle(
            update: _update,
            waitingFor: RestartWait(impact: _nothing, sessionCount: 0, quietPluginIds: [], activityUnavailable: true),
          ),
        );

        hold = _holds();
        async.elapse(DesktopUpdateRestartService.checkInterval);
        expect(restartsSent(), 1);
      });
    });

    test("a check re-reads when activity changes mid-read instead of acting on a stale snapshot", () {
      fakeAsync((async) {
        final firstRead = Completer<RestartHold>();
        var reads = 0;
        service.provideRestartHold(
          hold: () {
            reads++;
            // The first read hangs; by the time it answers a turn has started.
            return reads == 1 ? firstRead.future : Future.value(_holds(sessionCount: 1));
          },
        );
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.flushMicrotasks();

        // A new turn starts while the first read is still in flight, then the
        // now-stale read answers "nothing to lose".
        service.handleActivityChanged();
        firstRead.complete(_holds());
        async.flushMicrotasks();

        // The stale snapshot must not restart; the re-read sees the running turn.
        expect(restartsSent(), 0);
        expect(
          service.currentOffer,
          const DesktopUpdateOffer.restartWhenIdle(
            update: _update,
            waitingFor: RestartWait(impact: _nothing, sessionCount: 1, quietPluginIds: [], activityUnavailable: false),
          ),
        );
      });
    });

    test("a check that answers after the request was canceled restarts nothing", () {
      fakeAsync((async) {
        final answer = Completer<RestartHold>();
        service.provideRestartHold(hold: () => answer.future);
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        service.cancelPendingRestart();
        answer.complete(_holds());
        async.flushMicrotasks();

        expect(restartsSent(), 0);
        expect(service.currentOffer, const DesktopUpdateOffer.ready(update: _update));
      });
    });

    test("cancel returns to ready and stops the clock", () {
      fakeAsync((async) {
        startPolling();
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
        startPolling();
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        async.elapse(const Duration(minutes: 10));

        service.handleUpdateAvailability(ready: _newerUpdate);
        expect(
          service.currentOffer,
          const DesktopUpdateOffer.restartWhenIdle(update: _newerUpdate, waitingFor: _waitsForCursor),
        );

        async.elapse(const Duration(minutes: 5));
        expect(restartsSent(), 1);
        expect(service.currentOffer, const DesktopUpdateOffer.ready(update: _newerUpdate));
      });
    });

    test("losing the ready update clears a waiting request and its clock", () {
      fakeAsync((async) {
        startPolling();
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
        startPolling();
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
        startPolling();
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);

        service.dispose();
        async.elapse(_idleWindow * 2);

        expect(restartsSent(), 0);
      });
    });
  });
}
