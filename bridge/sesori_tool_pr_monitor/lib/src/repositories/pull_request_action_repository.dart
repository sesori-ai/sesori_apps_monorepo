import "package:sesori_tool_interface/sesori_tool_interface.dart" show Log;

import "../api/gh_cli_api.dart";
import "../api/models/gh_rest_pull_request_dto.dart";
import "../api/reply_token_api.dart";
import "../models/gh_cli_exception.dart";
import "../models/pull_request_not_open_exception.dart";
import "../models/pull_request_target.dart";
import "../models/reply_not_posted_exception.dart";
import "../models/thread_reply_refused_exception.dart";
import "models/pull_request_merge_outcome.dart";
import "models/pull_request_monitor_config.dart";
import "models/pull_request_snapshot.dart";

/// GitHub identity and the monitor's writes on GitHub: the ready label, the
/// pinned squash merge, and replies.
class PullRequestActionRepository({required final GhCliApi _api, required final ReplyTokenApi _replyTokens}) {
  /// Added after a squash merge the monitor made.
  static const String mergedLabel = "automatically-merged";

  static const Duration _stackedMergePollInterval = Duration(seconds: 2);
  // About 24 seconds; a merge took 5 to 8 when tried, and an agent or the app waits for the answer.
  static const int _stackedMergePolls = 12;

  String? _selfLogin;

  /// The login `gh` is signed in as, which tells the user's own comments
  /// from others'. Resolved once per bridge; a failed lookup throws its
  /// `GhCliException` and is retried on the next call.
  Future<String> selfLogin() async => _selfLogin ??= await _api.fetchAuthenticatedLogin();

  /// Adds [agentReadyLabel], creating it in the repository first so it gets
  /// its color and description rather than GitHub's grey default.
  Future<void> addReadyLabel({required PullRequestTarget target}) async {
    await _requireOpen(target: target);
    await _ensureLabel(
      target: target,
      name: agentReadyLabel,
      color: "0e8a16",
      description: "The agent finished its work on this PR",
    );
    await _api.addLabel(target: target, name: agentReadyLabel);
  }

  /// Removes [agentReadyLabel]; false when the PR did not carry it.
  Future<bool> removeReadyLabel({required PullRequestTarget target}) async {
    await _requireOpen(target: target);
    try {
      await _api.removeLabel(target: target, name: agentReadyLabel);
      return true;
    } on GhCliNotFoundException {
      return false;
    }
  }

  /// The PR's head commit, from one REST read.
  Future<String> headSha({required PullRequestTarget target}) async =>
      (await _api.fetchRestPullRequest(target: target)).head.sha;

  /// One squash merge of [headSha] titled [title] with an empty body, then
  /// [mergedLabel]. A call without a usable answer is settled by reading the
  /// PR back once, so a merge that did happen is never retried as unknown.
  /// GitHub refuses this call for a PR in a stack, which [_mergeStacked] then
  /// merges.
  Future<PullRequestMergeOutcome> squashMerge({
    required PullRequestTarget target,
    required String headSha,
    required String title,
  }) async {
    final GhMergeResultDto result;
    try {
      result = await _api.squashMerge(target: target, headSha: headSha, title: title);
    } on GhCliException catch (error) {
      return switch (error) {
        GhCliCommandFailedException(httpStatus: 409) => const PullRequestMergeHeadChanged(actualHeadSha: null),
        GhCliCommandFailedException(httpStatus: 403) => await _mergeStacked(
          target: target,
          headSha: headSha,
          title: title,
          refusal: error,
        ),
        GhCliUnavailableException() ||
        GhCliTimedOutException() ||
        GhCliUnauthenticatedException() ||
        GhCliNotFoundException() ||
        GhCliCommandFailedException() ||
        GhCliOfflineException() ||
        GhCliGraphQlException() ||
        GhCliInvalidResponseException() => await _afterFailedCall(target: target, headSha: headSha, error: error),
      };
    }
    if (result.merged != true) {
      return PullRequestMergeRejected(reason: result.message ?? "GitHub did not confirm the merge.", cause: null);
    }
    return await _markMerged(target: target);
  }

  /// Posts [body] with [sesoriReplyMarker], in review thread [threadId] or
  /// as a PR comment, and returns its URL. It posts as the account of the
  /// token [tokenCommand] prints for the PR's owner, such as the Sesori Bot
  /// app, or as `gh`'s own account when there is no command. Once a command
  /// is set it never falls back to `gh`'s own account: a command that gives
  /// no token, or a token GitHub refuses, throws [ReplyNotPostedException]. A
  /// thread reply GitHub refuses throws [ThreadReplyRefusedException].
  Future<String> reply({
    required PullRequestTarget target,
    required String? threadId,
    required String body,
    required List<String> tokenCommand,
  }) async {
    final text = body.startsWith(sesoriReplyMarker) ? body : "$sesoriReplyMarker\n$body";
    Future<String> post({required String? token}) async {
      if (threadId == null) return await _api.addComment(target: target, body: text, token: token);
      final thread = await _api.fetchReplyThread(threadId: threadId, token: token);
      final commentId = thread.comments.nodes.firstOrNull?.fullDatabaseId;
      if (commentId == null) throw GhCliNotFoundException(detail: "$threadId has no comments");
      try {
        return await _api.replyToReviewComment(target: target, commentId: commentId, body: text, token: token);
      } on GhCliCommandFailedException catch (error) {
        if (error.httpStatus != 422) rethrow;
        throw ThreadReplyRefusedException(innerError: error);
      }
    }

    final command = [
      for (final part in tokenCommand) part.replaceAll(PullRequestMonitorConfig.ownerPlaceholder, target.owner),
    ];
    if (command case [final executable, ...final arguments]) {
      final String token;
      try {
        token = await _replyTokens.fetchToken(executable: executable, arguments: arguments);
      } on Exception catch (error) {
        throw ReplyNotPostedException(reason: "the reply token command failed", innerError: error);
      }
      try {
        return await post(token: token);
      } on GhCliException catch (error) {
        // Only a refusal is "not posted": after any other failure the reply may have landed.
        final refused = switch (error) {
          GhCliUnauthenticatedException() || GhCliNotFoundException() || GhCliGraphQlException() => true,
          GhCliCommandFailedException(httpStatus: 403) => true,
          GhCliUnavailableException() ||
          GhCliTimedOutException() ||
          GhCliCommandFailedException() ||
          GhCliOfflineException() ||
          GhCliInvalidResponseException() => false,
        };
        if (!refused) rethrow;
        throw ReplyNotPostedException(reason: "GitHub refused the reply token command's token", innerError: error);
      }
    }
    return await post(token: null);
  }

  /// The merge of a PR in a GitHub stack, which runs on GitHub's side until a
  /// later read tells how it ended. GitHub merges every open PR below it too,
  /// so with one there nothing is merged. A PR in no stack keeps [refusal].
  Future<PullRequestMergeOutcome> _mergeStacked({
    required PullRequestTarget target,
    required String headSha,
    required String title,
    required GhCliException refusal,
  }) async {
    final List<GhStackDto> stacks;
    try {
      stacks = await _api.fetchStacks(target: target);
    } on GhCliException catch (error, stackTrace) {
      Log.w("PR monitor: reading the stack of ${target.displayKey} failed", error, stackTrace);
      return PullRequestMergeRejected(reason: refusal.message, cause: refusal);
    }
    if (stacks.isEmpty) return PullRequestMergeRejected(reason: refusal.message, cause: refusal);
    final openBelow = [
      for (final stack in stacks)
        for (final below in stack.pullRequests.takeWhile((pullRequest) => pullRequest.number != target.number))
          if (below.state == GhRestPullRequestStateDto.open) "#${below.number}",
    ];
    if (openBelow.isNotEmpty) {
      return PullRequestMergeRejected(
        reason: "GitHub would also merge the open PRs below it in its stack: ${openBelow.join(", ")}",
        cause: null,
      );
    }
    GhAsyncMergeDto merge;
    try {
      merge = await _api.startAsyncSquashMerge(target: target, headSha: headSha, title: title);
    } on GhCliException catch (error) {
      return await _afterFailedCall(target: target, headSha: headSha, error: error);
    }
    try {
      final uuid = merge.details.uuid;
      for (
        var poll = 0;
        uuid != null && merge.status == GhAsyncMergeStatusDto.pending && poll < _stackedMergePolls;
        poll++
      ) {
        await Future<void>.delayed(_stackedMergePollInterval);
        merge = await _api.fetchAsyncMerge(target: target, uuid: uuid);
      }
    } on GhCliException catch (error) {
      // GitHub took the merge, so even a clear refusal of this read says nothing about it.
      return await _reconcile(target: target, headSha: headSha, cause: error);
    }
    return switch (merge.status) {
      GhAsyncMergeStatusDto.merged => await _markMerged(target: target),
      GhAsyncMergeStatusDto.failed => PullRequestMergeRejected(
        reason: merge.details.message ?? "GitHub did not say why the merge failed.",
        cause: null,
      ),
      GhAsyncMergeStatusDto.pending => PullRequestMergeOutcomeUnknown(
        detail: "GitHub accepted the merge of this stacked PR but had not finished it when the monitor stopped waiting",
        cause: refusal,
      ),
      GhAsyncMergeStatusDto.enqueued => PullRequestMergeOutcomeUnknown(
        detail: "GitHub put this stacked PR in the merge queue, which has not merged it yet",
        cause: refusal,
      ),
    };
  }

  /// A clear refusal, or what the PR itself says when the call's result is
  /// not known.
  Future<PullRequestMergeOutcome> _afterFailedCall({
    required PullRequestTarget target,
    required String headSha,
    required GhCliException error,
  }) async => switch (error) {
    GhCliCommandFailedException(:final httpStatus?) when httpStatus >= 400 && httpStatus < 500 && httpStatus != 408 =>
      PullRequestMergeRejected(reason: error.message, cause: error),
    GhCliNotFoundException() ||
    GhCliUnauthenticatedException() => PullRequestMergeRejected(reason: error.message, cause: error),
    GhCliUnavailableException() ||
    GhCliTimedOutException() ||
    GhCliCommandFailedException() ||
    GhCliOfflineException() ||
    GhCliGraphQlException() ||
    GhCliInvalidResponseException() => await _reconcile(target: target, headSha: headSha, cause: error),
  };

  Future<PullRequestMergeOutcome> _reconcile({
    required PullRequestTarget target,
    required String headSha,
    required GhCliException cause,
  }) async {
    final GhRestPullRequestDto observed;
    try {
      observed = await _api.fetchRestPullRequest(target: target);
    } on GhCliException catch (error) {
      return PullRequestMergeOutcomeUnknown(
        detail: "the merge request did not return a usable result ($cause), and the follow-up PR query failed ($error)",
        cause: cause,
      );
    }
    final observedHead = observed.head.sha;
    if (observed.merged && observedHead == headSha) return await _markMerged(target: target);
    if (observed.state == GhRestPullRequestStateDto.open && observedHead != headSha) {
      return PullRequestMergeHeadChanged(actualHeadSha: observedHead);
    }
    final state = observed.merged ? "MERGED" : observed.state.name.toUpperCase();
    return PullRequestMergeOutcomeUnknown(
      detail:
          "the merge request did not return a usable result ($cause); the follow-up PR query observed $state at "
          "head $observedHead, so the accepted head could not be confirmed as merged",
      cause: cause,
    );
  }

  Future<PullRequestMerged> _markMerged({required PullRequestTarget target}) async {
    try {
      await _ensureLabel(
        target: target,
        name: mergedLabel,
        color: "1d76db",
        description: "Merged automatically by Sesori PR Monitor",
      );
      await _api.addLabel(target: target, name: mergedLabel);
      return const PullRequestMerged(labelError: null);
    } on GhCliException catch (error, stackTrace) {
      Log.w("PR monitor: labelling ${target.displayKey} $mergedLabel failed", error, stackTrace);
      return PullRequestMerged(labelError: error);
    }
  }

  /// The label endpoints share the issue namespace, so without this an issue
  /// number, or a merged or closed PR, would be labelled as if it were open.
  Future<void> _requireOpen({required PullRequestTarget target}) async {
    final pullRequest = await _api.fetchRestPullRequest(target: target);
    if (pullRequest.state != GhRestPullRequestStateDto.open) {
      throw PullRequestNotOpenException(merged: pullRequest.merged);
    }
  }

  /// Creating fails when the label exists, which keeps the repository's own
  /// version; the add that follows still runs, and fails on its own if the
  /// label is truly missing.
  Future<void> _ensureLabel({
    required PullRequestTarget target,
    required String name,
    required String color,
    required String description,
  }) async {
    try {
      await _api.createLabel(target: target, name: name, color: color, description: description);
    } on GhCliException catch (error, stackTrace) {
      // 422 means the label already exists.
      if (error case GhCliCommandFailedException(httpStatus: 422)) return;
      Log.w('PR monitor: could not create label "$name" on ${target.displayKey}', error, stackTrace);
    }
  }
}
