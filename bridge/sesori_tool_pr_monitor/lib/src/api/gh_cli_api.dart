import "dart:async";
import "dart:convert" show jsonEncode;
import "dart:io" show ProcessException;

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show CommandExecutor, CommandResult, NetworkReachabilityApi;
import "package:sesori_shared/sesori_shared.dart" show asStringKeyedMap, jsonDecodeListMap, jsonDecodeMap;

import "../models/gh_cli_exception.dart";
import "../models/pull_request_target.dart";
import "models/gh_branch_pull_request_dto.dart";
import "models/gh_graphql_response_dto.dart";
import "models/gh_pull_request_dto.dart";
import "models/gh_rest_pull_request_dto.dart";

/// GitHub through the user's own `gh` CLI on PATH, with its own credentials.
///
/// Each method is one `gh` call with a [commandTimeout]. Failures throw a
/// [GhCliException]; following pagination is the caller's job.
class GhCliApi({required final CommandExecutor _commandExecutor, required final NetworkReachabilityApi _network}) {
  static const Duration commandTimeout = Duration(seconds: 60);

  // gh documents exit code 4 as "authentication required".
  static const int _authRequiredExitCode = 4;
  static final RegExp _notFoundPattern = RegExp(
    "could not resolve to|not found|404|no pull requests found",
    caseSensitive: false,
  );
  static final RegExp _unresolvedHostPattern = RegExp("could not resolve host", caseSensitive: false);
  static final RegExp _httpStatusPattern = RegExp(r"\bHTTP\s+(\d{3})\b", caseSensitive: false);

  static final RegExp _bareHttpFailurePattern = RegExp(r"^gh: HTTP \d{3}$");

  /// The login `gh` is signed in as on github.com.
  Future<String> fetchAuthenticatedLogin() async {
    final stdout = await _run(arguments: const ["api", "--hostname", "github.com", "user", "--jq", ".login"]);
    final login = stdout.trim();
    if (login.isEmpty) {
      throw const GhCliInvalidResponseException(innerError: FormatException("gh api user returned no login"));
    }
    return login;
  }

  /// The first page of everything a poll needs. Throws
  /// [GhCliNotFoundException] when GitHub answers cleanly without the PR.
  Future<GhPullRequestDto> fetchPullRequest({required PullRequestTarget target}) async {
    final data = await _query(query: _pullRequestQuery, target: target, extraFields: const {}, includeNumber: true);
    return _decode<GhPullRequestDto>(() => GhPullRequestDto.fromJson(_pullRequestJson(data: data, target: target)));
  }

  /// A cheap look at each of [targets] in one request, by registry key. A PR
  /// GitHub gives no complete answer for is left out, and does not fail the
  /// others. Never throws [GhCliNotFoundException], which is about one PR.
  Future<Map<String, GhPullRequestProbe>> fetchPullRequestProbes({required List<PullRequestTarget> targets}) async {
    final result = await _execute(
      workingDirectory: null,
      token: null,
      arguments: _graphQlArguments(
        query: _probesQuery(count: targets.length),
        fields: {
          for (final (index, target) in targets.indexed) ...{"owner$index": target.owner, "repo$index": target.repo},
        },
        numbers: {for (final (index, target) in targets.indexed) "number$index": target.number},
      ),
    );
    final Map<String, dynamic> data;
    final Set<Object?> failed;
    try {
      final response = _probesResponse(result: result);
      if (response == null) throw await _commandFailure(result: result);
      failed = {for (final error in response.errors) error.path?.firstOrNull};
      if (failed.contains(null)) throw _graphQlFailure(errors: response.errors);
      data = _responseData(response: response);
    } on GhCliNotFoundException {
      return const {};
    }
    return _decode<Map<String, GhPullRequestProbe>>(
      () => {
        for (final (index, target) in targets.indexed)
          if (!failed.contains("pr$index"))
            if (asStringKeyedMap(value: asStringKeyedMap(value: data["pr$index"])?["pullRequest"]) case final json?)
              target.registryKey: (
                checks: GhPullRequestChecksDto.fromJson(json),
                rest: jsonEncode(
                  {...json}
                    ..remove("mergeable")
                    ..remove("commits"),
                ),
              ),
      },
    );
  }

  /// The answer in [result], or null when `gh` failed without one. A PR
  /// GitHub can't show makes `gh` fail too, with the other PRs in its output.
  GhGraphQlResponseDto? _probesResponse({required CommandResult result}) {
    if (result.exitCode == 0) return _response(stdout: result.stdout);
    try {
      final response = _response(stdout: result.stdout);
      return response.data == null ? null : response;
    } on GhCliInvalidResponseException {
      return null;
    }
  }

  /// The next page of the head commit's check contexts, or null when the
  /// commit or its rollup is gone, for example after a force-push.
  Future<GhCheckContextConnectionDto?> fetchCheckContextsPage({
    required PullRequestTarget target,
    required String headSha,
    required String cursor,
  }) async {
    final data = await _query(
      query: _checkContextsPageQuery,
      target: target,
      extraFields: {"head": headSha, "cursor": cursor},
      includeNumber: false,
    );
    final commit = asStringKeyedMap(value: asStringKeyedMap(value: data["repository"])?["object"]);
    final contexts = asStringKeyedMap(value: asStringKeyedMap(value: commit?["statusCheckRollup"])?["contexts"]);
    if (contexts == null) return null;
    return _decode<GhCheckContextConnectionDto>(() => GhCheckContextConnectionDto.fromJson(contexts));
  }

  Future<GhReviewConnectionDto> fetchLatestReviewsPage({
    required PullRequestTarget target,
    required String cursor,
  }) async {
    final data = await _query(
      query: _latestReviewsPageQuery,
      target: target,
      extraFields: {"cursor": cursor},
      includeNumber: true,
    );
    return _decode<GhReviewConnectionDto>(
      () => GhReviewConnectionDto.fromJson(_pullRequestField(data: data, target: target, field: "latestReviews")),
    );
  }

  /// The next page of each reviewer's latest APPROVED, CHANGES_REQUESTED or
  /// DISMISSED review, which is what GitHub's merge rules read.
  Future<GhReviewConnectionDto> fetchLatestOpinionatedReviewsPage({
    required PullRequestTarget target,
    required String cursor,
  }) async {
    final data = await _query(
      query: _latestOpinionatedReviewsPageQuery,
      target: target,
      extraFields: {"cursor": cursor},
      includeNumber: true,
    );
    return _decode<GhReviewConnectionDto>(
      () => GhReviewConnectionDto.fromJson(
        _pullRequestField(data: data, target: target, field: "latestOpinionatedReviews"),
      ),
    );
  }

  Future<GhReviewThreadConnectionDto> fetchReviewThreadsPage({
    required PullRequestTarget target,
    required String cursor,
  }) async {
    final data = await _query(
      query: _reviewThreadsPageQuery,
      target: target,
      extraFields: {"cursor": cursor},
      includeNumber: true,
    );
    return _decode<GhReviewThreadConnectionDto>(
      () => GhReviewThreadConnectionDto.fromJson(_pullRequestField(data: data, target: target, field: "reviewThreads")),
    );
  }

  Future<GhLabelConnectionDto> fetchLabelsPage({
    required PullRequestTarget target,
    required String cursor,
  }) async {
    final data = await _query(
      query: _labelsPageQuery,
      target: target,
      extraFields: {"cursor": cursor},
      includeNumber: true,
    );
    return _decode<GhLabelConnectionDto>(
      () => GhLabelConnectionDto.fromJson(_pullRequestField(data: data, target: target, field: "labels")),
    );
  }

  /// The PR as REST shows it, which says whether it is merged at its head.
  Future<GhRestPullRequestDto> fetchRestPullRequest({required PullRequestTarget target}) async {
    final stdout = await _run(
      arguments: [
        "api",
        "--hostname",
        "github.com",
        _pullRequestPath(target: target),
      ],
    );
    return _decode<GhRestPullRequestDto>(() => GhRestPullRequestDto.fromJson(jsonDecodeMap(stdout)));
  }

  /// The pull request whose head is [branch], as `gh` finds it from the
  /// repository checked out at [workingDirectory], or null when the branch
  /// has none.
  Future<GhBranchPullRequestDto?> pullRequestForBranch({
    required String branch,
    required String workingDirectory,
  }) async {
    final String stdout;
    try {
      stdout = await _runIn(
        arguments: ["pr", "view", branch, "--json", "state,headRefOid"],
        workingDirectory: workingDirectory,
        token: null,
      );
    } on GhCliNotFoundException {
      return null;
    }
    return _decode<GhBranchPullRequestDto>(() => GhBranchPullRequestDto.fromJson(jsonDecodeMap(stdout)));
  }

  /// Creates [name] in the repository. GitHub refuses a label that already
  /// exists, which keeps the repository's own color and description.
  Future<void> createLabel({
    required PullRequestTarget target,
    required String name,
    required String color,
    required String description,
  }) => _run(
    arguments: [
      "api",
      "--hostname",
      "github.com",
      "repos/${target.owner}/${target.repo}/labels",
      "-f",
      "name=$name",
      "-f",
      "color=$color",
      "-f",
      "description=$description",
    ],
  );

  Future<void> addLabel({required PullRequestTarget target, required String name}) => _run(
    arguments: [
      "api",
      "--hostname",
      "github.com",
      "${_issuePath(target: target)}/labels",
      "-f",
      "labels[]=$name",
    ],
  );

  /// Throws [GhCliNotFoundException] when the PR does not carry [name].
  Future<void> removeLabel({required PullRequestTarget target, required String name}) => _run(
    arguments: [
      "api",
      "--hostname",
      "github.com",
      "--method",
      "DELETE",
      "${_issuePath(target: target)}/labels/${Uri.encodeComponent(name)}",
    ],
  );

  /// One squash merge of exactly [headSha], titled [title] with an empty body.
  Future<GhMergeResultDto> squashMerge({
    required PullRequestTarget target,
    required String headSha,
    required String title,
  }) async {
    final stdout = await _run(
      arguments: [
        "api",
        "--hostname",
        "github.com",
        "--method",
        "PUT",
        "${_pullRequestPath(target: target)}/merge",
        "-f",
        "merge_method=squash",
        "-f",
        "sha=$headSha",
        "-f",
        "commit_title=$title",
        "-f",
        "commit_message=",
      ],
    );
    return _decode<GhMergeResultDto>(() => GhMergeResultDto.fromJson(jsonDecodeMap(stdout)));
  }

  /// The stacks [target] is in: none for a PR outside a stack. Throws
  /// [GhCliNotFoundException] where GitHub has no stacks.
  Future<List<GhStackDto>> fetchStacks({required PullRequestTarget target}) async {
    final stdout = await _run(
      arguments: [
        "api",
        "--hostname",
        "github.com",
        "repos/${target.owner}/${target.repo}/stacks?pull_request=${target.number}",
      ],
    );
    return _decode<List<GhStackDto>>(
      () => [for (final stack in jsonDecodeListMap(stdout)) GhStackDto.fromJson(stack)],
    );
  }

  /// Starts the squash merge [squashMerge] describes for a PR in a stack,
  /// where GitHub refuses the direct call. It also merges every open PR below
  /// it in the stack. [fetchAsyncMerge] tells how it ends.
  Future<GhAsyncMergeDto> startAsyncSquashMerge({
    required PullRequestTarget target,
    required String headSha,
    required String title,
  }) async {
    final stdout = await _run(
      arguments: [
        "api",
        "--hostname",
        "github.com",
        "--method",
        "PUT",
        "${_pullRequestPath(target: target)}/merge-async",
        "-f",
        "merge_method=squash",
        "-f",
        "merge_action=direct_merge",
        "-f",
        "sha=$headSha",
        "-f",
        "commit_title=$title",
        "-f",
        "commit_message=",
      ],
    );
    return _decode<GhAsyncMergeDto>(() => GhAsyncMergeDto.fromJson(jsonDecodeMap(stdout)));
  }

  Future<GhAsyncMergeDto> fetchAsyncMerge({required PullRequestTarget target, required String uuid}) async {
    final stdout = await _run(
      arguments: [
        "api",
        "--hostname",
        "github.com",
        "${_pullRequestPath(target: target)}/merge-async/$uuid",
      ],
    );
    return _decode<GhAsyncMergeDto>(() => GhAsyncMergeDto.fromJson(jsonDecodeMap(stdout)));
  }

  /// Posts a top-level PR comment as [token]'s account, or `gh`'s own when
  /// null, and returns its URL.
  Future<String> addComment({required PullRequestTarget target, required String body, required String? token}) async {
    final stdout = await _runIn(
      workingDirectory: null,
      token: token,
      arguments: [
        "api",
        "--hostname",
        "github.com",
        "${_issuePath(target: target)}/comments",
        "-f",
        "body=$body",
        "--jq",
        ".html_url",
      ],
    );
    return stdout.trim();
  }

  /// The first comment of the review thread [threadId], read as [token]'s
  /// account, or `gh`'s own when null.
  Future<GhReplyThreadDto> fetchReplyThread({required String threadId, required String? token}) async {
    final data = await _graphQl(query: _replyThreadQuery, fields: {"thread": threadId}, number: null, token: token);
    final thread = asStringKeyedMap(value: data["node"]);
    if (thread == null) throw GhCliNotFoundException(detail: "$threadId is not in the GraphQL response");
    return _decode<GhReplyThreadDto>(() => GhReplyThreadDto.fromJson(thread));
  }

  /// Replies to the review comment [commentId], the first of its thread, as
  /// [token]'s account, or `gh`'s own when null, and returns the reply's URL.
  ///
  /// The `addPullRequestReviewThreadReply` mutation won't do: it attaches the
  /// reply to any draft review of the account, including the short-lived one
  /// GitHub makes for a parallel reply, and the reply stays unpublished.
  Future<String> replyToReviewComment({
    required PullRequestTarget target,
    required String commentId,
    required String body,
    required String? token,
  }) async {
    final stdout = await _runIn(
      workingDirectory: null,
      token: token,
      arguments: [
        "api",
        "--hostname",
        "github.com",
        "${_pullRequestPath(target: target)}/comments/$commentId/replies",
        "-f",
        "body=$body",
        "--jq",
        ".html_url",
      ],
    );
    return stdout.trim();
  }

  String _pullRequestPath({required PullRequestTarget target}) =>
      "repos/${target.owner}/${target.repo}/pulls/${target.number}";

  String _issuePath({required PullRequestTarget target}) =>
      "repos/${target.owner}/${target.repo}/issues/${target.number}";

  Future<Map<String, dynamic>> _query({
    required String query,
    required PullRequestTarget target,
    required Map<String, String> extraFields,
    required bool includeNumber,
  }) => _graphQl(
    query: query,
    fields: {"owner": target.owner, "repo": target.repo, ...extraFields},
    number: includeNumber ? target.number : null,
    token: null,
  );

  /// `-f` sends raw strings; `-F` converts a number to an Int (and would
  /// read a file for an `@` value, so it never carries text).
  Future<Map<String, dynamic>> _graphQl({
    required String query,
    required Map<String, String> fields,
    required int? number,
    required String? token,
  }) async {
    final stdout = await _runIn(
      workingDirectory: null,
      token: token,
      arguments: _graphQlArguments(query: query, fields: fields, numbers: {"number": ?number}),
    );
    final response = _response(stdout: stdout);
    if (response.errors.isNotEmpty) throw _graphQlFailure(errors: response.errors);
    return _responseData(response: response);
  }

  List<String> _graphQlArguments({
    required String query,
    required Map<String, String> fields,
    required Map<String, int> numbers,
  }) => [
    "api",
    "graphql",
    "--hostname",
    "github.com",
    "-f",
    "query=$query",
    for (final MapEntry(:key, :value) in fields.entries) ...["-f", "$key=$value"],
    for (final MapEntry(:key, :value) in numbers.entries) ...["-F", "$key=$value"],
  ];

  GhGraphQlResponseDto _response({required String stdout}) =>
      _decode(() => GhGraphQlResponseDto.fromJson(jsonDecodeMap(stdout)));

  GhCliGraphQlException _graphQlFailure({required List<GhGraphQlErrorDto> errors}) =>
      GhCliGraphQlException(errors: [for (final error in errors) error.message ?? "unknown GraphQL error"]);

  Map<String, dynamic> _responseData({required GhGraphQlResponseDto response}) {
    final data = response.data;
    if (data == null) {
      throw const GhCliInvalidResponseException(innerError: FormatException("GraphQL response has no data"));
    }
    return data;
  }

  Map<String, dynamic> _pullRequestJson({required Map<String, dynamic> data, required PullRequestTarget target}) {
    final pullRequest = asStringKeyedMap(value: asStringKeyedMap(value: data["repository"])?["pullRequest"]);
    if (pullRequest == null) {
      throw GhCliNotFoundException(detail: "${target.displayKey} is not in the GraphQL response");
    }
    return pullRequest;
  }

  Map<String, dynamic> _pullRequestField({
    required Map<String, dynamic> data,
    required PullRequestTarget target,
    required String field,
  }) {
    final connection = asStringKeyedMap(
      value: _pullRequestJson(data: data, target: target)[field],
    );
    if (connection == null) {
      throw GhCliInvalidResponseException(innerError: FormatException("GraphQL response has no $field"));
    }
    return connection;
  }

  T _decode<T>(T Function() decode) {
    try {
      return decode();
    } on GhCliException {
      rethrow;
    } on Object catch (error) {
      throw GhCliInvalidResponseException(innerError: error);
    }
  }

  Future<String> _run({required List<String> arguments}) =>
      _runIn(arguments: arguments, workingDirectory: null, token: null);

  /// [token], when given, replaces `gh`'s own sign-in through `GH_TOKEN`,
  /// which never shows in argv or logs.
  Future<String> _runIn({
    required List<String> arguments,
    required String? workingDirectory,
    required String? token,
  }) async {
    final result = await _execute(arguments: arguments, workingDirectory: workingDirectory, token: token);
    if (result.exitCode == 0) return result.stdout;
    throw await _commandFailure(result: result);
  }

  Future<CommandResult> _execute({
    required List<String> arguments,
    required String? workingDirectory,
    required String? token,
  }) async {
    try {
      return await _commandExecutor.run(
        executable: "gh",
        arguments: arguments,
        workingDirectory: workingDirectory,
        environment: token == null ? null : {"GH_TOKEN": token},
        timeout: commandTimeout,
      );
    } on ProcessException catch (error) {
      throw GhCliUnavailableException(innerError: error);
    } on TimeoutException catch (error) {
      throw await _offlineOr(
        failure: GhCliTimedOutException(timeout: commandTimeout, innerError: error),
      );
    }
  }

  /// Why the failed [result] failed.
  Future<GhCliException> _commandFailure({required CommandResult result}) async => switch (_failure(result: result)) {
    final GhCliCommandFailedException failure => await _offlineOr(failure: failure),
    (GhCliUnavailableException() ||
            GhCliTimedOutException() ||
            GhCliUnauthenticatedException() ||
            GhCliNotFoundException() ||
            GhCliOfflineException() ||
            GhCliGraphQlException() ||
            GhCliInvalidResponseException()) &&
        final failure =>
      failure,
  };

  /// [failure], or [GhCliOfflineException] when this computer is offline.
  /// Asked only after a failure, so a working call costs no lookup.
  Future<GhCliException> _offlineOr({required GhCliException failure}) async =>
      await _network.isOnline() ? failure : GhCliOfflineException(failure: failure);

  GhCliException _failure({required CommandResult result}) {
    final stderr = result.stderr.trim();
    final detail = stderr.isEmpty ? "exit code ${result.exitCode}" : stderr;
    final statusText = _httpStatusPattern.firstMatch(detail)?.group(1);
    final httpStatus = statusText == null ? null : int.tryParse(statusText);
    if (result.exitCode == _authRequiredExitCode || httpStatus == 401) {
      return GhCliUnauthenticatedException(detail: detail);
    }
    if (_notFoundPattern.hasMatch(detail) && !_unresolvedHostPattern.hasMatch(detail)) {
      return GhCliNotFoundException(detail: detail);
    }
    // Some answers carry GitHub's reason only in the body, which gh prints on stdout.
    final body = result.stdout.trim();
    return GhCliCommandFailedException(
      exitCode: result.exitCode,
      httpStatus: httpStatus,
      detail: _bareHttpFailurePattern.hasMatch(detail) && body.isNotEmpty ? "$detail: $body" : detail,
    );
  }
}

const String _checkContextNodes = """
          nodes {
            __typename
            ... on CheckRun { id name status conclusion }
            ... on StatusContext { context state createdAt }
          }""";

const String _reviewNodes = """
        nodes {
          id author { login __typename } state submittedAt body
          comments(first: 1) { totalCount }
          commit { oid }
        }""";

const String _reviewThreadNodes = """
        nodes {
          id isResolved path line originalLine
          comments(last: 100) {
            nodes { id author { login __typename } body createdAt pullRequestReview { state } }
          }
        }""";

const String _pullRequestQuery =
    """
query(\$owner: String!, \$repo: String!, \$number: Int!) {
  repository(owner: \$owner, name: \$repo) {
    pullRequest(number: \$number) {
      title url state mergeable headRefOid baseRefName
      repository { defaultBranchRef { name } }
      commits(last: 1) { nodes { commit { committedDate statusCheckRollup {
        contexts(first: 100) {
          pageInfo { hasNextPage endCursor }
$_checkContextNodes
        }
      } } } }
      reviewRequests(first: 50) { nodes { requestedReviewer {
        __typename
        ... on User { login }
        ... on Team { slug }
        ... on Bot { login }
      } } }
      latestReviews(first: 50) {
        pageInfo { hasNextPage endCursor }
$_reviewNodes
      }
      latestOpinionatedReviews(first: 50) {
        pageInfo { hasNextPage endCursor }
$_reviewNodes
      }
      reviews(last: 100) {
        pageInfo { hasNextPage endCursor }
$_reviewNodes
      }
      reviewThreads(first: 100) {
        pageInfo { hasNextPage endCursor }
$_reviewThreadNodes
      }
      comments(last: 100) { totalCount nodes { id author { login __typename } body createdAt lastEditedAt } }
      labels(first: 100) {
        pageInfo { hasNextPage endCursor }
        nodes { name }
      }
    }
  }
}""";

/// One `pr<index>` alias per PR. Everything but `mergeable` and `commits` is
/// only compared with the PR's last answer, so it asks for what differs when
/// something the full query reads has changed.
String _probesQuery({required int count}) =>
    """
query(${[for (var index = 0; index < count; index++) "\$owner$index: String!, \$repo$index: String!, \$number$index: Int!"].join(", ")}) {
${[for (var index = 0; index < count; index++) "  pr$index: repository(owner: \$owner$index, name: \$repo$index) { pullRequest(number: \$number$index) { ...Probe } }"].join("\n")}
}
fragment Probe on PullRequest {
  mergeable
  commits(last: 1) { nodes { commit { committedDate statusCheckRollup {
    contexts(first: 100) {
      pageInfo { hasNextPage endCursor }
$_checkContextNodes
    }
  } } } }
  title url state headRefOid baseRefName updatedAt
  repository { defaultBranchRef { name } }
  reviewRequests { totalCount }
  reviews(last: 100) { totalCount nodes { id state submittedAt lastEditedAt } }
  reviewThreads(first: 100) { totalCount nodes { isResolved } }
  comments(last: 100) { totalCount nodes { id lastEditedAt } }
  labels(first: 100) { nodes { name } }
}""";

const String _checkContextsPageQuery =
    """
query(\$owner: String!, \$repo: String!, \$head: GitObjectID!, \$cursor: String!) {
  repository(owner: \$owner, name: \$repo) {
    object(oid: \$head) {
      ... on Commit {
        statusCheckRollup {
          contexts(first: 100, after: \$cursor) {
            pageInfo { hasNextPage endCursor }
$_checkContextNodes
          }
        }
      }
    }
  }
}""";

const String _latestReviewsPageQuery =
    """
query(\$owner: String!, \$repo: String!, \$number: Int!, \$cursor: String!) {
  repository(owner: \$owner, name: \$repo) {
    pullRequest(number: \$number) {
      latestReviews(first: 50, after: \$cursor) {
        pageInfo { hasNextPage endCursor }
$_reviewNodes
      }
    }
  }
}""";

const String _latestOpinionatedReviewsPageQuery =
    """
query(\$owner: String!, \$repo: String!, \$number: Int!, \$cursor: String!) {
  repository(owner: \$owner, name: \$repo) {
    pullRequest(number: \$number) {
      latestOpinionatedReviews(first: 50, after: \$cursor) {
        pageInfo { hasNextPage endCursor }
$_reviewNodes
      }
    }
  }
}""";

const String _reviewThreadsPageQuery =
    """
query(\$owner: String!, \$repo: String!, \$number: Int!, \$cursor: String!) {
  repository(owner: \$owner, name: \$repo) {
    pullRequest(number: \$number) {
      reviewThreads(first: 100, after: \$cursor) {
        pageInfo { hasNextPage endCursor }
$_reviewThreadNodes
      }
    }
  }
}""";

const String _replyThreadQuery = r"""
query($thread: ID!) {
  node(id: $thread) {
    ... on PullRequestReviewThread {
      comments(first: 1) { nodes { fullDatabaseId } }
    }
  }
}""";

const String _labelsPageQuery = r"""
query($owner: String!, $repo: String!, $number: Int!, $cursor: String!) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $number) {
      labels(first: 100, after: $cursor) {
        pageInfo { hasNextPage endCursor }
        nodes { name }
      }
    }
  }
}""";
