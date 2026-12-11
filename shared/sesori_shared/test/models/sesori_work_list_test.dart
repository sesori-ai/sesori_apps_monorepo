import "dart:convert";

import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

SesoriWorkItem _item({required String id, required SesoriWorkItemState state}) => SesoriWorkItem(
  id: id,
  name: id,
  summary: null,
  details: null,
  subtasks: const [],
  createdAt: 1,
  updatedAt: 1,
  state: state,
);

void main() {
  test("a list with open, blocked and completed items round-trips", () {
    final list = SesoriWorkList(
      items: [
        _item(id: "open", state: const SesoriWorkItemState.open()),
        _item(
          id: "blocked",
          state: const SesoriWorkItemState.blocked(
            reason: "Needs the review",
            blockedAt: 2,
            until: SesoriWorkUnblock.links(
              links: [
                SesoriWorkLink.pullRequest(repo: "octo/site", number: 4, resolution: null),
                SesoriWorkLink.workItem(
                  agentId: "orchestrator",
                  agentName: "Sesori",
                  itemId: "review",
                  itemName: "Review the draft",
                  resolution: SesoriWorkLinkResolution(
                    outcome: SesoriWorkLinkOutcome.completed,
                    resolvedAt: 3,
                    detail: null,
                  ),
                ),
                SesoriWorkLink.todo(todoId: "t1", title: "Set up the account", resolution: null),
                SesoriWorkLink.questionPage(pageId: "p1", title: "Pricing", resolution: null),
                SesoriWorkLink.time(at: 9, resolution: null),
              ],
            ),
          ),
        ),
        _item(
          id: "waits",
          state: const SesoriWorkItemState.blocked(
            reason: "The user picks",
            blockedAt: 2,
            until: SesoriWorkUnblock.sesoriDecides(),
          ),
        ),
        _item(
          id: "done",
          state: const SesoriWorkItemState.completed(completedAt: 4, note: "Shipped"),
        ),
      ],
    );

    expect(SesoriWorkList.fromJson(jsonDecode(jsonEncode(list)) as Map<String, dynamic>), list);
  });

  test("a link or outcome from a newer bridge decodes as unknown", () {
    final until = SesoriWorkUnblock.fromJson({
      "kind": "links",
      "links": [
        {"kind": "deploy", "env": "prod"},
        {
          "kind": "todo",
          "todoId": "t1",
          "title": "Set up the account",
          "resolution": {"outcome": "expired", "resolvedAt": 3, "detail": null},
        },
      ],
    });

    final links = (until as SesoriWorkUnblockLinks).links;
    expect(links.first, const SesoriWorkLink.unknown());
    expect(links.last.resolution?.outcome, SesoriWorkLinkOutcome.unknown);
  });

  test("a block waits on Sesori without links, or once a link was refused", () {
    const refused = SesoriWorkLinkResolution(outcome: SesoriWorkLinkOutcome.cantDo, resolvedAt: 3, detail: "No access");
    const answered = SesoriWorkLinkResolution(outcome: SesoriWorkLinkOutcome.answered, resolvedAt: 3, detail: null);

    expect(const SesoriWorkUnblock.sesoriDecides().waitsOnSesori, isTrue);
    expect(
      const SesoriWorkUnblock.links(
        links: [SesoriWorkLink.questionPage(pageId: "p1", title: "Pricing", resolution: answered)],
      ).waitsOnSesori,
      isFalse,
    );
    expect(
      const SesoriWorkUnblock.links(
        links: [SesoriWorkLink.todo(todoId: "t1", title: "Set up the account", resolution: refused)],
      ).waitsOnSesori,
      isTrue,
    );
  });
}
