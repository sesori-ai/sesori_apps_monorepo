import "package:sesori_shared/sesori_shared.dart" show PullRequestWatchNeed, PullRequestWatchStatus;
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_snapshot.dart";
import "package:test/test.dart";

import "../support/pull_request_builders.dart";

const _prefixedReply = "a prefixed reply from the local GitHub account or a configured reply login";

void main() {
  test("a watched PR needs the user for every current reason, and is otherwise ready or waiting", () {
    final ready = emptySnapshot.copyWith(labels: ["agent-ready"]);
    expect(readiness.watchStatus(snapshot: emptySnapshot, autoMerge: false), const PullRequestWatchStatus.waiting());
    expect(readiness.watchStatus(snapshot: ready, autoMerge: true), const PullRequestWatchStatus.ready());
    expect(
      readiness.watchStatus(
        snapshot: ready.copyWith(
          checks: [check(name: "lint", outcome: PullRequestCheckOutcome.failure)],
          mergeable: PullRequestMergeable.conflicting,
          issueComments: [comment(id: "c1", author: "reviewer", at: "2026-11-25T12:00:00Z")],
        ),
        autoMerge: false,
      ),
      const PullRequestWatchStatus.needsYou(
        reasons: [
          PullRequestWatchNeed.ciFailing,
          PullRequestWatchNeed.conflict,
          PullRequestWatchNeed.readyWithoutAutoMerge,
        ],
      ),
      reason: "CI and conflict win over ready; the label accepts the feedback seen so far",
    );
    expect(
      readiness.watchStatus(
        snapshot: emptySnapshot.copyWith(
          checks: [check(name: "build", outcome: PullRequestCheckOutcome.pending)],
        ),
        autoMerge: false,
      ),
      const PullRequestWatchStatus.waiting(),
      reason: "running CI is not a failure",
    );
  });

  test("a ready label accepts an unanswered bot comment, which without the label still needs a reply", () {
    final unanswered = emptySnapshot.copyWith(
      issueComments: [
        agentReply(id: "reply", at: "2026-11-25T12:00:00Z"),
        comment(id: "codex-summary", author: "chatgpt-codex-connector[bot]", at: "2026-11-25T12:05:00Z"),
      ],
    );
    final labelled = unanswered.copyWith(labels: ["agent-ready"]);

    expect(
      readiness.watchStatus(snapshot: labelled, autoMerge: false),
      const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]),
    );
    expect(readiness.watchStatus(snapshot: labelled, autoMerge: true), const PullRequestWatchStatus.ready());
    expect(
      readiness.watchStatus(snapshot: unanswered, autoMerge: true),
      const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.newReviewComments]),
    );
  });

  test("ready-label matching follows GitHub's case-insensitive label identity", () {
    expect(readiness.hasReadyLabel(snapshot: emptySnapshot.copyWith(labels: ["Agent-Ready"])), isTrue);
  });

  test("automatic readiness accepts deliberately unresolved threads after a prefixed local reply", () {
    final result = readiness.assess(
      snapshot: emptySnapshot.copyWith(
        checks: [check(name: "tests", outcome: PullRequestCheckOutcome.success)],
        reviews: [
          PullRequestReview(
            login: "reviewer",
            state: PullRequestReviewState.changesRequested,
            submittedAt: DateTime.parse("2026-08-03T11:00:00Z"),
          ),
        ],
        reviewSummaries: [comment(id: "review-summary", author: "reviewer", at: "2026-08-03T11:02:00Z")],
        pendingReviewers: ["another-reviewer"],
        reviewThreads: [
          thread(
            id: "thread-1",
            isResolved: false,
            comments: [
              comment(id: "thread-1-comment-1", author: "reviewer", at: "2026-08-03T11:00:00Z"),
              agentReply(id: "thread-1-comment-2", at: "2026-08-03T11:05:00Z"),
            ],
          ),
        ],
        issueCommentsTotal: 1,
        issueComments: [
          comment(id: "issue-feedback", author: "reviewer", at: "2026-08-03T11:01:00Z"),
          agentReply(id: "issue-reply", at: "2026-08-03T11:06:00Z"),
        ],
      ),
    );

    expect(result.eligible, isTrue);
    expect(result.blockers, isEmpty);
  });

  test("automatic readiness conservatively blocks mixed same-second cross-channel feedback", () {
    const sameTime = "2026-08-03T11:00:00Z";
    final mixed = readiness.assess(
      snapshot: emptySnapshot.copyWith(
        issueComments: [agentReply(id: "issue-reply", at: sameTime)],
        reviewSummaries: [comment(id: "review-feedback", author: "reviewer", at: sameTime)],
      ),
    );
    final emptyThread = readiness.assess(
      snapshot: emptySnapshot.copyWith(
        reviewThreads: [thread(id: "empty-thread", isResolved: false, comments: const [])],
      ),
    );
    final acknowledged = readiness.assess(
      snapshot: emptySnapshot.copyWith(
        issueComments: [agentReply(id: "issue-reply", at: sameTime)],
        reviewSummaries: [agentReply(id: "review-reply", at: sameTime)],
      ),
    );

    expect(mixed.eligible, isFalse);
    expect(mixed.awaitingUnthreadedReply, isTrue);
    expect(emptyThread.eligible, isFalse);
    expect(emptyThread.awaitingThreadReplies, 1);
    expect(acknowledged.eligible, isTrue);
  });

  test("blockers name every reason in order", () {
    final result = readiness.assess(
      snapshot: emptySnapshot.copyWith(
        state: PullRequestState.closed,
        mergeable: PullRequestMergeable.conflicting,
        checks: [check(name: "tests", outcome: PullRequestCheckOutcome.pending)],
        reviewThreads: [
          for (final id in ["thread-1", "thread-2"])
            thread(
              id: id,
              isResolved: false,
              comments: [comment(id: "$id-comment-1", author: "reviewer", at: "2026-08-03T11:00:00Z")],
            ),
        ],
        issueComments: [comment(id: "issue-feedback", author: "reviewer", at: "2026-08-03T11:00:00Z")],
      ),
    );

    expect(result.blockers, [
      "PR is closed",
      "CI is running",
      "the PR has a merge conflict",
      "2 review threads await $_prefixedReply",
      "issue or review-summary feedback awaits $_prefixedReply",
    ]);
    expect(
      readiness
          .assess(
            snapshot: emptySnapshot.copyWith(
              mergeable: PullRequestMergeable.unknown,
              checks: [check(name: "tests", outcome: PullRequestCheckOutcome.failure)],
            ),
          )
          .blockers,
      ["CI is failing", "mergeability is still unknown"],
    );
  });

  test("deleting the latest prefixed reply is an acknowledgement regression", () {
    final feedback = comment(id: "thread-1-comment-1", author: "reviewer", at: "2026-08-03T11:00:00Z");
    final reply = agentReply(id: "thread-1-comment-2", at: "2026-08-03T11:05:00Z");
    final initial = emptySnapshot.copyWith(
      labels: ["agent-ready"],
      reviewThreads: [
        thread(id: "thread-1", isResolved: false, comments: [feedback, reply]),
      ],
    );
    final changed = initial.copyWith(
      reviewThreads: [
        thread(id: "thread-1", isResolved: false, comments: [feedback]),
      ],
    );
    final edited = initial.copyWith(
      reviewThreads: [
        thread(
          id: "thread-1",
          isResolved: false,
          comments: [
            feedback,
            reply.copyWith(origin: PullRequestCommentOrigin.local),
          ],
        ),
      ],
    );
    final agentOnly = emptySnapshot.copyWith(
      reviewThreads: [
        thread(id: "thread-2", isResolved: false, comments: [reply]),
      ],
    );
    final emptied = emptySnapshot.copyWith(
      reviewThreads: [thread(id: "thread-2", isResolved: false, comments: const [])],
    );

    expect(readiness.hasAcknowledgementRegression(previous: initial, next: edited), isTrue);
    expect(readiness.hasAcknowledgementRegression(previous: agentOnly, next: emptied), isTrue);
    expect(readiness.hasAcknowledgementRegression(previous: emptySnapshot, next: emptied), isTrue);
    expect(
      readiness.hasReadinessInvalidation(
        previous: initial,
        next: changed,
        lastDefiniteMergeable: PullRequestMergeable.mergeable,
      ),
      isTrue,
    );
    expect(readiness.assess(snapshot: changed).blockers, [
      "1 review thread awaits $_prefixedReply",
    ]);
  });

  test("an unthreaded channel regresses only when it was acknowledged", () {
    final replied = emptySnapshot.copyWith(
      issueComments: [
        comment(id: "issue-feedback", author: "reviewer", at: "2026-08-03T11:00:00Z"),
        agentReply(id: "issue-reply", at: "2026-08-03T11:05:00Z"),
      ],
    );
    final followUp = replied.copyWith(
      issueComments: [
        ...replied.issueComments,
        comment(id: "issue-follow-up", author: "reviewer", at: "2026-08-03T11:10:00Z"),
      ],
    );
    final unanswered = emptySnapshot.copyWith(
      issueComments: [comment(id: "issue-feedback", author: "reviewer", at: "2026-08-03T11:00:00Z")],
    );

    expect(readiness.hasAcknowledgementRegression(previous: replied, next: followUp), isTrue);
    expect(readiness.hasAcknowledgementRegression(previous: unanswered, next: followUp), isFalse);
    expect(readiness.hasAcknowledgementRegression(previous: replied, next: emptySnapshot), isFalse);
  });

  test("new bot feedback on an existing acknowledged thread withdraws readiness", () {
    final acknowledged = [
      comment(id: "thread-1-comment-1", author: "reviewer", at: "2026-08-03T11:00:00Z"),
      agentReply(id: "thread-1-comment-2", at: "2026-08-03T11:05:00Z"),
    ];
    final initial = emptySnapshot.copyWith(
      labels: ["agent-ready"],
      reviewThreads: [thread(id: "thread-1", isResolved: false, comments: acknowledged)],
    );
    final changed = initial.copyWith(
      reviewThreads: [
        thread(
          id: "thread-1",
          isResolved: false,
          comments: [
            ...acknowledged,
            comment(id: "thread-1-comment-3", author: "review-bot", at: "2026-08-03T12:01:00Z").copyWith(isBot: true),
          ],
        ),
      ],
    );

    expect(
      readiness.hasReadinessInvalidation(
        previous: initial,
        next: changed,
        lastDefiniteMergeable: PullRequestMergeable.mergeable,
      ),
      isTrue,
    );
  });

  test("new review-summary feedback withdraws readiness even when its review is approving", () {
    final initial = emptySnapshot.copyWith(labels: ["agent-ready"]);
    final changed = initial.copyWith(
      reviews: [
        PullRequestReview(
          login: "review-bot",
          state: PullRequestReviewState.approved,
          submittedAt: DateTime.parse("2026-08-03T12:01:00Z"),
        ),
      ],
      reviewSummaries: [
        comment(id: "review-summary", author: "review-bot", at: "2026-08-03T12:01:00Z").copyWith(isBot: true),
      ],
    );

    expect(
      readiness.hasReadinessInvalidation(
        previous: initial,
        next: changed,
        lastDefiniteMergeable: PullRequestMergeable.mergeable,
      ),
      isTrue,
    );
  });

  test("a new CI-less head withdraws readiness", () {
    final initial = emptySnapshot.copyWith(labels: ["agent-ready"]);
    final pushed = initial.copyWith(headSha: "head-2");

    expect(
      readiness.hasReadinessInvalidation(
        previous: initial,
        next: pushed,
        lastDefiniteMergeable: PullRequestMergeable.mergeable,
      ),
      isTrue,
    );
  });

  test("a required approval newly missing withdraws readiness; one still missing or arriving does not", () {
    final ready = emptySnapshot.copyWith(labels: ["agent-ready"]);
    bool withdraws({required List<String> before, required List<String> after}) => readiness.hasReadinessInvalidation(
      previous: ready.copyWith(awaitingApprovalFrom: before),
      next: ready.copyWith(awaitingApprovalFrom: after),
      lastDefiniteMergeable: PullRequestMergeable.mergeable,
    );

    expect(
      withdraws(before: [], after: ["sesori-bot[bot]"]),
      isTrue,
      reason: "the required reviewers grew",
    );
    expect(withdraws(before: ["sesori-bot[bot]"], after: ["sesori-bot[bot]"]), isFalse);
    expect(withdraws(before: ["sesori-bot[bot]"], after: []), isFalse);
  });

  test("resolution, transient UNKNOWN, merge and close do not withdraw readiness", () {
    final comments = [
      comment(id: "thread-1-comment-1", author: "reviewer", at: "2026-08-03T11:00:00Z"),
      agentReply(id: "thread-1-comment-2", at: "2026-08-03T11:05:00Z"),
    ];
    final initial = emptySnapshot.copyWith(
      labels: ["agent-ready"],
      reviewThreads: [thread(id: "thread-1", isResolved: false, comments: comments)],
    );
    final resolved = initial.copyWith(
      reviewThreads: [thread(id: "thread-1", isResolved: true, comments: comments)],
    );

    for (final next in [
      resolved,
      initial.copyWith(mergeable: PullRequestMergeable.unknown),
      initial.copyWith(state: PullRequestState.merged, headSha: "head-2"),
      initial.copyWith(state: PullRequestState.closed),
    ]) {
      expect(
        readiness.hasReadinessInvalidation(
          previous: initial,
          next: next,
          lastDefiniteMergeable: PullRequestMergeable.mergeable,
        ),
        isFalse,
      );
    }
  });

  test("CI leaving readiness, a new failure or a new conflict withdraws readiness", () {
    final passing = emptySnapshot.copyWith(
      checks: [check(name: "tests", outcome: PullRequestCheckOutcome.success)],
    );
    final rerunning = passing.copyWith(
      checks: [check(name: "tests", outcome: PullRequestCheckOutcome.pending)],
    );
    final failing = emptySnapshot.copyWith(
      checks: [
        check(name: "lint", outcome: PullRequestCheckOutcome.failure),
        check(name: "tests", outcome: PullRequestCheckOutcome.pending),
      ],
    );
    final failingMore = failing.copyWith(
      checks: [
        check(name: "lint", outcome: PullRequestCheckOutcome.failure),
        check(name: "tests", outcome: PullRequestCheckOutcome.failure),
      ],
    );

    bool invalidates({required PullRequestSnapshot previous, required PullRequestSnapshot next}) =>
        readiness.hasReadinessInvalidation(
          previous: previous,
          next: next,
          lastDefiniteMergeable: PullRequestMergeable.mergeable,
        );

    expect(invalidates(previous: passing, next: rerunning), isTrue);
    expect(invalidates(previous: failing, next: failingMore), isTrue);
    expect(invalidates(previous: failing, next: failing), isFalse);
    expect(
      invalidates(
        previous: emptySnapshot,
        next: emptySnapshot.copyWith(mergeable: PullRequestMergeable.conflicting),
      ),
      isTrue,
    );
  });

  group("Codex", () {
    final committedAt = DateTime.utc(2026, 11, 20, 11, 40);

    /// emptySnapshot (head-1, polled at 12:00 UTC) with Codex last seen at
    /// [lastActivityAt], having finished [completedSha].
    PullRequestSnapshot withCodex({required String? completedSha, required DateTime lastActivityAt}) =>
        emptySnapshot.copyWith(
          codexReview: PullRequestCodexReview(
            completedSha: completedSha,
            failedSha: null,
            lastActivityAt: lastActivityAt,
            headCommittedAt: committedAt,
          ),
        );

    test("a PR Codex is not active on is never held", () {
      expect(readiness.codexBlocker(snapshot: emptySnapshot, at: emptySnapshot.polledAt), isNull);
      expect(readiness.assess(snapshot: emptySnapshot).eligible, isTrue);
    });

    test("Codex on an older head holds until the head's 30-minute review window ends", () {
      final snapshot = withCodex(completedSha: "head-0", lastActivityAt: DateTime.utc(2026, 11, 20, 11, 30));

      expect(readiness.assess(snapshot: snapshot).blockers, [
        "waiting for Codex to finish reviewing head-1 (lifts at 12:10 UTC if it hangs)",
      ]);
      expect(readiness.codexBlocker(snapshot: snapshot, at: DateTime.utc(2026, 11, 20, 12, 10)), isNull);
    });

    test("a still-running review shows the head's short sha", () {
      final snapshot = withCodex(
        completedSha: null,
        lastActivityAt: committedAt,
      ).copyWith(headSha: "f2640fa1b0c509e6658f7d5955790aa5cba0d4e0");

      expect(
        readiness.codexBlocker(snapshot: snapshot, at: snapshot.polledAt),
        "waiting for Codex to finish reviewing f2640fa (lifts at 12:10 UTC if it hangs)",
      );
    });

    /// emptySnapshot with Codex's latest review failed on [failedSha] at 11:59.
    PullRequestSnapshot withFailedCodex({required String failedSha}) => emptySnapshot.copyWith(
      codexReview: PullRequestCodexReview(
        completedSha: null,
        failedSha: failedSha,
        lastActivityAt: DateTime.utc(2026, 11, 20, 11, 59),
        headCommittedAt: committedAt,
      ),
    );

    test("a review that failed on the head holds nothing, with no quiet window", () {
      expect(readiness.assess(snapshot: withFailedCodex(failedSha: "head-1")).eligible, isTrue);
    });

    test("a review that failed on an older head holds until the head's window ends", () {
      final snapshot = withFailedCodex(failedSha: "head-0");

      expect(readiness.assess(snapshot: snapshot).blockers, [
        "waiting for Codex to finish reviewing head-1 (lifts at 12:10 UTC if it hangs)",
      ]);
    });

    test("a finished review of the head holds for 3 minutes after Codex's last activity", () {
      final snapshot = withCodex(completedSha: "head-1", lastActivityAt: DateTime.utc(2026, 11, 20, 11, 58, 30));

      expect(readiness.assess(snapshot: snapshot).blockers, [
        "waiting 3 minutes after Codex's last comment (until 12:02 UTC)",
      ]);
      expect(readiness.codexBlocker(snapshot: snapshot, at: DateTime.utc(2026, 11, 20, 12, 1, 30)), isNull);
    });

    test("a finished, quiet review of the head passes", () {
      final snapshot = withCodex(completedSha: "head-1", lastActivityAt: DateTime.utc(2026, 11, 20, 11, 57));

      expect(readiness.assess(snapshot: snapshot).eligible, isTrue);
    });

    test("an unanswered Codex inline comment holds even after a finished, quiet review", () {
      final snapshot = withCodex(completedSha: "head-1", lastActivityAt: DateTime.utc(2026, 11, 20, 11, 50)).copyWith(
        reviewThreads: [
          thread(
            id: "t1",
            isResolved: false,
            comments: [
              comment(
                id: "c1",
                author: "chatgpt-codex-connector",
                at: "2026-11-20T11:50:00Z",
              ).copyWith(isBot: true),
            ],
          ),
        ],
      );

      expect(readiness.codexBlocker(snapshot: snapshot, at: snapshot.polledAt), isNull);
      expect(readiness.assess(snapshot: snapshot).awaitingThreadReplies, 1);
      expect(readiness.assess(snapshot: snapshot).eligible, isFalse);
    });
  });
}
