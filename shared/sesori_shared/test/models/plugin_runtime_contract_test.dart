import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("setup metadata carries a newer version, and an older bridge without the field has none", () {
    const behind = PluginSetupMetadata(
      id: "codex",
      displayName: "Codex",
      state: PluginSetupState.ready,
      runtimeVersion: "0.177.4",
      newerRuntimeVersion: "0.180.0",
      actionHint: null,
    );
    final json = behind.toJson();

    expect(json["newerRuntimeVersion"], "0.180.0");
    expect(PluginSetupMetadata.fromJson(json), behind);
    expect(
      PluginSetupMetadata.fromJson({...json}..remove("newerRuntimeVersion")),
      behind.copyWith(newerRuntimeVersion: null),
    );
  });

  test("plugin discovery round-trips ordered metadata", () {
    const response = PluginListResponse(
      bridgeId: "br_abc12345",
      plugins: [
        PluginMetadata(
          id: "codex",
          displayName: "Codex",
          isDefault: true,
          state: PluginLifecycleState.degraded,
          actionHint: "Check the bridge console if this plugin needs attention.",
          failureBlock: null,
          mcpScopes: null,
          supportsPromptAttachments: true,
          failureReason: null,
        ),
        PluginMetadata(
          id: "opencode",
          displayName: "OpenCode",
          isDefault: false,
          state: PluginLifecycleState.ready,
          actionHint: null,
          failureBlock: null,
          mcpScopes: null,
          failureReason: null,
        ),
      ],
    );

    expect(PluginListResponse.fromJson(response.toJson()), response);
    expect(response.toJson()["bridgeId"], "br_abc12345");
    expect(response.toJson()["plugins"], hasLength(2));
  });

  test("plugin metadata defaults omitted prompt attachment support to false", () {
    final metadata = PluginMetadata.fromJson(const {
      "id": "legacy",
      "displayName": "Legacy",
      "isDefault": true,
      "state": "ready",
    });

    expect(metadata.supportsPromptAttachments, isFalse);
  });

  test("plugin metadata decodes omitted MCP scopes as unreported and round-trips declared ones", () {
    final legacy = PluginMetadata.fromJson(const {
      "id": "legacy",
      "displayName": "Legacy",
      "isDefault": true,
      "state": "ready",
    });
    const declared = PluginMetadata(
      id: "codex",
      displayName: "Codex",
      isDefault: false,
      state: PluginLifecycleState.ready,
      actionHint: null,
      failureBlock: null,
      mcpScopes: {McpScopeKind.harness, McpScopeKind.session},
      failureReason: null,
    );
    final future = PluginMetadata.fromJson(const {
      "id": "future",
      "displayName": "Future",
      "isDefault": false,
      "state": "ready",
      "mcpScopes": ["session", "workspace"],
    });

    expect(legacy.mcpScopes, isNull);
    expect(PluginMetadata.fromJson(declared.toJson()), declared);
    expect(future.mcpScopes, {McpScopeKind.session, McpScopeKind.unknown});
  });

  test("plugin metadata decodes omitted session branching as none and an unknown operation as unknown", () {
    final legacy = PluginMetadata.fromJson(const {
      "id": "legacy",
      "displayName": "Legacy",
      "isDefault": true,
      "state": "ready",
    });
    final future = PluginMetadata.fromJson(const {
      "id": "future",
      "displayName": "Future",
      "isDefault": false,
      "state": "ready",
      "sessionBranching": ["rewind", "splice"],
    });

    expect(legacy.sessionBranching, isEmpty);
    expect(future.sessionBranching, {SessionBranchingOperation.rewind, SessionBranchingOperation.unknown});
    expect(PluginMetadata.fromJson(future.toJson()).sessionBranching, future.sessionBranching);
  });

  test("plugin discovery omits a null bridge ID and decodes a missing one as null", () {
    const response = PluginListResponse(bridgeId: null, plugins: []);

    final json = response.toJson();

    expect(json, isNot(contains("bridgeId")));
    expect(PluginListResponse.fromJson(json).bridgeId, isNull);
  });

  test("plugin discovery defaults an omitted session-options capability to false", () {
    final response = PluginListResponse.fromJson(const {
      "plugins": <Object>[],
      "bridgeId": null,
    });

    expect(response.supportsSessionOptions, isFalse);
  });

  test("plugin discovery preserves an explicit false session-options capability", () {
    final response = PluginListResponse.fromJson(const {
      "plugins": <Object>[],
      "bridgeId": null,
      "supportsSessionOptions": false,
    });

    expect(response.supportsSessionOptions, isFalse);
  });

  test("plugin discovery preserves an explicit true session-options capability", () {
    final response = PluginListResponse.fromJson(const {
      "plugins": <Object>[],
      "bridgeId": null,
      "supportsSessionOptions": true,
    });

    expect(response.supportsSessionOptions, isTrue);
    expect(response.toJson()["supportsSessionOptions"], isTrue);
  });

  test("plugin discovery defaults an omitted file-upload capability to false", () {
    final response = PluginListResponse.fromJson(const {
      "plugins": <Object>[],
      "bridgeId": null,
    });

    expect(response.supportsFileUploads, isFalse);
  });

  test("plugin discovery round-trips the file-upload capability", () {
    const response = PluginListResponse(plugins: [], bridgeId: null, supportsFileUploads: true);

    final json = response.toJson();

    expect(json["supportsFileUploads"], isTrue);
    expect(PluginListResponse.fromJson(json).supportsFileUploads, isTrue);
  });

  test("plugin metadata round-trips a failure block and omits a missing one", () {
    const blocked = PluginMetadata(
      id: "claude",
      displayName: "Claude Code",
      isDefault: false,
      state: PluginLifecycleState.unavailable,
      actionHint: "Check the gateway's credentials, then check setup.",
      failureBlock: PluginFailureBlock.unavailable,
      mcpScopes: null,
      failureReason: null,
    );
    const ready = PluginMetadata(
      id: "opencode",
      displayName: "OpenCode",
      isDefault: true,
      state: PluginLifecycleState.ready,
      actionHint: null,
      failureBlock: null,
      mcpScopes: null,
      failureReason: null,
    );

    expect(blocked.toJson()["failureBlock"], "unavailable");
    expect(PluginMetadata.fromJson(blocked.toJson()), blocked);
    expect(ready.toJson(), isNot(contains("failureBlock")));
    expect(PluginMetadata.fromJson(ready.toJson()).failureBlock, isNull);
  });

  test("plugin metadata maps a future failure block to unknown", () {
    final metadata = PluginMetadata.fromJson(const {
      "id": "claude",
      "displayName": "Claude Code",
      "isDefault": false,
      "state": "unavailable",
      "failureBlock": "quotaExhausted",
    });

    expect(metadata.failureBlock, PluginFailureBlock.unknown);
  });

  test("plugin metadata round-trips busy-prompt handling and decodes omitted or future values as unknown", () {
    const declared = PluginMetadata(
      id: "cursor",
      displayName: "Cursor",
      isDefault: false,
      state: PluginLifecycleState.ready,
      actionHint: null,
      failureBlock: null,
      mcpScopes: null,
      failureReason: null,
      busyPromptHandling: BusyPromptHandling.stopTurn,
    );
    const base = {
      "id": "cursor",
      "displayName": "Cursor",
      "isDefault": false,
      "state": "ready",
    };

    expect(declared.toJson()["busyPromptHandling"], "stopTurn");
    expect(PluginMetadata.fromJson(declared.toJson()), declared);
    expect(PluginMetadata.fromJson(base).busyPromptHandling, BusyPromptHandling.unknown);
    expect(
      PluginMetadata.fromJson(const {...base, "busyPromptHandling": "interrupt"}).busyPromptHandling,
      BusyPromptHandling.unknown,
    );
  });

  test("plugin discovery maps a future lifecycle state to unavailable", () {
    final metadata = PluginMetadata.fromJson(const {
      "id": "future-plugin",
      "displayName": "Future Plugin",
      "isDefault": false,
      "state": "starting_up",
    });

    expect(metadata.state, PluginLifecycleState.unavailable);
  });

  test("plugin setup metadata round-trips and maps future states to unknown", () {
    const plugins = [
      PluginSetupMetadata(
        id: "codex",
        displayName: "Codex",
        state: PluginSetupState.authenticationRequired,
        runtimeVersion: "0.42.0",
        newerRuntimeVersion: null,
        actionHint: "Run codex login on this machine.",
      ),
      PluginSetupMetadata(
        id: "opencode",
        displayName: "OpenCode",
        state: PluginSetupState.ready,
        runtimeVersion: "1.18.11",
        newerRuntimeVersion: null,
        actionHint: null,
      ),
      PluginSetupMetadata(
        id: "pi",
        displayName: "Pi",
        state: PluginSetupState.runtimeOutdated,
        runtimeVersion: "0.84.0",
        newerRuntimeVersion: null,
        actionHint: "Update the global Pi installation.",
      ),
    ];

    for (final plugin in plugins) {
      expect(PluginSetupMetadata.fromJson(plugin.toJson()), plugin);
    }
    final oldPayload = plugins.first.toJson()..remove("runtimeVersion");
    expect(PluginSetupMetadata.fromJson(oldPayload).runtimeVersion, isNull);
    expect(
      PluginSetupMetadata.fromJson(const {
        "id": "future",
        "displayName": "Future",
        "state": "partially_ready",
      }).state,
      PluginSetupState.unknown,
    );
  });

  test("bridge health remains plugin-neutral", () {
    const response = HealthResponse(
      healthy: true,
      version: "1.5.1",
      filesystemAccessDegraded: false,
    );

    expect(HealthResponse.fromJson(response.toJson()), response);
    expect(response.toJson(), isNot(contains("plugins")));
    expect(
      () => HealthResponse.fromJson(const {"healthy": true, "version": "1.5.1"}),
      throwsA(isA<TypeError>()),
    );
  });

  test("statuses round-trip unavailable sources and decode the legacy default", () {
    const response = SessionStatusResponse(
      statuses: {"session": SessionStatus.busy(since: null)},
      unavailablePluginIds: ["cursor"],
    );

    expect(SessionStatusResponse.fromJson(response.toJson()), response);
    expect(SessionStatusResponse.fromJson(const {"statuses": <String, Object?>{}}).unavailablePluginIds, isEmpty);
  });
}
