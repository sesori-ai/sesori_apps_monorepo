import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("payloads from v1.16.0 without an account run on the computer's login", () {
    final session = Session.fromJson({"id": "s1", "projectID": "p1", "directory": "/p1"});
    final request = CreateSessionRequest.fromJson(_requestJson);

    expect(session.accountId, isNull);
    expect(request.accountId, isNull);
  });

  test("a chosen account round-trips on the session and the create request", () {
    final session = Session.fromJson({"id": "s1", "projectID": "p1", "directory": "/p1", "accountId": "work"});
    final request = CreateSessionRequest.fromJson({..._requestJson, "accountId": "work"});

    expect(Session.fromJson(session.toJson()).accountId, "work");
    expect(CreateSessionRequest.fromJson(request.toJson()).accountId, "work");
  });
}

const Map<String, Object?> _requestJson = {
  "projectId": "p1",
  "pluginId": "codex",
  "dedicatedWorktree": false,
  "parts": <Object>[],
};
