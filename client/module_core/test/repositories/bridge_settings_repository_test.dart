import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/bridge_settings_api.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/repositories/bridge_settings_repository.dart";
import "package:sesori_dart_core/src/repositories/models/bridge_settings_result.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockBridgeSettingsApi() extends Mock implements BridgeSettingsApi;

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockBridgeSettingsApi api;
  late BridgeSettingsRepository repository;

  setUp(() {
    api = _MockBridgeSettingsApi();
    repository = BridgeSettingsRepository(bridgeSettingsApi: api);
  });

  test("loads the aggregate snapshot", () async {
    const response = BridgeSettingsResponse(
      checkIns: null,
      pullRequestRefresh: PullRequestRefreshSettingsResponse(intervalSeconds: 30),
      yolo: YoloSettingsResponse(enabled: true),
      warmUpPluginsOnSessionOpen: true,
      agentToolsEnabled: true,
      releaseTrack: null,
      preventSleep: null,
    );
    when(api.getBridgeSettings).thenAnswer((_) async => ApiResponse.success(response));

    final result = await repository.load();

    expect((result as BridgeSettingsLoadSupported).response, response);
  });

  test("a 404 on the aggregate route is unsupported", () async {
    when(api.getBridgeSettings).thenAnswer(
      (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null)),
    );

    expect(await repository.load(), isA<BridgeSettingsLoadUnsupported>());
    verify(api.getBridgeSettings).called(1);
  });

  test("keeps the original error of any other aggregate failure", () async {
    final error = ApiError.generic();
    when(api.getBridgeSettings).thenAnswer((_) async => ApiResponse.error(error));

    final result = await repository.load();

    expect((result as BridgeSettingsLoadFailure).error, same(error));
  });

  test("maps the agent tools updates", () async {
    when(
      () => api.update(
        update: const BridgeSettingUpdate.agentTools(enabled: false),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const BridgeSettingUpdateApiCommitted(update: BridgeSettingUpdate.agentTools(enabled: false)),
    );
    when(
      () => api.update(
        update: const BridgeSettingUpdate.toolGroup(id: "pr_monitor", enabled: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const BridgeSettingUpdateApiCommitted(
        update: BridgeSettingUpdate.toolGroup(id: "pr_monitor", enabled: true),
      ),
    );
    final refused = ApiError.nonSuccessCode(errorCode: 400, rawErrorString: '{"type":"unknown"}');
    when(
      () => api.update(
        update: const BridgeSettingUpdate.agentTools(enabled: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => BridgeSettingUpdateApiFailure(error: refused));
    when(
      () => api.update(
        update: const BridgeSettingUpdate.toolGroup(id: "tasks", enabled: false),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const BridgeSettingUpdateApiCommitted(
        update: BridgeSettingUpdate.toolGroup(id: "pages", enabled: false),
      ),
    );

    expect(
      await repository.updateAgentTools(enabled: false, computer: const OnlyComputer(bridgeId: "bridge")),
      isA<AgentToolsSettingsMutationCommitted>().having((result) => result.enabled, "enabled", isFalse),
    );
    expect(
      await repository.updateToolGroup(
        id: "pr_monitor",
        enabled: true,
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<AgentToolsSettingsMutationCommitted>().having((result) => result.enabled, "enabled", isTrue),
    );
    expect(
      await repository.updateAgentTools(enabled: true, computer: const OnlyComputer(bridgeId: "bridge")),
      isA<AgentToolsSettingsMutationFailure>().having((result) => result.error, "error", same(refused)),
    );
    expect(
      await repository.updateToolGroup(
        id: "tasks",
        enabled: false,
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      isA<AgentToolsSettingsMutationUncertain>(),
    );
  });

  test("maps the release track update", () async {
    when(
      () => api.update(
        update: const BridgeSettingUpdate.releaseTrack(track: BridgeReleaseTrack.internal),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const BridgeSettingUpdateApiCommitted(
        update: BridgeSettingUpdate.releaseTrack(track: BridgeReleaseTrack.internal),
      ),
    );
    final refused = ApiError.nonSuccessCode(errorCode: 400, rawErrorString: '{"type":"unknown"}');
    when(
      () => api.update(
        update: const BridgeSettingUpdate.releaseTrack(track: BridgeReleaseTrack.stable),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => BridgeSettingUpdateApiFailure(error: refused));

    expect(
      await repository.updateReleaseTrack(internalBuilds: true, computer: const OnlyComputer(bridgeId: "bridge")),
      isA<ReleaseTrackSettingsMutationCommitted>().having((result) => result.internalBuilds, "internal", isTrue),
    );
    expect(
      await repository.updateReleaseTrack(internalBuilds: false, computer: const OnlyComputer(bridgeId: "bridge")),
      isA<ReleaseTrackSettingsMutationFailure>().having((result) => result.error, "error", same(refused)),
    );

    when(
      () => api.update(
        update: const BridgeSettingUpdate.releaseTrack(track: BridgeReleaseTrack.stable),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const BridgeSettingUpdateApiCommitted(
        update: BridgeSettingUpdate.releaseTrack(track: BridgeReleaseTrack.unknown),
      ),
    );
    expect(
      await repository.updateReleaseTrack(internalBuilds: false, computer: const OnlyComputer(bridgeId: "bridge")),
      isA<ReleaseTrackSettingsMutationUncertain>(),
    );
  });

  test("maps the prevent-sleep update", () async {
    when(
      () => api.update(
        update: const BridgeSettingUpdate.preventSleep(enabled: false),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const BridgeSettingUpdateApiCommitted(update: BridgeSettingUpdate.preventSleep(enabled: false)),
    );
    final refused = ApiError.nonSuccessCode(errorCode: 400, rawErrorString: '{"type":"unknown"}');
    when(
      () => api.update(
        update: const BridgeSettingUpdate.preventSleep(enabled: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => BridgeSettingUpdateApiFailure(error: refused));

    expect(
      await repository.updatePreventSleep(enabled: false, computer: const OnlyComputer(bridgeId: "bridge")),
      isA<PreventSleepSettingsMutationCommitted>().having((result) => result.enabled, "enabled", isFalse),
    );
    expect(
      await repository.updatePreventSleep(enabled: true, computer: const OnlyComputer(bridgeId: "bridge")),
      isA<PreventSleepSettingsMutationFailure>().having((result) => result.error, "error", same(refused)),
    );

    when(
      () => api.update(
        update: const BridgeSettingUpdate.preventSleep(enabled: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const BridgeSettingUpdateApiCommitted(update: BridgeSettingUpdate.yolo(enabled: true)),
    );
    expect(
      await repository.updatePreventSleep(enabled: true, computer: const OnlyComputer(bridgeId: "bridge")),
      isA<PreventSleepSettingsMutationUncertain>(),
    );
  });

  test("maps every setting mutation response", () async {
    when(
      () => api.update(
        update: const BridgeSettingUpdate.yolo(enabled: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const BridgeSettingUpdateApiCommitted(update: BridgeSettingUpdate.yolo(enabled: true)),
    );
    when(
      () => api.update(
        update: const BridgeSettingUpdate.preventSleep(enabled: false),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const BridgeSettingUpdateApiCommitted(update: BridgeSettingUpdate.preventSleep(enabled: false)),
    );

    final yolo = await repository.updateYolo(enabled: true, computer: const OnlyComputer(bridgeId: "bridge"));
    final preventSleep = await repository.updatePreventSleep(
      enabled: false,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    expect((yolo as YoloSettingsMutationCommitted).response.enabled, isTrue);
    expect((preventSleep as PreventSleepSettingsMutationCommitted).enabled, isFalse);
  });

  test("maps uncertain transport outcomes and failures", () async {
    final rejected = NonSuccessCodeError(errorCode: 400, rawErrorString: null);
    when(
      () => api.update(
        update: const BridgeSettingUpdate.yolo(enabled: true),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => BridgeSettingUpdateApiFailure(error: ApiError.emptyResponse()),
    );
    when(
      () => api.update(
        update: const BridgeSettingUpdate.preventSleep(enabled: false),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => BridgeSettingUpdateApiFailure(error: rejected));

    final yolo = await repository.updateYolo(enabled: true, computer: const OnlyComputer(bridgeId: "bridge"));
    final preventSleep = await repository.updatePreventSleep(
      enabled: false,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    expect(yolo, isA<YoloSettingsMutationUncertain>());
    expect((preventSleep as PreventSleepSettingsMutationFailure).error, same(rejected));
  });
}
