import "package:clock/clock.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show parseSesoriToolDetail;
import "package:sesori_shared/sesori_shared.dart" show SesoriToolDetail;
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:sesori_tool_pr_monitor/src/group/pull_request_monitor_tool_group.dart";
import "package:sesori_tool_pr_monitor/src/listeners/pull_request_poll_listener.dart";
import "package:sesori_tool_pr_monitor/src/models/gh_cli_exception.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_linked_work.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_snapshot.dart" show PullRequestCodexReview;
import "package:sesori_tool_pr_monitor/src/repositories/pull_request_watch_repository.dart";
import "package:sesori_tool_pr_monitor/src/services/pull_request_config_description_builder.dart";
import "package:sesori_tool_pr_monitor/src/services/pull_request_merge_service.dart";
import "package:sesori_tool_pr_monitor/src/services/pull_request_watch_service.dart";
import "package:test/test.dart";

import "../support/pull_request_builders.dart";
import "../support/watch_fakes.dart";

void main() {
  late FakeHost host;
  late MemoryStore store;
  late FakeActions actions;
  late FakeLinkedWork linkedWork;
  late FakeSnapshots snapshots;
  late PullRequestMonitorToolGroup group;

  setUp(() {
    store = MemoryStore();
    host = FakeHost(records: store)
      ..addSession(sessionId: "root")
      ..addSession(sessionId: "child", rootSessionId: "root");
    snapshots = FakeSnapshots();
    actions = FakeActions();
    linkedWork = FakeLinkedWork();
    final service = PullRequestWatchService(
      snapshots: snapshots,
      actions: actions,
      watches: PullRequestWatchRepository(store: store),
      linkedWork: linkedWork,
      host: host,
      activity: activity,
      readiness: readiness,
      reports: reports,
      feedback: feedback,
      merges: PullRequestMergeService(actions: actions, readiness: readiness),
      configDescriptions: const PullRequestConfigDescriptionBuilder(),
      clock: Clock.fixed(DateTime.utc(2026, 11, 25, 12)),
    );
    group = PullRequestMonitorToolGroup(
      watches: service,
      poller: PullRequestPollListener(service: service, host: host),
      reports: reports,
      configDescriptions: const PullRequestConfigDescriptionBuilder(),
    );
  });

  Future<SesoriToolResult> callWithDetail({
    required String tool,
    required String session,
    String? pr,
    Map<String, Object?> extra = const {},
  }) => group.call(
    tool: tool,
    caller: SesoriToolCaller(sessionId: session),
    arguments: {"pr": ?pr, ...extra},
  );

  /// The result without the detail line a successful watch_pr leads with.
  Future<SesoriToolResult> call({
    required String tool,
    required String session,
    String? pr,
    Map<String, Object?> extra = const {},
  }) async {
    final result = await callWithDetail(tool: tool, session: session, pr: pr, extra: extra);
    return switch ((result, parseSesoriToolDetail(output: result.text))) {
      (SesoriToolSuccess(), (:final text, detail: _)?) => SesoriToolSuccess(text: text),
      _ => result,
    };
  }

  test("a successful watch_pr leads with the PR's number for the app's label; a failed one does not", () async {
    snapshots.enqueue(emptySnapshot);
    final started = await callWithDetail(tool: "watch_pr", session: "root", pr: "sesori/example#42");
    final again = await callWithDetail(tool: "watch_pr", session: "root", pr: "sesori/example#42");
    final failed = await callWithDetail(tool: "watch_pr", session: "root", pr: "example#42");

    for (final result in [started, again]) {
      final (:kind, :payload) = parseSesoriToolDetail(output: result.text)?.detail ?? (throw TestFailure("no detail"));
      expect(SesoriToolDetail.fromJson({...payload, "kind": kind}), const SesoriToolDetail.watchPr(pr: 42));
    }
    expect(parseSesoriToolDetail(output: failed.text), isNull);
  });

  test("a sub-agent's watch lands on its root and shows in the root's status", () async {
    snapshots.enqueue(emptySnapshot);
    final started = await call(tool: "watch_pr", session: "child", pr: "https://github.com/sesori/example/pull/42");
    expect(started, isA<SesoriToolSuccess>());
    expect(started.text, startsWith('Started watching sesori/example#42 — "test PR".'));
    expect(started.text, contains("[PR Monitor] [sesori/example#42]"));
    expect(store.sessionRecords["root"]?.keys, ["sesori/example#42"]);

    final status = await call(tool: "pr_watch_status", session: "root");
    expect(
      status.text,
      "sesori/example#42 — watching, quiet, last report 0m ago, ready: no, required approvals: none, "
      "auto-merge: off (source: the PR monitor's "
      "default setting)\n"
      "This computer polls 1 watched PR once a minute.\n"
      "Auto-merge by default: off. Reports wait for 2 min of quiet, running CI holds them for up to 30 min, and an "
      "open PR that stays still for 25 min gets one idle reminder, unless it only waits for an approval or another PR. "
      "Replies starting with <!-- sesori-reply --> "
      "count as answers from the local GitHub account, sesori-bot[bot]. Replies post as the local GitHub account. Readiness waits for no reviewer's approval by "
      "default. Ignored checks: cla.",
    );

    expect(
      (await call(tool: "unwatch_pr", session: "root", pr: "sesori/example#42")).text,
      "Stopped watching sesori/example#42.",
    );
    expect(store.sessionRecords["root"], isEmpty);
  });

  test("a missing or malformed PR, an unknown caller and an unwatched report fail with the reason", () async {
    await expectLater(call(tool: "watch_pr", session: "root"), throwsA(isA<InvalidToolArguments>()));
    expect((await call(tool: "watch_pr", session: "root", pr: "example#42")).text, startsWith("Invalid PR identifier"));
    expect(
      (await call(tool: "watch_pr", session: "gone", pr: "sesori/example#42")).text,
      "This session is no longer known to Sesori.",
    );
    expect(
      (await call(tool: "get_pr_report", session: "root", pr: "sesori/example#42")).text,
      "This session is not watching sesori/example#42; call watch_pr first.",
    );
  });

  test("watch_pr with auto_merge under Approve everything turns it on and removes the ready label", () async {
    host.approvesEverything = true;
    snapshots.enqueue(emptySnapshot.copyWith(labels: ["agent-ready"]));

    final started = await call(tool: "watch_pr", session: "root", pr: "sesori/example#42", extra: {"auto_merge": true});

    expect(started.text, startsWith('Started watching sesori/example#42 — "test PR".'));
    expect(started.text, contains("Auto-merge enabled for sesori/example#42: the user chose to have this PR merged"));
    expect(started.text, contains('The "agent-ready" label it carried was removed'));
    expect(host.asked, isEmpty);
    expect(actions.calls, ["remove label"]);
    expect((await call(tool: "pr_watch_status", session: "root")).text, contains("auto-merge: on ("));
    await expectLater(
      call(tool: "watch_pr", session: "child", pr: "sesori/example#42", extra: {"auto_merge": "yes"}),
      throwsA(isA<InvalidToolArguments>()),
    );
  });

  test("watch_pr with required_reviewers sets the watch's own list, also on an existing watch", () async {
    snapshots.enqueue(emptySnapshot);
    await call(
      tool: "watch_pr",
      session: "root",
      pr: "sesori/example#42",
      extra: {
        "required_reviewers": ["Alice"],
      },
    );
    expect(snapshots.lastRequiredReviewers, ["alice"]);

    final again = await call(
      tool: "watch_pr",
      session: "root",
      pr: "sesori/example#42",
      extra: {
        "required_reviewers": ["bob", "review-app[bot]"],
      },
    );

    expect(again.text, contains("required approvals: bob, review-app[bot],"));
  });

  test("watch_pr with auto_merge on an existing watch applies it and shows the result", () async {
    host.approvesEverything = true;
    snapshots.enqueue(emptySnapshot);
    await call(tool: "watch_pr", session: "root", pr: "sesori/example#42", extra: {"auto_merge": true});

    final off = await call(tool: "watch_pr", session: "child", pr: "Sesori/Example#42", extra: {"auto_merge": false});

    expect(off, isA<SesoriToolSuccess>());
    expect(
      off.text,
      "Already watching Sesori/Example#42 in this session, so auto_merge: false applies to that watch:\n"
      "Auto-merge disabled for Sesori/Example#42: marking it ready hands it to a human reviewer.\n"
      "sesori/example#42 — watching, quiet, last report 0m ago, ready: no, required approvals: none, "
      "auto-merge: off (source: set by an agent "
      "with watch_pr or set_pr_auto_merge)",
    );

    final on = await call(tool: "watch_pr", session: "root", pr: "sesori/example#42", extra: {"auto_merge": true});
    expect(on.text, contains("Auto-merge enabled for sesori/example#42"));
    expect(on.text, endsWith("auto-merge: on (source: set by an agent with watch_pr or set_pr_auto_merge)"));

    final unchanged = await call(tool: "watch_pr", session: "root", pr: "sesori/example#42");
    expect(unchanged.text, startsWith("Already watching sesori/example#42 in this session.\n"));
    expect(unchanged.text, contains("auto-merge: on (source: set by an agent"));
  });

  test("watch_pr turns an existing watch's auto-merge off while GitHub's sign-in is unavailable", () async {
    host.approvesEverything = true;
    snapshots.enqueue(emptySnapshot);
    await call(tool: "watch_pr", session: "root", pr: "sesori/example#42", extra: {"auto_merge": true});
    actions.selfLoginFailure = const GhCliUnauthenticatedException(detail: "signed out");

    final off = await call(tool: "watch_pr", session: "root", pr: "sesori/example#42", extra: {"auto_merge": false});

    expect(off.text, contains("Auto-merge disabled for sesori/example#42"));
    expect((await call(tool: "pr_watch_status", session: "root")).text, contains("auto-merge: off ("));
  });

  test("an agent's auto-merge waits for the calling session's Allow, and the root hears the answer", () async {
    snapshots.enqueue(emptySnapshot);
    final started = await call(
      tool: "watch_pr",
      session: "child",
      pr: "sesori/example#42",
      extra: {"auto_merge": true},
    );

    expect(
      started.text,
      contains("Sent to the user for approval: auto-merge for sesori/example#42 needs their Allow."),
    );
    expect(host.asked.single.sessionId, "child", reason: "the caller's own approval settings decide");
    expect(host.asked.single.body, startsWith("Turn auto-merge on for **sesori/example#42**?"));
    expect((await call(tool: "pr_watch_status", session: "root")).text, isNot(contains("auto-merge: on (")));

    host.asked.single.answer.complete(SesoriToolApprovalOutcome.allowed);
    await pumpEventQueue();
    expect(host.sent.single.sessionId, "root");
    expect(host.sent.single.summary, "PR monitor: auto-merge for sesori/example#42 allowed");
    expect((await call(tool: "pr_watch_status", session: "root")).text, contains("auto-merge: on ("));

    expect(
      (await call(tool: "set_pr_auto_merge", session: "root", pr: "sesori/example#42", extra: {"enabled": false})).text,
      "Auto-merge disabled for sesori/example#42: marking it ready hands it to a human reviewer.",
    );
    expect(host.asked, hasLength(1), reason: "turning it off never asks");

    await call(tool: "set_pr_auto_merge", session: "root", pr: "sesori/example#42", extra: {"enabled": true});
    host.asked.last.answer.complete(SesoriToolApprovalOutcome.rejected);
    await pumpEventQueue();
    expect(host.sent.last.summary, "PR monitor: auto-merge for sesori/example#42 declined");

    await call(tool: "set_pr_auto_merge", session: "root", pr: "sesori/example#42", extra: {"enabled": true});
    await call(tool: "unwatch_pr", session: "root", pr: "sesori/example#42");
    snapshots.enqueue(emptySnapshot);
    await call(tool: "watch_pr", session: "root", pr: "sesori/example#42");
    host.asked.last.answer.complete(SesoriToolApprovalOutcome.allowed);
    await pumpEventQueue();
    expect(host.sent.last.summary, "PR monitor: auto-merge for sesori/example#42 not applied");
    expect(
      (await call(tool: "pr_watch_status", session: "root")).text,
      isNot(contains("auto-merge: on (")),
      reason: "the Allow was for the earlier watch",
    );
  });

  test("auto_merge false while an Allow card is open outdates that card", () async {
    snapshots.enqueue(emptySnapshot);
    await call(tool: "watch_pr", session: "root", pr: "sesori/example#42", extra: {"auto_merge": true});
    final off = await call(tool: "watch_pr", session: "root", pr: "sesori/example#42", extra: {"auto_merge": false});
    expect(off.text, contains("auto-merge: off (source: set by an agent"));

    host.asked.single.answer.complete(SesoriToolApprovalOutcome.allowed);
    await pumpEventQueue();

    expect(host.sent.single.summary, "PR monitor: auto-merge for sesori/example#42 not applied");
    expect((await call(tool: "pr_watch_status", session: "root")).text, contains("auto-merge: off ("));
  });

  test("an agent's auto-merge needs no Allow where the user turned the default on", () async {
    host.approvesEverything = true;
    await call(tool: "configure_pr_monitor", session: "root", pr: null, extra: {"auto_merge": "on"});
    host.approvesEverything = false;
    snapshots.enqueue(emptySnapshot);

    final started = await call(tool: "watch_pr", session: "root", pr: "sesori/example#42", extra: {"auto_merge": true});
    expect(started.text, contains("Auto-merge enabled: the user chose"));
    expect(host.asked, isEmpty);
  });

  test("mark, unmark and set_pr_auto_merge answer with what changed", () async {
    Future<String> text(String tool, {Map<String, Object?> extra = const {}}) async =>
        (await call(tool: tool, session: "root", pr: "sesori/example#42", extra: extra)).text;
    snapshots.enqueue(emptySnapshot);

    expect(await text("mark_pr_ready"), 'Marked sesori/example#42 as ready: label "agent-ready" added.');
    expect(
      await text("unmark_pr_ready"),
      'Removed the "agent-ready" label from sesori/example#42: it is no longer marked ready. '
      "No session watches this PR, so nothing holds it: a later watch can mark it ready by itself.",
    );
    expect(
      await text("set_pr_auto_merge", extra: {"enabled": true}),
      "This session is not watching sesori/example#42. To watch it with auto-merge on, call watch_pr with "
      "auto_merge: true.",
    );
    await expectLater(
      call(tool: "set_pr_auto_merge", session: "root", pr: "sesori/example#42"),
      throwsA(isA<InvalidToolArguments>()),
    );

    actions.labelFailure = const GhCliCommandFailedException(exitCode: 1, httpStatus: 403, detail: "forbidden");
    final failed = await call(tool: "mark_pr_ready", session: "root", pr: "sesori/example#42");
    expect(failed, isA<SesoriToolFailure>());
    expect(failed.text, "Cannot mark sesori/example#42 as ready: GitHub CLI (gh) failed: forbidden");
  });

  test("unmark_pr_ready on a watched PR without the label says that readiness is held", () async {
    snapshots.enqueue(emptySnapshot);
    await call(tool: "watch_pr", session: "root", pr: "sesori/example#42");
    actions.carriesReadyLabel = false;

    final result = await call(tool: "unmark_pr_ready", session: "root", pr: "sesori/example#42");

    expect(result.text, startsWith('sesori/example#42 did not carry the "agent-ready" label; nothing to remove. '));
    expect(result.text, contains("Sesori won't mark it ready by itself until a new commit is pushed"));

    linkedWork.linkedWork = const [
      PullRequestLinkedWork(itemId: "work-1", itemName: "Wait for Monday", ownerId: "agent-1", ownerName: "Ada"),
    ];
    expect(
      (await call(tool: "pr_watch_status", session: "root")).text,
      contains(
        "ready: no, held by unmark_pr_ready until a new commit or mark_pr_ready, "
        "held by work item “Wait for Monday” (work-1) of Ada, ",
      ),
    );
  });

  test("mark_pr_ready refuses while a linked work item is open, naming the item and its owner", () async {
    linkedWork.linkedWork = const [
      PullRequestLinkedWork(itemId: "work-1", itemName: "Address review", ownerId: "agent-1", ownerName: "Ada"),
    ];

    final result = await call(tool: "mark_pr_ready", session: "root", pr: "sesori/example#42");

    expect(
      result.text,
      "Not marked ready, and not merged: sesori/example#42's merge waits for open work item “Address review” "
      "(work-1) of Ada (agent-1), which links this PR and still has open subtasks: finish or complete it, or unblock "
      'it to unlink the PR, then call `mark_pr_ready(pr: "sesori/example#42")`.',
    );
    expect(actions.calls, isEmpty);
  });

  test("mark_pr_ready refuses while Codex reviews the head, saying when the hold lifts", () async {
    snapshots.enqueue(
      emptySnapshot.copyWith(
        codexReview: PullRequestCodexReview(
          completedSha: "head-1",
          failedSha: null,
          lastActivityAt: DateTime.utc(2026, 11, 25, 11, 58),
          headCommittedAt: DateTime.utc(2026, 11, 25, 11, 40),
        ),
      ),
    );

    final result = await call(tool: "mark_pr_ready", session: "root", pr: "sesori/example#42");

    expect(
      result.text,
      "Not marked ready, and not merged: sesori/example#42 is waiting 3 minutes after Codex's last comment "
      '(until 12:01 UTC). Call `mark_pr_ready(pr: "sesori/example#42")` again then.',
    );
    expect(actions.calls, isEmpty);
  });

  test("mark_pr_ready refuses a PR stacked on another PR's branch", () async {
    snapshots.enqueue(emptySnapshot.copyWith(baseBranch: "feat/parent"));

    final result = await call(tool: "mark_pr_ready", session: "root", pr: "sesori/example#42");

    expect(
      result.text,
      'Not marked ready, and not merged: the PR is stacked on "feat/parent" and can merge once retargeted to '
      '"main". A watch marks it ready by itself after the retarget.',
    );
    expect(actions.calls, isEmpty);
  });

  test("reply_on_pr posts in a thread or on the PR, and get_pr_feedback reads the PR", () async {
    expect(
      (await call(
        tool: "reply_on_pr",
        session: "root",
        pr: "sesori/example#42",
        extra: {"body": "Fixed.", "thread_id": "PRRT_1"},
      )).text,
      "Replied on thread PRRT_1: https://github.com/sesori/example/pull/42#reply",
    );
    expect(
      (await call(
        tool: "reply_on_pr",
        session: "root",
        pr: "sesori/example#42",
        extra: {"body": "Done.", "thread_id": ""},
      )).text,
      "Posted a PR comment on sesori/example#42: https://github.com/sesori/example/pull/42#reply",
    );
    expect(actions.calls, ["reply PRRT_1: Fixed.", "reply comment: Done."]);
    await expectLater(
      call(tool: "reply_on_pr", session: "root", pr: "sesori/example#42"),
      throwsA(isA<InvalidToolArguments>()),
    );

    snapshots.enqueue(emptySnapshot);
    expect(
      (await call(tool: "get_pr_feedback", session: "root", pr: "sesori/example#42")).text,
      "No feedback on sesori/example#42 is awaiting a reply.",
    );
  });

  test("configure_pr_monitor checks its arguments and says when it waits for the user's Allow", () async {
    Future<SesoriToolResult> configure(Map<String, Object?> arguments) => group.call(
      tool: "configure_pr_monitor",
      caller: const SesoriToolCaller(sessionId: "child"),
      arguments: arguments,
    );

    for (final invalid in <Map<String, Object?>>[
      {"auto_merge": "yes"},
      {"clear_repository": true},
      {"repository": "sesori/example"},
      {"auto_merge": "on", "repository": "sesori/example", "clear_repository": true},
      {"auto_merge": "on", "repository": "sesori"},
      {"quiet_minutes": 0},
      {"ci_wait_minutes": 241},
      {"idle_reminder_minutes": 3},
      {"reply_logins": "sesori-bot[bot]"},
      {
        "reply_logins": ["not a login"],
      },
      {
        "reply_logins": [7],
      },
      {"ignored_checks": "cla"},
      {
        "ignored_checks": [" "],
      },
      {"reply_token_command": "mint"},
      {
        "reply_token_command": [""],
      },
      {
        "reply_token_command": ["mint"],
        "clear_reply_token_command": true,
      },
      {
        "reply_token_command": ["mint"],
        "quiet_minutes": 5,
      },
    ]) {
      await expectLater(configure(invalid), throwsA(isA<InvalidToolArguments>()), reason: "$invalid");
    }

    expect(
      (await configure({
        "auto_merge": "off",
        "idle_reminder_minutes": 0,
        "quiet_minutes": "",
        "repository": "",
        "reply_logins": <Object?>[],
        "required_reviewers": <Object?>[],
        "ignored_checks": <Object?>[],
        "reply_token_command": <Object?>[],
      })).text,
      "Saved. Auto-merge by default: off. Reports wait for 2 min of quiet, running CI holds them for up to 30 min, "
      "and idle reminders are off. Replies starting with <!-- sesori-reply --> count as answers from the local "
      "GitHub account, sesori-bot[bot]. Replies post as the local GitHub account. Readiness waits for no reviewer's "
      "approval by default. Ignored checks: cla.",
      reason: "empty reply_logins, required_reviewers, ignored_checks and reply_token_command leave them unchanged",
    );
    expect(
      (await configure({
        "reply_logins": [" Review-App[bot] ", "octocat", "octocat"],
        "required_reviewers": ["Octocat"],
        "ignored_checks": [" CLA ", "codecov"],
      })).text,
      endsWith(
        "Replies starting with <!-- sesori-reply --> count as answers from the local GitHub account, review-app[bot], "
        "octocat. Replies post as the local GitHub account. Readiness waits by default for approval of the head "
        "commit from octocat. Ignored checks: cla, codecov.",
      ),
    );

    expect(
      (await configure({
        "reply_token_command": ["mint-token", "{owner}"],
      })).text,
      startsWith("Sent to the user for approval: the bridge runs the reply token command, so it needs their Allow."),
    );
    expect(host.asked.single.title, "Use a new reply token command");
    expect(host.asked.single.command, "mint-token {owner}");
    host.asked.single.answer.complete(SesoriToolApprovalOutcome.allowed);
    await pumpEventQueue();
    expect(
      (await configure({"quiet_minutes": 2})).text,
      contains(
        "Replies post with the token from `mint-token {owner}`, and are not posted when it gives none.",
      ),
    );
    expect(
      (await configure({"clear_reply_token_command": true})).text,
      contains("Replies post as the local GitHub account."),
    );
    host.asked.clear();

    final waiting = await configure({"auto_merge": "on", "repository": "Sesori/Example"});
    expect(waiting, isA<SesoriToolSuccess>());
    expect(
      waiting.text,
      startsWith("Sent to the user for approval: turning auto-merge on by default needs their Allow."),
    );
    expect(host.asked.single.sessionId, "child", reason: "the caller's own approval settings decide, not its root's");
    expect(host.asked.single.body, startsWith("Turn auto-merge on by default for **sesori/example**?"));
  });
}
