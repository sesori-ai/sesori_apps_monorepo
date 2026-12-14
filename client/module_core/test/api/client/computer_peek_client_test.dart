import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/client/computer_peek_client.dart";
import "package:sesori_dart_core/src/capabilities/relay/bridge_key_lookup.dart";
import "package:sesori_dart_core/src/capabilities/relay/in_memory_room_key_record_storage.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_client.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_device_signer.dart";
import "package:sesori_dart_core/src/capabilities/relay/room_key_record_storage.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/connection_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockRelayCryptoService() extends Mock implements RelayCryptoService;

class _MockAuthTokenProvider() extends Mock implements AuthTokenProvider;

class _MockRelayClient() extends Mock implements RelayClient;

class _MockRelayDeviceSigner() extends Mock implements RelayDeviceSigner;

class _MockBridgeKeyLookup() extends Mock implements BridgeKeyLookup;

class _RecordingRelayClientFactory({required final RelayClient _client}) extends RelayClientFactory {
  final List<({String? bridgeId, String? authToken, RoomKeyRecordStorage roomKeyStorage})> calls = [];

  @override
  RelayClient call({
    required String relayUrl,
    required RelayCryptoService cryptoService,
    required RoomKeyRecordStorage roomKeyStorage,
    required RelayDeviceSigner deviceSigner,
    required BridgeKeyLookup bridgeKeyLookup,
    required String? authToken,
    required String? bridgeId,
  }) {
    calls.add((bridgeId: bridgeId, authToken: authToken, roomKeyStorage: roomKeyStorage));
    return _client;
  }
}

void main() {
  late _MockAuthTokenProvider tokens;
  late _MockRelayClient relay;
  late _RecordingRelayClientFactory factory;
  late ComputerPeekClient client;

  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(const RelayRequest(id: "fallback", method: "GET", path: "/", headers: {}, body: null));
  });

  setUp(() {
    tokens = _MockAuthTokenProvider();
    relay = _MockRelayClient();
    factory = _RecordingRelayClientFactory(client: relay);
    client = ComputerPeekClient(
      cryptoService: _MockRelayCryptoService(),
      authTokenProvider: tokens,
      relayClientFactory: factory,
      deviceSigner: _MockRelayDeviceSigner(),
      bridgeKeyLookup: _MockBridgeKeyLookup(),
    );
    when(() => tokens.getFreshAccessToken(minTtl: any(named: "minTtl"))).thenAnswer((_) async => "token");
    when(relay.connect).thenAnswer((_) async {});
    when(relay.disconnect).thenAnswer((_) async {});
  });

  Future<ApiResponse<SesoriState>> peek() =>
      client.get(bridgeId: "br_studio", path: "/sesori", fromJson: SesoriState.fromJson);

  test("reads the path from the named computer over a connection of its own, then closes it", () async {
    when(() => relay.isConnected).thenReturn(true);
    when(
      () => relay.sendRequest(
        request: any(named: "request"),
        timeout: any(named: "timeout"),
      ),
    ).thenAnswer(
      (invocation) async => RelayResponse(
        id: (invocation.namedArguments[#request] as RelayRequest).id,
        status: 200,
        headers: const {},
        body: '{"profiles":[],"eligibleHarnesses":[]}',
      ),
    );

    final response = await peek();

    expect(response, isA<SuccessResponse<SesoriState>>());
    final call = factory.calls.single;
    expect(call.bridgeId, "br_studio");
    expect(call.authToken, "token");
    // The peek's room key stays in memory, away from the app's stored one.
    expect(call.roomKeyStorage, isA<InMemoryRoomKeyRecordStorage>());
    final request =
        verify(
              () => relay.sendRequest(
                request: captureAny(named: "request"),
                timeout: any(named: "timeout"),
              ),
            ).captured.single
            as RelayRequest;
    expect(request.method, "GET");
    expect(request.path, "/sesori");
    verify(relay.disconnect).called(1);
  });

  test("an offline computer fails without a request, and the connection still closes", () async {
    when(() => relay.isConnected).thenReturn(false);

    final response = await peek();

    expect(response, isA<ErrorResponse<SesoriState>>());
    verifyNever(
      () => relay.sendRequest(
        request: any(named: "request"),
        timeout: any(named: "timeout"),
      ),
    );
    verify(relay.disconnect).called(1);
  });

  test("a failed connect is an error, not a throw", () async {
    when(relay.connect).thenThrow(StateError("relay down"));

    final response = await peek();

    expect(response, isA<ErrorResponse<SesoriState>>());
    verify(relay.disconnect).called(1);
  });
}
