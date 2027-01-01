import "dart:convert";

import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("MessageAssistant.notice", () {
    Map<String, Object?> sesoriRow({required Map<String, Object?>? notice}) => {
      "role": "assistant",
      "id": "msg-1",
      "sessionID": "session-1",
      "agent": null,
      "modelID": null,
      "providerID": null,
      "sender": "sesori",
      "time": null,
      "notice": ?notice,
    };

    test("round-trips a harnessSet notice", () {
      const message = Message.assistant(
        id: "msg-1",
        sessionID: "session-1",
        agent: null,
        modelID: null,
        providerID: null,
        sender: MessageSender.sesori,
        time: null,
        notice: SesoriNotice.harnessSet(pluginId: "fixture-plugin", harnessName: "Fixture"),
      );

      expect(message.toJson()["notice"], {
        "kind": "harnessSet",
        "pluginId": "fixture-plugin",
        "harnessName": "Fixture",
      });
      expect(Message.fromJson(message.toJson()), message);
    });

    test("round-trips an agentMessage notice", () {
      const notice = SesoriNotice.agentMessage(
        messageIds: ["msg-a", "msg-b"],
        agentId: "agent-1",
        agentName: "SEO",
        direction: SesoriMessageDirection.toSesori,
      );

      expect(notice.toJson(), {
        "kind": "agentMessage",
        "messageIds": ["msg-a", "msg-b"],
        "agentId": "agent-1",
        "agentName": "SEO",
        "direction": "toSesori",
      });
      expect(SesoriNotice.fromJson(notice.toJson()), notice);
    });

    test("round-trips a workChanged notice", () {
      const notice = SesoriNotice.workChanged(
        agentId: "agent-1",
        agentName: "SEO",
        items: [SesoriWorkItemRef(id: "work-a", name: "Audit pricing")],
      );
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {
        "kind": "workChanged",
        "agentId": "agent-1",
        "agentName": "SEO",
        "items": [
          {"id": "work-a", "name": "Audit pricing"},
        ],
      });
      expect(SesoriNotice.fromJson(json), notice);
    });

    test("round-trips the oneOffTaskEnded notice", () {
      const notice = SesoriNotice.oneOffTaskEnded(
        sessionId: "s1",
        projectId: "/proj",
        name: "Second look",
        harnessName: "Codex",
        done: false,
        preview: "It ended without an answer.",
      );

      expect(notice.toJson()["kind"], "oneOffTaskEnded");
      expect(SesoriNotice.fromJson(notice.toJson()), notice);
    });

    test("round-trips the continueWork and agentStalled notices", () {
      for (final (kind, notice) in const [
        (
          "continueWork",
          SesoriNotice.continueWork(
            agentId: "agent-1",
            agentName: "SEO",
            items: [SesoriWorkItemRef(id: "work-a", name: "Audit pricing")],
          ),
        ),
        (
          "agentStalled",
          SesoriNotice.agentStalled(
            agentId: "agent-1",
            agentName: "SEO",
            items: [SesoriWorkItemRef(id: "work-a", name: "Audit pricing")],
          ),
        ),
      ]) {
        final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

        expect(json, {
          "kind": kind,
          "agentId": "agent-1",
          "agentName": "SEO",
          "items": [
            {"id": "work-a", "name": "Audit pricing"},
          ],
        });
        expect(SesoriNotice.fromJson(json), notice);
      }
    });

    test("round-trips a checkIn notice", () {
      const notice = SesoriNotice.checkIn();
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {"kind": "checkIn"});
      expect(SesoriNotice.fromJson(json), notice);
    });

    test("round-trips a bridgeRestarted notice", () {
      const notice = SesoriNotice.bridgeRestarted();
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {"kind": "bridgeRestarted"});
      expect(SesoriNotice.fromJson(json), notice);
    });

    test("round-trips a failure notice", () {
      const notice = SesoriNotice.failure();
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {"kind": "failure"});
      expect(SesoriNotice.fromJson(json), notice);
    });

    test("round-trips a pagesAnswered notice", () {
      const notice = SesoriNotice.pagesAnswered(pageIds: ["question-page-a"], todoIds: ["todo-a", "todo-b"]);

      expect(notice.toJson(), {
        "kind": "pagesAnswered",
        "pageIds": ["question-page-a"],
        "todoIds": ["todo-a", "todo-b"],
      });
      expect(SesoriNotice.fromJson(notice.toJson()), notice);
    });

    test("round-trips a todoQuestion notice", () {
      const notice = SesoriNotice.todoQuestion(
        todoId: "todo-a",
        todoTitle: "Sign the contract",
        question: "Which pen?",
      );

      expect(notice.toJson(), {
        "kind": "todoQuestion",
        "todoId": "todo-a",
        "todoTitle": "Sign the contract",
        "question": "Which pen?",
      });
      expect(SesoriNotice.fromJson(notice.toJson()), notice);
    });

    test("round-trips a dutyFired notice", () {
      const notice = SesoriNotice.dutyFired(dutyName: "Daily audit", itemName: "Audit pricing", subtaskCount: 2);
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {
        "kind": "dutyFired",
        "dutyName": "Daily audit",
        "itemName": "Audit pricing",
        "subtaskCount": 2,
      });
      expect(SesoriNotice.fromJson(json), notice);
    });

    test("round-trips a dutyOutputAdded notice", () {
      const notice = SesoriNotice.dutyOutputAdded(dutyName: "Price watch", itemName: "Check the new prices");
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {"kind": "dutyOutputAdded", "dutyName": "Price watch", "itemName": "Check the new prices"});
      expect(SesoriNotice.fromJson(json), notice);
    });

    test("round-trips a skillLearned notice", () {
      const notice = SesoriNotice.skillLearned(
        skillId: "check-search-console",
        name: "Check Search Console",
        agentId: "agent-1",
        agentName: "SEO",
      );
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {
        "kind": "skillLearned",
        "skillId": "check-search-console",
        "name": "Check Search Console",
        "agentId": "agent-1",
        "agentName": "SEO",
      });
      expect(SesoriNotice.fromJson(json), notice);
    });

    test("round-trips a reassignDuties notice", () {
      const notice = SesoriNotice.reassignDuties(dutyIds: ["duty-a", "duty-b"]);
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {
        "kind": "reassignDuties",
        "dutyIds": ["duty-a", "duty-b"],
      });
      expect(SesoriNotice.fromJson(json), notice);
    });

    test("round-trips a dutyScriptFailing notice", () {
      const notice = SesoriNotice.dutyScriptFailing(dutyId: "duty-a", lastLines: ["Exited with code 1.", "boom"]);
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {
        "kind": "dutyScriptFailing",
        "dutyId": "duty-a",
        "lastLines": ["Exited with code 1.", "boom"],
      });
      expect(SesoriNotice.fromJson(json), notice);
    });

    test("round-trips a formsDeclined notice, and reads a newer reason as unknown", () {
      const notice = SesoriNotice.formsDeclined(
        forms: [
          SesoriDeclinedForm(serverName: "Team Notes", reason: SesoriFormDeclineReason.secret),
          SesoriDeclinedForm(serverName: null, reason: SesoriFormDeclineReason.unsupported),
        ],
      );
      final json = jsonDecode(jsonEncode(notice)) as Map<String, dynamic>;

      expect(json, {
        "kind": "formsDeclined",
        "forms": [
          {"serverName": "Team Notes", "reason": "secret"},
          {"reason": "unsupported"},
        ],
      });
      expect(SesoriNotice.fromJson(json), notice);
      expect(
        SesoriNotice.fromJson({
          "kind": "formsDeclined",
          "forms": [
            {"reason": "fromANewerBridge"},
          ],
        }),
        const SesoriNotice.formsDeclined(
          forms: [SesoriDeclinedForm(serverName: null, reason: SesoriFormDeclineReason.unknown)],
        ),
      );
    });

    test("decodes a kind from a newer bridge as unknown", () {
      final message = Message.fromJson(sesoriRow(notice: {"kind": "fromANewerBridge", "anything": 1}));

      expect(message, isA<MessageAssistant>().having((row) => row.notice, "notice", const SesoriNotice.unknown()));
    });

    test("decodes a row from an older bridge without a notice", () {
      final message = Message.fromJson(sesoriRow(notice: null));

      expect(message, isA<MessageAssistant>().having((row) => row.notice, "notice", isNull));
    });
  });
}
