import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/api/plugin_api.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockAnalytics() extends Mock implements ProductAnalyticsService;

class _MockUrlLauncher() extends Mock implements UrlLauncher;

class _MockBrowserService() extends Mock implements PluginAuthenticationBrowserService;

class const _RemoteBridgeLocality() implements ActiveBridgeLocality {
  @override
  bool isLocalBridge({required String bridgeId}) => false;

  @override
  String? get localBridgeId => null;

  @override
  Stream<String?> get localBridgeIdStream => const Stream.empty();
}

void main() {
  late TwoComputers computers;

  setUp(() {
    computers = TwoComputers();
    addTearDown(computers.dispose);
  });

  Future<ApiResponse<SuccessEmptyResponse>> send({required RequestComputer computer}) => computers.client.post(
    "/fixture",
    computer: computer,
    body: null,
    fromJson: SuccessEmptyResponse.fromJson,
  );

  test("a request for one computer is refused while another is connected", () async {
    final computer = computers.connection.currentComputer;
    computers.switchToB();

    final response = await send(computer: computer);

    expect(
      response,
      isA<ErrorResponse<SuccessEmptyResponse>>().having(
        (response) => response.error,
        "error",
        isA<DartHttpClientError>().having(
          (error) => error.innerError,
          "cause",
          isA<OtherComputerConnectedException>(),
        ),
      ),
    );
    expect(computers.changes, {"a": isEmpty, "b": isEmpty});
  });

  test("a request for whichever computer is connected reaches that one", () async {
    computers.switchToB();
    await send(computer: const ConnectedComputer());
    expect(computers.changes, {
      "a": isEmpty,
      "b": ["POST /fixture"],
    });
  });

  test("a request already on its way ends on its own computer", () async {
    final answer = Completer<({int status, Map<String, dynamic> body})>();
    computers.answers["POST /fixture"] = () => answer.future;

    final sent = send(computer: computers.connection.currentComputer);
    computers.switchToB();
    answer.complete((status: 200, body: const <String, dynamic>{}));
    await sent;

    expect(computers.changes, {
      "a": ["POST /fixture"],
      "b": isEmpty,
    });
  });

  test("a switch shown for one computer's settings changes nothing on another", () async {
    computers.answers["GET /settings"] = () => (
      status: 200,
      body: const BridgeSettingsResponse(
        pullRequestRefresh: PullRequestRefreshSettingsResponse(intervalSeconds: 30),
        yolo: YoloSettingsResponse(enabled: false),
        warmUpPluginsOnSessionOpen: null,
        agentToolsEnabled: null,
        releaseTrack: null,
        preventSleep: null,
        checkIns: null,
      ).toJson(),
    );
    final service = BridgeSettingsService(
      repository: BridgeSettingsRepository(bridgeSettingsApi: BridgeSettingsApi(client: computers.client)),
      connectionService: computers.connection,
    );
    addTearDown(service.onDispose);
    final cubit = BridgeSettingsCubit(service: service, connectionService: computers.connection);
    addTearDown(cubit.close);
    await pumpEventQueue();
    final shown = cubit.state;
    if (shown is! BridgeSettingsReady) fail("settings not loaded: $shown");

    computers.switchToB();
    await pumpEventQueue();
    await cubit.updateYolo(enabled: true, expectedState: shown);

    expect(computers.changes, {"a": isEmpty, "b": isEmpty});
  });

  test("a harness turned off by force on one computer keeps running on another", () async {
    computers.answers["GET /plugin/management"] = () => (status: 200, body: _managementResponse.toJson());
    computers.answers["POST /plugin/codex/command"] = () => (status: 409, body: _conflictJson);
    final service = PluginManagementService(
      pluginRepository: PluginRepository(api: PluginApi(client: computers.client)),
      connectionService: computers.connection,
      productAnalyticsService: _MockAnalytics(),
      authenticationBrowserService: _MockBrowserService(),
      activeBridgeLocality: const _RemoteBridgeLocality(),
    );
    addTearDown(service.onDispose);
    final cubit = PluginManagementCubit(
      service: service,
      urlLauncher: _MockUrlLauncher(),
      textDrafts: textDraftsForTest(),
    );
    addTearDown(cubit.close);
    await pumpEventQueue();
    await cubit.disable(pluginId: "codex");
    final state = cubit.state;
    if (state is! PluginManagementReady) fail("harnesses not loaded: $state");
    final confirmation = state.harnessActions.values
        .whereType<PluginManagementActionForceConfirmationRequired>()
        .single;

    computers.switchToB();
    await cubit.confirmForce(confirmation: confirmation);
    await pumpEventQueue();
    await cubit.confirmForce(confirmation: confirmation);

    expect(computers.changes, {
      "a": ["POST /plugin/codex/command"],
      "b": isEmpty,
    });
  });
}

const _managementPlugin = PluginManagementMetadata(
  setup: PluginSetupMetadata(
    id: "codex",
    displayName: "Codex",
    state: PluginSetupState.ready,
    runtimeVersion: "0.42.0",
    newerRuntimeVersion: null,
    actionHint: null,
  ),
  runtimeState: PluginRuntimeState.active,
  workState: PluginManagementWorkState.busy,
  installActivity: PluginInstallActivity.idle,
  installProgress: null,
  idleTimeoutMins: 30,
  hasIdleTimeoutOverride: false,
  managementCapabilities: {
    PluginManagementCapability.lifecycle,
    PluginManagementCapability.setupRefresh,
    PluginManagementCapability.idleTimeout,
  },
  mcpScopes: null,
  actionHint: null,
  failureReason: null,
  accountsSupport: null,
  accountDefaultName: null,
  accountRemovalNotice: null,
  computerAccountEmail: null,
);

const _managementResponse = PluginManagementResponse(
  snapshotToken: "snapshot-token",
  bridgeId: "br_abc12345",
  defaultPluginId: "codex",
  defaultIdleTimeoutMins: 30,
  plugins: [_managementPlugin],
);

const _conflictJson = {
  "pluginId": "codex",
  "reasons": ["busy"],
  "current": {
    "setup": {"id": "codex", "displayName": "Codex", "state": "ready", "actionHint": null},
    "runtimeState": "active",
    "workState": "busy",
    "idleTimeoutMins": 30,
    "hasIdleTimeoutOverride": false,
    "managementCapabilities": ["lifecycle", "setupRefresh", "idleTimeout"],
  },
};
