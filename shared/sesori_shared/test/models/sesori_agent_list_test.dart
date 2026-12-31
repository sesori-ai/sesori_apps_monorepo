import "dart:convert";

import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("a list from an older bridge offers no account switch, and a newer one round-trips it", () {
    expect(SesoriAgentList.fromJson({"agents": <Object?>[]}).supportsSetAccount, isFalse);
    const list = SesoriAgentList(agents: [], supportsSetAccount: true, orchestratorOutage: null);
    expect(SesoriAgentList.fromJson(list.toJson()), list);
  });

  test("what keeps an agent from working round-trips, and is null from an older bridge", () {
    Map<String, dynamic> agentJson({required Map<String, dynamic> extra}) => {
      "id": "seo",
      "name": "SEO",
      "label": null,
      "pluginId": "codex",
      "sessionId": "session",
      "sessionNumber": 1,
      "pause": null,
      "retiredAt": null,
      ...extra,
    };
    expect(SesoriAgentList.fromJson({"agents": <Object?>[]}).orchestratorOutage, isNull);
    final older = SesoriAgentSummary.fromJson(agentJson(extra: {}));
    expect(older.outage, isNull);
    expect(
      SesoriAgentSummary.fromJson(
        agentJson(
          extra: {
            "outage": {"type": "aNewerReason"},
          },
        ),
      ).outage,
      const SesoriAgentOutage.unknown(),
    );
    for (final outage in const [
      SesoriAgentOutage.usedUp(resetAt: 5, limitedModel: "Opus"),
      SesoriAgentOutage.usedUp(resetAt: null, limitedModel: null),
      SesoriAgentOutage.failed(),
    ]) {
      final list = SesoriAgentList(
        agents: [older.copyWith(outage: outage)],
        orchestratorOutage: outage,
      );
      expect(SesoriAgentList.fromJson(jsonDecodeMap(jsonEncode(list))), list);
    }
  });

  test("an account request round-trips an account and the computer's own login", () {
    for (final request in const [SetAgentAccountRequest(accountId: "work"), SetAgentAccountRequest(accountId: null)]) {
      expect(SetAgentAccountRequest.fromJson(request.toJson()), request);
    }
  });
}
