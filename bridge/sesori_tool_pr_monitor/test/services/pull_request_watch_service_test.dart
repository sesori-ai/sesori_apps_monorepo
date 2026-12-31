import "dart:async";

import "package:clock/clock.dart";
import "package:fake_async/fake_async.dart";
import "package:sesori_shared/sesori_shared.dart"
    show PullRequestMergeFailureReason, PullRequestWatchNeed, PullRequestWatchStatus, SessionPullRequestWatch;
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:sesori_tool_pr_monitor/src/listeners/pull_request_poll_listener.dart";
import "package:sesori_tool_pr_monitor/src/models/gh_cli_exception.dart";
import "package:sesori_tool_pr_monitor/src/models/pull_request_target.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_auto_merge_source.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_linked_work.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_merge_outcome.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_monitor_config.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_snapshot.dart";
import "package:sesori_tool_pr_monitor/src/repositories/pull_request_watch_repository.dart";
import "package:sesori_tool_pr_monitor/src/services/models/pull_request_config_change.dart";
import "package:sesori_tool_pr_monitor/src/services/models/pull_request_effective_auto_merge.dart";
import "package:sesori_tool_pr_monitor/src/services/models/pull_request_merge_state.dart";
import "package:sesori_tool_pr_monitor/src/services/models/pull_request_settled.dart";
import "package:sesori_tool_pr_monitor/src/services/models/pull_request_watch_results.dart";
import "package:sesori_tool_pr_monitor/src/services/models/pull_request_watch_state.dart";
import "package:sesori_tool_pr_monitor/src/services/pull_request_config_description_builder.dart";
import "package:sesori_tool_pr_monitor/src/services/pull_request_merge_service.dart";
import "package:sesori_tool_pr_monitor/src/services/pull_request_watch_service.dart";
import "package:test/test.dart";

import "../support/pull_request_builders.dart";
import "../support/watch_fakes.dart";

class _Harness() {
  DateTime now = DateTime.utc(2026, 11, 25, 12);
  final MemoryStore store = MemoryStore();
  late final FakeHost host = FakeHost(records: store)
    ..addSession(sessionId: "s1")
    ..addSession(sessionId: "s2");
  final FakeSnapshots snapshots = FakeSnapshots();
  final FakeActions actions = FakeActions();
  final FakeLinkedWork linkedWork = FakeLinkedWork();
  late PullRequestWatchService service = build();

  /// A fresh service over the same store, as after a bridge restart.
  PullRequestWatchService build() => PullRequestWatchService(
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
    clock: Clock(() => now),
  );

  Future<void> watch({required String sessionId, bool autoMerge = false}) async {
    expect(
      await service.watch(sessionId: sessionId, target: target, requested: false, requiredReviewers: null),
      isA<PullRequestWatchStarted>(),
    );
    if (autoMerge) {
      expect(
        await service.setAutoMerge(
          sessionId: sessionId,
          target: target,
          enabled: true,
          source: PullRequestAutoMergeSource.requested,
        ),
        isNot(isA<PullRequestAutoMergeNotWatched>()),
      );
    }
  }

  /// Moves time on by [after] and runs one poll tick.
  Future<void> poll({Duration after = const Duration(seconds: 61)}) async {
    now = now.add(after);
    await service.pollDue();
    await pumpEventQueue();
  }

  List<String> get sentTo => [for (final notice in host.sent) notice.sessionId];

  /// The status the app sees for [sessionId]'s one stored watch.
  Object? storedStatus({required String sessionId}) => store.sessionRecords[sessionId]?.values.single["status"];
}

final PullRequestSnapshot _withComment = emptySnapshot.copyWith(
  issueComments: [comment(id: "c1", author: "reviewer", at: "2026-11-25T12:00:30Z")],
  issueCommentsTotal: 1,
);

void main() {
  late _Harness h;

  setUp(() {
    h = _Harness();
    h.snapshots.enqueue(emptySnapshot);
  });

  test("two sessions on one PR share each poll, and both get the report after the quiet window", () async {
    await h.watch(sessionId: "s1");
    await h.watch(sessionId: "s2");
    final watchFetches = h.snapshots.fetches.length;

    h.snapshots.enqueue(_withComment);
    await h.poll();
    expect(h.host.sent, isEmpty, reason: "the quiet window holds the report");
    await h.poll(after: const Duration(minutes: 2));

    expect(h.snapshots.fetches.length - watchFetches, 2, reason: "one fetch per poll, not per watch");
    expect(h.sentTo, ["s1", "s2"]);
    expect(h.host.sent.first.summary, "PR monitor: sesori/example#42 — 1 new comment");
    expect(h.host.sent.first.guidance, contains("1 new relevant since last flush"));
    expect(h.host.sent.first.timing, SesoriToolNoticeTiming.derived);
    expect(h.host.sent.first.waitingAs, "sesori/example#42 (PR report)");

    await h.poll(after: const Duration(minutes: 3));
    expect(h.host.sent, hasLength(2), reason: "both baselines now cover the comment");
  });

  test("a session that fetched its own report is not sent the same activity", () async {
    await h.watch(sessionId: "s1");
    await h.watch(sessionId: "s2");
    h.snapshots.enqueue(_withComment);

    final fetched = await h.service.report(sessionId: "s1", target: target);
    expect((fetched as PullRequestReportFresh).report, contains("1 new relevant since last flush"));
    await h.poll(after: const Duration(minutes: 3));

    expect(h.sentTo, ["s2"]);
  });

  test("running CI holds a due report for 30 minutes, then it goes out with the forced CI line", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(
      _withComment.copyWith(
        checks: [check(name: "build", outcome: PullRequestCheckOutcome.pending)],
      ),
    );
    await h.poll();
    await h.poll(after: const Duration(minutes: 2));
    expect(h.host.sent, isEmpty);
    expect((await h.service.statusOf(sessionId: "s1")).watches.single.ciHold, isTrue);

    await h.poll(after: const Duration(minutes: 30));
    expect(h.host.sent.single.guidance, contains("- CI: running for 30m+ (in_progress: build)"));
  });

  test("a new CI failure and a merge report at once; the merge ends the watch and keeps it listed as merged", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(
      emptySnapshot.copyWith(
        checks: [check(name: "lint", outcome: PullRequestCheckOutcome.failure)],
      ),
    );
    await h.poll();
    expect(h.host.sent.single.summary, "PR monitor: sesori/example#42 — CI failing");

    h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.merged));
    await h.poll();
    expect(h.host.sent.last.guidance, contains("- Monitor stopped: PR merged"));
    expect(h.storedStatus(sessionId: "s1"), {
      "kind": "merged",
      "mergedAt": h.now.millisecondsSinceEpoch,
      "autoMerged": false,
    });
    expect((await h.service.statusOf(sessionId: "s1")).watches, isEmpty);
  });

  test("each poll stores the status the app sees and announces every session whose watch changed", () async {
    final changes = <Set<String>>[];
    h.service.watchesChanged.listen(changes.add);
    await h.watch(sessionId: "s1");
    await h.watch(sessionId: "s2");
    await pumpEventQueue();
    expect(h.storedStatus(sessionId: "s1"), {"kind": "waiting"});
    expect(changes, [
      {"s1"},
      {"s2"},
    ]);

    h.snapshots.enqueue(_withComment);
    await h.poll();
    expect(h.storedStatus(sessionId: "s2"), {
      "kind": "needsYou",
      "reasons": ["newReviewComments"],
    });
    expect(changes.last, {"s1", "s2"});

    await h.poll();
    expect(changes, hasLength(3), reason: "an unchanged status is not announced again");
    expect((await PullRequestWatchRepository(store: h.store).watchesBySession())["s1"], [
      const SessionPullRequestWatch(
        repository: "sesori/example",
        number: 42,
        title: "test PR",
        url: "https://github.com/sesori/example/pull/42",
        autoMerge: false,
        status: PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.newReviewComments]),
      ),
    ]);
  });

  test("a merge shows at once while its report waits, and a restart still sends that report", () async {
    await h.watch(sessionId: "s1");
    h.host.hold = true;
    h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.merged));
    await h.poll();
    final mergedAt = h.now.millisecondsSinceEpoch;
    expect(h.host.sent, isEmpty);
    expect(h.storedStatus(sessionId: "s1"), {"kind": "merged", "mergedAt": mergedAt, "autoMerged": false});

    h.host.hold = false;
    h.service = h.build();
    await h.service.resume();
    h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.merged));
    await h.poll(after: const Duration(minutes: 1));
    expect(h.host.sent.single.guidance, contains("- Monitor stopped: PR merged"));
    expect(h.storedStatus(sessionId: "s1"), {"kind": "merged", "mergedAt": mergedAt, "autoMerged": false});
    expect((await h.service.statusOf(sessionId: "s1")).watches, isEmpty);
  });

  test("a merge that get_pr_report sees first is stored as merged", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.merged));
    expect(await h.service.report(sessionId: "s1", target: target), isA<PullRequestReportFresh>());
    expect(h.storedStatus(sessionId: "s1"), {
      "kind": "merged",
      "mergedAt": h.now.millisecondsSinceEpoch,
      "autoMerged": false,
    });
    expect((await h.service.statusOf(sessionId: "s1")).watches, isEmpty);
  });

  test("a reported merged watch stays listed without polling, across restarts and days", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.merged));
    await h.poll();
    final fetches = h.snapshots.fetches.length;

    h.service = h.build();
    await h.service.resume();
    await h.poll(after: const Duration(days: 3));
    expect(h.snapshots.fetches, hasLength(fetches));
    expect(h.storedStatus(sessionId: "s1"), containsPair("kind", "merged"));
  });

  test("a report whose watch ended while it waited is not sent, and a dropped one is sent again", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(_withComment);
    await h.poll();
    h.host.hold = true;
    await h.poll(after: const Duration(minutes: 2));
    expect(await h.service.unwatch(sessionId: "s1", target: target), isTrue);
    h.host.release();
    await pumpEventQueue();
    expect(h.host.outcomes, [SesoriToolNoticeOutcome.claimLost]);
    expect(h.store.sessionRecords["s1"], isEmpty);

    h.host.hold = false;
    await h.watch(sessionId: "s2");
    h.snapshots.enqueue(
      emptySnapshot.copyWith(
        issueComments: [comment(id: "c2", author: "r", at: "2026-11-25T13:00:00Z")],
      ),
    );
    await h.poll();
    h.host.forcedOutcome = SesoriToolNoticeOutcome.dropped;
    await h.poll(after: const Duration(minutes: 2));
    h.host.forcedOutcome = null;
    await h.poll();
    expect(h.sentTo, ["s2"]);
  });

  test("a report queued before a get_pr_report is not sent over the newer report", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(_withComment);
    await h.poll();
    h.host.hold = true;
    await h.poll(after: const Duration(minutes: 2));
    expect(await h.service.report(sessionId: "s1", target: target), isA<PullRequestReportFresh>());
    h.host.release();
    await pumpEventQueue();
    expect(h.host.outcomes, [SesoriToolNoticeOutcome.claimLost]);

    h.host.hold = false;
    await h.poll(after: const Duration(minutes: 3));
    expect(h.host.sent, isEmpty, reason: "the fetched report already covered the comment");
  });

  test("checks that appear after the watch and pass are reported", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(
      emptySnapshot.copyWith(
        checks: [check(name: "build", outcome: PullRequestCheckOutcome.success)],
      ),
    );
    await h.poll();
    await h.poll(after: const Duration(minutes: 2));
    expect(h.host.sent.single.summary, "PR monitor: sesori/example#42 — CI passing");
  });

  test("activity while a report waits for its session goes into the next report", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(_withComment);
    await h.poll();
    h.host.hold = true;
    await h.poll(after: const Duration(minutes: 2));
    h.snapshots.enqueue(
      _withComment.copyWith(
        issueComments: [
          ..._withComment.issueComments,
          comment(id: "c2", author: "r", at: "2026-11-25T12:04:00Z"),
        ],
        issueCommentsTotal: 2,
      ),
    );
    await h.poll();
    await h.poll(after: const Duration(minutes: 2));
    expect(h.host.outcomes, isEmpty, reason: "at most one delivery waits per watch");

    h.host.hold = false;
    h.host.release();
    await pumpEventQueue();
    await h.poll();
    expect(h.host.sent.map((notice) => notice.summary), [
      "PR monitor: sesori/example#42 — 1 new comment",
      "PR monitor: sesori/example#42 — 1 new comment",
    ]);
  });

  test("after a restart a merge reports at once and says it resumed", () async {
    await h.watch(sessionId: "s1");
    h.service = h.build();
    await h.service.resume();
    h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.merged));
    await h.poll();

    final report = h.host.sent.single.guidance;
    expect(report, contains("- Resumed after the bridge restarted; this covers changes since the last report."));
    expect(report, contains("— MERGED"));
    expect(h.storedStatus(sessionId: "s1"), {
      "kind": "merged",
      "mergedAt": h.now.millisecondsSinceEpoch,
      "autoMerged": false,
    });
  });

  test("after a restart an unchanged PR stays quiet and a new comment reports after the quiet window", () async {
    await h.watch(sessionId: "s1");
    h.service = h.build();
    await h.service.resume();
    expect((await h.service.statusOf(sessionId: "s1")).watches, hasLength(1));
    await h.poll();
    await h.poll(after: const Duration(minutes: 3));
    expect(h.host.sent, isEmpty);

    h.service = h.build();
    await h.service.resume();
    h.snapshots.enqueue(_withComment);
    await h.poll();
    expect(h.host.sent, isEmpty);
    await h.poll(after: const Duration(minutes: 2));
    expect(h.host.sent.single.guidance, contains("1 new relevant since last flush"));
    expect(h.host.sent.single.guidance, contains("- Resumed after the bridge restarted"));
    expect(h.host.sent.single.guidance, contains("- Startup/restart assessment:"));
  });

  test("archived and deleted sessions lose their watches", () async {
    await h.watch(sessionId: "s1");
    await h.watch(sessionId: "s2");
    h.host.knownSessions["s1"] = const SesoriToolSession(
      rootSessionId: "s1",
      workingDirectory: "/repo",
      ended: true,
    );
    h.host.knownSessions.remove("s2");
    final fetches = h.snapshots.fetches.length;
    await h.poll();

    expect(h.store.sessionRecords["s1"], isEmpty);
    expect((await h.service.statusOf(sessionId: "s2")).watches, isEmpty);
    expect(h.snapshots.fetches, hasLength(fetches), reason: "a PR nobody watches is not polled");
  });

  test("failing polls keep the watch and tell the session once per streak", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(const GhCliCommandFailedException(exitCode: 1, httpStatus: 502, detail: "HTTP 502\nmore"));
    for (var poll = 0; poll < 9; poll++) {
      await h.poll();
    }
    expect(h.host.sent, isEmpty);
    expect((await h.service.statusOf(sessionId: "s1")).watches.single.consecutiveFailures, 9);

    await h.poll();
    expect(
      h.host.sent.single.summary,
      "GitHub can't be reached for sesori/example#42.\n\nSesori keeps trying. Reports go on once it works again.",
    );
    expect(h.host.sent.single.guidance, contains("GitHub can't be reached; still watching"));
    expect(h.host.sent.single.guidance, endsWith("- Last error: GitHub CLI (gh) failed: HTTP 502"));

    for (var poll = 0; poll < 20; poll++) {
      await h.poll();
    }
    expect(h.host.sent, hasLength(1), reason: "one notice per streak");
    expect(h.store.sessionRecords["s1"], isNotEmpty);
    expect((await h.service.statusOf(sessionId: "s1")).watches.single.consecutiveFailures, 30);
  });

  test("polls that fail offline count no failure and tell nobody; reports resume once back online", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(
      const GhCliOfflineException(
        failure: GhCliCommandFailedException(
          exitCode: 1,
          httpStatus: null,
          detail: "error connecting to api.github.com",
        ),
      ),
    );
    for (var poll = 0; poll < 30; poll++) {
      await h.poll();
    }
    expect(h.host.sent, isEmpty);
    expect((await h.service.statusOf(sessionId: "s1")).watches.single.consecutiveFailures, 0);

    h.snapshots.enqueue(_withComment);
    await h.poll();
    await h.poll(after: const Duration(minutes: 2));
    expect(h.host.sent.single.guidance, contains("1 new relevant since last flush"));
  });

  test("after an outage reports resume with what changed meanwhile, and a new streak tells again", () async {
    await h.watch(sessionId: "s1");
    h.snapshots.enqueue(const GhCliTimedOutException(timeout: Duration(seconds: 60), innerError: "timeout"));
    for (var poll = 0; poll < 10; poll++) {
      await h.poll();
    }
    expect(h.host.sent, hasLength(1));

    h.snapshots.enqueue(_withComment);
    await h.poll();
    expect((await h.service.statusOf(sessionId: "s1")).watches.single.consecutiveFailures, 0);
    await h.poll(after: const Duration(minutes: 2));
    expect(h.host.sent, hasLength(2));
    expect(h.host.sent.last.guidance, contains("1 new relevant since last flush"));

    h.snapshots.enqueue(const GhCliCommandFailedException(exitCode: 1, httpStatus: 503, detail: "HTTP 503"));
    for (var poll = 0; poll < 10; poll++) {
      await h.poll();
    }
    expect(h.host.sent, hasLength(3));
    expect(
      h.host.sent.last.summary,
      "GitHub can't be reached for sesori/example#42.\n\nSesori keeps trying. Reports go on once it works again.",
    );
  });

  test("a PR that is no longer found stops its watch at once, also during an outage", () async {
    await h.watch(sessionId: "s1");
    h.snapshots
      ..enqueue(const GhCliCommandFailedException(exitCode: 1, httpStatus: null, detail: "connection refused"))
      ..enqueue(const GhCliNotFoundException(detail: "Could not resolve to a PullRequest"));
    await h.poll();
    expect(h.host.sent, isEmpty);
    await h.poll();

    expect(h.host.sent.single.guidance, contains("Monitor stopped: PR not found (deleted or inaccessible)."));
    expect(
      (h.host.sent.single.summary, h.host.sent.single.failed),
      (
        "Sesori stopped watching sesori/example#42.\n\n"
            "The PR wasn't found: it was deleted, or this computer has no access to it.",
        true,
      ),
    );
    expect(h.store.sessionRecords["s1"], isEmpty);
  });

  test("an idle PR gets one reminder after the turn, and the next one only after new activity", () async {
    final conflicting = emptySnapshot.copyWith(mergeable: PullRequestMergeable.conflicting);
    h.snapshots.replaceQueued(conflicting);
    await h.watch(sessionId: "s1");
    await h.poll(after: const Duration(minutes: 25));
    expect(h.host.sent.single.timing, SesoriToolNoticeTiming.afterTurn);
    expect(h.host.sent.single.summary, "PR monitor: sesori/example#42 — idle reminder");

    await h.poll(after: const Duration(minutes: 25));
    await h.poll(after: const Duration(hours: 3));
    expect(h.host.sent, hasLength(1));

    h.snapshots.enqueue(conflicting.copyWith(headSha: "head-2"));
    await h.poll();
    await h.poll(after: const Duration(minutes: 3));
    expect(h.host.sent, hasLength(2), reason: "the push is reported");
    await h.poll(after: const Duration(minutes: 25));
    expect(h.host.sent, hasLength(3));
    expect(h.host.sent.last.summary, "PR monitor: sesori/example#42 — idle reminder");
  });

  test("a session handoff keeps the one reminder already sent", () async {
    await h.watch(sessionId: "s1");
    await h.poll(after: const Duration(minutes: 25));
    expect(h.host.sent.single.summary, "PR monitor: sesori/example#42 — idle reminder");

    h.service.moveSession(from: "s1", to: "s2");
    await h.poll(after: const Duration(minutes: 25));
    await h.poll(after: const Duration(hours: 3));

    expect(h.host.sent, hasLength(1), reason: "the move carries that the PR was reminded");
  });

  group("a PR only others can move on gets no idle reminder", () {
    final approvalMissing = emptySnapshot.copyWith(awaitingApprovalFrom: ["reviewer"]);
    final stacked = emptySnapshot.copyWith(baseBranch: "feat/parent");
    for (final (name, snapshot, reminders) in [
      ("without an approval", approvalMissing, 0),
      ("without the default branch as base", stacked, 0),
      ("without both", stacked.copyWith(awaitingApprovalFrom: ["reviewer"]), 0),
      ("but one with a conflict too does", stacked.copyWith(mergeable: PullRequestMergeable.conflicting), 1),
    ]) {
      test(name, () async {
        h.snapshots.replaceQueued(snapshot);
        await h.watch(sessionId: "s1");

        await h.poll(after: const Duration(minutes: 25));
        await h.poll(after: const Duration(hours: 3));

        expect(h.host.sent, hasLength(reminders));
      });
    }
  });

  test("the one idle reminder waits until Codex no longer holds the PR", () async {
    h.snapshots.replaceQueued(
      emptySnapshot.copyWith(
        mergeable: PullRequestMergeable.conflicting,
        codexReview: PullRequestCodexReview(
          completedSha: null,
          failedSha: null,
          lastActivityAt: h.now,
          headCommittedAt: h.now,
        ),
      ),
    );
    await h.watch(sessionId: "s1");

    await h.poll(after: const Duration(minutes: 26));
    expect(h.host.sent, isEmpty, reason: "the hold lifts 30 minutes after the commit");
    await h.poll(after: const Duration(minutes: 4));
    expect(h.host.sent.single.summary, "PR monitor: sesori/example#42 — idle reminder");
  });

  test("a retarget of a PR that was not ready is reported", () async {
    final stacked = emptySnapshot.copyWith(
      baseBranch: "feat/parent",
      mergeable: PullRequestMergeable.conflicting,
    );
    h.snapshots.replaceQueued(stacked);
    await h.watch(sessionId: "s1");

    h.snapshots.enqueue(stacked.copyWith(baseBranch: "main"));
    await h.poll();
    expect(h.host.sent, isEmpty, reason: "the quiet window runs");
    await h.poll(after: const Duration(minutes: 3));

    expect(h.host.sent.single.guidance, contains('- Retargeted from "feat/parent" to "main".\n'));
    await h.poll(after: const Duration(minutes: 3));
    expect(h.host.sent, hasLength(1));
  });

  test(
    "a merge while an idle reminder waits for a busy session is reported, and the stale reminder is dropped",
    () async {
      await h.watch(sessionId: "s1");
      h.host.hold = true;
      await h.poll(after: const Duration(minutes: 25));
      expect(h.host.sent, isEmpty, reason: "the reminder waits for the session's next idle");

      h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.merged));
      await h.poll();
      expect(
        (await h.service.statusOf(sessionId: "s1")).watches.single.activityBuffered,
        isFalse,
        reason: "the merge report is queued, not held behind the reminder",
      );

      h.host.release();
      await pumpEventQueue();
      expect(h.host.outcomes, [SesoriToolNoticeOutcome.claimLost, SesoriToolNoticeOutcome.sent]);
      expect(h.host.sent.single.guidance, contains("- Monitor stopped: PR merged"));
      expect((await h.service.statusOf(sessionId: "s1")).watches, isEmpty);
    },
  );

  test("a waiting idle reminder is dropped once someone else labels the PR ready", () async {
    await h.watch(sessionId: "s1");
    h.host.hold = true;
    await h.poll(after: const Duration(minutes: 25));

    h.snapshots.enqueue(emptySnapshot.copyWith(labels: [agentReadyLabel]));
    await h.poll();
    h.host.release();
    await pumpEventQueue();
    expect(h.host.outcomes, [SesoriToolNoticeOutcome.claimLost]);
    expect(h.host.sent, isEmpty);
  });

  test("a merged PR cannot be watched, and a second watch from a session reports the first", () async {
    await h.watch(sessionId: "s1");
    expect(
      await h.service.watch(sessionId: "s1", target: target, requested: false, requiredReviewers: null),
      isA<PullRequestAlreadyWatched>(),
    );

    h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.merged));
    expect(
      await h.service.watch(sessionId: "s2", target: target, requested: false, requiredReviewers: null),
      isA<PullRequestAlreadyEnded>(),
    );
    expect(h.store.sessionRecords["s2"], isNull);
  });

  test("the poll listener skips ticks while the group is off", () async {
    await h.watch(sessionId: "s1");
    h
      ..now = h.now.add(const Duration(minutes: 5))
      ..host.enabled = false;
    final fetches = h.snapshots.fetches.length;
    final listener = PullRequestPollListener(service: h.service, host: h.host)..start();
    await pumpEventQueue();
    await listener.dispose();
    expect(h.snapshots.fetches, hasLength(fetches));

    h.host.enabled = true;
    final enabled = PullRequestPollListener(service: h.service, host: h.host)..start();
    await pumpEventQueue();
    await enabled.dispose();
    expect(h.snapshots.fetches, hasLength(fetches + 1));
  });

  test("a watch follows its session when the host moves it, and its reports go to the new session", () async {
    await h.watch(sessionId: "s1");
    final listener = PullRequestPollListener(service: h.service, host: h.host)..start();
    addTearDown(listener.dispose);
    await pumpEventQueue();
    final changed = <Set<String>>[];
    final subscription = h.service.watchesChanged.listen(changed.add);
    addTearDown(subscription.cancel);
    h.host.addSession(sessionId: "s3");
    // The host moves the stored watch along with the session.
    h.store.sessionRecords["s3"] = h.store.sessionRecords.remove("s1") ?? {};

    h.host.sessionMovesController.add((from: "s1", to: "s3"));
    await pumpEventQueue();
    expect(changed, [
      {"s1", "s3"},
    ]);

    h.snapshots.enqueue(_withComment);
    await h.poll();
    await h.poll(after: const Duration(minutes: 2));
    expect(h.sentTo, ["s3"]);
    expect(h.store.sessionRecords.containsKey("s1"), isFalse);
  });

  test("a report still waiting for a moved session goes to its new session, not the old one", () async {
    await h.watch(sessionId: "s1");
    final listener = PullRequestPollListener(service: h.service, host: h.host)..start();
    addTearDown(listener.dispose);
    await pumpEventQueue();
    h.host.hold = true;
    h.snapshots.enqueue(_withComment);
    await h.poll();
    await h.poll(after: const Duration(minutes: 2));
    expect(h.host.sent, isEmpty);

    h.host.addSession(sessionId: "s3");
    h.store.sessionRecords["s3"] = h.store.sessionRecords.remove("s1") ?? {};
    h.host.sessionMovesController.add((from: "s1", to: "s3"));
    h.host
      ..hold = false
      ..release();
    await pumpEventQueue();
    expect(h.host.sent, isEmpty);
    expect(h.host.outcomes, contains(SesoriToolNoticeOutcome.claimLost));

    h.snapshots.enqueue(_withComment);
    await h.poll(after: const Duration(minutes: 2));
    expect(h.sentTo, ["s3"]);
  });

  test("while the group is off, a PR still polls for a session the host always serves", () async {
    await h.watch(sessionId: "s1");
    h
      ..now = h.now.add(const Duration(minutes: 5))
      ..host.enabled = false
      ..host.alwaysServed.add("s1");
    final fetches = h.snapshots.fetches.length;
    final listener = PullRequestPollListener(service: h.service, host: h.host)..start();
    await pumpEventQueue();
    await listener.dispose();
    expect(h.snapshots.fetches, hasLength(fetches + 1));
  });

  test("turning the group off keeps the ticks going for a session the host always serves", () {
    fakeAsync((async) {
      unawaited(h.watch(sessionId: "s1"));
      async.flushMicrotasks();
      h.host.alwaysServed.add("s1");
      final listener = PullRequestPollListener(service: h.service, host: h.host)..start();
      async.flushMicrotasks();
      h.host.toggle(enabled: false);
      async.flushMicrotasks();
      final fetches = h.snapshots.fetches.length;

      h.now = h.now.add(const Duration(minutes: 5));
      async.elapse(PullRequestPollListener.tick);
      expect(h.snapshots.fetches, hasLength(fetches + 1));
      unawaited(listener.dispose());
      async.flushMicrotasks();
    });
  });

  test("toggling the group republishes every watched session, polling first when it comes back on", () async {
    await h.watch(sessionId: "s1");
    final changes = <Set<String>>[];
    h.service.watchesChanged.listen(changes.add);
    final listener = PullRequestPollListener(service: h.service, host: h.host)..start();
    await pumpEventQueue();
    final fetches = h.snapshots.fetches.length;

    h.host.toggle(enabled: false);
    await pumpEventQueue();
    expect(changes, [
      {"s1"},
    ]);
    expect(h.snapshots.fetches, hasLength(fetches));

    h.now = h.now.add(const Duration(minutes: 5));
    h.host.toggle(enabled: true);
    await pumpEventQueue();
    await listener.dispose();
    expect(h.snapshots.fetches, hasLength(fetches + 1));
    expect(changes.last, {"s1"});
  });

  group("probing before a poll", () {
    PullRequestTarget pr({required int number}) => PullRequestTarget(owner: "sesori", repo: "example", number: number);

    Future<void> watchMany({required int count}) async {
      h.snapshots.enqueue(emptySnapshot);
      for (var number = 1; number <= count; number++) {
        await h.service.watch(
          sessionId: "s1",
          target: pr(number: number),
          requested: false,
          requiredReviewers: null,
        );
      }
      h.snapshots
        ..fetches.clear()
        ..fetchedWithProbe.clear();
    }

    test("asks for 20 PRs at a time and polls each", () async {
      await watchMany(count: 45);

      await h.poll();

      expect([for (final batch in h.snapshots.probed) batch.length], [20, 20, 5]);
      expect(h.snapshots.fetches, hasLength(45));
      expect(h.snapshots.fetchedWithProbe, everyElement(isTrue));
    });

    test("a failed probe is one failed poll of each PR, which the next poll reads alone", () async {
      await watchMany(count: 2);
      h.snapshots.onProbe = () async => throw const GhCliUnauthenticatedException(detail: "signed out");

      await h.poll();
      expect(h.snapshots.fetches, isEmpty);

      await h.poll();
      expect(h.snapshots.probed, hasLength(1));
      expect(h.snapshots.fetchedWithProbe, [false, false]);

      h.snapshots.onProbe = null;
      await h.poll();
      expect(h.snapshots.probed, hasLength(2));
      expect(h.host.sent, isEmpty);
    });

    test("a PR a tool call changed during the probe is not polled with it", () async {
      await watchMany(count: 2);
      h.snapshots.onProbe = () async {
        await h.service.setReady(sessionId: "s1", target: pr(number: 2), ready: false);
        h.snapshots.fetchedWithProbe.clear();
      };

      await h.poll();

      expect(h.snapshots.fetchedWithProbe, [true, false]);
    });

    test("an ended watch drops what is kept of its PR", () async {
      await watchMany(count: 1);

      await h.service.unwatch(sessionId: "s1", target: pr(number: 1));
      await pumpEventQueue();

      expect(h.snapshots.forgotten, [pr(number: 1)]);
    });
  });

  group("readiness and auto-merge", () {
    final passing = emptySnapshot.copyWith(
      checks: [check(name: "build", outcome: PullRequestCheckOutcome.success)],
    );
    final ready = passing.copyWith(labels: [agentReadyLabel]);

    /// CI concludes green, and the quiet report that follows is due.
    Future<void> settle({required PullRequestSnapshot snapshot}) async {
      h.snapshots.enqueue(snapshot);
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
    }

    test("a quiet eligible report labels the PR, and with auto-merge on makes one merge at the head", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      await settle(snapshot: passing);

      expect(h.actions.calls, ["add label", "merge head-1"]);
      final report = h.host.sent.single.guidance;
      expect(report, contains('- Ready: YES — label "agent-ready" is present.'));
      expect(
        report,
        contains(
          "- Auto-merge succeeded: squash-merged sesori/example#42 at head-1 using only the PR title. "
          'Label "automatically-merged" added.',
        ),
      );

      h.snapshots.enqueue(ready.copyWith(state: PullRequestState.merged));
      await h.poll();
      expect(h.host.sent, hasLength(2));
      expect(h.host.sent.last.guidance, isNot(contains("Auto-merge succeeded")), reason: "the notice shows once");
      expect(h.storedStatus(sessionId: "s1"), {
        "kind": "merged",
        "mergedAt": h.now.millisecondsSinceEpoch,
        "autoMerged": true,
      });
    });

    test("while the group is off, a session it no longer serves does not merge through a served one's watch", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      await h.watch(sessionId: "s2");
      h
        ..host.enabled = false
        ..host.alwaysServed.add("s2");
      await settle(snapshot: passing);

      expect(h.actions.calls, isNot(contains("merge head-1")));
    });

    test("a get_pr_report that shows the merge result is not followed by a report repeating it", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      // The first report waits for its session; the merge comes later.
      h.host.hold = true;
      await settle(snapshot: passing.copyWith(mergeable: PullRequestMergeable.unknown));
      await settle(snapshot: passing);
      expect(h.actions.calls, ["add label", "merge head-1"]);

      h.snapshots.enqueue(ready);
      final fetched = await h.service.report(sessionId: "s1", target: target);
      expect((fetched as PullRequestReportFresh).report, contains("Auto-merge failed after the ready label was added"));
      h.host
        ..hold = false
        ..release();
      await pumpEventQueue();
      await h.poll(after: const Duration(minutes: 2));

      expect(h.host.sent, isEmpty, reason: "the held report lost its claim to the fetched one");
      expect(h.actions.calls, ["add label", "merge head-1"]);
    });

    test("get_pr_report is read-only: an eligible PR is labelled by the next due report", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.snapshots.enqueue(passing);
      await h.poll();

      final fetched = await h.service.report(sessionId: "s1", target: target);
      expect((fetched as PullRequestReportFresh).report, contains('- Ready: NO'));
      expect(h.actions.calls, isEmpty);
      await h.poll(after: const Duration(minutes: 2));

      expect(h.actions.calls, ["add label", "merge head-1"]);
      expect(h.host.sent.single.guidance, contains("Auto-merge succeeded"));
    });

    test("a dropped report's merge result goes out with the next report", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      h.host.forcedOutcome = SesoriToolNoticeOutcome.dropped;
      await settle(snapshot: passing);
      await pumpEventQueue();
      h.host.forcedOutcome = null;
      h.snapshots.enqueue(ready);
      await h.poll(after: const Duration(minutes: 2));

      expect(h.host.sent.last.guidance, contains("Auto-merge failed after the ready label was added"));
      expect(h.actions.calls, ["add label", "merge head-1"]);
    });

    test("a refused auto-merge lists the PR to merge, and only new activity tries it again", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      await settle(snapshot: passing);
      expect(h.actions.calls, ["add label", "merge head-1"]);
      expect(h.host.sent.single.guidance, contains("Auto-merge failed after the ready label was added"));

      // Unchanged polls never retry, and the PR waits for someone.
      h.snapshots.enqueue(ready);
      await h.poll(after: const Duration(minutes: 2));
      await h.poll(after: const Duration(minutes: 10));
      expect(h.actions.calls, ["add label", "merge head-1"]);
      expect(h.storedStatus(sessionId: "s1"), {
        "kind": "needsYou",
        "reasons": ["readyWithoutAutoMerge"],
      });

      // An approval is new activity: the report it brings tries once more.
      h.actions.mergeOutcome = const PullRequestMerged(labelError: null);
      await settle(
        snapshot: ready.copyWith(
          reviews: [
            PullRequestReview(
              login: "reviewer",
              state: PullRequestReviewState.approved,
              submittedAt: h.now,
            ),
          ],
        ),
      );
      expect(h.actions.calls, ["add label", "merge head-1", "merge head-1"]);
      expect(h.host.sent.last.guidance, contains("Auto-merge succeeded"));
    });

    test("a refused auto-merge stays to merge across a restart, and new activity tries it again", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      await settle(snapshot: passing);

      h.service = h.build();
      await h.service.resume();
      h.snapshots.enqueue(ready);
      await h.poll();
      await h.poll(after: const Duration(minutes: 10));
      expect(h.actions.calls, ["add label", "merge head-1"]);
      expect(h.storedStatus(sessionId: "s1"), {
        "kind": "needsYou",
        "reasons": ["readyWithoutAutoMerge"],
      });

      h.actions.mergeOutcome = const PullRequestMerged(labelError: null);
      await settle(
        snapshot: ready.copyWith(
          reviews: [PullRequestReview(login: "reviewer", state: PullRequestReviewState.approved, submittedAt: h.now)],
        ),
      );
      expect(h.actions.calls, ["add label", "merge head-1", "merge head-1"]);
    });

    test("after a restart that missed new feedback a refused auto-merge is not retried", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      await settle(snapshot: passing);

      h.service = h.build();
      await h.service.resume();
      h.actions.mergeOutcome = const PullRequestMerged(labelError: null);
      await settle(
        snapshot: ready.copyWith(
          issueComments: [comment(id: "c1", author: "bot", at: "2026-11-25T12:00:30Z")],
          issueCommentsTotal: 1,
        ),
      );
      expect(h.actions.calls, [
        "add label",
        "merge head-1",
        "remove label",
      ], reason: "the label waits for a fresh judgment");
    });

    test("after a restart a check that failed meanwhile withdraws the label, even while others run", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      await settle(snapshot: passing);

      h.service = h.build();
      await h.service.resume();
      await settle(
        snapshot: ready.copyWith(
          checks: [
            check(name: "build", outcome: PullRequestCheckOutcome.failure),
            check(name: "lint", outcome: PullRequestCheckOutcome.pending),
          ],
        ),
      );
      expect(h.actions.calls, ["add label", "merge head-1", "remove label"], reason: "no retry merges a failed check");
    });

    test("a push whose label withdrawal fails never retries a refused auto-merge", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      await settle(snapshot: passing);
      h.snapshots.enqueue(ready);
      await h.poll(after: const Duration(minutes: 2));

      h.actions.labelFailure = Exception("label API down");
      await settle(snapshot: ready.copyWith(headSha: "head-2"));

      expect(h.actions.calls.where((call) => call.startsWith("merge")), ["merge head-1"]);
      expect(h.actions.calls, contains("remove label"));
    });

    test("without auto-merge the label hands the PR to a human: no merge and no idle reminder", () async {
      await h.watch(sessionId: "s1");
      await settle(snapshot: passing);
      expect(h.actions.calls, ["add label"]);

      h.snapshots.enqueue(ready);
      await h.poll(after: const Duration(minutes: 40));
      expect(h.host.sent, hasLength(1));
    });

    test("auto-merge applies to the PR when any watcher has it on", () async {
      await h.watch(sessionId: "s1");
      await h.watch(sessionId: "s2", autoMerge: true);
      expect(
        await h.service.setAutoMerge(
          sessionId: "s2",
          target: target,
          enabled: true,
          source: PullRequestAutoMergeSource.requested,
        ),
        isA<PullRequestAutoMergeUnchanged>(),
      );
      await settle(snapshot: passing);

      expect(h.actions.calls, ["add label", "merge head-1"]);
      expect(h.sentTo, ["s1", "s2"]);
      for (final notice in h.host.sent) {
        expect(notice.guidance, contains("- Auto-merge: ENABLED"));
        expect(notice.guidance, contains("- Auto-merge succeeded"));
      }
      expect([for (final watch in h.store.sessionRecords.values) watch.values.single["autoMerge"]], [false, true]);
    });

    test("one watcher turning auto-merge off leaves it on while another has it", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      await h.watch(sessionId: "s2", autoMerge: true);

      expect(
        await h.service.setAutoMerge(
          sessionId: "s1",
          target: target,
          enabled: false,
          source: PullRequestAutoMergeSource.requested,
        ),
        isA<PullRequestAutoMergeSet>().having((result) => result.effective, "effective", isTrue),
      );
      expect(
        (await h.service.statusOf(sessionId: "s1")).watches.single.autoMerge,
        const PullRequestOtherWatchAutoMerge(source: PullRequestAutoMergeSource.requested),
        reason: "s1's status shows that s2's watch keeps it on",
      );
      expect(
        await h.service.setAutoMerge(
          sessionId: "s2",
          target: target,
          enabled: false,
          source: PullRequestAutoMergeSource.requested,
        ),
        isA<PullRequestAutoMergeSet>().having((result) => result.effective, "effective", isFalse),
      );
      expect(
        await h.service.setAutoMerge(
          sessionId: "gone",
          target: target,
          enabled: true,
          source: PullRequestAutoMergeSource.requested,
        ),
        isA<PullRequestAutoMergeNotWatched>(),
      );
    });

    test("turning auto-merge on removes the ready label and waits for new activity to label again", () async {
      await h.watch(sessionId: "s1");
      h.snapshots.enqueue(ready);
      await h.poll();

      expect(
        await h.service.setAutoMerge(
          sessionId: "s1",
          target: target,
          enabled: true,
          source: PullRequestAutoMergeSource.requested,
        ),
        isA<PullRequestAutoMergeSet>().having((result) => result.readyLabelRemoved, "readyLabelRemoved", isTrue),
      );
      h.snapshots.enqueue(passing);
      await h.poll(after: const Duration(minutes: 2));
      expect(h.actions.calls, ["remove label"], reason: "the removed handoff waits for a fresh judgment");
      expect(h.host.sent.single.guidance, contains("- Ready: NO"));

      await settle(snapshot: passing.copyWith(headSha: "head-2"));
      expect(h.actions.calls, ["remove label", "add label", "merge head-2"]);
    });

    group("the user's own auto-merge switch", () {
      // Marking ready accepted the bot's summary, which has no Sesori reply.
      final handedOff = ready.copyWith(
        issueComments: [comment(id: "c1", author: "bot", at: "2026-11-25T12:00:30Z")],
        issueCommentsTotal: 1,
      );

      /// The agent's `mark_pr_ready`, which grants readiness for head-1.
      Future<void> watchHandedOff() async {
        await h.watch(sessionId: "s1");
        h.snapshots.enqueue(handedOff.copyWith(labels: const []));
        await h.poll();
        await h.service.setReady(sessionId: "s1", target: target, ready: true);
        h.snapshots.enqueue(handedOff);
        await h.poll();
        h.actions.calls.clear();
        expect(h.storedStatus(sessionId: "s1"), {
          "kind": "needsYou",
          "reasons": ["readyWithoutAutoMerge"],
        });
      }

      test("on a ready PR merges it at once at the polled head and lists it merged", () async {
        await watchHandedOff();
        h.snapshots.enqueue(handedOff.copyWith(state: PullRequestState.merged));

        expect(
          await h.service.setAutoMergeByUser(sessionId: "s1", target: target, enabled: true),
          isA<PullRequestUserAutoMergeApplied>(),
        );
        expect(h.actions.calls, ["merge head-1"], reason: "the ready label stays: it is the user's approval");
        expect(h.storedStatus(sessionId: "s1"), {
          "kind": "merged",
          "mergedAt": h.now.millisecondsSinceEpoch,
          "autoMerged": true,
        });
        await pumpEventQueue();
        expect(h.sentTo, ["s1"], reason: "the agent hears of the merge right away");
        expect(h.store.sessionRecords["s1"]?.values.single["autoMerge"], isTrue);
      });

      test("on a ready label the bridge never granted removes it instead of merging", () async {
        // Someone else's label, or one left from an earlier watch.
        await h.watch(sessionId: "s1");
        h.snapshots.enqueue(handedOff);
        await h.poll();

        expect(
          await h.service.setAutoMergeByUser(sessionId: "s1", target: target, enabled: true),
          isA<PullRequestUserAutoMergeApplied>(),
        );
        expect(h.actions.calls, ["remove label"], reason: "only a fresh judgment may merge it");
        expect(h.store.sessionRecords["s1"]?.values.single["autoMerge"], isTrue);
      });

      test("after a restart merges at once on the grant stored with the watch", () async {
        await watchHandedOff();
        h.service = h.build();
        await h.service.resume();
        await h.poll();
        h.snapshots.enqueue(handedOff.copyWith(state: PullRequestState.merged));

        expect(
          await h.service.setAutoMergeByUser(sessionId: "s1", target: target, enabled: true),
          isA<PullRequestUserAutoMergeApplied>(),
        );
        expect(h.actions.calls, ["merge head-1"]);
      });

      test("on a mark made over a failed check removes the label instead of merging", () async {
        final red = handedOff.copyWith(
          labels: const [],
          checks: [check(name: "build", outcome: PullRequestCheckOutcome.failure)],
        );
        await h.watch(sessionId: "s1");
        h.snapshots.enqueue(red);
        await h.poll();
        await h.service.setReady(sessionId: "s1", target: target, ready: true);
        h.snapshots.enqueue(red.copyWith(labels: [agentReadyLabel]));
        await h.poll();
        h.actions.calls.clear();

        expect(
          await h.service.setAutoMergeByUser(sessionId: "s1", target: target, enabled: true),
          isA<PullRequestUserAutoMergeApplied>(),
        );
        expect(h.actions.calls, ["remove label"], reason: "a failed check is no merge approval");
      });

      test("after a restart a grant for another base removes the label instead of merging", () async {
        await watchHandedOff();
        h.service = h.build();
        await h.service.resume();
        h.snapshots.enqueue(handedOff.copyWith(baseBranch: "release"));
        await h.poll();
        expect(h.actions.calls, ["remove label"], reason: "a retarget while the bridge was off");
        expect(h.host.sent.last.guidance, contains('- Retargeted from "main" to "release"'));
      });

      test("on a label whose withdrawal is still retried removes it instead of merging", () async {
        await watchHandedOff();
        h.actions.labelFailure = const GhCliCommandFailedException(exitCode: 1, httpStatus: 403, detail: "forbidden");
        h.snapshots.enqueue(handedOff.copyWith(baseBranch: "release"));
        await h.poll();
        h.actions.labelFailure = null;

        expect(
          await h.service.setAutoMergeByUser(sessionId: "s1", target: target, enabled: true),
          isA<PullRequestUserAutoMergeApplied>(),
        );
        expect(h.actions.calls, ["remove label", "remove label"], reason: "the retarget took its approval");
      });

      test("a failed merge leaves auto-merge off and says why", () async {
        await watchHandedOff();
        h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);

        expect(
          await h.service.setAutoMergeByUser(sessionId: "s1", target: target, enabled: true),
          isA<PullRequestUserAutoMergeNotMerged>()
              .having((result) => result.reason, "reason", PullRequestMergeFailureReason.refused)
              .having((result) => result.detail, "detail", "Required review is missing"),
        );
        expect(h.actions.calls, ["merge head-1"]);
        expect(h.store.sessionRecords["s1"]?.values.single["autoMerge"], isFalse);
        expect(h.storedStatus(sessionId: "s1"), {
          "kind": "needsYou",
          "reasons": ["readyWithoutAutoMerge"],
        });
      });

      test("a merge that finds a conflict lists the PR for the agent", () async {
        await watchHandedOff();
        h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Pull request is not mergeable", cause: null);
        h.snapshots.enqueue(handedOff.copyWith(mergeable: PullRequestMergeable.conflicting));

        expect(
          await h.service.setAutoMergeByUser(sessionId: "s1", target: target, enabled: true),
          isA<PullRequestUserAutoMergeNotMerged>(),
        );
        expect((h.storedStatus(sessionId: "s1") as Map?)?["reasons"], contains("conflict"));
      });

      test("on a PR without the ready label only turns auto-merge on", () async {
        await h.watch(sessionId: "s1");
        h.snapshots.enqueue(passing);
        await h.poll();

        expect(
          await h.service.setAutoMergeByUser(sessionId: "s1", target: target, enabled: true),
          isA<PullRequestUserAutoMergeApplied>(),
        );
        expect(h.actions.calls, isEmpty);
        expect(h.store.sessionRecords["s1"]?.values.single["autoMerge"], isTrue);
      });
    });

    test("after a restart a ready label granted for an older head is withdrawn at once", () async {
      await h.watch(sessionId: "s1");
      await settle(snapshot: passing);
      expect(h.actions.calls, ["add label"]);
      expect(h.host.sent, hasLength(1));

      h.service = h.build();
      await h.service.resume();
      h.snapshots.enqueue(ready);
      await h.poll();
      expect(h.actions.calls, ["add label"], reason: "the label is on the head it was granted for");

      h.service = h.build();
      await h.service.resume();
      h.snapshots.enqueue(ready.copyWith(headSha: "head-2"));
      await h.poll();
      expect(h.actions.calls, ["add label", "remove label"], reason: "a push while the bridge was off");
      expect(h.host.sent, hasLength(2));
      expect(h.host.sent.last.guidance, contains("- Ready: NO"));
    });

    test("after a restart a ready label granted on a stacked PR is withdrawn, never merged", () async {
      // An earlier bridge, which did not check the base, granted the label.
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      await settle(
        snapshot: passing.copyWith(baseBranch: "feat/parent", defaultBranch: "feat/parent"),
      );
      expect(h.actions.calls, ["add label", "merge head-1"]);
      h.actions.mergeOutcome = const PullRequestMerged(labelError: null);

      h.service = h.build();
      await h.service.resume();
      await settle(snapshot: ready.copyWith(baseBranch: "feat/parent"));
      expect(h.actions.calls, ["add label", "merge head-1", "remove label"]);
    });

    test("a push withdraws the ready label at once, and a later quiet report adds it back", () async {
      await h.watch(sessionId: "s1");
      await settle(snapshot: ready);
      expect(h.host.sent, hasLength(1));

      h.snapshots.enqueue(
        ready.copyWith(
          headSha: "head-2",
          checks: [check(name: "build", outcome: PullRequestCheckOutcome.pending)],
        ),
      );
      await h.poll();
      expect(h.actions.calls, ["remove label"]);
      expect(h.host.sent, hasLength(2), reason: "the withdrawal reports without a quiet window");
      expect(h.host.sent.last.guidance, contains("- Ready: NO"));

      await settle(snapshot: passing.copyWith(headSha: "head-2"));
      expect(h.actions.calls, ["remove label", "add label"]);
      expect(h.host.sent.last.guidance, contains("- Ready: YES"));
    });

    test("a retarget to another base withdraws the ready label instead of merging, and says why", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      await settle(snapshot: passing);
      expect(h.actions.calls, ["add label", "merge head-1"]);
      h.actions.mergeOutcome = const PullRequestMerged(labelError: null);

      h.snapshots.enqueue(ready.copyWith(baseBranch: "release"));
      await h.poll();
      expect(h.actions.calls, ["add label", "merge head-1", "remove label"]);
      expect(h.host.sent.last.guidance, contains('- Retargeted from "main" to "release"'));
    });

    test("a failed label change reports at once, retries each poll, and reports again once it works", () async {
      await h.watch(sessionId: "s1");
      h.actions.labelFailure = const GhCliCommandFailedException(exitCode: 1, httpStatus: 403, detail: "forbidden");
      await settle(snapshot: passing);
      expect(
        h.host.sent.single.guidance,
        contains('- Readiness automation failed: could not add label "agent-ready": GitHub CLI (gh) failed: forbidden'),
      );

      await h.poll();
      expect(h.actions.calls, ["add label", "add label"]);
      expect(h.host.sent, hasLength(1), reason: "the same failure is not reported twice");

      h.actions.labelFailure = null;
      await h.poll();
      expect(h.host.sent, hasLength(2));
      expect(h.host.sent.last.guidance, contains("- Ready: YES"));
      expect(h.host.sent.last.guidance, isNot(contains("Readiness automation failed")));
    });

    test("mark_pr_ready with auto-merge on merges at the last polled head and returns the outcome", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);

      expect(
        await h.service.setReady(sessionId: "s1", target: target, ready: true),
        isA<PullRequestMarkedReady>().having(
          (change) => change.mergeAttempt,
          "mergeAttempt",
          isA<PullRequestMergeAttempt>()
              .having((attempt) => attempt.headSha, "headSha", "head-1")
              .having((attempt) => attempt.outcome, "outcome", isA<PullRequestMergeRejected>()),
        ),
      );
      expect(h.actions.calls, ["add label", "merge head-1"]);
      expect((await h.service.statusOf(sessionId: "s1")).watches.single.ready, isTrue);
    });

    group("an open linked work item", () {
      const item = PullRequestLinkedWork(
        itemId: "work-1",
        itemName: "Address review",
        ownerId: "agent-1",
        ownerName: "Ada",
      );

      test("refuses mark_pr_ready and changes nothing", () async {
        await h.watch(sessionId: "s1", autoMerge: true);
        h.linkedWork.linkedWork = const [item];

        expect(
          await h.service.setReady(sessionId: "s1", target: target, ready: true),
          isA<PullRequestReadyHeldByWork>().having((change) => change.linkedWork, "linkedWork", [item]),
        );
        expect(h.actions.calls, isEmpty);
      });

      test("holds automatic readiness and names the item in the report until it is gone", () async {
        await h.watch(sessionId: "s1", autoMerge: true);
        h.linkedWork.linkedWork = const [item];
        await settle(snapshot: passing);

        expect(h.actions.calls, isEmpty);
        expect(
          h.host.sent.single.guidance,
          contains(
            "- Automatic readiness blocked by: open work item “Address review” (work-1) of Ada (agent-1), which "
            "links this PR",
          ),
        );

        h.linkedWork.linkedWork = const [];
        expect(
          await h.service.setReady(sessionId: "s1", target: target, ready: true),
          isA<PullRequestMarkedReady>(),
        );
        expect(h.actions.calls, ["add label", "merge head-1"]);
      });

      test("drops a failed label add's retry once linked, so it neither labels nor merges", () async {
        await h.watch(sessionId: "s1", autoMerge: true);
        h.actions.labelFailure = const GhCliCommandFailedException(exitCode: 1, httpStatus: 403, detail: "forbidden");
        await settle(snapshot: passing);
        expect(h.actions.calls, ["add label"]);

        h.actions.labelFailure = null;
        h.linkedWork.linkedWork = const [item];
        await h.poll();
        await h.poll(after: const Duration(minutes: 25));

        expect(h.actions.calls, ["add label"], reason: "no label and no merge while the work holds");
        expect(h.host.sent.last.summary, "PR monitor: sesori/example#42 — idle reminder");
        expect(
          h.host.sent.last.guidance,
          contains("- Automatic readiness blocked by: open work item “Address review”"),
        );
      });

      test("an idle reminder reads the linked work afresh", () async {
        await h.watch(sessionId: "s1");
        h.linkedWork.linkedWork = const [item];
        await h.poll(after: const Duration(minutes: 25));
        expect(h.host.sent.single.guidance, contains("open work item “Address review”"));
      });
    });

    group("Codex reviewing the head", () {
      /// Codex finished only an older head; the head was committed at 12:00,
      /// as the harness starts.
      final reviewing = passing.copyWith(
        codexReview: PullRequestCodexReview(
          completedSha: "head-0",
          failedSha: null,
          lastActivityAt: DateTime.utc(2026, 11, 25, 11, 50),
          headCommittedAt: DateTime.utc(2026, 11, 25, 12),
        ),
      );

      test("holds automatic readiness, then lifts after 30 minutes with nothing new on GitHub", () async {
        await h.watch(sessionId: "s1", autoMerge: true);
        await settle(snapshot: reviewing);

        expect(h.actions.calls, isEmpty);
        expect(
          h.host.sent.single.guidance,
          contains(
            "- Automatic readiness blocked by: waiting for Codex to finish reviewing head-1 "
            "(lifts at 12:30 UTC if it hangs)",
          ),
        );

        await h.poll(after: const Duration(minutes: 27));
        expect(h.actions.calls, isEmpty, reason: "the window ended; the quiet report labels it");
        await h.poll(after: const Duration(minutes: 2));
        expect(h.actions.calls, ["add label", "merge head-1"]);
      });

      test("refuses mark_pr_ready with the same text and changes nothing", () async {
        await h.watch(sessionId: "s1", autoMerge: true);
        h.snapshots.enqueue(reviewing);

        expect(
          await h.service.setReady(sessionId: "s1", target: target, ready: true),
          isA<PullRequestReadyHeldByCodex>().having(
            (change) => change.blocker,
            "blocker",
            "waiting for Codex to finish reviewing head-1 (lifts at 12:30 UTC if it hangs)",
          ),
        );
        expect(h.actions.calls, isEmpty);
      });
    });

    group("a PR stacked on another PR's branch", () {
      final stacked = passing.copyWith(baseBranch: "feat/parent");
      const blocker = 'the PR is stacked on "feat/parent" and can merge once retargeted to "main"';

      test("holds automatic readiness, which lifts once the PR is retargeted to the default branch", () async {
        await h.watch(sessionId: "s1", autoMerge: true);
        await settle(snapshot: stacked);

        expect(h.actions.calls, isEmpty, reason: "no label, so no merge into the parent's branch");
        expect(h.host.sent.single.guidance, contains("- Automatic readiness blocked by: $blocker."));

        await settle(snapshot: passing);
        expect(h.actions.calls, ["add label", "merge head-1"]);
        expect(h.host.sent.last.guidance, contains("- Ready: YES"));
      });

      test("refuses mark_pr_ready and changes nothing", () async {
        await h.watch(sessionId: "s1", autoMerge: true);
        h.snapshots.enqueue(stacked);

        expect(
          await h.service.setReady(sessionId: "s1", target: target, ready: true),
          isA<PullRequestReadyHeldByStackedBase>().having((change) => change.blocker, "blocker", blocker),
        );
        expect(h.actions.calls, isEmpty);
      });

      test("refuses mark_pr_ready when the last poll saw it stacked, even if a fresh read does not", () async {
        await h.watch(sessionId: "s1", autoMerge: true);
        h.snapshots.enqueue(stacked);
        await h.poll();
        h.snapshots.enqueue(passing);

        expect(
          await h.service.setReady(sessionId: "s1", target: target, ready: true),
          isA<PullRequestReadyHeldByStackedBase>().having((change) => change.blocker, "blocker", blocker),
        );
        expect(h.actions.calls, isEmpty, reason: "the merge would use the polled, stacked base");
      });
    });

    test("a merge made by mark_pr_ready is stored as auto-merged", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      await h.service.setReady(sessionId: "s1", target: target, ready: true);
      h.snapshots.enqueue(ready.copyWith(state: PullRequestState.merged));
      await h.poll();
      expect(h.storedStatus(sessionId: "s1"), containsPair("autoMerged", true));
    });

    test("a PR merged by hand while auto-merge is on is not stored as auto-merged", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.mergeOutcome = const PullRequestMergeRejected(reason: "Required review is missing", cause: null);
      await h.service.setReady(sessionId: "s1", target: target, ready: true);
      h.snapshots.enqueue(ready.copyWith(state: PullRequestState.merged));
      await h.poll();
      expect(h.storedStatus(sessionId: "s1"), containsPair("autoMerged", false));
    });

    test("mark_pr_ready on a PR nobody watches only reads Codex's state and changes the label", () async {
      h.snapshots.enqueue(emptySnapshot);
      expect(
        await h.service.setReady(sessionId: "s1", target: target, ready: true),
        isA<PullRequestMarkedReady>().having((change) => change.mergeAttempt, "mergeAttempt", isNull),
      );
      h.actions.carriesReadyLabel = false;
      expect(
        await h.service.setReady(sessionId: "s1", target: target, ready: false),
        isA<PullRequestUnmarkedReady>()
            .having((change) => change.wasCarried, "wasCarried", isFalse)
            .having((change) => change.holdsReadiness, "holdsReadiness", isFalse),
      );
      expect(h.actions.calls, ["add label", "remove label"]);
      expect(h.snapshots.fetches, [target]);
    });

    test("unmarking a PR that still qualifies holds readiness until a new head", () async {
      await h.watch(sessionId: "s1");
      await h.service.setReady(sessionId: "s1", target: target, ready: true);
      await h.service.setReady(sessionId: "s1", target: target, ready: false);
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
      await h.poll(after: const Duration(minutes: 30));
      expect(h.actions.calls, ["add label", "remove label"]);

      h.snapshots.enqueue(passing.copyWith(headSha: "head-2"));
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
      expect(h.actions.calls, ["add label", "remove label", "add label"]);
      expect(h.host.sent.last.guidance, contains("- Ready: YES"));
    });

    test("an unmark holds the head GitHub shows now, even one pushed since the last poll", () async {
      await h.watch(sessionId: "s1");
      h.actions.liveHeadSha = "head-2";
      h.snapshots.enqueue(passing.copyWith(headSha: "head-2"));
      await h.service.setReady(sessionId: "s1", target: target, ready: false);
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
      expect(h.actions.calls, ["remove label"]);
    });

    test("an unmark reads only the head, and a failed read still removes the label and holds the next head", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.service = h.build();
      await h.service.resume();
      h.actions.headFailure = const GhCliCommandFailedException(exitCode: 1, httpStatus: 502, detail: "bad gateway");
      final fetchesBefore = h.snapshots.fetches.length;
      await h.service.setReady(sessionId: "s1", target: target, ready: false);
      expect(h.snapshots.fetches.length, fetchesBefore, reason: "no full fetch before the label comes off");
      expect(h.actions.calls, ["remove label"]);
      expect(h.store.sessionRecords["s1"]?.values.single["readinessHold"], {"kind": "unbound"});

      // head-2 was pushed before the unmark; the recovery poll binds the hold to it.
      h.snapshots.enqueue(passing.copyWith(headSha: "head-2"));
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
      await h.poll(after: const Duration(minutes: 30));
      expect(h.actions.calls, ["remove label"]);
      expect(h.store.sessionRecords["s1"]?.values.single["readinessHold"], {"kind": "atHead", "sha": "head-2"});

      h.snapshots.enqueue(passing.copyWith(headSha: "head-3"));
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
      expect(h.actions.calls, ["remove label", "add label", "merge head-3"]);
    });

    test("a hold ends at the first new head, even when the branch returns to the held commit", () async {
      await h.watch(sessionId: "s1");
      await h.service.setReady(sessionId: "s1", target: target, ready: false);
      h.snapshots
        ..enqueue(passing.copyWith(headSha: "head-2"))
        ..enqueue(passing);
      await h.poll();
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
      expect(h.actions.calls, ["remove label", "add label"]);
    });

    test("an unmark's hold survives a restart, so an auto-merge PR is neither labelled nor merged", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      await h.service.setReady(sessionId: "s1", target: target, ready: false);
      expect(h.store.sessionRecords["s1"]?.values.single["readinessHold"], {"kind": "atHead", "sha": "head-1"});

      h.service = h.build();
      await h.service.resume();
      await settle(snapshot: passing);
      await h.poll(after: const Duration(minutes: 30));
      expect(h.actions.calls, ["remove label"]);

      h.snapshots.enqueue(passing.copyWith(headSha: "head-2"));
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
      expect(h.actions.calls, ["remove label", "add label", "merge head-2"]);
    });

    test("a restart after the hold reached only one of two watches keeps the hold", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      await h.watch(sessionId: "s2", autoMerge: true);
      await h.service.setReady(sessionId: "s1", target: target, ready: false);
      // The bridge stopped before the second watch's record was saved.
      h.store.sessionRecords["s2"]?.values.single.remove("readinessHold");

      h.service = h.build();
      await h.service.resume();
      await settle(snapshot: passing);
      await h.poll(after: const Duration(minutes: 30));
      expect(h.actions.calls, ["remove label"]);
    });

    test("an unmark with a ready-label retry pending and auto-merge on neither labels nor merges", () async {
      await h.watch(sessionId: "s1", autoMerge: true);
      h.actions.labelFailure = const GhCliCommandFailedException(exitCode: 1, httpStatus: 403, detail: "forbidden");
      await settle(snapshot: passing);
      expect(h.actions.calls, ["add label"], reason: "the failed add is pending a retry");

      h.actions.labelFailure = null;
      await h.service.setReady(sessionId: "s1", target: target, ready: false);
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
      expect(h.actions.calls, ["add label", "remove label"]);
    });

    test("mark_pr_ready ends the hold an unmark started", () async {
      await h.watch(sessionId: "s1");
      await h.service.setReady(sessionId: "s1", target: target, ready: false);
      await h.service.setReady(sessionId: "s1", target: target, ready: true);
      expect(h.actions.calls, ["remove label", "add label"]);
      expect((await h.service.statusOf(sessionId: "s1")).watches.single.ready, isTrue);
    });
  });

  group("configure", () {
    const repositoryOn = PullRequestRepositoryAutoMerge(repositoryKey: "sesori/example", enabled: true);

    Future<PullRequestConfigureResult> configure({
      String sessionId = "s1",
      String? askingSessionId,
      PullRequestAutoMergeDefaultChange? autoMerge,
      int? quiet,
      int? ciWait,
      PullRequestIdleReminderChange? idle,
      List<String>? replyLogins,
      List<String>? requiredReviewers,
      List<String>? ignoredChecks,
      bool clearReplyTokenCommand = false,
    }) => h.service.configure(
      askingSessionId: askingSessionId ?? sessionId,
      sessionId: sessionId,
      change: PullRequestConfigChange(
        autoMerge: autoMerge,
        quietMinutes: quiet,
        ciWaitMinutes: ciWait,
        idleReminder: idle,
        replyLogins: replyLogins,
        requiredReviewers: requiredReviewers,
        ignoredChecks: ignoredChecks,
        clearReplyTokenCommand: clearReplyTokenCommand,
      ),
    );

    Future<PullRequestMonitorConfig> config() async => (await h.service.statusOf(sessionId: "s1")).config;

    test("narrowing and timings apply at once with no card, and are loaded after a restart", () async {
      expect(
        await configure(
          autoMerge: const PullRequestGlobalAutoMerge(enabled: false),
          quiet: 5,
          idle: const PullRequestIdleRemindersOff(),
          replyLogins: ["review-app[bot]"],
        ),
        isA<PullRequestConfigApplied>(),
      );
      expect(h.host.asked, isEmpty);

      h.service = h.build();
      await h.service.resume();
      expect(
        await config(),
        PullRequestMonitorConfig.defaults.copyWith(
          quietMinutes: 5,
          idleReminderMinutes: null,
          replyLogins: ["review-app[bot]"],
        ),
      );
    });

    test("new reply logins apply to an existing watch from its next poll", () async {
      await h.watch(sessionId: "s1");
      expect(h.snapshots.lastReplyLogins, ["sesori-bot[bot]"]);

      await configure(replyLogins: ["review-app[bot]"]);
      await h.poll();
      expect(h.snapshots.lastReplyLogins, ["review-app[bot]"]);
    });

    test("a reply token command applies once the user allows it, and clearing needs no Allow", () async {
      Future<PullRequestConfigureResult> setCommand() =>
          h.service.configureReplyTokenCommand(askingSessionId: "child", sessionId: "s1", command: ["mint", "{owner}"]);

      expect(await setCommand(), isA<PullRequestReplyTokenCommandAwaitingApproval>());
      expect(h.host.asked.single.sessionId, "child");
      expect(h.host.asked.single.body, contains('```\n["mint","{owner}"]\n```'));
      await h.service.reply(target: target, threadId: null, body: "A");

      h.host.asked.single.answer.complete(SesoriToolApprovalOutcome.allowed);
      await pumpEventQueue();
      expect(h.host.sent.single.summary, "PR monitor: reply token command allowed");
      await h.service.reply(target: target, threadId: null, body: "B");

      await configure(clearReplyTokenCommand: true);
      await h.service.reply(target: target, threadId: null, body: "C");
      expect(h.actions.calls, ["reply comment: A", "reply comment: B (token: mint {owner})", "reply comment: C"]);

      expect(await setCommand(), isA<PullRequestReplyTokenCommandAwaitingApproval>());
      h.host.asked.last.answer.complete(SesoriToolApprovalOutcome.rejected);
      await pumpEventQueue();
      expect(h.host.sent.last.summary, "PR monitor: reply token command declined");
      expect((await config()).replyTokenCommand, isEmpty);

      h.host.approvesEverything = true;
      expect(await setCommand(), isA<PullRequestConfigApplied>());
      expect((await config()).replyTokenCommand, ["mint", "{owner}"]);
    });

    test("ignored checks default to cla and a new list applies from the next poll", () async {
      await h.watch(sessionId: "s1");
      expect(h.snapshots.lastIgnoredChecks, ["cla"]);

      await configure(ignoredChecks: ["cla", "codecov"]);
      await h.poll();
      expect(h.snapshots.lastIgnoredChecks, ["cla", "codecov"]);
    });

    test("a watch's own required reviewers replace the default, which applies from the next poll", () async {
      await h.watch(sessionId: "s1");
      expect(h.snapshots.lastRequiredReviewers, isEmpty);

      await configure(requiredReviewers: ["octocat"]);
      await h.poll();
      expect(h.snapshots.lastRequiredReviewers, ["octocat"]);

      await h.service.setRequiredReviewers(sessionId: "s1", target: target, reviewers: ["review-app[bot]"]);
      await h.poll();
      expect(h.snapshots.lastRequiredReviewers, ["review-app[bot]"]);
      expect((await h.service.statusOfWatch(sessionId: "s1", target: target))?.requiredReviewers, ["review-app[bot]"]);

      h.service = h.build();
      await h.service.resume();
      expect((await h.service.statusOfWatch(sessionId: "s1", target: target))?.requiredReviewers, ["review-app[bot]"]);
    });

    test("a watch started with its own required reviewers judges its first poll by them", () async {
      h.snapshots.enqueue(emptySnapshot);
      expect(
        await h.service.watch(sessionId: "s1", target: target, requested: false, requiredReviewers: ["octocat"]),
        isA<PullRequestWatchStarted>(),
      );
      expect(h.snapshots.lastRequiredReviewers, ["octocat"]);
    });

    test("new timings apply to an existing watch from its next poll", () async {
      await h.watch(sessionId: "s1");
      await configure(quiet: 5, idle: const PullRequestIdleRemindersOff());

      h.snapshots.enqueue(_withComment);
      await h.poll();
      await h.poll(after: const Duration(minutes: 2));
      expect(h.host.sent, isEmpty, reason: "the quiet window is now 5 minutes");
      await h.poll(after: const Duration(minutes: 3));
      expect(h.host.sent, hasLength(1));
      await h.poll(after: const Duration(hours: 1));
      expect(h.host.sent, hasLength(1), reason: "idle reminders are off");
    });

    test(
      "turning auto-merge on for a repository waits for Allow, then applies to watches started afterwards",
      () async {
        await h.watch(sessionId: "s1");

        final result = await configure(
          sessionId: "s2",
          askingSessionId: "s2-subagent",
          autoMerge: repositoryOn,
          ciWait: 60,
        );
        expect(result, isA<PullRequestConfigAwaitingApproval>());
        expect((await config()).ciWaitMinutes, 60, reason: "timings do not wait for the answer");
        expect((await config()).autoMergeFor(repositoryKey: "sesori/example"), isFalse);
        final asked = h.host.asked.single;
        expect(asked.sessionId, "s2-subagent", reason: "the calling session's approval settings decide");
        expect(asked.title, "Sesori: PR monitor auto-merge");
        expect(asked.body, startsWith("Turn auto-merge on by default for **sesori/example**?"));

        await configure(quiet: 10, replyLogins: ["review-app[bot]"]);
        asked.answer.complete(SesoriToolApprovalOutcome.allowed);
        await pumpEventQueue();

        expect(h.host.sent.single.sessionId, "s2");
        expect(h.host.sent.single.summary, "PR monitor: auto-merge by default for sesori/example allowed");
        expect((await config()).autoMergeFor(repositoryKey: "sesori/example"), isTrue);
        expect((await config()).quietMinutes, 10, reason: "Allow applies on top of later changes");
        expect((await config()).replyLogins, ["review-app[bot]"], reason: "reply logins are not auto-merge settings");
        expect(
          (await h.service.statusOf(sessionId: "s1")).watches.single.autoMerge.enabled,
          isFalse,
          reason: "a watch keeps its choice",
        );
        expect(
          await h.service.watch(sessionId: "s2", target: target, requested: null, requiredReviewers: null),
          isA<PullRequestWatchStarted>().having((started) => started.autoMerge.enabled, "autoMerge", isTrue),
        );
      },
    );

    test("overlapping changes keep each other", () async {
      await Future.wait([configure(quiet: 5), configure(ciWait: 60)]);
      expect(await config(), PullRequestMonitorConfig.defaults.copyWith(quietMinutes: 5, ciWaitMinutes: 60));
    });

    test("an Allow is dropped when the auto-merge settings changed while the card was open", () async {
      const repositoryOff = PullRequestRepositoryAutoMerge(repositoryKey: "sesori/example", enabled: false);
      await configure(autoMerge: repositoryOff);
      await configure(autoMerge: const PullRequestGlobalAutoMerge(enabled: true));
      final cleared = await configure(
        autoMerge: const PullRequestRepositoryAutoMergeCleared(repositoryKey: "sesori/example"),
      );
      expect(cleared, isA<PullRequestConfigApplied>(), reason: "clearing an off override under an off default");

      h.host.asked.single.answer.complete(SesoriToolApprovalOutcome.allowed);
      await pumpEventQueue();

      expect(h.host.sent.single.summary, "PR monitor: auto-merge by default for every repository not applied");
      expect(await config(), PullRequestMonitorConfig.defaults);
    });

    test("an Allow is dropped when the auto-merge settings changed while the card was being sent", () async {
      await configure(
        autoMerge: const PullRequestRepositoryAutoMerge(repositoryKey: "sesori/example", enabled: false),
      );
      await Future.wait([
        configure(autoMerge: const PullRequestGlobalAutoMerge(enabled: true)),
        configure(autoMerge: const PullRequestRepositoryAutoMergeCleared(repositoryKey: "sesori/example")),
      ]);

      h.host.asked.single.answer.complete(SesoriToolApprovalOutcome.allowed);
      await pumpEventQueue();

      expect(h.host.sent.single.summary, "PR monitor: auto-merge by default for every repository not applied");
      expect(await config(), PullRequestMonitorConfig.defaults);
    });

    test("a declined request changes nothing and tells the session", () async {
      await configure(autoMerge: const PullRequestGlobalAutoMerge(enabled: true));
      h.host.asked.single.answer.complete(SesoriToolApprovalOutcome.rejected);
      await pumpEventQueue();

      expect(h.host.sent.single.summary, "PR monitor: auto-merge by default for every repository declined");
      expect(await config(), PullRequestMonitorConfig.defaults);
      expect(h.store.records, isEmpty);
    });

    test("a session that approves everything turns it on at once, with no card or notice", () async {
      h.host.approvesEverything = true;

      final result = await configure(autoMerge: const PullRequestGlobalAutoMerge(enabled: true));
      expect(
        result,
        isA<PullRequestConfigApplied>().having((applied) => applied.config.autoMerge, "autoMerge", isTrue),
      );
      await pumpEventQueue();
      expect(h.host.asked, isEmpty);
      expect(h.host.sent, isEmpty);
    });

    test("removing a repository's own off setting under a global on default asks first", () async {
      h.host.approvesEverything = true;
      await configure(autoMerge: const PullRequestGlobalAutoMerge(enabled: true));
      h.host.approvesEverything = false;
      expect(
        await configure(
          autoMerge: const PullRequestRepositoryAutoMerge(repositoryKey: "sesori/example", enabled: false),
        ),
        isA<PullRequestConfigApplied>(),
      );

      expect(
        await configure(autoMerge: const PullRequestRepositoryAutoMergeCleared(repositoryKey: "sesori/example")),
        isA<PullRequestConfigAwaitingApproval>(),
      );
      expect(h.host.asked.single.body, startsWith("Remove **sesori/example**'s own auto-merge setting (off)"));
      expect(
        await configure(autoMerge: const PullRequestGlobalAutoMerge(enabled: false)),
        isA<PullRequestConfigApplied>(),
      );
    });
  });

  group("auto-merge for a new watch", () {
    /// Auto-merge on by default, off for one repository, as the user's
    /// settings had it when vespr-wallet/vending-machine#610 merged by itself.
    Future<void> overrideOff() async {
      await PullRequestWatchRepository(store: h.store).saveConfig(
        config: PullRequestMonitorConfig.defaults.copyWith(
          autoMerge: true,
          repositoryAutoMerge: {"vespr-wallet/vending-machine": false},
        ),
      );
      h.service = h.build();
      await h.service.resume();
    }

    Future<PullRequestWatchStarted> start({required String pr, bool? requested}) async {
      final result = await h.service.watch(
        sessionId: "s1",
        target: PullRequestTarget.parse(input: pr),
        requested: requested,
        requiredReviewers: null,
      );
      if (result case final PullRequestWatchStarted started) return started;
      fail("expected a started watch, got $result");
    }

    for (final pr in [
      "vespr-wallet/vending-machine#610",
      "VESPR-Wallet/Vending-Machine#610",
      "https://github.com/vespr-wallet/vending-machine/pull/610",
      "https://github.com/Vespr-Wallet/VENDING-MACHINE/pull/610/files",
    ]) {
      test("without auto_merge, a repository set off stays off for $pr", () async {
        await overrideOff();
        h.snapshots.replaceQueued(emptySnapshot.copyWith(labels: [agentReadyLabel]));

        final started = await start(pr: pr);

        const repositoryOff = PullRequestOwnAutoMerge(
          enabled: false,
          source: PullRequestAutoMergeSource.repositorySetting,
        );
        expect(started.autoMerge, repositoryOff);
        expect(started.report, contains("- Auto-merge: OFF (source: this repository's PR monitor setting)"));
        expect(h.store.sessionRecords["s1"]?.values.single["autoMerge"], isFalse);
        expect(h.store.sessionRecords["s1"]?.values.single["autoMergeSource"], "repositorySetting");
        expect(h.actions.calls, isEmpty, reason: "the ready label stays and nothing merges");
      });
    }

    test("a marked-ready PR in a repository set off is not merged", () async {
      await overrideOff();
      final target = PullRequestTarget.parse(input: "vespr-wallet/vending-machine#610");
      final passing = emptySnapshot.copyWith(
        checks: [check(name: "build", outcome: PullRequestCheckOutcome.success)],
      );
      h.snapshots.replaceQueued(passing);
      await start(pr: target.displayKey);

      await h.service.setReady(sessionId: "s1", target: target, ready: true);
      h.snapshots.enqueue(passing.copyWith(labels: [agentReadyLabel]));
      await h.poll(after: const Duration(minutes: 5));
      await h.poll(after: const Duration(minutes: 5));

      expect(h.actions.calls, ["add label"], reason: "marking it ready hands it to a human; nothing merges");
    });

    test("without auto_merge, another repository takes the default", () async {
      await overrideOff();

      final started = await start(pr: "vespr-wallet/other#1");

      expect(
        started.autoMerge,
        const PullRequestOwnAutoMerge(enabled: true, source: PullRequestAutoMergeSource.defaultSetting),
      );
      expect(started.report, contains("- Auto-merge: ENABLED (source: the PR monitor's default setting)"));
    });

    test("auto_merge false turns it off whatever the settings say, as the agent's choice", () async {
      await overrideOff();

      final started = await start(pr: "vespr-wallet/other#1", requested: false);

      expect(
        started.autoMerge,
        const PullRequestOwnAutoMerge(enabled: false, source: PullRequestAutoMergeSource.requested),
      );
    });

    test("a watch saved before sources were recorded loads as unrecorded", () async {
      await start(pr: target.displayKey);
      h.store.sessionRecords["s1"]?.values.single.remove("autoMergeSource");

      h.service = h.build();
      await h.service.resume();

      expect(
        (await h.service.statusOf(sessionId: "s1")).watches.single.autoMerge,
        isA<PullRequestOwnAutoMerge>().having((a) => a.source, "source", PullRequestAutoMergeSource.unrecorded),
      );
    });
  });

  group("settling", () {
    final approved = emptySnapshot.copyWith(headApproved: true);

    Future<PullRequestWatchState> stateIn({required Set<String> sessionIds}) =>
        h.service.watchStateIn(sessionIds: sessionIds, target: target);

    test("emits an approval once per head, then the merge", () async {
      final settled = <PullRequestSettled>[];
      h.service.settled.listen(settled.add);
      await h.watch(sessionId: "s1");
      await h.watch(sessionId: "s2");

      h.snapshots.enqueue(approved);
      await h.poll();
      await h.poll();
      expect([for (final event in settled) event.outcome], [PullRequestSettlement.approved]);
      expect(settled.single.target, target);

      h.snapshots.enqueue(approved.copyWith(headSha: "head-2"));
      await h.poll();
      h.snapshots.enqueue(approved.copyWith(headSha: "head-2", state: PullRequestState.merged));
      await h.poll();
      await h.poll();

      expect(
        [for (final event in settled) event.outcome],
        [
          PullRequestSettlement.approved,
          PullRequestSettlement.approved,
          PullRequestSettlement.merged,
        ],
      );
    });

    test("emits the same head's approval again after it was withdrawn", () async {
      final settled = <PullRequestSettled>[];
      h.service.settled.listen(settled.add);
      await h.watch(sessionId: "s1");

      for (final snapshot in [approved, emptySnapshot, approved]) {
        h.snapshots.enqueue(snapshot);
        await h.poll();
      }

      expect(
        [for (final event in settled) event.outcome],
        [
          PullRequestSettlement.approved,
          PullRequestSettlement.approved,
        ],
      );
    });

    test("emits a close, and an open PR without an approval emits nothing", () async {
      final settled = <PullRequestSettled>[];
      h.service.settled.listen(settled.add);
      await h.watch(sessionId: "s1");
      h.snapshots.enqueue(_withComment);
      await h.poll();
      expect(settled, isEmpty);

      h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.closed));
      await h.poll();

      expect([for (final event in settled) event.outcome], [PullRequestSettlement.closed]);
    });

    test("the watch state follows the sessions' watches: none, open, approved, then merged", () async {
      expect(await stateIn(sessionIds: {"s1"}), PullRequestWatchState.none);
      await h.watch(sessionId: "s1");
      expect(await stateIn(sessionIds: {"s1", "s2"}), PullRequestWatchState.open);
      expect(await stateIn(sessionIds: {"s2"}), PullRequestWatchState.none, reason: "s2 does not watch it");

      h.snapshots.enqueue(approved);
      await h.poll();
      expect(await stateIn(sessionIds: {"s1"}), PullRequestWatchState.approved);

      h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.merged));
      await h.poll();
      expect((await h.service.statusOf(sessionId: "s1")).watches, isEmpty, reason: "the merge report was sent");
      expect(await stateIn(sessionIds: {"s1"}), PullRequestWatchState.merged, reason: "the merged watch stays stored");
      expect(await stateIn(sessionIds: {"s2"}), PullRequestWatchState.none);
    });

    test("a closed PR reads as closed until its last report ends the watch", () async {
      await h.watch(sessionId: "s1");
      h.host.hold = true;
      h.snapshots.enqueue(emptySnapshot.copyWith(state: PullRequestState.closed));
      await h.poll();

      expect(await stateIn(sessionIds: {"s1"}), PullRequestWatchState.closed);
    });
  });
}
