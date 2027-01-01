import "dart:convert";

import "package:sesori_tool_pr_monitor/src/api/gh_cli_api.dart";
import "package:sesori_tool_pr_monitor/src/models/gh_cli_exception.dart";
import "package:sesori_tool_pr_monitor/src/models/pull_request_target.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_ci_phase.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_snapshot.dart";
import "package:sesori_tool_pr_monitor/src/repositories/pull_request_snapshot_repository.dart";
import "package:test/test.dart";

import "../support/fake_command_executor.dart";
import "../support/fake_network_reachability.dart";
import "../support/pull_request_builders.dart" show activity, readiness;

const _target = PullRequestTarget(owner: "octo-org", repo: "widget", number: 42);

void main() {
  late FakeCommandExecutor executor;
  late PullRequestSnapshotRepository repository;

  setUp(() {
    executor = FakeCommandExecutor();
    repository = PullRequestSnapshotRepository(
      api: GhCliApi(commandExecutor: executor, network: FakeNetworkReachability()),
    );
  });

  void enqueueFullPoll() {
    executor
      ..enqueueFixture(name: "pull_request_first_page.json")
      ..enqueueFixture(name: "checks_page_2.json")
      ..enqueueFixture(name: "latest_reviews_page_2.json")
      ..enqueueFixture(name: "latest_opinionated_reviews_page_2.json")
      ..enqueueFixture(name: "review_threads_page_2.json")
      ..enqueueFixture(name: "labels_page_2.json");
  }

  Future<PullRequestSnapshot> fetch({
    List<String> requiredReviewers = const [],
    List<String> ignoredChecks = const [],
    PullRequestProbe? probe,
    Duration after = Duration.zero,
  }) => repository.fetchSnapshot(
    target: _target,
    selfLogin: "sesori-dev",
    replyLogins: const ["sesori-bot[bot]"],
    requiredReviewers: requiredReviewers,
    ignoredChecks: ignoredChecks,
    polledAt: DateTime.utc(2026, 11, 20, 13).add(after),
    probe: probe,
  );

  /// GitHub's probe answer for [_target].
  Future<PullRequestProbe?> probe({String updatedAt = "t1", String conclusion = "SUCCESS"}) async {
    executor.enqueueStdout(
      stdout: jsonEncode({
        "data": {
          "pr0": {
            "pullRequest": {
              "mergeable": "CONFLICTING",
              "commits": {
                "nodes": [
                  {
                    "commit": {
                      "committedDate": "2026-11-20T12:00:00Z",
                      "statusCheckRollup": {
                        "contexts": {
                          "pageInfo": {"hasNextPage": false, "endCursor": null},
                          "nodes": [
                            {
                              "__typename": "CheckRun",
                              "id": "c1",
                              "name": "build",
                              "status": "COMPLETED",
                              "conclusion": conclusion,
                            },
                          ],
                        },
                      },
                    },
                  },
                ],
              },
              "updatedAt": updatedAt,
            },
          },
        },
      }),
    );
    final probes = await repository.fetchProbes(targets: const [_target]);
    executor.invocations.clear();
    return probes[_target.registryKey];
  }

  group("a poll with a probe", () {
    test("reads a PR in full only when more than its checks and mergeability changed", () async {
      final first = await probe();
      enqueueFullPoll();
      final full = await fetch(probe: first);
      expect(full.mergeable, PullRequestMergeable.mergeable);

      final checksChanged = await probe(conclusion: "FAILURE");
      final reused = await fetch(probe: checksChanged, after: const Duration(minutes: 1));

      expect(executor.invocations, isEmpty);
      expect(
        {for (final check in reused.checks) check.name: check.outcome},
        {"build": PullRequestCheckOutcome.failure},
      );
      expect(reused.mergeable, PullRequestMergeable.conflicting);
      expect(reused.reviewThreads, full.reviewThreads);
      expect(reused.labels, full.labels);
      expect(reused.polledAt, DateTime.utc(2026, 11, 20, 13, 1));

      final commented = await probe(updatedAt: "t2");
      enqueueFullPoll();
      await fetch(probe: commented, after: const Duration(minutes: 2));
      expect(executor.invocations, hasLength(6));
    });

    test("applies changed settings to the kept read", () async {
      final unchanged = await probe();
      enqueueFullPoll();
      await fetch(probe: unchanged);
      executor.invocations.clear();

      final snapshot = await fetch(probe: unchanged, ignoredChecks: const ["build"]);

      expect(executor.invocations, isEmpty);
      expect(snapshot.checks, isEmpty);
    });

    test("still reads an unchanged PR in full every 30 minutes, without a probe, and once forgotten", () async {
      final unchanged = await probe();
      enqueueFullPoll();
      await fetch(probe: unchanged);
      executor.invocations.clear();

      enqueueFullPoll();
      await fetch(probe: unchanged, after: const Duration(minutes: 30));
      expect(executor.invocations, hasLength(6));

      enqueueFullPoll();
      await fetch(after: const Duration(minutes: 31));
      expect(executor.invocations, hasLength(12));

      repository.forget(target: _target);
      enqueueFullPoll();
      await fetch(probe: unchanged, after: const Duration(minutes: 32));
      expect(executor.invocations, hasLength(18));
    });
  });

  group("a full poll", () {
    test("follows every overflowing connection with its cursor", () async {
      enqueueFullPoll();

      await fetch();

      final pages = executor.invocations.skip(1).toList();
      expect(
        [for (final page in pages) page.field(field: "cursor")],
        [
          "checks-1",
          "reviews-1",
          "opinionated-1",
          "threads-1",
          "labels-1",
        ],
      );
      expect(pages.first.field(field: "head"), "0123456789abcdef0123456789abcdef01234567");
    });

    test("maps the pull request fields", () async {
      enqueueFullPoll();

      final snapshot = await fetch();

      expect(snapshot.title, "Add widget sizing");
      expect(snapshot.url, "https://github.com/octo-org/widget/pull/42");
      expect(snapshot.state, PullRequestState.open);
      expect(snapshot.mergeable, PullRequestMergeable.mergeable);
      expect(snapshot.headSha, "0123456789abcdef0123456789abcdef01234567");
      expect(snapshot.baseBranch, "main");
      expect(snapshot.defaultBranch, "main");
      expect(snapshot.labels, ["agent-ready", "Needs-Review"]);
      expect(snapshot.pendingReviewers, ["reviewer-a", "core-team", "review-bot"]);
    });

    test("maps CheckRun and StatusContext outcomes and drops unknown context kinds", () async {
      enqueueFullPoll();

      final snapshot = await fetch();

      expect(
        {for (final check in snapshot.checks) check.name: check.outcome},
        {
          "build": PullRequestCheckOutcome.success,
          "lint": PullRequestCheckOutcome.failure,
          "e2e": PullRequestCheckOutcome.pending,
          "ci/legacy": PullRequestCheckOutcome.pending,
          "deploy": PullRequestCheckOutcome.failure,
          "docs": PullRequestCheckOutcome.success,
          "bench": PullRequestCheckOutcome.success,
          "slow": PullRequestCheckOutcome.failure,
          "queued": PullRequestCheckOutcome.pending,
          "ci/expected": PullRequestCheckOutcome.pending,
          "coverage": PullRequestCheckOutcome.success,
          "security": PullRequestCheckOutcome.failure,
        },
      );
      expect(snapshot.checks.first.id, "CR_build");
      expect(
        snapshot.checks.firstWhere((check) => check.name == "ci/legacy").id,
        "status:ci/legacy:2026-11-20T10:00:00.000Z",
      );
    });

    test("counts head approvals from every page of the opinionated reviews", () async {
      enqueueFullPoll();

      final snapshot = await fetch(requiredReviewers: const ["reviewer-b", "reviewer-c", "review-bot[bot]"]);

      // review-bot's latest review is COMMENTED, but its approval on page 2 of
      // the opinionated reviews still counts; reviewer-c requested changes.
      expect(snapshot.awaitingApprovalFrom, ["reviewer-c"]);
    });

    test("leaves out ignored CheckRuns and StatusContexts, matching names case-insensitively", () async {
      enqueueFullPoll();

      final snapshot = await fetch(ignoredChecks: const ["Lint", "ci/legacy"]);

      final names = [for (final check in snapshot.checks) check.name];
      expect(names, isNot(contains("lint")));
      expect(names, isNot(contains("ci/legacy")));
      expect(names, contains("build"));
      expect(names, hasLength(10));
    });

    test("keeps submitted reviews with an author and picks the review summaries", () async {
      enqueueFullPoll();

      final snapshot = await fetch();

      expect(
        [for (final review in snapshot.reviews) (review.login, review.state)],
        [
          ("reviewer-b", PullRequestReviewState.approved),
          ("reviewer-c", PullRequestReviewState.changesRequested),
          ("review-bot", PullRequestReviewState.commented),
          ("reviewer-e", PullRequestReviewState.changesRequested),
        ],
      );
      // An empty changes-requested review counts; a blank body with inline
      // comments does not.
      expect([for (final summary in snapshot.reviewSummaries) summary.id], ["R_changes", "R_bot"]);
      final botSummary = snapshot.reviewSummaries.last;
      expect(botSummary.isBot, isTrue);
      expect(botSummary.createdAt, DateTime.utc(2026, 11, 20, 11, 10));
      expect(botSummary.reviewState, isNull);
    });

    test("maps review threads with the current or original line", () async {
      enqueueFullPoll();

      final snapshot = await fetch();

      final [first, second] = snapshot.reviewThreads;
      expect((first.id, first.isResolved, first.path, first.line), ("T_one", false, "lib/widget.dart", 10));
      expect((second.id, second.isResolved, second.path, second.line), ("T_two", true, "lib/sizing.dart", 7));
      expect(first.comments.first.reviewState, PullRequestReviewState.changesRequested);
      expect(second.comments.single.author, "ghost");
      expect(second.comments.single.origin, PullRequestCommentOrigin.other);
    });

    test("classifies local comments and agent replies case-insensitively", () async {
      enqueueFullPoll();

      final snapshot = await fetch();

      final threadReply = snapshot.reviewThreads.first.comments.last;
      expect(threadReply.origin, PullRequestCommentOrigin.agentReply);
      expect(
        {for (final comment in snapshot.issueComments) comment.id: comment.origin},
        {
          "IC_reviewer": PullRequestCommentOrigin.other,
          "IC_reply": PullRequestCommentOrigin.agentReply,
          "IC_unprefixed": PullRequestCommentOrigin.local,
          "IC_spoof": PullRequestCommentOrigin.other,
        },
      );
    });

    test("counts issue comments without the agent's replies", () async {
      enqueueFullPoll();

      final snapshot = await fetch();

      expect(snapshot.issueCommentsTotal, 4);
    });
  });

  test("a commit without CI has no checks and fetches no check pages", () async {
    executor.enqueueStdout(
      stdout: _pullRequestJson(statusCheckRollup: null, commentsTotal: 0, comments: const [], mergeable: "MERGEABLE"),
    );

    final snapshot = await fetch();

    expect(snapshot.checks, isEmpty);
    expect(executor.invocations, hasLength(1));
  });

  test("the issue-comment count never goes below zero", () async {
    executor.enqueueStdout(
      stdout: _pullRequestJson(
        statusCheckRollup: null,
        commentsTotal: 0,
        mergeable: "MERGEABLE",
        comments: [
          {
            "id": "IC",
            "author": {"login": "sesori-dev", "__typename": "User"},
            "body": "[Sesori reply] ok",
            "createdAt": "2026-11-20T12:00:00Z",
          },
        ],
      ),
    );

    expect((await fetch()).issueCommentsTotal, 0);
  });

  group("a cancelled CheckRun", () {
    Map<String, Object?> checkRun({required String id, required String status, required String? conclusion}) => {
      "__typename": "CheckRun",
      "id": id,
      "name": "lint-and-check",
      "status": status,
      "conclusion": conclusion,
    };

    Future<PullRequestSnapshot> fetchWithRuns({required List<Map<String, Object?>> runs}) {
      executor.enqueueStdout(
        stdout: _pullRequestJson(
          statusCheckRollup: {
            "contexts": {
              "pageInfo": {"hasNextPage": false, "endCursor": null},
              "nodes": runs,
            },
          },
          commentsTotal: 0,
          comments: const [],
          mergeable: "MERGEABLE",
        ),
      );
      return fetch();
    }

    final cancelled = checkRun(id: "CR_cancelled", status: "COMPLETED", conclusion: "CANCELLED");

    test("is left out when another run of the same check on the head passed", () async {
      final snapshot = await fetchWithRuns(
        runs: [
          cancelled,
          checkRun(id: "CR_passed", status: "COMPLETED", conclusion: "SUCCESS"),
        ],
      );

      expect(snapshot.checks, [
        const PullRequestCheck(id: "CR_passed", name: "lint-and-check", outcome: PullRequestCheckOutcome.success),
      ]);
      expect(activity.ciPhase(snapshot: snapshot), PullRequestCiPhase.concluded);
    });

    test("is left out when another run of the same check is still running, so CI is pending", () async {
      final snapshot = await fetchWithRuns(
        runs: [
          cancelled,
          checkRun(id: "CR_running", status: "IN_PROGRESS", conclusion: null),
        ],
      );

      expect([for (final check in snapshot.checks) check.outcome], [PullRequestCheckOutcome.pending]);
      expect(activity.ciPhase(snapshot: snapshot), PullRequestCiPhase.running);
    });

    test("alone still fails the check", () async {
      final snapshot = await fetchWithRuns(runs: [cancelled]);

      expect(snapshot.checks, [
        const PullRequestCheck(id: "CR_cancelled", name: "lint-and-check", outcome: PullRequestCheckOutcome.failure),
      ]);
    });

    test("next to a failed run of the same check still leaves it failing", () async {
      final snapshot = await fetchWithRuns(
        runs: [
          cancelled,
          checkRun(id: "CR_failed", status: "COMPLETED", conclusion: "FAILURE"),
        ],
      );

      expect([for (final check in snapshot.checks) check.outcome], [PullRequestCheckOutcome.failure]);
    });
  });

  test("mergeable state UNKNOWN maps to unknown", () async {
    executor.enqueueStdout(
      stdout: _pullRequestJson(statusCheckRollup: null, commentsTotal: 0, comments: const [], mergeable: "UNKNOWN"),
    );

    expect((await fetch()).mergeable, PullRequestMergeable.unknown);
  });

  group("Codex's review state", () {
    const codex = {"login": "chatgpt-codex-connector", "__typename": "Bot"};

    /// Codex's review-summary comment, created at 11:00 and edited at
    /// [editedAt], holding [state] as its embedded JSON.
    Map<String, Object?> summary({required String state, required String? editedAt}) => {
      "id": "IC_codex",
      "author": codex,
      "body":
          "<!-- codex-pull-request-review-summary -->\n<!-- codex-review-state:v1 $state -->\n"
          "<details><summary>Codex Review Summary</summary></details>",
      "createdAt": "2026-11-20T11:00:00Z",
      "lastEditedAt": editedAt,
    };
    String codeReview({required String status}) =>
        '{"code_review":{"commit_sha":"abc","has_any_findings":true,"has_unresolved_findings":true,'
        '"status":"$status"},"security_review":{"commit_sha":"abc","status":"completed"}}';

    Future<PullRequestCodexReview?> fetchWith({
      required List<Map<String, Object?>> comments,
      List<Map<String, Object?>> threads = const [],
      List<Map<String, Object?>> reviews = const [],
    }) async {
      executor.enqueueStdout(
        stdout: _pullRequestJson(
          statusCheckRollup: null,
          commentsTotal: comments.length,
          comments: comments,
          mergeable: "MERGEABLE",
          threads: threads,
          reviews: reviews,
        ),
      );
      return (await fetch()).codexReview;
    }

    test("is null when Codex posted no review summary", () async {
      expect(await fetchWith(comments: const []), isNull);
    });

    test("reads the finished commit and Codex's latest edit, review or inline comment", () async {
      final review = await fetchWith(
        comments: [
          summary(
            state: codeReview(status: "completed"),
            editedAt: "2026-11-20T11:30:00Z",
          ),
        ],
        reviews: [
          {
            "id": "R_codex",
            "author": codex,
            "state": "COMMENTED",
            "submittedAt": "2026-11-20T11:44:00Z",
            "body": "Codex Review",
            "comments": {"totalCount": 1},
            "commit": {"oid": "abc"},
          },
        ],
        threads: [
          {
            "id": "T",
            "isResolved": false,
            "path": "lib/a.dart",
            "line": 1,
            "originalLine": 1,
            "comments": {
              "nodes": [
                {
                  "id": "TC_codex",
                  "author": codex,
                  "body": "P1: this breaks.",
                  "createdAt": "2026-11-20T11:45:00Z",
                  "pullRequestReview": {"state": "COMMENTED"},
                },
              ],
            },
          },
        ],
      );

      expect(
        review,
        PullRequestCodexReview(
          completedSha: "abc",
          failedSha: null,
          lastActivityAt: DateTime.utc(2026, 11, 20, 11, 45),
          headCommittedAt: DateTime.utc(2026, 11, 20, 9, 55),
        ),
      );
    });

    test("an unfinished review, an unknown status or malformed JSON finished no commit", () async {
      for (final state in [codeReview(status: "running"), codeReview(status: "something-new"), "{not json"]) {
        final review = await fetchWith(comments: [summary(state: state, editedAt: null)]);
        expect(review?.completedSha, isNull, reason: state);
        expect(review?.failedSha, isNull, reason: state);
        expect(review?.lastActivityAt, DateTime.utc(2026, 11, 20, 11), reason: "unedited, so its creation counts");
      }
    });

    test("a failed review names the commit it failed on", () async {
      final review = await fetchWith(
        comments: [summary(state: codeReview(status: "failed"), editedAt: null)],
      );

      expect(review?.completedSha, isNull);
      expect(review?.failedSha, "abc");
    });
  });

  group("a reply login's replies", () {
    Map<String, Object?> node({
      required String id,
      required String login,
      required String type,
      required String body,
    }) => {
      "id": id,
      "author": {"login": login, "__typename": type},
      "body": body,
      "createdAt": "2026-11-20T12:00:00Z",
    };
    const feedbackAt = "2026-11-20T11:00:00Z";

    /// Fetches a PR whose thread, issue comment and review summary each got
    /// [reply] after their feedback, and assesses it.
    Future<(int, bool)> assessAfter({required Map<String, Object?> reply}) async {
      executor.enqueueStdout(
        stdout: _pullRequestJson(
          statusCheckRollup: null,
          commentsTotal: 2,
          mergeable: "MERGEABLE",
          comments: [
            {...node(id: "IC_feedback", login: "reviewer", type: "User", body: "Rename it."), "createdAt": feedbackAt},
            {...reply, "id": "IC_reply"},
          ],
          threads: [
            {
              "id": "T",
              "isResolved": false,
              "path": "lib/a.dart",
              "line": 1,
              "originalLine": 1,
              "comments": {
                "nodes": [
                  {
                    ...node(id: "TC_feedback", login: "sesori-bot", type: "Bot", body: "Rename it."),
                    "createdAt": feedbackAt,
                  },
                  {...reply, "id": "TC_reply"},
                ],
              },
            },
          ],
        ),
      );
      final assessment = readiness.assess(snapshot: await fetch());
      return (assessment.awaitingThreadReplies, assessment.awaitingUnthreadedReply);
    }

    test("a marked reply from the bot clears threads and unthreaded feedback, in both login forms", () async {
      for (final (login, type) in [("sesori-bot", "Bot"), ("sesori-bot[bot]", "Bot"), ("Sesori-Bot", "Bot")]) {
        for (final body in ["<!-- sesori-reply -->\nRenamed.", "[Sesori reply] Renamed."]) {
          expect(
            await assessAfter(
              reply: node(id: "", login: login, type: type, body: body),
            ),
            (0, false),
            reason: "$login: $body",
          );
        }
      }
    });

    test("an unmarked bot review comment is feedback, not a reply", () async {
      for (final body in ["Looks wrong.", "Looks wrong.\n<!-- sesori-reply -->"]) {
        expect(
          await assessAfter(
            reply: node(id: "", login: "sesori-bot", type: "Bot", body: body),
          ),
          (1, true),
          reason: body,
        );
      }
    });

    test("a marked reply from an unknown login is not an answer", () async {
      expect(
        await assessAfter(
          reply: node(id: "", login: "other-bot", type: "Bot", body: "[Sesori reply] Renamed."),
        ),
        (1, true),
      );
      expect(
        await assessAfter(
          reply: node(id: "", login: "sesori-bot", type: "User", body: "[Sesori reply] Renamed."),
        ),
        (1, true),
        reason: "a user named like the app's GraphQL login is someone else",
      );
    });

    test("a review summary is answered by the bot's marked issue comment and not by its review", () async {
      Future<bool> summaryAwaits({required String replyBody}) async {
        executor.enqueueStdout(
          stdout: _pullRequestJson(
            statusCheckRollup: null,
            commentsTotal: 1,
            mergeable: "MERGEABLE",
            comments: [node(id: "IC_reply", login: "sesori-bot", type: "Bot", body: replyBody)],
            reviews: [
              {
                "id": "R",
                "author": {"login": "reviewer", "__typename": "User"},
                "state": "CHANGES_REQUESTED",
                "submittedAt": feedbackAt,
                "body": "Please split this.",
                "comments": {"totalCount": 0},
              },
            ],
          ),
        );
        return readiness.assess(snapshot: await fetch()).awaitingUnthreadedReply;
      }

      expect(await summaryAwaits(replyBody: "[Sesori reply] Split."), isFalse);
      expect(await summaryAwaits(replyBody: "Split."), isTrue);
    });

    test("every text a person writes in a review counts, also the PR author's own", () async {
      Map<String, Object?> review({
        required String id,
        required String login,
        required String kind,
        required String body,
        required String state,
      }) => {
        "id": id,
        "author": {"login": login, "__typename": kind},
        "state": state,
        "submittedAt": feedbackAt,
        "body": body,
        "comments": {"totalCount": 0},
        "commit": {"oid": "abc"},
      };
      final approval = review(id: "R_approval", login: "alice", kind: "User", body: "", state: "APPROVED");
      final newerBot = review(id: "R_bot_2", login: "review-bot", kind: "Bot", body: "Fine.", state: "COMMENTED");
      executor.enqueueStdout(
        stdout: _pullRequestJson(
          statusCheckRollup: null,
          commentsTotal: 0,
          mergeable: "MERGEABLE",
          comments: const [],
          // GitHub leaves the PR author out here and keeps one review per reviewer.
          reviews: [approval, newerBot],
          allReviews: [
            review(id: "R_own", login: "sesori-dev", kind: "User", body: "Not yet.", state: "COMMENTED"),
            review(
              id: "R_agent",
              login: "sesori-dev",
              kind: "User",
              body: "[Sesori reply] Done.",
              state: "COMMENTED",
            ),
            review(id: "R_alice", login: "alice", kind: "User", body: "Rename it.", state: "CHANGES_REQUESTED"),
            review(id: "R_bot_1", login: "review-bot", kind: "Bot", body: "Broken.", state: "COMMENTED"),
            review(id: "R_reply", login: "sesori-dev", kind: "User", body: "", state: "COMMENTED"),
            approval,
            newerBot,
          ],
        ),
      );

      final snapshot = await fetch();

      expect(
        {for (final summary in snapshot.reviewSummaries) summary.id: summary.origin},
        {
          "R_bot_2": PullRequestCommentOrigin.other,
          "R_own": PullRequestCommentOrigin.local,
          "R_agent": PullRequestCommentOrigin.agentReply,
          "R_alice": PullRequestCommentOrigin.other,
        },
      );
      expect([for (final review in snapshot.reviews) review.login], ["alice", "review-bot"]);
      expect(readiness.assess(snapshot: snapshot).awaitingUnthreadedReply, isTrue);
    });

    test("readiness waits for each required reviewer's approval of the head commit", () async {
      Future<List<String>> blockers({
        required List<String> requiredReviewers,
        required List<Map<String, Object?>> opinionatedReviews,
        List<Map<String, Object?>> reviews = const [],
      }) async {
        executor.enqueueStdout(
          stdout: _pullRequestJson(
            statusCheckRollup: null,
            commentsTotal: 0,
            mergeable: "MERGEABLE",
            comments: const [],
            reviews: reviews,
            opinionatedReviews: opinionatedReviews,
          ),
        );
        return readiness.assess(snapshot: await fetch(requiredReviewers: requiredReviewers)).blockers;
      }

      Map<String, Object?> botReview({required String state, required String commit}) => {
        "id": "R_$commit",
        "author": {"login": "sesori-bot", "__typename": "Bot"},
        "state": state,
        "submittedAt": feedbackAt,
        "body": "",
        "comments": {"totalCount": 0},
        "commit": {"oid": commit},
      };
      const bot = ["sesori-bot[bot]"];
      const waiting = ["waiting for sesori-bot[bot] approval"];

      expect(
        await blockers(requiredReviewers: bot, opinionatedReviews: []),
        waiting,
        reason: "no review yet",
      );
      expect(
        await blockers(
          requiredReviewers: bot,
          opinionatedReviews: [botReview(state: "APPROVED", commit: "older")],
        ),
        waiting,
        reason: "an approval of an older head does not count",
      );
      for (final state in ["CHANGES_REQUESTED", "DISMISSED"]) {
        expect(
          await blockers(
            requiredReviewers: bot,
            opinionatedReviews: [botReview(state: state, commit: "abc")],
          ),
          waiting,
          reason: "only an approval counts, not $state",
        );
      }
      expect(
        await blockers(
          requiredReviewers: bot,
          opinionatedReviews: [botReview(state: "APPROVED", commit: "abc")],
        ),
        isEmpty,
      );
      expect(
        await blockers(
          requiredReviewers: bot,
          reviews: [botReview(state: "COMMENTED", commit: "abc")],
          opinionatedReviews: [botReview(state: "APPROVED", commit: "abc")],
        ),
        isEmpty,
        reason: "a comment after the approval does not hide it",
      );
      expect(
        await blockers(requiredReviewers: const [], opinionatedReviews: []),
        isEmpty,
        reason: "an empty list waits for none",
      );
    });

    test("the head counts as approved once it has an approval and no required reviewer is awaited", () async {
      Future<bool> headApproved({
        required List<String> requiredReviewers,
        required List<Map<String, Object?>> opinionatedReviews,
      }) async {
        executor.enqueueStdout(
          stdout: _pullRequestJson(
            statusCheckRollup: null,
            commentsTotal: 0,
            mergeable: "MERGEABLE",
            comments: const [],
            reviews: const [],
            opinionatedReviews: opinionatedReviews,
          ),
        );
        return (await fetch(requiredReviewers: requiredReviewers)).headApproved;
      }

      Map<String, Object?> approval({required String login, required String commit}) => {
        "id": "R_${login}_$commit",
        "author": {"login": login, "__typename": "User"},
        "state": "APPROVED",
        "submittedAt": feedbackAt,
        "body": "",
        "comments": {"totalCount": 0},
        "commit": {"oid": commit},
      };

      expect(await headApproved(requiredReviewers: const [], opinionatedReviews: []), isFalse);
      expect(
        await headApproved(
          requiredReviewers: const [],
          opinionatedReviews: [approval(login: "dev", commit: "older")],
        ),
        isFalse,
        reason: "an approval of an older head does not count",
      );
      expect(
        await headApproved(
          requiredReviewers: const [],
          opinionatedReviews: [approval(login: "dev", commit: "abc")],
        ),
        isTrue,
      );
      expect(
        await headApproved(
          requiredReviewers: const ["lead"],
          opinionatedReviews: [approval(login: "dev", commit: "abc")],
        ),
        isFalse,
        reason: "a required reviewer is still awaited",
      );
      expect(
        await headApproved(
          requiredReviewers: const ["lead"],
          opinionatedReviews: [approval(login: "lead", commit: "abc")],
        ),
        isTrue,
      );
    });

    group("across polls", () {
      final feedback = node(id: "feedback", login: "reviewer", type: "User", body: "Rename it.");
      final botReply = node(id: "reply", login: "sesori-bot", type: "Bot", body: "[Sesori reply] Renamed.");

      Map<String, Object?> at({required Map<String, Object?> comment, required String createdAt}) => {
        ...comment,
        "createdAt": createdAt,
      };

      /// Fetches a PR where one review thread and the issue comments both
      /// hold [comments], in order.
      Future<PullRequestSnapshot> fetchWith({required List<Map<String, Object?>> comments}) {
        executor.enqueueStdout(
          stdout: _pullRequestJson(
            statusCheckRollup: null,
            commentsTotal: comments.length,
            mergeable: "MERGEABLE",
            comments: [
              for (final comment in comments) {...comment, "id": "IC_${comment["id"]}"},
            ],
            threads: [
              {
                "id": "T",
                "isResolved": false,
                "path": "lib/a.dart",
                "line": 1,
                "originalLine": 1,
                "comments": {
                  "nodes": [
                    for (final comment in comments) {...comment, "id": "TC_${comment["id"]}"},
                  ],
                },
              },
            ],
          ),
        );
        return fetch();
      }

      bool invalidates({required PullRequestSnapshot previous, required PullRequestSnapshot next}) =>
          readiness.hasReadinessInvalidation(
            previous: previous,
            next: next,
            lastDefiniteMergeable: PullRequestMergeable.mergeable,
          );

      test("a marked bot reply keeps a ready label, and an unmarked bot comment withdraws it", () async {
        final marked = await fetchWith(
          comments: [at(comment: feedback, createdAt: "2026-11-20T11:00:00Z")],
        );
        final replied = await fetchWith(
          comments: [
            at(comment: feedback, createdAt: "2026-11-20T11:00:00Z"),
            at(comment: botReply, createdAt: "2026-11-20T12:00:00Z"),
          ],
        );
        final botComment = node(id: "bot_comment", login: "sesori-bot", type: "Bot", body: "Looks wrong.");
        final botCommented = await fetchWith(
          comments: [
            at(comment: feedback, createdAt: "2026-11-20T11:00:00Z"),
            at(comment: botReply, createdAt: "2026-11-20T12:00:00Z"),
            at(comment: botComment, createdAt: "2026-11-20T13:00:00Z"),
          ],
        );

        expect(activity.hasAddedRelevantComment(previous: marked.issueComments, next: replied.issueComments), isFalse);
        expect(readiness.hasAcknowledgementRegression(previous: marked, next: replied), isFalse);
        expect(invalidates(previous: marked, next: replied), isFalse);

        expect(
          activity.hasAddedRelevantComment(previous: replied.issueComments, next: botCommented.issueComments),
          isTrue,
        );
        expect(readiness.hasAcknowledgementRegression(previous: replied, next: botCommented), isTrue);
        expect(invalidates(previous: replied, next: botCommented), isTrue);
      });

      test("new reviewer feedback after a marked bot reply reopens the thread and withdraws readiness", () async {
        final replied = await fetchWith(
          comments: [
            at(comment: feedback, createdAt: "2026-11-20T11:00:00Z"),
            at(comment: botReply, createdAt: "2026-11-20T12:00:00Z"),
          ],
        );
        final followUp = node(id: "follow_up", login: "reviewer", type: "User", body: "Also rename the test.");
        final reviewedAgain = await fetchWith(
          comments: [
            at(comment: feedback, createdAt: "2026-11-20T11:00:00Z"),
            at(comment: botReply, createdAt: "2026-11-20T12:00:00Z"),
            at(comment: followUp, createdAt: "2026-11-20T13:00:00Z"),
          ],
        );

        final before = readiness.assess(snapshot: replied);
        expect((before.awaitingThreadReplies, before.awaitingUnthreadedReply, before.eligible), (0, false, true));
        final after = readiness.assess(snapshot: reviewedAgain);
        expect((after.awaitingThreadReplies, after.awaitingUnthreadedReply, after.eligible), (1, true, false));
        expect(readiness.hasAcknowledgementRegression(previous: replied, next: reviewedAgain), isTrue);
        expect(invalidates(previous: replied, next: reviewedAgain), isTrue);
      });
    });
  });

  group("pagination failures", () {
    test("a repeated cursor fails the poll", () async {
      executor
        ..enqueueFixture(name: "pull_request_first_page.json")
        ..enqueueStdout(stdout: _checksPage(hasNextPage: true, endCursor: "checks-1"));

      await expectLater(
        fetch(),
        throwsA(
          isA<PullRequestPaginationException>()
              .having((e) => e.problem, "problem", PullRequestPaginationProblem.invalidCursor)
              .having((e) => e.message, "message", "GitHub returned an invalid check-context pagination cursor"),
        ),
      );
    });

    test("a next page without a cursor fails the poll", () async {
      executor
        ..enqueueFixture(name: "pull_request_first_page.json")
        ..enqueueStdout(stdout: _checksPage(hasNextPage: true, endCursor: null));

      await expectLater(
        fetch(),
        throwsA(
          isA<PullRequestPaginationException>().having(
            (e) => e.problem,
            "problem",
            PullRequestPaginationProblem.invalidCursor,
          ),
        ),
      );
    });

    test("a head commit that vanished mid-poll is retryable", () async {
      executor
        ..enqueueFixture(name: "pull_request_first_page.json")
        ..enqueueStdout(stdout: '{"data": {"repository": {"object": null}}}');

      await expectLater(
        fetch(),
        throwsA(
          isA<PullRequestPaginationException>().having(
            (e) => e.problem,
            "problem",
            PullRequestPaginationProblem.connectionVanished,
          ),
        ),
      );
    });

    test("a PR that vanished mid-poll is not found", () async {
      executor
        ..enqueueFixture(name: "pull_request_first_page.json")
        ..enqueueFixture(name: "checks_page_2.json")
        ..enqueueFixture(name: "pull_request_missing.json");

      await expectLater(fetch(), throwsA(isA<GhCliNotFoundException>()));
    });

    test("an errors payload on a follow-up page is retryable", () async {
      executor
        ..enqueueFixture(name: "pull_request_first_page.json")
        ..enqueueFixture(name: "pull_request_graphql_errors.json");

      await expectLater(fetch(), throwsA(isA<GhCliGraphQlException>()));
    });
  });
}

String _checksPage({required bool hasNextPage, required String? endCursor}) => jsonEncode({
  "data": {
    "repository": {
      "object": {
        "statusCheckRollup": {
          "contexts": {
            "pageInfo": {"hasNextPage": hasNextPage, "endCursor": endCursor},
            "nodes": <Object?>[],
          },
        },
      },
    },
  },
});

String _pullRequestJson({
  required Object? statusCheckRollup,
  required int commentsTotal,
  required List<Map<String, Object?>> comments,
  required String mergeable,
  List<Map<String, Object?>> threads = const [],
  List<Map<String, Object?>> reviews = const [],
  List<Map<String, Object?>> opinionatedReviews = const [],
  List<Map<String, Object?>> allReviews = const [],
}) {
  final emptyPage = {
    "pageInfo": {"hasNextPage": false, "endCursor": null},
    "nodes": <Object?>[],
  };
  return jsonEncode({
    "data": {
      "repository": {
        "pullRequest": {
          "title": "T",
          "url": "https://github.com/octo-org/widget/pull/42",
          "state": "OPEN",
          "mergeable": mergeable,
          "headRefOid": "abc",
          "baseRefName": "main",
          "repository": {
            "defaultBranchRef": {"name": "main"},
          },
          "commits": {
            "nodes": [
              {
                "commit": {"committedDate": "2026-11-20T09:55:00Z", "statusCheckRollup": statusCheckRollup},
              },
            ],
          },
          "reviewRequests": {"nodes": <Object?>[]},
          "latestReviews": {...emptyPage, "nodes": reviews},
          "latestOpinionatedReviews": {...emptyPage, "nodes": opinionatedReviews},
          "reviews": {...emptyPage, "nodes": allReviews},
          "reviewThreads": {...emptyPage, "nodes": threads},
          "comments": {"totalCount": commentsTotal, "nodes": comments},
          "labels": emptyPage,
        },
      },
    },
  });
}
