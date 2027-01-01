import "dart:async";

import "package:sesori_bridge/src/control/control_status_notifier.dart";
import "package:sesori_bridge/src/foundation/control_channel_client.dart" show ControlChannelConnectionState;
import "package:sesori_bridge/src/foundation/relay_client.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/fake_control_channel_client.dart";

const String _identityKey = "11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=";
const DesktopUpdateVersion _readyVersion = DesktopUpdateVersion(version: "2.0.0", internalBuildNumber: null);

void main() {
  late FakeControlChannelClient client;
  late StreamController<List<PluginMetadata>> pluginMetadata;
  late StreamController<RelayConnectionState> relayState;
  late StreamController<String> registrations;
  late StreamController<DesktopUpdateOffer> updateOffers;
  late ControlStatusNotifier notifier;
  late StreamController<ControlStartupState> startupState;

  setUp(() {
    client = FakeControlChannelClient();
    pluginMetadata = StreamController<List<PluginMetadata>>.broadcast();
    relayState = StreamController<RelayConnectionState>.broadcast();
    registrations = StreamController<String>.broadcast();
    updateOffers = StreamController<DesktopUpdateOffer>.broadcast();
    startupState = StreamController<ControlStartupState>.broadcast();
    notifier = ControlStatusNotifier(
      client: client,
      startupState: startupState.stream,
      identityKey: _identityKey,
    );
    notifier.observeRuntime(
      pluginMetadata: pluginMetadata.stream,
      relayConnectionState: relayState.stream,
      registrations: registrations.stream,
      desktopUpdateOffers: updateOffers.stream,
    );
    notifier.start();
  });

  tearDown(() async {
    await notifier.dispose();
    await startupState.close();
    await pluginMetadata.close();
    await relayState.close();
    await registrations.close();
    await updateOffers.close();
    await client.dispose();
  });

  Future<void> pump() => Future<void>.delayed(Duration.zero);

  void emitPluginState(PluginLifecycleState state) {
    pluginMetadata.add([
      PluginMetadata(
        id: "plugin",
        displayName: "Plugin",
        isDefault: true,
        state: state,
        actionHint: null,
        failureBlock: null,
        mcpScopes: null,
        failureReason: null,
      ),
    ]);
  }

  const degradedPlugin = [
    ControlUnhealthyPlugin(displayName: "Plugin", state: ControlUnhealthyPluginState.degraded, actionHint: null),
  ];
  const failedPlugin = [
    ControlUnhealthyPlugin(displayName: "Plugin", state: ControlUnhealthyPluginState.failed, actionHint: null),
  ];

  test("reports waiting before runtime attachment and resends it on reconnect", () async {
    await notifier.dispose();
    notifier = ControlStatusNotifier(
      client: client,
      startupState: startupState.stream,
      identityKey: _identityKey,
    )..start();
    startupState.add(ControlStartupState.waitingForServer);
    await pump();
    expect((client.sentMessages.last as ControlStatus).startup, ControlStartupState.waitingForServer);
    client.sentFrames.clear();
    client.emitConnectionState(ControlChannelConnectionState.connected);
    await pump();
    expect((client.sentMessages.single as ControlStatus).startup, ControlStartupState.waitingForServer);
    notifier.observeRuntime(
      pluginMetadata: pluginMetadata.stream,
      relayConnectionState: relayState.stream,
      registrations: registrations.stream,
      desktopUpdateOffers: updateOffers.stream,
    );
    startupState.add(ControlStartupState.ready);
    await pump();
    expect((client.sentMessages.last as ControlStatus).startup, ControlStartupState.ready);
  });

  group("status pushes", () {
    test("a plugin status change pushes a status with the mapped health", () async {
      emitPluginState(PluginLifecycleState.ready);
      await pump();

      expect(client.sentMessages, hasLength(1));
      final status = client.sentMessages.single as ControlStatus;
      expect(status.unhealthyPlugins, isEmpty);
      expect(status.relay, ControlRelayConnectionState.disconnected);
      expect(status.activeSessionCount, 0);
    });

    test("only degraded or failed eligible plugins are reported unhealthy", () async {
      emitPluginState(PluginLifecycleState.ready);
      emitPluginState(PluginLifecycleState.degraded);
      emitPluginState(PluginLifecycleState.ready);
      emitPluginState(PluginLifecycleState.failed);
      emitPluginState(PluginLifecycleState.unavailable);
      await pump();

      expect(
        client.sentMessages.whereType<ControlStatus>().map((s) => s.unhealthyPlugins).toList(),
        equals([
          <ControlUnhealthyPlugin>[],
          degradedPlugin,
          <ControlUnhealthyPlugin>[],
          failedPlugin,
          <ControlUnhealthyPlugin>[],
        ]),
      );
    });

    test("zero eligible plugins reports none unhealthy", () async {
      pluginMetadata.add(const <PluginMetadata>[]);
      await pump();

      expect(client.sentMessages.whereType<ControlStatus>().single.unhealthyPlugins, isEmpty);
    });

    test("names each unhealthy plugin in order with its action hint", () async {
      pluginMetadata.add([
        const PluginMetadata(
          id: "ready",
          displayName: "Ready",
          isDefault: true,
          state: PluginLifecycleState.ready,
          actionHint: null,
          failureBlock: null,
          mcpScopes: null,
          failureReason: null,
        ),
        const PluginMetadata(
          id: "pi",
          displayName: "Pi",
          isDefault: false,
          state: PluginLifecycleState.degraded,
          actionHint: "Check the bridge console if this plugin needs attention.",
          failureBlock: null,
          mcpScopes: null,
          failureReason: null,
        ),
        const PluginMetadata(
          id: "codex",
          displayName: "Codex",
          isDefault: false,
          state: PluginLifecycleState.failed,
          actionHint: null,
          failureBlock: null,
          mcpScopes: null,
          failureReason: null,
        ),
      ]);
      await pump();

      expect(
        client.sentMessages.whereType<ControlStatus>().single.unhealthyPlugins,
        equals(const [
          ControlUnhealthyPlugin(
            displayName: "Pi",
            state: ControlUnhealthyPluginState.degraded,
            actionHint: "Check the bridge console if this plugin needs attention.",
          ),
          ControlUnhealthyPlugin(displayName: "Codex", state: ControlUnhealthyPluginState.failed, actionHint: null),
        ]),
      );
    });

    test("a failed plugin's own start reason replaces the generic hint", () async {
      pluginMetadata.add([
        const PluginMetadata(
          id: "opencode",
          displayName: "OpenCode",
          isDefault: true,
          state: PluginLifecycleState.failed,
          actionHint: "Check the bridge console and restart the bridge to retry this plugin.",
          failureBlock: null,
          mcpScopes: null,
          failureReason: "Remove the flag.",
        ),
      ]);
      await pump();

      expect(
        client.sentMessages.whereType<ControlStatus>().single.unhealthyPlugins,
        equals(const [
          ControlUnhealthyPlugin(
            displayName: "OpenCode",
            state: ControlUnhealthyPluginState.failed,
            actionHint: "Remove the flag.",
          ),
        ]),
      );
    });

    test("relay connection transitions push mapped statuses", () async {
      relayState.add(const RelayConnecting());
      relayState.add(const RelayConnected());
      relayState.add(const RelayDisconnected(closeCode: 4006));
      await pump();

      expect(
        client.sentMessages.whereType<ControlStatus>().map((s) => s.relay).toList(),
        equals([
          ControlRelayConnectionState.connecting,
          ControlRelayConnectionState.connected,
          ControlRelayConnectionState.disconnected,
        ]),
      );
    });

    test("a bridge-replaced close (4007) maps to takenOver", () async {
      relayState.add(const RelayConnected());
      relayState.add(const RelayDisconnected(closeCode: RelayCloseCodes.bridgeReplaced));
      await pump();

      expect(
        client.sentMessages.whereType<ControlStatus>().map((s) => s.relay).toList(),
        equals([
          ControlRelayConnectionState.connected,
          ControlRelayConnectionState.takenOver,
        ]),
      );
    });

    test("a normal 1000 close stays disconnected", () async {
      relayState.add(const RelayConnected());
      relayState.add(const RelayDisconnected(closeCode: 1000));
      await pump();

      expect(
        client.sentMessages.whereType<ControlStatus>().last.relay,
        ControlRelayConnectionState.disconnected,
      );
    });

    test("a status combines the latest of every dimension", () async {
      emitPluginState(PluginLifecycleState.ready);
      relayState.add(const RelayConnected());
      notifier.handleProjectsSummary(summary: _summaryWithSessionCount(2));
      await pump();

      final last = client.sentMessages.last as ControlStatus;
      expect(last.relay, ControlRelayConnectionState.connected);
      expect(last.unhealthyPlugins, isEmpty);
      expect(last.activeSessionCount, 2);
    });

    test("identical consecutive states are deduped", () async {
      emitPluginState(PluginLifecycleState.ready);
      emitPluginState(PluginLifecycleState.ready);
      emitPluginState(PluginLifecycleState.degraded);
      // A fresh but equal list is no change: no second frame.
      emitPluginState(PluginLifecycleState.degraded);
      await pump();

      expect(
        client.sentMessages.whereType<ControlStatus>().map((s) => s.unhealthyPlugins).toList(),
        equals([<ControlUnhealthyPlugin>[], degradedPlugin]),
      );
    });

    test("an unchanged active-session count pushes nothing", () async {
      notifier.handleProjectsSummary(summary: _summaryWithSessionCount(3));
      notifier.handleProjectsSummary(summary: _summaryWithSessionCount(3));
      await pump();

      expect(client.sentMessages, hasLength(1));
      final status = client.sentMessages.single as ControlStatus;
      expect(status.activeSessionCount, 3);
    });

    test("the count sums active sessions across projects", () async {
      notifier.handleProjectsSummary(
        summary: SesoriSseEvent.projectsSummary(
          projects: [
            ProjectActivitySummary(id: "p1", activeSessions: [_session("a"), _session("b")]),
            ProjectActivitySummary(id: "p2", activeSessions: [_session("c")]),
            const ProjectActivitySummary(id: "p3", activeSessions: []),
          ],
        ) as SesoriProjectsSummary,
      );
      await pump();

      final status = client.sentMessages.single as ControlStatus;
      expect(status.activeSessionCount, 3);
    });
  });

  group("registered pushes", () {
    test("a registration success pushes registered with the bridge id", () async {
      registrations.add("br_test1234");
      await pump();

      expect(client.sentMessages, hasLength(1));
      final registered = client.sentMessages.single as ControlRegistered;
      expect(registered.bridgeId, "br_test1234");
      expect(registered.identityKey, _identityKey);
    });

    test("a re-registration after revocation pushes the fresh id", () async {
      registrations.add("br_old");
      registrations.add("br_fresh5678");
      await pump();

      expect(
        client.sentMessages.whereType<ControlRegistered>().map((r) => r.bridgeId).toList(),
        equals(["br_old", "br_fresh5678"]),
      );
    });
  });

  group("update-offer pushes", () {
    test("each offer broadcast from the scheduling service is pushed to the GUI", () async {
      updateOffers.add(const DesktopUpdateOffer.ready(update: _readyVersion));
      // An unchanged re-report is re-broadcast by the service and pushed again.
      updateOffers.add(const DesktopUpdateOffer.ready(update: _readyVersion));
      await pump();

      expect(
        client.sentMessages.whereType<ControlUpdateOffer>().map((m) => m.offer).toList(),
        equals(const [
          DesktopUpdateOffer.ready(update: _readyVersion),
          DesktopUpdateOffer.ready(update: _readyVersion),
        ]),
      );
    });

    test("a control-channel reconnect re-sends the latest offer", () async {
      updateOffers.add(const DesktopUpdateOffer.restartWhenIdle(update: _readyVersion, waitingFor: null));
      await pump();
      client.sentFrames.clear();

      client.emitConnectionState(ControlChannelConnectionState.connected);
      await pump();

      expect(
        client.sentMessages.whereType<ControlUpdateOffer>().map((m) => m.offer).toList(),
        equals(const [DesktopUpdateOffer.restartWhenIdle(update: _readyVersion, waitingFor: null)]),
      );
    });

    test("a reconnect before any offer re-sends no update offer", () async {
      client.emitConnectionState(ControlChannelConnectionState.connected);
      await pump();

      expect(client.sentMessages.whereType<ControlUpdateOffer>(), isEmpty);
    });
  });

  group("control-channel resilience", () {
    test("a send failure while the channel is down is swallowed and later sends recover", () async {
      client.throwOnSend = true;
      emitPluginState(PluginLifecycleState.ready);
      await pump();
      expect(client.sentMessages, isEmpty);

      client.throwOnSend = false;
      relayState.add(const RelayConnected());
      await pump();

      expect(client.sentMessages, hasLength(1));
    });

    test("a control-channel reconnect re-sends registered and the status snapshot", () async {
      emitPluginState(PluginLifecycleState.ready);
      registrations.add("br_test1234");
      await pump();
      client.sentFrames.clear();

      client.emitConnectionState(ControlChannelConnectionState.connected);
      await pump();

      expect(client.sentMessages, hasLength(2));
      final registered = client.sentMessages[0] as ControlRegistered;
      expect(registered.bridgeId, "br_test1234");
      expect(registered.identityKey, _identityKey);
      final status = client.sentMessages[1] as ControlStatus;
      expect(status.unhealthyPlugins, isEmpty);
    });

    test("a reconnect before any registration re-sends only the status snapshot", () async {
      client.emitConnectionState(ControlChannelConnectionState.connected);
      await pump();

      expect(client.sentMessages, hasLength(1));
      expect(client.sentMessages.single, isA<ControlStatus>());
    });

    test("a control-channel disconnect event alone pushes nothing", () async {
      client.emitConnectionState(ControlChannelConnectionState.disconnected);
      await pump();

      expect(client.sentMessages, isEmpty);
    });
  });

  group("lifecycle", () {
    test("start is idempotent — a second start does not double-subscribe", () async {
      notifier.start();
      emitPluginState(PluginLifecycleState.ready);
      await pump();

      expect(client.sentMessages, hasLength(1));
    });

    test("dispose cancels the subscriptions — later events push nothing", () async {
      await notifier.dispose();
      await startupState.close();

      emitPluginState(PluginLifecycleState.ready);
      relayState.add(const RelayConnected());
      registrations.add("br_test1234");
      await pump();

      expect(client.sentMessages, isEmpty);
    });
  });
}

ActiveSession _session(String id) => ActiveSession(sending: null, id: id, lastUserActivityAt: null, updatedAt: null);

SesoriProjectsSummary _summaryWithSessionCount(int count) {
  return SesoriSseEvent.projectsSummary(
    projects: [
      ProjectActivitySummary(
        id: "project-1",
        activeSessions: List<ActiveSession>.generate(count, (i) => _session("session-$i")),
      ),
    ],
  ) as SesoriProjectsSummary;
}
