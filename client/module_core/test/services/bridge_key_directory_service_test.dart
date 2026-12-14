import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/relay/bridge_key_lookup.dart";
import "package:sesori_dart_core/src/repositories/bridge_repository.dart";
import "package:sesori_dart_core/src/services/bridge_key_directory_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

class _MockBridgeRepository() extends Mock implements BridgeRepository;

void main() {
  late _MockBridgeRepository repository;
  late BridgeKeyDirectoryService service;

  setUp(() {
    repository = _MockBridgeRepository();
    service = BridgeKeyDirectoryService(bridgeRepository: repository);
  });

  test("answers the listed bridge's entry", () async {
    final bridge = testBridgeSummary(id: "a").copyWith(identityKey: "key-a", legacyHandshakeAllowed: false);
    when(repository.getRegisteredBridges).thenAnswer((_) async => ApiResponse.success([bridge]));

    expect(await service.lookup(bridgeId: "a"), (identityKey: "key-a", legacyHandshakeAllowed: false));
  });

  test("throws for a bridge the directory does not list", () async {
    when(repository.getRegisteredBridges).thenAnswer((_) async => ApiResponse.success([testBridgeSummary(id: "b")]));

    await expectLater(service.lookup(bridgeId: "a"), throwsA(isA<BridgeKeyLookupException>()));
  });

  test("keeps the API error as the inner error and out of the message", () async {
    final error = NonSuccessCodeError(errorCode: 503, rawErrorString: "payload");
    when(repository.getRegisteredBridges).thenAnswer((_) async => ApiResponse.error(error));

    await expectLater(
      service.lookup(bridgeId: "a"),
      throwsA(
        isA<BridgeKeyLookupException>()
            .having((exception) => exception.innerError, "innerError", same(error))
            .having((exception) => exception.toString(), "toString", isNot(contains("payload"))),
      ),
    );
  });

  test("a directory that does not answer in time fails the lookup retryably", () {
    fakeAsync((async) {
      when(repository.getRegisteredBridges).thenAnswer((_) => Completer<ApiResponse<List<BridgeSummary>>>().future);
      Object? failure;
      service.lookup(bridgeId: "a").then<void>((_) {}, onError: (Object error) => failure = error);

      async.elapse(BridgeKeyDirectoryService.lookupTimeout + const Duration(seconds: 1));

      expect(
        failure,
        isA<BridgeKeyLookupException>().having(
          (exception) => exception.innerError,
          "innerError",
          isA<TimeoutException>(),
        ),
      );
    });
  });
}
