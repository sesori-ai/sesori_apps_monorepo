import "dart:async";
import "dart:convert";
import "dart:io" show ProcessException;

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show CommandResult;
import "package:sesori_tool_pr_monitor/src/api/gh_cli_api.dart";
import "package:sesori_tool_pr_monitor/src/api/reply_token_api.dart";
import "package:sesori_tool_pr_monitor/src/models/gh_cli_exception.dart";
import "package:sesori_tool_pr_monitor/src/models/pull_request_not_open_exception.dart";
import "package:sesori_tool_pr_monitor/src/models/reply_not_posted_exception.dart";
import "package:sesori_tool_pr_monitor/src/models/reply_token_command_exception.dart";
import "package:sesori_tool_pr_monitor/src/models/thread_reply_refused_exception.dart";
import "package:sesori_tool_pr_monitor/src/repositories/models/pull_request_merge_outcome.dart";
import "package:sesori_tool_pr_monitor/src/repositories/pull_request_action_repository.dart";
import "package:test/test.dart";

import "../support/fake_command_executor.dart";
import "../support/fake_network_reachability.dart";
import "../support/pull_request_builders.dart";

void main() {
  late FakeCommandExecutor executor;
  late PullRequestActionRepository actions;

  setUp(() {
    executor = FakeCommandExecutor();
    actions = PullRequestActionRepository(
      api: GhCliApi(commandExecutor: executor, network: FakeNetworkReachability()),
      replyTokens: ReplyTokenApi(commandExecutor: executor),
    );
  });

  void enqueuePullRequest({required String state, required bool merged, required String headSha}) =>
      executor.enqueueStdout(
        stdout: jsonEncode({
          "state": state,
          "merged": merged,
          "title": "test PR",
          "head": {"sha": headSha},
        }),
      );

  Future<PullRequestMergeOutcome> merge() => actions.squashMerge(target: target, headSha: "head-1", title: "test PR");

  group("squashMerge of a PR in a GitHub stack", () {
    void enqueueRefusal() => executor.enqueueFailure(
      exitCode: 1,
      stderr:
          "gh: Merging stacked PRs via this endpoint is not supported. Use the asynchronous merge endpoint instead. "
          "(HTTP 403)",
    );

    void enqueueStack({required String below}) => executor.enqueueStdout(
      stdout: jsonEncode([
        {
          "number": 7,
          "pull_requests": [
            {"number": 41, "state": below},
            {"number": 42, "state": "open"},
            {"number": 43, "state": "open"},
          ],
        },
      ]),
    );

    void enqueueMerge({required String status, required String? message}) => executor.enqueueStdout(
      stdout: jsonEncode({
        "status": status,
        "details": {"message": message, "uuid": "merge-1"},
      }),
    );

    PullRequestMergeOutcome? settle() => fakeAsync((async) {
      PullRequestMergeOutcome? outcome;
      unawaited(merge().then((value) => outcome = value));
      async.elapse(const Duration(minutes: 1));
      return outcome;
    });

    bool startedMerge() =>
        executor.invocations.any((call) => call.arguments.contains("repos/sesori/example/pulls/42/merge-async"));

    test("merges through the asynchronous call and reports it only once GitHub says merged", () {
      enqueueRefusal();
      enqueueStack(below: "closed");
      enqueueMerge(status: "pending", message: "Merge started");
      enqueueMerge(status: "pending", message: "Merge started");
      enqueueMerge(status: "merged", message: null);
      executor
        ..enqueueStdout(stdout: "{}")
        ..enqueueStdout(stdout: "[]");

      expect(settle(), isA<PullRequestMerged>());
      expect(executor.invocations[1].arguments.last, "repos/sesori/example/stacks?pull_request=42");
      expect(executor.invocations[2].arguments.sublist(3), [
        "--method",
        "PUT",
        "repos/sesori/example/pulls/42/merge-async",
        "-f",
        "merge_method=squash",
        "-f",
        "merge_action=direct_merge",
        "-f",
        "sha=head-1",
        "-f",
        "commit_title=test PR",
        "-f",
        "commit_message=",
      ]);
      expect(executor.invocations[4].arguments.last, "repos/sesori/example/pulls/42/merge-async/merge-1");
      expect(executor.invocations, hasLength(7));
    });

    test("never merges when an open PR below it would be merged along", () {
      enqueueRefusal();
      enqueueStack(below: "open");

      expect(
        settle(),
        isA<PullRequestMergeRejected>().having(
          (outcome) => outcome.reason,
          "reason",
          allOf(contains("#41"), isNot(contains("#43"))),
        ),
      );
      expect(startedMerge(), isFalse);
    });

    for (final (name, enqueueAnswer) in [
      ("no stack", () => executor.enqueueStdout(stdout: "[]")),
      ("no stacks in the repository", () => executor.enqueueFailure(exitCode: 1, stderr: "gh: Not Found (HTTP 404)")),
    ]) {
      test("keeps GitHub's refusal with $name", () {
        executor.enqueueFailure(exitCode: 1, stderr: "gh: Resource not accessible by integration (HTTP 403)");
        enqueueAnswer();

        expect(
          settle(),
          isA<PullRequestMergeRejected>().having((outcome) => outcome.reason, "reason", contains("not accessible")),
        );
        expect(startedMerge(), isFalse);
      });
    }

    test("a failed merge gives GitHub's reason", () {
      enqueueRefusal();
      enqueueStack(below: "closed");
      enqueueMerge(status: "pending", message: "Merge started");
      enqueueMerge(status: "failed", message: "Required status check is failing");

      expect(
        settle(),
        isA<PullRequestMergeRejected>().having(
          (outcome) => outcome.reason,
          "reason",
          "Required status check is failing",
        ),
      );
    });

    test("a refused start gives GitHub's reason, which gh prints only on stdout", () {
      enqueueRefusal();
      enqueueStack(below: "closed");
      executor.enqueueResult(
        result: const CommandResult(
          exitCode: 1,
          stdout: '{"status":"failed","details":{"message":"Pull request head branch was modified."}}',
          stderr: "gh: HTTP 400\n",
        ),
      );

      expect(
        settle(),
        isA<PullRequestMergeRejected>().having(
          (outcome) => outcome.reason,
          "reason",
          contains("Pull request head branch was modified."),
        ),
      );
    });

    for (final (status, reads) in [("pending", 12), ("enqueued", 0)]) {
      test("a merge left $status is unknown, never merged", () {
        enqueueRefusal();
        enqueueStack(below: "closed");
        for (var read = 0; read <= reads; read++) {
          enqueueMerge(status: status, message: null);
        }

        expect(settle(), isA<PullRequestMergeOutcomeUnknown>());
        expect(executor.invocations, hasLength(3 + reads));
      });
    }

    test("a failed status read is settled by reading the PR back", () {
      enqueueRefusal();
      enqueueStack(below: "closed");
      enqueueMerge(status: "pending", message: null);
      executor.enqueueFailure(exitCode: 1, stderr: "gh: Not Found (HTTP 404)");
      enqueuePullRequest(state: "closed", merged: true, headSha: "head-1");
      executor
        ..enqueueStdout(stdout: "{}")
        ..enqueueStdout(stdout: "[]");

      expect(settle(), isA<PullRequestMerged>());
    });
  });

  group("squashMerge", () {
    test("pins the accepted head with a title-only squash, then adds the merged label", () async {
      executor
        ..enqueueStdout(stdout: '{"merged": true, "message": "Pull Request successfully merged"}')
        ..enqueueStdout(stdout: "{}")
        ..enqueueStdout(stdout: "[]");

      expect(await merge(), isA<PullRequestMerged>().having((outcome) => outcome.labelError, "labelError", isNull));
      expect(executor.invocations.first.arguments, [
        "api",
        "--hostname",
        "github.com",
        "--method",
        "PUT",
        "repos/sesori/example/pulls/42/merge",
        "-f",
        "merge_method=squash",
        "-f",
        "sha=head-1",
        "-f",
        "commit_title=test PR",
        "-f",
        "commit_message=",
      ]);
      expect(executor.invocations[1].field(field: "name"), PullRequestActionRepository.mergedLabel);
      expect(executor.invocations[2].arguments.sublist(3), [
        "repos/sesori/example/issues/42/labels",
        "-f",
        "labels[]=automatically-merged",
      ]);
    });

    test("an answer that did not merge is a rejection with GitHub's reason", () async {
      executor.enqueueStdout(stdout: '{"merged": false, "message": "Required review is missing"}');

      expect(
        await merge(),
        isA<PullRequestMergeRejected>().having((outcome) => outcome.reason, "reason", "Required review is missing"),
      );
      expect(executor.invocations, hasLength(1));
    });

    test("a definitive HTTP rejection keeps GitHub's reason without reconciling", () async {
      executor.enqueueFailure(exitCode: 1, stderr: "gh: Required review is missing (HTTP 405)");

      expect(
        await merge(),
        isA<PullRequestMergeRejected>().having((outcome) => outcome.reason, "reason", contains("Required review")),
      );
      expect(executor.invocations, hasLength(1));
    });

    test("HTTP 409 means the accepted head changed", () async {
      executor.enqueueFailure(exitCode: 1, stderr: "gh: Head branch was modified (HTTP 409)");

      expect(
        await merge(),
        isA<PullRequestMergeHeadChanged>().having((outcome) => outcome.actualHeadSha, "actualHeadSha", isNull),
      );
      expect(executor.invocations, hasLength(1));
    });

    test("an indeterminate answer reconciles a merged accepted head as success", () async {
      executor.enqueueFailure(exitCode: 1, stderr: "gh: Bad Gateway (HTTP 502)");
      enqueuePullRequest(state: "closed", merged: true, headSha: "head-1");
      executor
        ..enqueueStdout(stdout: "{}")
        ..enqueueStdout(stdout: "[]");

      expect(await merge(), isA<PullRequestMerged>());
      expect(executor.invocations[1].arguments, ["api", "--hostname", "github.com", "repos/sesori/example/pulls/42"]);
      expect(executor.invocations, hasLength(4));
    });

    test("an indeterminate answer is unknown when the accepted head cannot be proven merged", () async {
      executor.enqueueError(error: TimeoutException("slow"));
      enqueuePullRequest(state: "closed", merged: false, headSha: "head-1");
      executor.enqueueFailure(exitCode: 1, stderr: "gh: Bad Gateway (HTTP 502)");
      enqueuePullRequest(state: "closed", merged: true, headSha: "head-2");

      expect(
        await merge(),
        isA<PullRequestMergeOutcomeUnknown>().having(
          (outcome) => outcome.detail,
          "detail",
          contains("observed CLOSED at head head-1"),
        ),
      );
      expect(
        await merge(),
        isA<PullRequestMergeOutcomeUnknown>().having(
          (outcome) => outcome.detail,
          "detail",
          contains("observed MERGED at head head-2"),
        ),
      );
    });

    test("a failed reconciliation is still unknown", () async {
      executor
        ..enqueueFailure(exitCode: 1, stderr: "gh: Bad Gateway (HTTP 502)")
        ..enqueueFailure(exitCode: 1, stderr: "gh: Service Unavailable (HTTP 503)");

      expect(
        await merge(),
        isA<PullRequestMergeOutcomeUnknown>().having(
          (outcome) => outcome.detail,
          "detail",
          contains("the follow-up PR query failed"),
        ),
      );
    });

    test("reconciliation finds an open PR at another head as a changed head", () async {
      executor.enqueueFailure(exitCode: 1, stderr: "gh: Bad Gateway (HTTP 502)");
      enqueuePullRequest(state: "open", merged: false, headSha: "head-2");

      expect(
        await merge(),
        isA<PullRequestMergeHeadChanged>().having((outcome) => outcome.actualHeadSha, "actualHeadSha", "head-2"),
      );
    });

    test("a merge stays a success when the merged label cannot be added", () async {
      executor
        ..enqueueStdout(stdout: '{"merged": true, "message": "merged"}')
        ..enqueueFailure(exitCode: 1, stderr: "gh: Validation Failed (HTTP 422)")
        ..enqueueFailure(exitCode: 1, stderr: "gh: Resource not accessible by integration (HTTP 403)");

      expect(
        await merge(),
        isA<PullRequestMerged>().having(
          (outcome) => outcome.labelError,
          "labelError",
          isA<GhCliCommandFailedException>(),
        ),
      );
    });
  });

  group("ready label", () {
    test("adding checks the PR is open, creates the label with its color, then adds it", () async {
      enqueuePullRequest(state: "open", merged: false, headSha: "head-1");
      executor
        ..enqueueFailure(exitCode: 1, stderr: "gh: Validation Failed (HTTP 422)")
        ..enqueueStdout(stdout: "[]");

      await actions.addReadyLabel(target: target);

      expect(executor.invocations[1].field(field: "color"), "0e8a16");
      expect(executor.invocations[2].field(field: "labels[]"), "agent-ready");
    });

    test("a merged or closed PR is never labelled, since labels share the issue namespace", () async {
      enqueuePullRequest(state: "closed", merged: true, headSha: "head-1");

      await expectLater(
        actions.addReadyLabel(target: target),
        throwsA(isA<PullRequestNotOpenException>().having((error) => error.message, "message", contains("merged"))),
      );
      expect(executor.invocations, hasLength(1));
    });

    test("removing reports whether the PR carried the label", () async {
      enqueuePullRequest(state: "open", merged: false, headSha: "head-1");
      executor.enqueueStdout(stdout: "[]");
      enqueuePullRequest(state: "open", merged: false, headSha: "head-1");
      executor.enqueueFailure(exitCode: 1, stderr: "gh: Label does not exist (HTTP 404)");

      expect(await actions.removeReadyLabel(target: target), isTrue);
      expect(executor.invocations[1].arguments.sublist(3), [
        "--method",
        "DELETE",
        "repos/sesori/example/issues/42/labels/agent-ready",
      ]);
      expect(await actions.removeReadyLabel(target: target), isFalse);
    });
  });

  group("reply", () {
    test("a PR comment gets the hidden marker once and returns its URL", () async {
      executor
        ..enqueueStdout(stdout: "https://github.com/sesori/example/pull/42#issuecomment-1\n")
        ..enqueueStdout(stdout: "https://github.com/sesori/example/pull/42#issuecomment-2\n");

      expect(
        await actions.reply(target: target, threadId: null, body: "Fixed.", tokenCommand: const []),
        "https://github.com/sesori/example/pull/42#issuecomment-1",
      );
      await actions.reply(target: target, threadId: null, body: "<!-- sesori-reply -->\nDone.", tokenCommand: const []);

      expect(executor.invocations[0].field(field: "body"), "<!-- sesori-reply -->\nFixed.");
      expect(executor.invocations[1].field(field: "body"), "<!-- sesori-reply -->\nDone.");
      expect(executor.invocations.map((invocation) => invocation.environment), [null, null]);
    });

    test("a token from the reply token command posts as its account", () async {
      executor
        ..enqueueStdout(stdout: "fake-app-token\n")
        ..enqueueStdout(stdout: "https://github.com/sesori/example/pull/42#issuecomment-1\n");

      await actions.reply(
        target: target,
        threadId: null,
        body: "Fixed.",
        tokenCommand: const ["mint-token", "--org", "{owner}"],
      );

      final [mint, post] = executor.invocations;
      expect(mint.executable, "mint-token");
      expect(mint.arguments, ["--org", "sesori"]);
      expect(mint.environment, isNull);
      expect(post.executable, "gh");
      expect(post.environment, {"GH_TOKEN": "fake-app-token"});
    });

    for (final (name, mintResult) in [
      ("fails", const CommandResult(exitCode: 1, stdout: "", stderr: "not installed")),
      ("prints nothing", const CommandResult(exitCode: 0, stdout: "  \n", stderr: "")),
    ]) {
      test("a reply token command that $name posts nothing and says why", () async {
        executor.enqueueResult(result: mintResult);

        await expectLater(
          actions.reply(target: target, threadId: null, body: "Fixed.", tokenCommand: const ["mint-token"]),
          throwsA(
            isA<ReplyNotPostedException>().having(
              (error) => error.toString(),
              "text",
              startsWith("reply not posted: the reply token command failed (the reply token command mint-token "),
            ),
          ),
        );
        expect(executor.invocations, hasLength(1), reason: "never falls back to gh's own account");
      });
    }

    test("a failed reply token command keeps its capped stderr for diagnostics, never in the agent's text", () async {
      executor.enqueueResult(
        result: CommandResult(exitCode: 2, stdout: "secret-token", stderr: "  ${"x" * 600}  \n"),
      );

      final error = await actions
          .reply(target: target, threadId: null, body: "Fixed.", tokenCommand: const ["mint-token"])
          .then<Object>((_) => fail("posted"), onError: (Object error) => error);

      final cause = (error as ReplyNotPostedException).innerError as ReplyTokenCommandException;
      expect(cause.stderr, "${"x" * ReplyTokenApi.stderrLimit}…");
      expect(
        "$error",
        "reply not posted: the reply token command failed (the reply token command mint-token exited with 2)",
      );
      expect("$error$cause", isNot(contains("secret-token")));
    });

    test("a reply token command that cannot start posts nothing and keeps the cause", () async {
      executor.enqueueError(error: const ProcessException("mint-token", [], "No such file or directory"));

      await expectLater(
        actions.reply(target: target, threadId: null, body: "Fixed.", tokenCommand: const ["mint-token"]),
        throwsA(
          isA<ReplyNotPostedException>().having((error) => error.innerError, "innerError", isA<ProcessException>()),
        ),
      );
      expect(executor.invocations, hasLength(1));
    });

    test("a token GitHub refuses posts nothing more, and other failures pass through", () async {
      executor
        ..enqueueStdout(stdout: "fake-app-token\n")
        ..enqueueFailure(exitCode: 1, stderr: "gh: Resource not accessible by integration (HTTP 403)")
        ..enqueueStdout(stdout: "fake-app-token\n")
        ..enqueueFailure(exitCode: 1, stderr: "gh: Server Error (HTTP 502)");

      await expectLater(
        actions.reply(target: target, threadId: null, body: "Fixed.", tokenCommand: const ["mint-token"]),
        throwsA(
          isA<ReplyNotPostedException>().having(
            (error) => error.toString(),
            "text",
            allOf(startsWith("reply not posted: GitHub refused"), isNot(contains("fake-app-token"))),
          ),
        ),
      );
      expect(executor.invocations, hasLength(2), reason: "never retried as gh's own account");

      await expectLater(
        actions.reply(target: target, threadId: null, body: "Fixed.", tokenCommand: const ["mint-token"]),
        throwsA(isA<GhCliCommandFailedException>()),
      );
      expect(executor.invocations, hasLength(4));
    });

    String replyThread({required int firstCommentId}) => jsonEncode({
      "data": {
        "node": {
          "comments": {
            "nodes": [
              {"fullDatabaseId": "$firstCommentId"},
            ],
          },
        },
      },
    });

    test("a thread reply answers the thread's first comment as the token's account", () async {
      executor
        ..enqueueStdout(stdout: "fake-app-token\n")
        ..enqueueStdout(stdout: replyThread(firstCommentId: 41))
        ..enqueueStdout(stdout: "https://github.com/sesori/example/pull/42#discussion_r1\n");

      expect(
        await actions.reply(target: target, threadId: "PRRT_1", body: "Fixed.", tokenCommand: const ["mint-token"]),
        "https://github.com/sesori/example/pull/42#discussion_r1",
      );
      final [_, lookup, post] = executor.invocations;
      expect(lookup.field(field: "thread"), "PRRT_1");
      expect(post.arguments, contains("repos/sesori/example/pulls/42/comments/41/replies"));
      expect(post.field(field: "body"), "<!-- sesori-reply -->\nFixed.");
      expect([lookup.environment, post.environment], everyElement({"GH_TOKEN": "fake-app-token"}));
    });

    test("of several thread replies at once, the one GitHub refuses says it was not posted and why", () async {
      executor
        ..enqueueStdout(stdout: replyThread(firstCommentId: 41))
        ..enqueueStdout(stdout: replyThread(firstCommentId: 42))
        ..enqueueStdout(stdout: replyThread(firstCommentId: 43))
        ..enqueueStdout(stdout: "https://github.com/sesori/example/pull/42#discussion_r1\n")
        ..enqueueFailure(exitCode: 1, stderr: "gh: Validation Failed (HTTP 422)")
        ..enqueueStdout(stdout: "https://github.com/sesori/example/pull/42#discussion_r3\n");

      Future<String> reply({required String threadId}) => actions
          .reply(target: target, threadId: threadId, body: "Fixed.", tokenCommand: const [])
          .onError<ThreadReplyRefusedException>((error, _) => "$error");
      final results = await Future.wait([
        reply(threadId: "PRRT_1"),
        reply(threadId: "PRRT_2"),
        reply(threadId: "PRRT_3"),
      ]);

      expect(results, [
        "https://github.com/sesori/example/pull/42#discussion_r1",
        startsWith("not posted, because GitHub refused the reply (GitHub CLI (gh) failed: gh: Validation Failed"),
        "https://github.com/sesori/example/pull/42#discussion_r3",
      ]);
      expect(
        [
          for (final post in executor.invocations.skip(3))
            post.arguments.singleWhere((argument) => argument.startsWith("repos/")),
        ],
        [
          for (final id in [41, 42, 43]) "repos/sesori/example/pulls/42/comments/$id/replies",
        ],
      );
    });
  });
}
