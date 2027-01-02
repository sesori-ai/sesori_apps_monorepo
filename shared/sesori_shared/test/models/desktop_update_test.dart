import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  const update = DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: 12);

  group("DesktopUpdateOffer", () {
    test("every status round-trips through JSON", () {
      const wait = RestartWait(
        impact: RestartImpact(
          commandCount: 1,
          commandNames: ["npm run dev"],
          subAgentCount: 0,
          subAgentsResumable: true,
          requestCount: 0,
          secretCount: 0,
          scheduledJobCount: 0,
          scheduledJobNames: [],
          unseenPluginIds: [],
          agentTurnRunning: false,
        ),
        sessionCount: 2,
        quietPluginIds: ["cursor"],
        activityUnavailable: false,
      );
      const offers = [
        DesktopUpdateOffer.none(),
        DesktopUpdateOffer.ready(update: update),
        DesktopUpdateOffer.restartWhenIdle(update: update, waitingFor: null),
        DesktopUpdateOffer.restartWhenIdle(update: update, waitingFor: wait),
      ];
      for (final offer in offers) {
        expect(DesktopUpdateOffer.fromJson(offer.toJson()), offer);
      }
      expect(
        const DesktopUpdateOffer.restartWhenIdle(update: update, waitingFor: null).toJson()["status"],
        "restart_when_idle",
      );
    });

    test("a status this client doesn't know reads as none", () {
      expect(DesktopUpdateOffer.fromJson({"status": "restarting_soon"}), const DesktopUpdateOffer.none());
    });
  });

  test("RestartToUpdateRequest encodes its timing in snake case", () {
    const request = RestartToUpdateRequest(timing: DesktopRestartTiming.whenIdle);

    expect(request.toJson(), {"timing": "when_idle"});
    expect(RestartToUpdateRequest.fromJson(request.toJson()), request);
  });

  test("the control messages round-trip through JSON", () {
    const messages = [
      ControlMessage.updateAvailability(ready: update),
      ControlMessage.updateAvailability(ready: null),
      ControlMessage.restartToUpdate(),
    ];
    for (final message in messages) {
      expect(ControlMessage.fromJson(message.toJson()), message);
    }
  });

  test("the restart impact of a bridge that doesn't count cut-off chats still reads", () {
    final json = {
      "commandCount": 0,
      "commandNames": <String>[],
      "subAgentCount": 0,
      "subAgentsResumable": true,
      "requestCount": 0,
      "secretCount": 0,
      "scheduledJobCount": 0,
      "scheduledJobNames": <String>[],
      "unseenPluginIds": <String>[],
      "agentTurnRunning": false,
    };
    expect(RestartImpact.fromJson(json).stopsNothing, isTrue);
    expect(RestartImpact.fromJson({...json, "cutOffChatCount": 1}).stopsNothing, isFalse);
  });
}
