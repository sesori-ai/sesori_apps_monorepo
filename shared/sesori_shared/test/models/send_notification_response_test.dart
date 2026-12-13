import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("reads the auth server's reply, ignoring its ok flag", () {
    final response = SendNotificationResponse.fromJson({
      "ok": true,
      "devicesNotified": 0,
      "outcome": "permission_denied",
    });
    expect(
      response,
      const SendNotificationResponse(devicesNotified: 0, outcome: NotificationSendOutcome.permissionDenied),
    );
  });

  test("an outcome a newer auth server added reads as unknown", () {
    final response = SendNotificationResponse.fromJson({"ok": true, "devicesNotified": 2, "outcome": "queued"});
    expect(response.outcome, NotificationSendOutcome.unknown);
    expect(response.devicesNotified, 2);
  });

  test("every outcome round-trips", () {
    for (final outcome in NotificationSendOutcome.values) {
      final response = SendNotificationResponse(devicesNotified: 1, outcome: outcome);
      expect(SendNotificationResponse.fromJson(response.toJson()), response);
    }
  });
}
