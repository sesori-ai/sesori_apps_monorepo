import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockBridgeRepository() extends Mock implements BridgeRepository;

class _MockRegistrar() extends Mock implements BridgeIdentityKeyRegistrar;

BridgeSummary _bridge({required String id, required String? identityKey}) => BridgeSummary(
  id: id,
  name: "Laptop",
  hostname: "laptop",
  platform: BridgePlatform.macos,
  status: BridgeRegistrationStatus.active,
  addedAt: DateTime.utc(2026, 12, 1),
  lastSeenAt: null,
  kind: null,
  identityKey: identityKey,
);

void main() {
  late _MockBridgeRepository repository;
  late _MockRegistrar registrar;
  late HostedBridgeIdentityKeyService service;

  setUp(() {
    repository = _MockBridgeRepository();
    registrar = _MockRegistrar();
    service = HostedBridgeIdentityKeyService(bridgeRepository: repository, registrar: registrar);
    when(
      () => registrar.registerBridgeIdentityKey(
        bridgeId: any(named: "bridgeId"),
        identityKey: any(named: "identityKey"),
      ),
    ).thenAnswer((_) async {});
  });

  void listBridges(List<BridgeSummary> bridges) {
    when(() => repository.getRegisteredBridges()).thenAnswer((_) async => ApiResponse.success(bridges));
  }

  test("registers the key when the directory has none for the bridge", () async {
    listBridges([_bridge(id: "bridge-1", identityKey: null)]);

    await service.syncIdentityKey(bridgeId: "bridge-1", identityKey: "key-1");

    verify(() => registrar.registerBridgeIdentityKey(bridgeId: "bridge-1", identityKey: "key-1")).called(1);
  });

  test("replaces a different directory key", () async {
    listBridges([_bridge(id: "bridge-1", identityKey: "old-key")]);

    await service.syncIdentityKey(bridgeId: "bridge-1", identityKey: "key-1");

    verify(() => registrar.registerBridgeIdentityKey(bridgeId: "bridge-1", identityKey: "key-1")).called(1);
  });

  test("does nothing when the directory already lists the key", () async {
    listBridges([_bridge(id: "bridge-1", identityKey: "key-1")]);

    await service.syncIdentityKey(bridgeId: "bridge-1", identityKey: "key-1");

    verifyNever(
      () => registrar.registerBridgeIdentityKey(
        bridgeId: any(named: "bridgeId"),
        identityKey: any(named: "identityKey"),
      ),
    );
  });

  test("a failed directory read or registration is logged, not thrown", () async {
    when(() => repository.getRegisteredBridges()).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    await expectLater(service.syncIdentityKey(bridgeId: "bridge-1", identityKey: "key-1"), completes);

    listBridges([]);
    when(
      () => registrar.registerBridgeIdentityKey(
        bridgeId: any(named: "bridgeId"),
        identityKey: any(named: "identityKey"),
      ),
    ).thenThrow(StateError("HTTP 404"));
    await expectLater(service.syncIdentityKey(bridgeId: "bridge-1", identityKey: "key-1"), completes);
  });
}
