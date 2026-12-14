import "dart:async";
import "dart:io";

import "package:fake_async/fake_async.dart";

import "package:sesori_bridge/src/auth/auth_api.dart";
import "package:sesori_bridge/src/auth/bridge_registration_repository.dart";
import "package:sesori_bridge/src/auth/bridge_registration_service.dart";
import "package:sesori_bridge/src/auth/token_refresher.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

void main() {
  late FakeBridgeRegistrationRepository repository;
  late FakeBridgeIdStorage bridgeIdStorage;
  late _RecordingTokenRefresher tokenRefresher;
  late BridgeRegistrationService service;

  setUp(() {
    repository = FakeBridgeRegistrationRepository();
    bridgeIdStorage = FakeBridgeIdStorage();
    tokenRefresher = _RecordingTokenRefresher();
    service = BridgeRegistrationService(
      repository: repository,
      tokenRefresher: tokenRefresher,
      bridgeIdStorage: bridgeIdStorage,
      hostName: "dev-laptop",
      platform: "macos",
      kind: BridgeKind.desktop,
      identityKeyDelivery: const ControlChannelIdentityKeyDelivery(),
    );
  });

  group("identity key delivery", () {
    const localKey = "11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=";
    const otherKey = "A7SgvJWG3mdL6O45YNXQi+zyqIPzzJS/gnm7XL8bfZQ=";

    BridgeRegistrationService cliService() => BridgeRegistrationService(
      repository: repository,
      tokenRefresher: tokenRefresher,
      bridgeIdStorage: bridgeIdStorage,
      hostName: "dev-laptop",
      platform: "macos",
      kind: BridgeKind.cli,
      identityKeyDelivery: RefreshTokenIdentityKeyDelivery(
        identityKey: localKey,
        readRefreshToken: () async => "refresh-token",
      ),
    );

    test("a record that already holds the local key is not written", () async {
      repository.registeredIdentityKey = localKey;

      await cliService().ensureRegistered();

      expect(repository.putIdentityKeys, isEmpty);
    });

    test("a CLI bridge writes a missing key with its own refresh token before returning", () async {
      await cliService().ensureRegistered();

      expect(repository.putIdentityKeys, [
        (bridgeId: "br_test1234", identityKey: localKey, refreshToken: "refresh-token"),
      ]);
    });

    test("a CLI bridge replaces a different directory key", () async {
      repository.registeredIdentityKey = otherKey;

      await cliService().ensureRegistered();

      expect(repository.putIdentityKeys.single.identityKey, localKey);
    });

    test("a desktop-hosted bridge never writes; its key travels on the registered control message", () async {
      await service.ensureRegistered();

      expect(repository.putIdentityKeys, isEmpty);
    });

    test("a re-registration after a bridge id change delivers the key to the new record", () async {
      final cli = cliService();
      await cli.ensureRegistered();
      await cli.handleBridgeRevoked();
      repository.nextBridgeId = "br_minted002";

      await cli.ensureRegistered();

      expect(repository.putIdentityKeys.map((call) => call.bridgeId), ["br_test1234", "br_minted002"]);
    });

    test("a failed write does not fail registration and is retried later", () {
      fakeAsync((async) {
        repository.putIdentityKeyError = const SocketException("auth server down");
        final cli = cliService();
        Object? registrationError;
        unawaited(cli.ensureRegistered().catchError((Object error) => registrationError = error));
        async.flushMicrotasks();

        expect(registrationError, isNull);
        expect(cli.bridgeId, "br_test1234");
        expect(repository.putIdentityKeys, hasLength(1));

        repository.putIdentityKeyError = null;
        async.elapse(BridgeRegistrationService.identityKeyRetryDelay);

        expect(repository.putIdentityKeys, hasLength(2));
        async.elapse(BridgeRegistrationService.identityKeyRetryDelay * 3);
        expect(repository.putIdentityKeys, hasLength(2));
        unawaited(cli.dispose());
      });
    });

    test("a write in flight when the bridge is revoked never retries for the revoked record", () {
      fakeAsync((async) {
        repository.putIdentityKeyError = const SocketException("auth server down");
        final firstWrite = Completer<void>();
        repository.putIdentityKeyDelay = firstWrite.future;
        final cli = cliService();
        unawaited(cli.ensureRegistered());
        async.flushMicrotasks();
        expect(repository.putIdentityKeys.single.bridgeId, "br_test1234");

        final secondWrite = Completer<void>();
        repository.putIdentityKeyDelay = secondWrite.future;
        unawaited(cli.handleBridgeRevoked());
        repository.nextBridgeId = "br_minted002";
        unawaited(cli.ensureRegistered());
        async.flushMicrotasks();
        // The revoked record's write fails first, then the current one's.
        firstWrite.complete();
        async.flushMicrotasks();
        secondWrite.complete();
        async.flushMicrotasks();

        repository.putIdentityKeyError = null;
        async.elapse(BridgeRegistrationService.identityKeyRetryDelay * 3);

        expect(repository.putIdentityKeys.map((call) => call.bridgeId), [
          "br_test1234",
          "br_minted002",
          "br_minted002",
        ]);
        unawaited(cli.dispose());
      });
    });
  });

  group("BridgeRegistrationService.ensureRegistered", () {
    test("registers without a bridge id and persists the server-minted id", () async {
      await service.ensureRegistered();

      expect(repository.registeredBridgeIds, equals([null]));
      expect(repository.registeredKinds, equals([BridgeKind.desktop]));
      expect(service.bridgeId, equals("br_test1234"));
      expect(bridgeIdStorage.bridgeId, equals("br_test1234"));
    });

    test("posts the persisted bridge id when one exists", () async {
      bridgeIdStorage.bridgeId = "br_persisted1";
      repository.nextBridgeId = "br_persisted1";

      await service.ensureRegistered();

      expect(repository.registeredBridgeIds, equals(["br_persisted1"]));
      expect(service.bridgeId, equals("br_persisted1"));
      expect(bridgeIdStorage.bridgeId, equals("br_persisted1"));
    });

    test("is memoized per process — a second call does not re-register", () async {
      await service.ensureRegistered();
      await service.ensureRegistered();

      expect(repository.registeredBridgeIds, hasLength(1));
    });

    test("failure propagates and the next call retries the registration", () async {
      repository.registerError = BridgeRegistrationException(statusCode: 500, body: "boom");

      await expectLater(service.ensureRegistered(), throwsA(isA<BridgeRegistrationException>()));
      expect(service.bridgeId, isNull);

      repository.registerError = null;
      await service.ensureRegistered();

      expect(repository.registeredBridgeIds, hasLength(2));
      expect(service.bridgeId, equals("br_test1234"));
    });

    test("retries once with a force-refreshed token on 401", () async {
      repository.registerError = BridgeRegistrationException(statusCode: 401, body: "expired");
      tokenRefresher.onForceRefresh = () {
        repository.registerError = null;
      };

      await service.ensureRegistered();

      expect(repository.registeredBridgeIds, hasLength(2));
      expect(tokenRefresher.forceRefreshCalls, equals(1));
      expect(service.bridgeId, equals("br_test1234"));
    });
  });

  group("BridgeRegistrationService.registrations", () {
    test("emits the assigned bridge id when registration succeeds", () async {
      final emitted = <String>[];
      service.registrations.listen(emitted.add);

      await service.ensureRegistered();
      await Future<void>.delayed(Duration.zero);

      expect(emitted, equals(["br_test1234"]));
    });

    test("memoized calls do not re-emit", () async {
      final emitted = <String>[];
      service.registrations.listen(emitted.add);

      await service.ensureRegistered();
      await service.ensureRegistered();
      await Future<void>.delayed(Duration.zero);

      expect(emitted, hasLength(1));
    });

    test("re-emits the fresh id after a revocation re-registers", () async {
      final emitted = <String>[];
      service.registrations.listen(emitted.add);

      await service.ensureRegistered();
      repository.nextBridgeId = "br_fresh5678";
      await service.handleBridgeRevoked();
      await service.ensureRegistered();
      await Future<void>.delayed(Duration.zero);

      expect(emitted, equals(["br_test1234", "br_fresh5678"]));
    });

    test("a failed registration emits nothing", () async {
      final emitted = <String>[];
      service.registrations.listen(emitted.add);
      repository.registerError = BridgeRegistrationException(statusCode: 500, body: "boom");

      await expectLater(service.ensureRegistered(), throwsA(isA<BridgeRegistrationException>()));
      await Future<void>.delayed(Duration.zero);

      expect(emitted, isEmpty);
    });

    test("dispose closes the stream and a later registration does not throw", () async {
      final done = expectLater(service.registrations, emitsDone);

      await service.dispose();
      await done;

      await service.ensureRegistered();
      expect(service.bridgeId, equals("br_test1234"));
    });
  });

  group("BridgeRegistrationService.sanitizeBridgeName", () {
    test("passes a normal hostname through unchanged", () {
      expect(BridgeRegistrationService.sanitizeBridgeName(name: "Alexs-MacBook"), equals("Alexs-MacBook"));
    });

    test("truncates names longer than the server's 120-char limit", () {
      final long = "h" * 200;
      expect(BridgeRegistrationService.sanitizeBridgeName(name: long).length, equals(120));
    });

    test("falls back to a default for empty or whitespace-only names", () {
      expect(BridgeRegistrationService.sanitizeBridgeName(name: "   "), equals("sesori-bridge"));
    });
  });

  group("BridgeRegistrationService.handleBridgeRevoked", () {
    test("clears the persisted bridge id and re-registers fresh on the next attempt", () async {
      await service.ensureRegistered();
      repository.nextBridgeId = "br_fresh5678";

      await service.handleBridgeRevoked();

      expect(service.bridgeId, isNull);
      expect(bridgeIdStorage.bridgeId, isNull);

      await service.ensureRegistered();

      expect(repository.registeredBridgeIds, equals([null, null]));
      expect(service.bridgeId, equals("br_fresh5678"));
      expect(bridgeIdStorage.bridgeId, equals("br_fresh5678"));
    });

    test("still resets the memoization when clearing storage fails", () async {
      await service.ensureRegistered();
      bridgeIdStorage.clearError = const FileSystemException("clear failed");

      await service.handleBridgeRevoked();

      expect(service.bridgeId, isNull);

      bridgeIdStorage.clearError = null;
      await service.ensureRegistered();

      expect(repository.registeredBridgeIds, hasLength(2));
    });
  });

  group("BridgeRegistrationService.unregister", () {
    test("does nothing when no bridge id is persisted", () async {
      await service.unregister();

      expect(repository.unregisteredBridgeIds, isEmpty);
    });

    test("deletes the persisted bridge id on the auth server and clears storage", () async {
      bridgeIdStorage.bridgeId = "br_persisted1";

      await service.unregister();

      expect(repository.unregisteredBridgeIds, equals(["br_persisted1"]));
      expect(bridgeIdStorage.bridgeId, isNull);
    });

    test("treats a 404 (already revoked) as success and clears storage", () async {
      bridgeIdStorage.bridgeId = "br_persisted1";
      final failingRepository = _UnregisterFailingRepository(statusCode: 404);
      final failingService = BridgeRegistrationService(
        repository: failingRepository,
        tokenRefresher: tokenRefresher,
        bridgeIdStorage: bridgeIdStorage,
        hostName: "dev-laptop",
        platform: "macos",
        kind: BridgeKind.desktop,
        identityKeyDelivery: const ControlChannelIdentityKeyDelivery(),
      );

      await failingService.unregister();

      expect(bridgeIdStorage.bridgeId, isNull);
    });

    test("rethrows non-404 failures and keeps the persisted id", () async {
      bridgeIdStorage.bridgeId = "br_persisted1";
      final failingRepository = _UnregisterFailingRepository(statusCode: 500);
      final failingService = BridgeRegistrationService(
        repository: failingRepository,
        tokenRefresher: tokenRefresher,
        bridgeIdStorage: bridgeIdStorage,
        hostName: "dev-laptop",
        platform: "macos",
        kind: BridgeKind.desktop,
        identityKeyDelivery: const ControlChannelIdentityKeyDelivery(),
      );

      await expectLater(
        failingService.unregister(),
        throwsA(isA<BridgeRegistrationException>().having((e) => e.statusCode, "statusCode", 500)),
      );
      expect(bridgeIdStorage.bridgeId, equals("br_persisted1"));
    });
  });
}

class _RecordingTokenRefresher() implements TokenRefresher {
  int forceRefreshCalls = 0;
  void Function()? onForceRefresh;

  @override
  Future<String> getAccessToken({bool forceRefresh = false}) async {
    if (forceRefresh) {
      forceRefreshCalls += 1;
      onForceRefresh?.call();
      return "refreshed-token";
    }
    return "access-token";
  }
}

class _UnregisterFailingRepository({required final int statusCode}) implements BridgeRegistrationRepository {
  @override
  Future<BridgeSummary> register({
    required String name,
    required String platform,
    required String? bridgeId,
    required BridgeKind kind,
    required String accessToken,
  }) {
    throw UnimplementedError("not used by unregister tests");
  }

  @override
  Future<void> putIdentityKey({
    required String bridgeId,
    required String identityKey,
    required String refreshToken,
  }) {
    throw UnimplementedError("not used by unregister tests");
  }

  @override
  Future<void> unregister({required String bridgeId, required String accessToken}) async {
    throw BridgeRegistrationException(statusCode: statusCode, body: "unregister failed");
  }
}
