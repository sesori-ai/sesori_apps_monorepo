import "dart:async";

import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/mcp_api.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/connection_service.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/sse_event.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/platform/url_launcher.dart";
import "package:sesori_dart_core/src/repositories/mcp_repository.dart";
import "package:sesori_dart_core/src/repositories/models/mcp_action_response.dart";
import "package:sesori_dart_core/src/repositories/models/mcp_read_result.dart";
import "package:sesori_dart_core/src/services/mcp_service.dart";
import "package:sesori_dart_core/src/services/models/mcp_action_client_state.dart";
import "package:sesori_dart_core/src/services/models/mcp_inventory_state.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _request = McpInventoryRequest(
  pluginId: "fixture",
  scope: McpSessionScope(sessionId: "session-a"),
);
const _config = ServerConnectionConfig(relayUrl: "wss://fixture.test/a", authToken: "fixture-a", bridgeId: null);
const _health = HealthResponse(healthy: true, version: "1.9.1", filesystemAccessDegraded: false);

void main() {
  late _Connection connection;
  late _Repository repository;
  late McpService service;
  late _Launcher launcher;
  setUp(() {
    connection = _Connection();
    repository = _Repository();
    launcher = _Launcher();
    service = McpService(repository: repository, connectionService: connection, urlLauncher: launcher);
  });
  tearDown(() async {
    await service.dispose();
    await connection.dispose();
  });

  Future<McpInventoryReady> load() async {
    service.bind(request: _request, mutationsAllowed: true);
    repository.pending.first.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Fixture"),
      ),
    );
    return await service.states.firstWhere((state) => state is McpInventoryReady) as McpInventoryReady;
  }

  const action = McpServerEntryAction(
    target: McpServerTarget(
      scope: McpSessionScope(sessionId: "session-a"),
      serverKey: "fixture",
    ),
    action: McpServerAction.reconnect,
  );

  const setupAction = McpConnectorSetupEntryAction(
    offerTarget: McpConnectorOfferTarget(
      scope: McpSessionScope(sessionId: "session-a"),
      offerKey: "fixture",
    ),
  );
  const setupResult = McpActionReceived(
    result: McpExternalSetup(setupUrl: "https://fixture.example/setup?private=secret"),
  );

  test("one explicit setup launch keeps URLs out of state and does not claim connection", () async {
    final original = await load();
    final observed = <McpActionClientState>[];
    final subscription = service.actions.listen(observed.add);
    final operation = service.executeAction(
      action: setupAction,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    repository.actions.single.complete(setupResult);
    await Future<void>.value();
    expect(launcher.urls.single.toString(), "https://fixture.example/setup?private=secret");
    expect(service.currentAction, isA<McpActionPending>());
    await service.executeAction(
      action: setupAction,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect(repository.actionRequests, hasLength(1));
    launcher.pending.single.complete(true);
    await operation;
    expect(service.currentAction, isA<McpConnectorSetupOpened>());
    expect((service.currentState as McpInventoryReady).inventory, same(original.inventory));
    expect(repository.requests, hasLength(1));
    expect(observed.whereType<McpActionReceivedState>().any((s) => s.result is McpExternalSetup), isFalse);
    final refresh = service.refresh();
    repository.pending.last.complete(McpReadSuccess(inventory: original.inventory));
    await refresh;
    expect(launcher.urls, hasLength(1));
    expect(service.currentAction, isA<McpActionIdle>());
    await subscription.cancel();
  });

  for (final opened in [false, true]) {
    test("automatic inventory refresh preserves setup feedback until explicit refresh: $opened", () async {
      final original = await load();
      final operation = service.executeAction(
        action: setupAction,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      repository.actions.single.complete(setupResult);
      await Future<void>.value();
      launcher.pending.single.complete(opened);
      await operation;
      final feedback = service.currentAction;
      expect(feedback, opened ? isA<McpConnectorSetupOpened>() : isA<McpConnectorSetupFailed>());

      connection.stale.add(null);
      await _pump();
      expect(repository.requests, hasLength(2));
      repository.pending.last.complete(McpReadSuccess(inventory: original.inventory));
      await _pump();
      expect(service.currentAction, same(feedback));
      expect(launcher.urls, hasLength(1));

      final refresh = service.refresh();
      repository.pending.last.complete(McpReadSuccess(inventory: original.inventory));
      await refresh;
      expect(service.currentAction, isA<McpActionIdle>());
      expect(launcher.urls, hasLength(1));
    });
  }

  test("failed setup resolution does not launch or claim an uncertain native mutation", () async {
    await load();
    final logs = <String>[];
    final cause = ApiError.generic();
    await runZoned(() async {
      final operation = service.executeAction(
        action: setupAction,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      repository.actions.single.complete(McpActionRequestFailed(cause: cause));
      await operation;
    }, zoneSpecification: ZoneSpecification(print: (_, _, _, line) => logs.add(line)));
    expect(service.currentAction, isA<McpConnectorSetupFailed>());
    expect(launcher.urls, isEmpty);
    expect(repository.requests, hasLength(1));
    expect(logs.join("\n"), contains("MCP connector setup resolution failed for fixture"));
    expect(logs.join("\n"), contains(setupAction.offerTarget.toString()));
    expect(logs.join("\n"), contains(cause.toString()));
  });

  for (final throws in [false, true]) {
    test("failed setup launch reports failure and an explicit retry can open: $throws", () async {
      await load();
      final operation = service.executeAction(
        action: setupAction,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      repository.actions.single.complete(setupResult);
      await Future<void>.value();
      if (throws) {
        launcher.pending.single.completeError(StateError("fixture launcher failure"));
      } else {
        launcher.pending.single.complete(false);
      }
      await operation;
      expect(service.currentAction, isA<McpConnectorSetupFailed>());
      final retry = service.executeAction(
        action: setupAction,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      repository.actions.last.complete(setupResult);
      await Future<void>.value();
      launcher.pending.last.complete(true);
      await retry;
      expect(service.currentAction, isA<McpConnectorSetupOpened>());
      expect(launcher.urls, hasLength(2));
    });
  }

  for (final change in ["disconnect", "rebind", "dispose"]) {
    test("setup response after $change cannot open a browser", () async {
      await load();
      final operation = service.executeAction(
        action: setupAction,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      switch (change) {
        case "disconnect":
          connection.statuses.add(const ConnectionDisconnected());
        case "rebind":
          service.bind(
            request: const McpInventoryRequest(pluginId: "fixture", scope: McpHarnessScope()),
            mutationsAllowed: true,
          );
        case "dispose":
          await service.dispose();
      }
      await Future<void>.value();
      repository.actions.single.complete(setupResult);
      await operation;
      expect(launcher.urls, isEmpty);
    });
  }

  test("late browser completion cannot populate another view binding", () async {
    await load();
    final operation = service.executeAction(
      action: setupAction,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    repository.actions.single.complete(setupResult);
    await Future<void>.value();
    service.bind(
      request: const McpInventoryRequest(pluginId: "fixture", scope: McpHarnessScope()),
      mutationsAllowed: true,
    );
    launcher.pending.single.complete(true);
    await operation;
    expect(service.currentAction, isA<McpActionIdle>());
  });

  test("unsafe setup destinations and handoffs for a server action never launch", () async {
    await load();
    for (final (requestedAction, url) in [
      (action, "https://fixture.example/setup"),
      for (final url in ["/setup", "http://fixture.example", "https://user:secret@fixture.example"]) (setupAction, url),
    ]) {
      final operation = service.executeAction(
        action: requestedAction,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      repository.actions.last.complete(McpActionReceived(result: McpExternalSetup(setupUrl: url)));
      await operation;
      expect((service.currentAction as McpActionReceivedState).result, isA<McpActionFailed>());
    }
    expect(launcher.urls, isEmpty);
  });

  test("pending action retains inventory, rejects a duplicate and supersedes an older read", () async {
    final original = await load();
    final read = service.refresh();
    final older = repository.pending.last;
    final operation = service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect((service.currentState as McpInventoryReady).inventory, same(original.inventory));
    expect(service.currentAction, isA<McpActionPending>());
    await service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect(repository.actionRequests, hasLength(1));
    expect(repository.actionRequests.single.pluginId, _request.pluginId);
    repository.actions.single.complete(
      McpActionReceived(
        result: McpActionCompleted(
          inventory: _snapshot(scope: _request.scope, name: "After action"),
        ),
      ),
    );
    await operation;
    older.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Older read"),
      ),
    );
    await read;
    expect(
      ((service.currentState as McpInventoryReady).inventory as McpInventorySnapshot).entries.single,
      isA<McpServerSnapshot>().having((s) => s.name, "name", "After action"),
    );
  });

  test("a lost action response retains its cause and reads truth without resending the action", () async {
    await load();
    final operation = service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    final cause = ApiError.generic();
    repository.actions.single.complete(McpActionRequestFailed(cause: cause));
    await operation;
    expect((service.currentAction as McpActionUncertain).cause, same(cause));
    expect((service.currentAction as McpActionUncertain).request, repository.actionRequests.single);
    expect(repository.actionRequests, hasLength(1));
    expect(repository.requests, hasLength(2));
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Recovered"),
      ),
    );
    await _pump();
    expect(service.currentAction, isA<McpActionUncertain>());
  });

  test("an inventory change during action completion is not lost with its superseded read", () async {
    await load();
    final olderRead = service.refresh();
    final older = repository.pending.last;
    final operation = service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    connection.eventController.add(
      SseEvent(
        data: const SesoriMcpInventoryChanged(pluginId: "fixture", scope: McpHarnessScope()),
      ),
    );
    await _pump();
    repository.actions.single.complete(
      McpActionReceived(
        result: McpActionCompleted(
          inventory: _snapshot(scope: _request.scope, name: "After action"),
        ),
      ),
    );
    await operation;
    expect(repository.requests, hasLength(3));
    older.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Older"),
      ),
    );
    await olderRead;
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Latest signal"),
      ),
    );
    await _pump();
    expect(
      ((service.currentState as McpInventoryReady).inventory as McpInventorySnapshot).entries.single,
      isA<McpServerSnapshot>().having((s) => s.name, "name", "Latest signal"),
    );
  });

  test("a lost action response re-arms an inventory read already in flight", () async {
    await load();
    final olderRead = service.refresh();
    final older = repository.pending.last;
    final operation = service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    final cause = ApiError.generic();
    repository.actions.single.complete(McpActionRequestFailed(cause: cause));
    await operation;
    expect(repository.requests, hasLength(2));
    older.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Before action"),
      ),
    );
    await olderRead;
    expect(repository.requests, hasLength(3));
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Recovered after action"),
      ),
    );
    await _pump();
    final current = service.currentState as McpInventoryReady;
    expect(
      (current.inventory as McpInventorySnapshot).entries.single,
      isA<McpServerSnapshot>().having((server) => server.name, "name", "Recovered after action"),
    );
    expect((service.currentAction as McpActionUncertain).cause, same(cause));
    expect((service.currentAction as McpActionUncertain).request, repository.actionRequests.single);
    expect(repository.actionRequests, hasLength(1));
  });

  test("an unrecognized action inventory without a snapshot fences the earlier initial read", () async {
    service.bind(request: _request, mutationsAllowed: true);
    final operation = service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    repository.actions.single.complete(
      const McpActionReceived(result: McpActionCompleted(inventory: McpInventoryUnknown())),
    );
    await operation;
    expect(service.currentState, isA<McpInventoryUnrecognized>());
    repository.pending.single.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Before action"),
      ),
    );
    await _pump();
    expect(service.currentState, isA<McpInventoryUnrecognized>());
  });

  test("an unrecognized action inventory retains an existing readable snapshot", () async {
    final previous = await load();
    final operation = service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    repository.actions.single.complete(
      const McpActionReceived(result: McpActionCompleted(inventory: McpInventoryUnknown())),
    );
    await operation;
    final current = service.currentState as McpInventoryReady;
    expect(current.inventory, same(previous.inventory));
    expect(current.refresh, isA<McpInventoryRefreshUnrecognized>());
  });

  test("an old bridge's action response cannot replace the new bridge inventory", () async {
    await load();
    final operation = service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    connection.statuses.add(
      const ConnectionConnected(
        config: ServerConnectionConfig(
          relayUrl: "wss://fixture.test/b",
          authToken: "fixture-b",
          bridgeId: "fixture-b",
        ),
        health: _health,
      ),
    );
    await _pump();
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "New bridge"),
      ),
    );
    await _pump();
    repository.actions.single.complete(
      McpActionReceived(
        result: McpActionCompleted(
          inventory: _snapshot(scope: _request.scope, name: "Old bridge"),
        ),
      ),
    );
    await operation;
    expect(
      ((service.currentState as McpInventoryReady).inventory as McpInventorySnapshot).entries.single,
      isA<McpServerSnapshot>().having((s) => s.name, "name", "New bridge"),
    );
    expect(service.currentAction, isA<McpActionIdle>());
  });

  test("read-only surfaces and disconnected connections never dispatch a mutation", () async {
    service.bind(request: _request, mutationsAllowed: false);
    repository.pending.single.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Read only"),
      ),
    );
    await _pump();
    await service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect(service.currentAction, isA<McpActionsReadOnly>());
    expect(repository.actions, isEmpty);
    service.bind(
      request: const McpInventoryRequest(
        pluginId: "fixture",
        scope: McpSessionScope(sessionId: "another"),
      ),
      mutationsAllowed: true,
    );
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Another"),
      ),
    );
    await _pump();
    connection.statuses.add(const ConnectionLost(config: _config));
    await _pump();
    await service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect(service.currentAction, isA<McpActionOffline>());
    expect(repository.actions, isEmpty);
  });

  test("native completion with a failed inventory read retains the readable snapshot", () async {
    final previous = await load();
    final operation = service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    const failure = McpInventoryUnavailable(
      scope: McpSessionScope(sessionId: "session-a"),
      reason: McpInventoryUnavailableReason.readFailed,
      message: "Unavailable",
    );
    repository.actions.single.complete(const McpActionReceived(result: McpActionCompleted(inventory: failure)));
    await operation;
    final current = service.currentState as McpInventoryReady;
    expect(current.inventory, same(previous.inventory));
    expect((current.refresh as McpInventoryRefreshUnavailable).cause, same(failure));
  });

  test("disposing the inventory view fences its pending action response", () async {
    await load();
    final operation = service.executeAction(
      action: action,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    await service.dispose();
    repository.actions.single.complete(
      McpActionReceived(
        result: McpActionCompleted(
          inventory: _snapshot(scope: _request.scope, name: "Late"),
        ),
      ),
    );
    await operation;
    expect(repository.actionRequests, hasLength(1));
  });

  test("refresh failure retains the readable snapshot and original error", () async {
    final original = await load();
    final refresh = service.refresh();
    expect((service.currentState as McpInventoryReady).inventory, same(original.inventory));
    expect((service.currentState as McpInventoryReady).refresh, isA<McpInventoryRefreshing>());
    final cause = ApiError.generic();
    repository.pending.last.complete(McpReadFailed(cause: cause));
    await refresh;
    final failed = service.currentState as McpInventoryReady;
    expect(failed.inventory, same(original.inventory));
    expect((failed.refresh as McpInventoryRefreshFailed).cause, same(cause));
  });

  test("harness credential changes invalidate the selected session inventory", () async {
    await load();
    connection.eventController.add(
      SseEvent(
        data: const SesoriMcpInventoryChanged(pluginId: "fixture", scope: McpHarnessScope()),
      ),
    );
    await _pump();
    expect(repository.requests, hasLength(2));
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Reauthorized"),
      ),
    );
    await _pump();
  });

  test("native mutation invalidation refreshes only the selected plugin and scope", () async {
    await load();
    for (final event in [
      SesoriMcpInventoryChanged(pluginId: "other", scope: _request.scope),
      const SesoriMcpInventoryChanged(
        pluginId: "fixture",
        scope: McpSessionScope(sessionId: "other-session"),
      ),
    ]) {
      connection.eventController.add(SseEvent(data: event));
    }
    await _pump();
    expect(repository.requests, hasLength(1));
    connection.eventController.add(
      SseEvent(
        data: SesoriMcpInventoryChanged(pluginId: "fixture", scope: _request.scope),
      ),
    );
    await _pump();
    expect(repository.requests, hasLength(2));
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Updated"),
      ),
    );
    await _pump();
    final state = service.currentState as McpInventoryReady;
    expect(
      (state.inventory as McpInventorySnapshot).entries.single,
      isA<McpServerSnapshot>().having((s) => s.name, "name", "Updated"),
    );
  });

  test("a sign-in change re-reads the selected inventory", () async {
    await load();
    expect(repository.requests, hasLength(1));
    connection.eventController.add(SseEvent(data: const SesoriMcpAuthenticationChanged()));
    await _pump();
    expect(repository.requests, hasLength(2));
  });

  test("a stopped integration retains last details with an unavailable refresh state", () async {
    final original = await load();
    final refresh = service.refresh();
    repository.pending.last.complete(
      const McpReadSuccess(
        inventory: McpInventoryUnavailable(
          scope: McpSessionScope(sessionId: "session-a"),
          reason: McpInventoryUnavailableReason.pluginInactive,
          message: "Integration inactive",
        ),
      ),
    );
    await refresh;
    final state = service.currentState as McpInventoryReady;
    expect(state.inventory, same(original.inventory));
    expect(
      (state.refresh as McpInventoryRefreshUnavailable).cause.reason,
      McpInventoryUnavailableReason.pluginInactive,
    );
  });

  test("a native read failure preserves details as an unavailable refresh", () async {
    final original = await load();
    final refresh = service.refresh();
    const cause = McpInventoryUnavailable(
      scope: McpSessionScope(sessionId: "session-a"),
      reason: McpInventoryUnavailableReason.readFailed,
      message: "Refresh to try again",
    );
    repository.pending.last.complete(const McpReadInventoryFailed(cause: cause));
    await refresh;
    final state = service.currentState as McpInventoryReady;
    expect(state.inventory, same(original.inventory));
    expect((state.refresh as McpInventoryRefreshUnavailable).cause, same(cause));
  });

  test("blocked staleness waits for connection without querying or polling", () async {
    connection.statuses.add(const ConnectionDisconnected());
    await _pump();
    service.bind(request: _request, mutationsAllowed: true);
    connection.stale.add(null);
    connection.stale.add(null);
    await _pump();
    expect(repository.pending, isEmpty);
    expect(service.currentState, isA<McpInventoryWaitingForConnection>());
    connection.statuses.add(const ConnectionConnected(config: _config, health: _health));
    await _pump();
    expect(repository.pending, hasLength(1));
    repository.pending.single.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Connected"),
      ),
    );
    await service.states.firstWhere((state) => state is McpInventoryReady);
    await _pump();
    expect(repository.pending, hasLength(1));
  });

  test("a changed scope fences an older read", () async {
    service.bind(request: _request, mutationsAllowed: true);
    const next = McpInventoryRequest(
      pluginId: "fixture",
      scope: McpSessionScope(sessionId: "session-b"),
    );
    service.bind(request: next, mutationsAllowed: true);
    expect(repository.requests, [_request, next]);
    repository.pending.first.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Old"),
      ),
    );
    await repository.pending.first.future;
    expect(service.currentState, isA<McpInventoryLoading>());
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: next.scope, name: "New"),
      ),
    );
    final state = await service.states.firstWhere((state) => state is McpInventoryReady) as McpInventoryReady;
    expect((state.inventory as McpInventorySnapshot).scope, next.scope);
  });

  test("reconnect with the same configuration preserves details and fences the old refresh", () async {
    final original = await load();
    final refresh = service.refresh();
    connection.statuses.add(const ConnectionReconnecting(config: _config));
    await _pump();
    final offline = service.currentState as McpInventoryReady;
    expect(offline.inventory, same(original.inventory));
    expect(offline.refresh, isA<McpInventoryRefreshOffline>());
    expect(service.currentAction, isA<McpActionOffline>());
    repository.pending[1].complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Old refresh"),
      ),
    );
    await refresh;
    expect((service.currentState as McpInventoryReady).refresh, isA<McpInventoryRefreshOffline>());
    connection.statuses.add(const ConnectionConnected(config: _config, health: _health));
    await _pump();
    expect(repository.pending, hasLength(3));
    expect(service.currentAction, isA<McpActionIdle>());
    expect((service.currentState as McpInventoryReady).inventory, same(original.inventory));
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Refreshed"),
      ),
    );
    final state = await service.states.firstWhere(
      (state) => state is McpInventoryReady && state.refresh is McpInventoryRefreshIdle,
    ) as McpInventoryReady;
    expect(
      (state.inventory as McpInventorySnapshot).entries.single,
      isA<McpServerSnapshot>().having((server) => server.name, "name", "Refreshed"),
    );
  });

  test("a changed connection configuration clears old details before reading its inventory", () async {
    await load();
    final refresh = service.refresh();
    const next = ServerConnectionConfig(
      relayUrl: "wss://fixture.test/b",
      authToken: "fixture-b",
      bridgeId: null,
    );
    connection.statuses.add(const ConnectionReconnecting(config: next));
    await _pump();
    expect(service.currentState, isA<McpInventoryWaitingForConnection>());
    connection.statuses.add(const ConnectionConnected(config: next, health: _health));
    await _pump();
    expect(service.currentState, isA<McpInventoryLoading>());
    repository.pending[1].complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Old bridge"),
      ),
    );
    await refresh;
    expect(service.currentState, isA<McpInventoryLoading>());
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "New bridge"),
      ),
    );
    final state = await service.states.firstWhere((state) => state is McpInventoryReady) as McpInventoryReady;
    expect(
      (state.inventory as McpInventorySnapshot).entries.single,
      isA<McpServerSnapshot>().having((server) => server.name, "name", "New bridge"),
    );
  });

  test("a newer staleness signal survives an in-flight failure", () async {
    await load();
    final refresh = service.refresh();
    connection.stale.add(null);
    await _pump();
    expect(repository.pending, hasLength(2));
    repository.pending[1].complete(McpReadFailed(cause: ApiError.generic()));
    await refresh;
    expect(repository.pending, hasLength(3));
    repository.pending.last.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "After signal"),
      ),
    );
    await service.states.firstWhere((state) => state is McpInventoryReady && state.refresh is McpInventoryRefreshIdle);
    await _pump();
    expect(repository.pending, hasLength(3));
  });

  test("404 on refresh retains details and its distinct original cause", () async {
    final original = await load();
    final refresh = service.refresh();
    final cause = NonSuccessCodeError(errorCode: 404, rawErrorString: "Missing route or session");
    repository.pending.last.complete(McpReadNotFound(cause: cause));
    await refresh;
    final state = service.currentState as McpInventoryReady;
    expect(state.inventory, same(original.inventory));
    expect((state.refresh as McpInventoryRefreshNotFound).cause, same(cause));
  });

  test("initial 404 remains distinct from a retained refresh failure", () async {
    service.bind(request: _request, mutationsAllowed: true);
    final cause = NonSuccessCodeError(errorCode: 404, rawErrorString: "Missing route or session");
    repository.pending.last.complete(McpReadNotFound(cause: cause));
    final state = await service.states.firstWhere((state) => state is McpInventoryNotFound) as McpInventoryNotFound;
    expect(state.cause, same(cause));
  });

  test("unrecognized initial inventory is not a ready snapshot", () async {
    service.bind(request: _request, mutationsAllowed: true);
    repository.pending.last.complete(const McpReadUnrecognized());
    await service.states.firstWhere((state) => state is McpInventoryUnrecognized);
    expect(service.currentState, isNot(isA<McpInventoryReady>()));
  });

  test("unrecognized refresh preserves the last readable snapshot", () async {
    final original = await load();
    final refresh = service.refresh();
    repository.pending.last.complete(const McpReadUnrecognized());
    await refresh;
    final state = service.currentState as McpInventoryReady;
    expect(state.inventory, same(original.inventory));
    expect(state.refresh, isA<McpInventoryRefreshUnrecognized>());
  });

  for (final failure in [
    McpReadFailed(cause: ApiError.generic()),
    const McpReadInventoryFailed(
      cause: McpInventoryUnavailable(
        scope: McpSessionScope(sessionId: "session-a"),
        reason: McpInventoryUnavailableReason.readFailed,
        message: "Read failed",
      ),
    ),
  ]) {
    test("one failed stale read re-arms on reconnect without a second signal: ${failure.runtimeType}", () async {
      final original = await load();
      connection.stale.add(null);
      await _pump();
      repository.pending.last.complete(failure);
      await _pump();
      expect(repository.pending, hasLength(2));
      expect((service.currentState as McpInventoryReady).inventory, same(original.inventory));
      connection.statuses.add(const ConnectionReconnecting(config: _config));
      await _pump();
      connection.statuses.add(const ConnectionConnected(config: _config, health: _health));
      await _pump();
      expect(repository.pending, hasLength(3));
      repository.pending.last.complete(McpReadSuccess(inventory: original.inventory));
      await service.states.firstWhere(
        (state) => state is McpInventoryReady && state.refresh is McpInventoryRefreshIdle,
      );
      await _pump();
      expect(repository.pending, hasLength(3));
    });
  }

  test("closing the view fences a pending read", () async {
    final other = McpService(repository: repository, connectionService: connection, urlLauncher: launcher);
    other.bind(request: _request, mutationsAllowed: true);
    await other.dispose();
    repository.pending.first.complete(
      McpReadSuccess(
        inventory: _snapshot(scope: _request.scope, name: "Late"),
      ),
    );
    await repository.pending.first.future;
    await _pump();
    expect(other.currentState, isA<McpInventoryLoading>());
  });
}

Future<void> _pump() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

McpInventorySnapshot _snapshot({required McpScope scope, required String name}) => McpInventorySnapshot(
  scope: scope,
  servers: const McpCatalogAvailable(),
  connectors: const McpCatalogNotSupported(),
  entries: [
    McpServerSnapshot(
      authentication: const McpAuthenticationCapabilityUnknown(),
      credentialForgetting: const McpAuthenticationCapabilityUnknown(),
      actions: const [],
      serverTarget: McpServerTarget(scope: scope, serverKey: "fixture"),
      name: name,
      description: null,
      endpointOrigin: null,
      configuration: null,
      authorization: McpAuthorizationState.unknown,
      connection: const McpConnectionStatus(phase: McpConnectionPhase.connected),
      tools: const McpToolsAvailable(tools: []),
    ),
  ],
);

class _Repository() extends McpRepository {
  this : super(api: _Api());
  @override
  Object? noSuchMethod(Invocation invocation) => throw UnimplementedError();
  final List<McpInventoryRequest> requests = [];
  final List<Completer<McpReadResult>> pending = [];
  final actionRequests = <McpEntryActionRequest>[];
  final actions = <Completer<McpActionResponse>>[];
  @override
  Future<McpActionResponse> executeAction({required OnlyComputer computer, required McpEntryActionRequest request}) {
    actionRequests.add(request);
    final result = Completer<McpActionResponse>();
    actions.add(result);
    return result.future;
  }

  @override
  Future<McpReadResult> getInventory({required McpInventoryRequest request}) {
    requests.add(request);
    final result = Completer<McpReadResult>();
    pending.add(result);
    return result.future;
  }
}

class _Api() implements McpApi {
  @override
  Object? noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Launcher() implements UrlLauncher {
  final urls = <Uri>[];
  final pending = <Completer<bool>>[];
  @override
  Future<bool> launch(Uri url, {UrlLaunchMode mode = UrlLaunchMode.externalApp}) {
    urls.add(url);
    final result = Completer<bool>();
    pending.add(result);
    return result.future;
  }
}

class _Connection() implements ConnectionService {
  final BehaviorSubject<ConnectionStatus> statuses = BehaviorSubject.seeded(
    const ConnectionConnected(config: _config, health: _health),
  );
  final StreamController<void> stale = StreamController.broadcast();
  final StreamController<SseEvent> eventController = StreamController.broadcast();
  @override
  Stream<SseEvent> get events => eventController.stream;
  @override
  ConnectionStatus get currentStatus => statuses.value;
  @override
  ValueStream<ConnectionStatus> get status => statuses.stream;
  @override
  Stream<void> get dataMayBeStale => stale.stream;
  @override
  Future<void> dispose() async {
    await statuses.close();
    await stale.close();
    await eventController.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
