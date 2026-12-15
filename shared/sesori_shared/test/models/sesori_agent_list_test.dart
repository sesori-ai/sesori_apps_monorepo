import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("a list from an older bridge offers no account switch, and a newer one round-trips it", () {
    expect(SesoriAgentList.fromJson({"agents": <Object?>[]}).supportsSetAccount, isFalse);
    const list = SesoriAgentList(agents: [], supportsSetAccount: true);
    expect(SesoriAgentList.fromJson(list.toJson()), list);
  });

  test("an account request round-trips an account and the computer's own login", () {
    for (final request in const [SetAgentAccountRequest(accountId: "work"), SetAgentAccountRequest(accountId: null)]) {
      expect(SetAgentAccountRequest.fromJson(request.toJson()), request);
    }
  });
}
