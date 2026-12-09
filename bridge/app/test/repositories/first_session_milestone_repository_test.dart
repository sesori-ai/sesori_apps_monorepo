import "package:sesori_bridge/src/api/models/record_first_session_request.dart";
import "package:sesori_bridge/src/foundation/abortable_request.dart";
import "package:sesori_bridge/src/repositories/first_session_milestone_repository.dart";
import "package:test/test.dart";

import "../helpers/first_session_milestone_test_support.dart";

void main() {
  test("keeps one marker file per auth backend and account", () async {
    final repository = FirstSessionMilestoneRepository(
      storage: temporaryFirstSessionMilestoneStorage(),
      api: FakeFirstSessionServerApi(),
    );

    await repository.markRecorded(authBackendUrl: "https://auth.example.test/", userId: "user-1");

    expect(await repository.isRecorded(authBackendUrl: "https://auth.example.test", userId: "user-1"), isTrue);
    expect(await repository.isRecorded(authBackendUrl: "https://auth.example.test", userId: "user-2"), isFalse);
    expect(await repository.isRecorded(authBackendUrl: "https://other.example.test", userId: "user-1"), isFalse);
  });

  test("records on the server with the bridge id", () async {
    final api = FakeFirstSessionServerApi();
    final repository = FirstSessionMilestoneRepository(storage: MemoryFirstSessionMilestoneStorage(), api: api);

    await repository.recordOnServer(bridgeId: "bridge-1", abortSignal: AbortSignal());

    expect(api.requests, [const RecordFirstSessionRequest(bridgeId: "bridge-1")]);
  });
}
