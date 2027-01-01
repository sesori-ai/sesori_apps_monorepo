import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show Log;

import "../api/gh_cli_api.dart";
import "../api/models/gh_codex_review_state_dto.dart";
import "../api/models/gh_pull_request_dto.dart";
import "../models/pull_request_target.dart";
import "models/pull_request_snapshot.dart";

enum PullRequestPaginationProblem() {
  invalidCursor,
  connectionVanished,
}

/// GitHub's pages for one connection did not chain up. Retryable, like any
/// poll failure that is not a missing PR.
final class const PullRequestPaginationException({
  required final String connection,
  required final PullRequestPaginationProblem problem,
}) implements Exception {
  String get message => switch (problem) {
    PullRequestPaginationProblem.invalidCursor => "GitHub returned an invalid $connection pagination cursor",
    PullRequestPaginationProblem.connectionVanished => "GitHub data changed while fetching $connection",
  };

  @override
  String toString() => message;
}

/// A cheap look at a PR, for [PullRequestSnapshotRepository.fetchSnapshot].
typedef PullRequestProbe = GhPullRequestProbe;

/// A PR's last full read, [probe] from just before it, and when it was read.
typedef _FullRead = ({
  PullRequestProbe probe,
  DateTime readAt,
  GhPullRequestDto pullRequest,
  List<GhReviewDto> reviews,
  List<GhReviewDto> opinionatedReviews,
  List<GhReviewThreadDto> threads,
  List<GhLabelDto> labels,
});

/// Fetches a pull request through [GhCliApi], following every overflowing
/// connection, and normalizes it into a [PullRequestSnapshot].
///
/// Checks, latest and latest opinionated reviews, review threads and labels
/// are paginated. Issue comments and each thread's comments are the latest
/// 100, and review requests the first 50, as in the plugin this ports.
class PullRequestSnapshotRepository({required final GhCliApi _api}) {
  /// Codex's GitHub App, in REST form.
  static const String codexLogin = "chatgpt-codex-connector[bot]";

  /// The state Codex embeds in its review-summary comment and edits in place.
  static final RegExp _codexStatePattern = RegExp("<!-- codex-review-state:v1 (.*?) -->", dotAll: true);

  /// How many PRs one [fetchProbes] asks for: 20 cost GitHub one point, and
  /// more in one query would slow it down.
  static const int probeBatchSize = 20;

  /// A probe can't see an edited review-thread comment, nor changes past the
  /// first page of threads, reviews or labels, so a PR is read in full at
  /// least this often.
  static const Duration fullReadInterval = Duration(minutes: 30);

  /// By registry key.
  final Map<String, _FullRead> _fullReads = {};

  /// One cheap request for up to [probeBatchSize] PRs, by registry key. A PR
  /// without a complete answer is left out.
  Future<Map<String, PullRequestProbe>> fetchProbes({required List<PullRequestTarget> targets}) =>
      _api.fetchPullRequestProbes(targets: targets);

  /// Drops what is kept of a PR nobody watches any more.
  void forget({required PullRequestTarget target}) => _fullReads.remove(target.registryKey);

  /// With a [probe] that differs from the last one only in its checks and
  /// mergeability, those are applied to the last full read. Anything else
  /// reads the PR in full.
  ///
  /// [polledAt] is when the PR is read. Throws a `GhCliException` from the API (`GhCliNotFoundException` when the
  /// PR is gone) or a [PullRequestPaginationException].
  Future<PullRequestSnapshot> fetchSnapshot({
    required PullRequestTarget target,
    required String selfLogin,
    required List<String> replyLogins,
    required List<String> requiredReviewers,
    required List<String> ignoredChecks,
    required DateTime polledAt,
    required PullRequestProbe? probe,
  }) async {
    final last = _fullReads[target.registryKey];
    if (probe != null &&
        last != null &&
        last.probe.rest == probe.rest &&
        polledAt.difference(last.readAt) < fullReadInterval) {
      final pullRequest = last.pullRequest.copyWith(mergeable: probe.checks.mergeable, commits: probe.checks.commits);
      return _normalize(
        pullRequest: pullRequest,
        contexts: await _checkContexts(target: target, pullRequest: pullRequest),
        reviews: last.reviews,
        opinionatedReviews: last.opinionatedReviews,
        threads: last.threads,
        labels: last.labels,
        selfLogin: selfLogin,
        replyLogins: replyLogins,
        requiredReviewers: requiredReviewers,
        ignoredChecks: ignoredChecks,
        polledAt: polledAt,
      );
    }
    final pullRequest = await _api.fetchPullRequest(target: target);
    final contexts = await _checkContexts(target: target, pullRequest: pullRequest);
    final reviews = await _collect(
      connection: "latest-review",
      nodes: pullRequest.latestReviews.nodes,
      pageInfo: pullRequest.latestReviews.pageInfo,
      fetchPage: (cursor) async {
        final page = await _api.fetchLatestReviewsPage(target: target, cursor: cursor);
        return (nodes: page.nodes, pageInfo: page.pageInfo);
      },
    );
    final opinionatedReviews = await _collect(
      connection: "latest-opinionated-review",
      nodes: pullRequest.latestOpinionatedReviews.nodes,
      pageInfo: pullRequest.latestOpinionatedReviews.pageInfo,
      fetchPage: (cursor) async {
        final page = await _api.fetchLatestOpinionatedReviewsPage(target: target, cursor: cursor);
        return (nodes: page.nodes, pageInfo: page.pageInfo);
      },
    );
    final threads = await _collect(
      connection: "review-thread",
      nodes: pullRequest.reviewThreads.nodes,
      pageInfo: pullRequest.reviewThreads.pageInfo,
      fetchPage: (cursor) async {
        final page = await _api.fetchReviewThreadsPage(target: target, cursor: cursor);
        return (nodes: page.nodes, pageInfo: page.pageInfo);
      },
    );
    final labels = await _collect(
      connection: "label",
      nodes: pullRequest.labels.nodes,
      pageInfo: pullRequest.labels.pageInfo,
      fetchPage: (cursor) async {
        final page = await _api.fetchLabelsPage(target: target, cursor: cursor);
        return (nodes: page.nodes, pageInfo: page.pageInfo);
      },
    );
    if (probe != null) {
      _fullReads[target.registryKey] = (
        probe: probe,
        readAt: polledAt,
        pullRequest: pullRequest,
        reviews: reviews,
        opinionatedReviews: opinionatedReviews,
        threads: threads,
        labels: labels,
      );
    }
    return _normalize(
      pullRequest: pullRequest,
      contexts: contexts,
      reviews: reviews,
      opinionatedReviews: opinionatedReviews,
      threads: threads,
      labels: labels,
      selfLogin: selfLogin,
      replyLogins: replyLogins,
      requiredReviewers: requiredReviewers,
      ignoredChecks: ignoredChecks,
      polledAt: polledAt,
    );
  }

  Future<List<GhCheckContextDto>> _checkContexts({
    required PullRequestTarget target,
    required GhPullRequestDto pullRequest,
  }) async {
    final firstCommit = pullRequest.commits.nodes.firstOrNull;
    final firstContexts = firstCommit?.commit.statusCheckRollup?.contexts;
    if (firstContexts == null) return const [];
    return await _collect(
      connection: "check-context",
      nodes: firstContexts.nodes,
      pageInfo: firstContexts.pageInfo,
      fetchPage: (cursor) async {
        final page = await _api.fetchCheckContextsPage(
          target: target,
          headSha: pullRequest.headRefOid,
          cursor: cursor,
        );
        return page == null ? null : (nodes: page.nodes, pageInfo: page.pageInfo);
      },
    );
  }

  /// Follows [pageInfo] until GitHub reports no further page. A missing or
  /// repeated cursor, or a page whose connection is gone, fails the poll.
  Future<List<N>> _collect<N>({
    required String connection,
    required List<N> nodes,
    required GhPageInfoDto pageInfo,
    required Future<({List<N> nodes, GhPageInfoDto pageInfo})?> Function(String cursor) fetchPage,
  }) async {
    final collected = [...nodes];
    final seenCursors = <String>{};
    var current = pageInfo;
    while (current.hasNextPage) {
      final cursor = current.endCursor;
      if (cursor == null || !seenCursors.add(cursor)) {
        throw PullRequestPaginationException(
          connection: connection,
          problem: PullRequestPaginationProblem.invalidCursor,
        );
      }
      final page = await fetchPage(cursor);
      if (page == null) {
        throw PullRequestPaginationException(
          connection: connection,
          problem: PullRequestPaginationProblem.connectionVanished,
        );
      }
      collected.addAll(page.nodes);
      current = page.pageInfo;
    }
    return collected;
  }

  PullRequestSnapshot _normalize({
    required GhPullRequestDto pullRequest,
    required List<GhCheckContextDto> contexts,
    required List<GhReviewDto> reviews,
    required List<GhReviewDto> opinionatedReviews,
    required List<GhReviewThreadDto> threads,
    required List<GhLabelDto> labels,
    required String selfLogin,
    required List<String> replyLogins,
    required List<String> requiredReviewers,
    required List<String> ignoredChecks,
    required DateTime polledAt,
  }) {
    final commentMapper = _PullRequestCommentMapper(selfLogin: selfLogin, replyLogins: replyLogins);
    // GitHub sets submittedAt on every submitted review, so a review without
    // one is still pending and is left out with the PENDING ones.
    List<({GhReviewDto review, GhActorDto author, DateTime submittedAt})> submitted({
      required Iterable<GhReviewDto> reviews,
    }) => [
      for (final review in reviews)
        if ((review.author, review.submittedAt) case (final GhActorDto author, final DateTime submittedAt)
            when review.state != GhReviewStateDto.pending)
          (review: review, author: author, submittedAt: submittedAt),
    ];
    final submittedReviews = submitted(reviews: reviews);
    // A bot's newer review replaces its older ones, but each text a person
    // writes counts, also the PR author's own, which latestReviews leaves out.
    final reviewsWithFeedback = submitted(
      reviews: {
        for (final review in reviews) review.id: review,
        for (final review in pullRequest.reviews.nodes)
          if (review.author?.kind != GhActorKindDto.bot) review.id: review,
      }.values,
    );
    final issueComments = [
      for (final comment in pullRequest.comments.nodes) commentMapper.mapComment(comment: comment),
    ];
    final agentReplyCount = issueComments
        .where((comment) => comment.origin == PullRequestCommentOrigin.agentReply)
        .length;
    final issueCommentsTotal = pullRequest.comments.totalCount - agentReplyCount;
    // Approvals come from the opinionated reviews: latestReviews keeps a later
    // COMMENTED review, which would hide an approval GitHub still counts.
    final approvedHead = {
      for (final review in opinionatedReviews)
        if ((review.author, review.state, review.commit?.oid)
            case (final GhActorDto author, GhReviewStateDto.approved, final String oid)
            when oid == pullRequest.headRefOid)
          _restLogin(author: author),
    };
    final awaitingApprovalFrom = [
      for (final login in requiredReviewers)
        if (!approvedHead.contains(login.toLowerCase())) login,
    ];
    // A cancelled CheckRun next to another run of the same check on the head
    // is a superseded duplicate: the other runs alone decide that check.
    final namesNotCancelled = {
      for (final context in contexts)
        if (context case GhCheckRunDto(:final name, :final conclusion)
            when conclusion != GhCheckConclusionDto.cancelled)
          name,
    };
    final currentContexts = contexts.where(
      (context) =>
          !(context is GhCheckRunDto &&
              context.conclusion == GhCheckConclusionDto.cancelled &&
              namesNotCancelled.contains(context.name)),
    );

    return PullRequestSnapshot(
      title: pullRequest.title,
      url: pullRequest.url,
      state: switch (pullRequest.state) {
        GhPullRequestStateDto.open => PullRequestState.open,
        GhPullRequestStateDto.merged => PullRequestState.merged,
        GhPullRequestStateDto.closed => PullRequestState.closed,
      },
      mergeable: switch (pullRequest.mergeable) {
        GhMergeableStateDto.mergeable => PullRequestMergeable.mergeable,
        GhMergeableStateDto.conflicting => PullRequestMergeable.conflicting,
        GhMergeableStateDto.unknown => PullRequestMergeable.unknown,
      },
      headSha: pullRequest.headRefOid,
      baseBranch: pullRequest.baseRefName,
      // Only an empty repository has no default branch, and it has no PRs.
      defaultBranch: pullRequest.repository.defaultBranchRef?.name ?? pullRequest.baseRefName,
      checks: [
        for (final context in currentContexts)
          if (_check(context: context) case final PullRequestCheck check
              when !ignoredChecks.any((name) => name.toLowerCase() == check.name.toLowerCase()))
            check,
      ],
      reviews: [
        for (final (:review, :author, :submittedAt) in submittedReviews)
          PullRequestReview(
            login: author.login,
            state: _reviewState(state: review.state),
            submittedAt: submittedAt,
          ),
      ],
      reviewSummaries: [
        for (final (:review, :author, :submittedAt) in reviewsWithFeedback)
          if (review.body.trim().isNotEmpty ||
              (review.state == GhReviewStateDto.changesRequested && review.comments.totalCount == 0))
            commentMapper.map(
              id: review.id,
              author: author,
              body: review.body,
              createdAt: submittedAt,
              reviewState: null,
            ),
      ],
      pendingReviewers: [
        for (final request in pullRequest.reviewRequests.nodes)
          if (switch (request.requestedReviewer) {
                GhRequestedUserDto(:final login) || GhRequestedBotDto(:final login) => login,
                GhRequestedTeamDto(:final slug) => slug,
                GhUnknownRequestedReviewerDto() || null => null,
              }
              case final String name)
            name,
      ],
      awaitingApprovalFrom: awaitingApprovalFrom,
      headApproved: approvedHead.isNotEmpty && awaitingApprovalFrom.isEmpty,
      reviewThreads: [
        for (final thread in threads)
          PullRequestReviewThread(
            id: thread.id,
            isResolved: thread.isResolved,
            path: thread.path,
            line: thread.line ?? thread.originalLine,
            comments: [for (final comment in thread.comments.nodes) commentMapper.mapComment(comment: comment)],
          ),
      ],
      issueCommentsTotal: issueCommentsTotal < 0 ? 0 : issueCommentsTotal,
      issueComments: issueComments,
      labels: [for (final label in labels) label.name],
      codexReview: _codexReview(
        pullRequest: pullRequest,
        reviewTimes: [
          for (final (:author, :submittedAt, review: _) in submittedReviews)
            if (_restLogin(author: author) == codexLogin) submittedAt,
        ],
        threads: threads,
      ),
      polledAt: polledAt,
    );
  }

  /// Codex's review state, when Codex is active on the PR: it posted at least
  /// one review-summary comment. [reviewTimes] are when Codex's reviews were
  /// submitted.
  PullRequestCodexReview? _codexReview({
    required GhPullRequestDto pullRequest,
    required List<DateTime> reviewTimes,
    required List<GhReviewThreadDto> threads,
  }) {
    final headCommittedAt = pullRequest.commits.nodes.firstOrNull?.commit.committedDate;
    final summaries = [
      for (final comment in pullRequest.comments.nodes)
        if (comment.author case final author? when _restLogin(author: author) == codexLogin)
          if (_codexStatePattern.firstMatch(comment.body)?.group(1) case final json?)
            (editedAt: comment.lastEditedAt ?? comment.createdAt, review: _codeReview(json: json)),
    ]..sort((a, b) => a.editedAt.compareTo(b.editedAt));
    final latest = summaries.lastOrNull;
    if (latest == null || headCommittedAt == null) return null;
    final activity = [
      for (final summary in summaries) summary.editedAt,
      ...reviewTimes,
      for (final thread in threads)
        for (final comment in thread.comments.nodes)
          if (comment.author case final author? when _restLogin(author: author) == codexLogin) comment.createdAt,
    ];
    final review = latest.review;
    return PullRequestCodexReview(
      completedSha: review?.status == GhCodexReviewStatusDto.completed ? review?.commitSha : null,
      failedSha: review?.status == GhCodexReviewStatusDto.failed ? review?.commitSha : null,
      lastActivityAt: activity.reduce((a, b) => a.isAfter(b) ? a : b),
      headCommittedAt: headCommittedAt,
    );
  }

  /// The code review in one summary's embedded state. Malformed JSON reads as
  /// no finished review, which holds until the head's review window ends.
  GhCodexCodeReviewDto? _codeReview({required String json}) {
    try {
      return GhCodexReviewStateDto.fromJson(jsonDecodeMap(json)).codeReview;
    } on FormatException catch (error) {
      Log.w("PR monitor: Codex's review state is not a JSON object", error);
      return null;
    }
  }

  PullRequestCheck? _check({required GhCheckContextDto context}) => switch (context) {
    GhCheckRunDto(:final id, :final name, :final status, :final conclusion) => PullRequestCheck(
      id: id,
      name: name,
      outcome: switch (status) {
        GhCheckStatusDto.completed => switch (conclusion) {
          GhCheckConclusionDto.success ||
          GhCheckConclusionDto.neutral ||
          GhCheckConclusionDto.skipped => PullRequestCheckOutcome.success,
          GhCheckConclusionDto.failure ||
          GhCheckConclusionDto.cancelled ||
          GhCheckConclusionDto.timedOut ||
          GhCheckConclusionDto.actionRequired ||
          GhCheckConclusionDto.startupFailure ||
          GhCheckConclusionDto.stale => PullRequestCheckOutcome.failure,
          GhCheckConclusionDto.unknown || null => _unknownOutcome(
            check: name,
            field: "conclusion",
            outcome: PullRequestCheckOutcome.failure,
          ),
        },
        GhCheckStatusDto.requested ||
        GhCheckStatusDto.queued ||
        GhCheckStatusDto.inProgress ||
        GhCheckStatusDto.waiting ||
        GhCheckStatusDto.pending => PullRequestCheckOutcome.pending,
        GhCheckStatusDto.unknown => _unknownOutcome(
          check: name,
          field: "status",
          outcome: PullRequestCheckOutcome.pending,
        ),
      },
    ),
    GhStatusContextDto(:final context, :final state, :final createdAt) => PullRequestCheck(
      id: "status:$context:${createdAt.toUtc().toIso8601String()}",
      name: context,
      outcome: switch (state) {
        GhStatusStateDto.success => PullRequestCheckOutcome.success,
        GhStatusStateDto.pending || GhStatusStateDto.expected => PullRequestCheckOutcome.pending,
        GhStatusStateDto.error || GhStatusStateDto.failure => PullRequestCheckOutcome.failure,
        GhStatusStateDto.unknown => _unknownOutcome(
          check: context,
          field: "state",
          outcome: PullRequestCheckOutcome.failure,
        ),
      },
    ),
    GhUnknownCheckContextDto() => null,
  };

  /// A check [field] value GitHub added since this was written: reported, and
  /// read as [outcome].
  PullRequestCheckOutcome _unknownOutcome({
    required String check,
    required String field,
    required PullRequestCheckOutcome outcome,
  }) {
    Log.e('PR monitor: check "$check" has an unknown or missing $field, read as ${outcome.name}');
    return outcome;
  }
}

PullRequestReviewState _reviewState({required GhReviewStateDto state}) => switch (state) {
  GhReviewStateDto.pending => PullRequestReviewState.pending,
  GhReviewStateDto.commented => PullRequestReviewState.commented,
  GhReviewStateDto.approved => PullRequestReviewState.approved,
  GhReviewStateDto.changesRequested => PullRequestReviewState.changesRequested,
  GhReviewStateDto.dismissed => PullRequestReviewState.dismissed,
  GhReviewStateDto.unknown => PullRequestReviewState.unknown,
};

/// [author]'s lowercased login in REST form, as the settings hold it. GraphQL
/// drops the `[bot]` suffix that REST uses for an app's login.
String _restLogin({required GhActorDto author}) {
  final login = author.login.toLowerCase();
  return author.kind == GhActorKindDto.bot && !login.endsWith("[bot]") ? "$login[bot]" : login;
}

class _PullRequestCommentMapper({required final String _selfLogin, required final List<String> _replyLogins}) {
  static const String _ghostLogin = "ghost";

  /// Whether a [_replyLogins] account wrote it.
  bool _isReplyAccount({required GhActorDto author}) {
    final login = _restLogin(author: author);
    return _replyLogins.any((replyLogin) => replyLogin.toLowerCase() == login);
  }

  PullRequestComment mapComment({required GhCommentDto comment}) => map(
    id: comment.id,
    author: comment.author,
    body: comment.body,
    createdAt: comment.createdAt,
    reviewState: switch (comment.pullRequestReview) {
      GhCommentReviewDto(:final state) => _reviewState(state: state),
      null => null,
    },
  );

  PullRequestComment map({
    required String id,
    required GhActorDto? author,
    required String body,
    required DateTime createdAt,
    required PullRequestReviewState? reviewState,
  }) {
    final login = author?.login ?? _ghostLogin;
    final isLocal = login.toLowerCase() == _selfLogin.toLowerCase();
    final isReplyAccount = author != null && _isReplyAccount(author: author);
    // A reply account may also review, so only its marked comments are
    // replies; the rest are feedback like anyone else's.
    return PullRequestComment(
      id: id,
      author: login,
      isBot: author?.kind == GhActorKindDto.bot,
      createdAt: createdAt,
      body: body,
      origin: switch ((isLocal, isReplyAccount, isSesoriReply(body: body))) {
        (true, _, true) || (_, true, true) => PullRequestCommentOrigin.agentReply,
        (true, _, false) => PullRequestCommentOrigin.local,
        (false, _, _) => PullRequestCommentOrigin.other,
      },
      reviewState: reviewState,
    );
  }
}
