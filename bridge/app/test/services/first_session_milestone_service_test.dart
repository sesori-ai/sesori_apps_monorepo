import "dart:async";

import "package:sesori_bridge/src/api/models/record_first_session_request.dart";
import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/repositories/first_session_milestone_repository.dart";
import "package:sesori_bridge/src/services/first_session_milestone_service.dart";
import "package:test/test.dart";

import "../helpers/first_session_milestone_test_support.dart";
import "../helpers/test_helpers.dart";

const _authBackendUrl = "https://auth.example.test";

void main() {
  late FakeFirstSessionServerApi api;
  late FirstSessionMilestoneRepository repository;

  FirstSessionMilestoneService buildService({String userId = "user-1", String? bridgeId = "bridge-1"}) {
    return FirstSessionMilestoneService(
      repository: repository,
      tokenRefresher: FakeTokenRefresher(token: unsignedJwt(userId: userId)),
      bridgeIdProvider: FixedBridgeIdProvider(bridgeId),
      authBackendUrl: _authBackendUrl,
    );
  }

  setUp(() {
    api = FakeFirstSessionServerApi();
    repository = FirstSessionMilestoneRepository(storage: MemoryFirstSessionMilestoneStorage(), api: api);
  });

  test("records once, with the bridge id, and saves the account's marker", () async {
    final service = buildService();

    await service.recordIfNeeded();
    await service.recordIfNeeded();

    expect(api.requests, [const RecordFirstSessionRequest(bridgeId: "bridge-1")]);
    expect(service.isRecorded, isTrue);
    expect(await repository.isRecorded(authBackendUrl: _authBackendUrl, userId: "user-1"), isTrue);
  });

  test("does not call the server when the account's marker exists", () async {
    await repository.markRecorded(authBackendUrl: _authBackendUrl, userId: "user-1");
    final service = buildService();

    await service.recordIfNeeded();

    expect(api.requests, isEmpty);
    expect(service.isRecorded, isTrue);
  });

  test("records for an account whose marker is missing, without a bridge id before registration", () async {
    await repository.markRecorded(authBackendUrl: _authBackendUrl, userId: "user-1");
    final service = buildService(userId: "user-2", bridgeId: null);

    await service.recordIfNeeded();

    expect(api.requests, [const RecordFirstSessionRequest(bridgeId: null)]);
    expect(await repository.isRecorded(authBackendUrl: _authBackendUrl, userId: "user-2"), isTrue);
  });

  test("sends it again after a failure", () async {
    api.failure = SesoriServerApiException(
      method: "POST",
      statusCode: 503,
      uri: Uri.parse("$_authBackendUrl/sessions/first-session"),
    );
    final service = buildService();

    await service.recordIfNeeded();
    expect(service.isRecorded, isFalse);
    expect(await repository.isRecorded(authBackendUrl: _authBackendUrl, userId: "user-1"), isFalse);

    api.failure = null;
    await service.recordIfNeeded();

    expect(api.requests, hasLength(2));
    expect(service.isRecorded, isTrue);
  });

  test("sends one request while a call is in flight", () async {
    final pending = Completer<void>();
    api.pending = pending;
    final service = buildService();

    final first = service.recordIfNeeded();
    await pumpEventQueue();
    await service.recordIfNeeded();
    pending.complete();
    await first;

    expect(api.requests, hasLength(1));
  });
}
