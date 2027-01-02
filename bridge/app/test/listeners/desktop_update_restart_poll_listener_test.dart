import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/listeners/desktop_update_restart_poll_listener.dart";
import "package:sesori_bridge/src/services/desktop_update_restart_service.dart";
import "package:sesori_bridge/src/services/restart_impact_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/fake_control_channel_client.dart";

const DesktopUpdateVersion _update = DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: null);
const Duration _idleWindow = DesktopUpdateRestartService.idleWindow;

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

RestartHold _holds({int sessionCount = 0}) => (
  impact: _nothing,
  sessionCount: sessionCount,
  silentPluginIds: const [],
  activityIncomplete: false,
  turnEndUnrecorded: false,
);

void main() {
  group("DesktopUpdateRestartPollListener", () {
    late FakeControlChannelClient client;
    late DesktopUpdateRestartService service;
    late DesktopUpdateRestartPollListener listener;
    late RestartHold hold;

    setUp(() {
      client = FakeControlChannelClient();
      service = DesktopUpdateRestartService(client: client);
      // A session holds the restart, so the first look never restarts at once.
      hold = _holds(sessionCount: 1);
      service.provideRestartHold(hold: () async => hold);
      listener = DesktopUpdateRestartPollListener(service: service);
    });

    int restartsSent() => client.sentMessages.whereType<ControlRestartToUpdate>().length;

    test("re-checks every interval while a request waits, and restarts once nothing holds it", () {
      fakeAsync((async) {
        listener.start();
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);

        async.elapse(const Duration(minutes: 1));
        expect(restartsSent(), 0, reason: "a held restart keeps waiting across ticks");

        hold = _holds();
        async.elapse(DesktopUpdateRestartService.checkInterval);
        expect(restartsSent(), 1, reason: "the next tick sees nothing holding it");
      });
    });

    test("runs no re-check once the request is no longer pending", () {
      fakeAsync((async) {
        listener.start();
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        service.cancelPendingRestart();

        // Nothing holds it now, so a still-running timer would restart.
        hold = _holds();
        async.elapse(_idleWindow);
        expect(restartsSent(), 0);
      });
    });

    test("dispose stops the periodic re-check", () {
      fakeAsync((async) {
        listener.start();
        service.handleUpdateAvailability(ready: _update);
        service.requestRestart(timing: DesktopRestartTiming.whenIdle);
        listener.dispose();

        hold = _holds();
        async.elapse(_idleWindow);
        expect(restartsSent(), 0);
      });
    });
  });
}
