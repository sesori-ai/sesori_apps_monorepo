import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/bridge_settings_api.dart";
import "package:sesori_dart_core/src/api/client/relay_http_client.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockRelayHttpApiClient() extends Mock implements RelayHttpApiClient;

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockRelayHttpApiClient client;
  late BridgeSettingsApi api;

  setUp(() {
    client = _MockRelayHttpApiClient();
    api = BridgeSettingsApi(client: client);
  });

  test("GET parses the aggregate settings a v1.9.1 bridge sends", () async {
    when(
      () => client.get<BridgeSettingsResponse>(
        "/settings",
        fromJson: any(named: "fromJson"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) async {
      final fromJson = invocation.namedArguments[#fromJson] as BridgeSettingsResponse Function(Map<String, dynamic>);
      return ApiResponse.success(
        fromJson({
          "pullRequestRefresh": {"intervalSeconds": 30},
          "yolo": {"enabled": true, "supportsSessionOverride": true},
          "warmUpPluginsOnSessionOpen": true,
        }),
      );
    });

    final result = await api.getBridgeSettings();

    final settings = (result as SuccessResponse<BridgeSettingsResponse>).data;
    expect(settings.yolo.enabled, isTrue);
    expect(settings.yolo.supportsSessionOverride, isTrue);
    expect(settings.warmUpPluginsOnSessionOpen, isTrue);
  });

  test("GET parses settings from a bridge that omits the pull request interval", () async {
    when(
      () => client.get<BridgeSettingsResponse>(
        "/settings",
        fromJson: any(named: "fromJson"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) async {
      final fromJson = invocation.namedArguments[#fromJson] as BridgeSettingsResponse Function(Map<String, dynamic>);
      return ApiResponse.success(
        fromJson({
          "yolo": {"enabled": false, "supportsSessionOverride": true},
          "warmUpPluginsOnSessionOpen": true,
        }),
      );
    });

    final result = await api.getBridgeSettings();

    final settings = (result as SuccessResponse<BridgeSettingsResponse>).data;
    expect(settings.yolo.enabled, isFalse);
    expect(settings.warmUpPluginsOnSessionOpen, isTrue);
  });

  test("PATCH serializes and parses a committed YOLO setting", () async {
    when(
      () => client.patch<BridgeSettingUpdate>(
        "/settings",
        body: any(named: "body"),
        fromJson: any(named: "fromJson"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) async {
      final fromJson = invocation.namedArguments[#fromJson] as BridgeSettingUpdate Function(Map<String, dynamic>);
      return ApiResponse.success(fromJson(const {"type": "yolo", "enabled": true}));
    });
    const update = BridgeSettingUpdate.yolo(enabled: true);

    final result = await api.update(
      update: update,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    expect((result as BridgeSettingUpdateApiCommitted).update, update);
    final body = verify(
      () => client.patch<BridgeSettingUpdate>(
        "/settings",
        body: captureAny(named: "body"),
        fromJson: any(named: "fromJson"),
        computer: any(named: "computer"),
      ),
    ).captured.single;
    expect(body, update.toJson());
  });

  test("PATCH serializes and parses session-open plugin warm-up", () async {
    when(
      () => client.patch<BridgeSettingUpdate>(
        "/settings",
        body: any(named: "body"),
        fromJson: any(named: "fromJson"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) async {
      final fromJson = invocation.namedArguments[#fromJson] as BridgeSettingUpdate Function(Map<String, dynamic>);
      return ApiResponse.success(
        fromJson(const {"type": "warmUpPluginsOnSessionOpen", "enabled": false}),
      );
    });
    const update = BridgeSettingUpdate.warmUpPluginsOnSessionOpen(enabled: false);

    final result = await api.update(
      update: update,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    expect((result as BridgeSettingUpdateApiCommitted).update, update);
    final body = verify(
      () => client.patch<BridgeSettingUpdate>(
        "/settings",
        body: captureAny(named: "body"),
        fromJson: any(named: "fromJson"),
        computer: any(named: "computer"),
      ),
    ).captured.single;
    expect(body, update.toJson());
  });

  test("PATCH preserves the original error of a refused or unavailable update", () async {
    final refused = ApiError.nonSuccessCode(errorCode: 400, rawErrorString: "not-json");
    _stubFailure(client: client, error: refused);
    final refusedResult = await api.update(
      update: const BridgeSettingUpdate.yolo(enabled: true),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect((refusedResult as BridgeSettingUpdateApiFailure).error, same(refused));

    final unavailable = ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null);
    _stubFailure(client: client, error: unavailable);
    final unavailableResult = await api.update(
      update: const BridgeSettingUpdate.yolo(enabled: false),
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect((unavailableResult as BridgeSettingUpdateApiFailure).error, same(unavailable));
  });
}

void _stubFailure({required _MockRelayHttpApiClient client, required ApiError error}) {
  when(
    () => client.patch<BridgeSettingUpdate>(
      "/settings",
      body: any(named: "body"),
      fromJson: any(named: "fromJson"),
      computer: any(named: "computer"),
    ),
  ).thenAnswer((_) async => ApiResponse.error(error));
}
