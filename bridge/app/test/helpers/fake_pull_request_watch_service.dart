import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart";

/// A PR monitor whose watches the test sets: the sessions of [watchedBy]
/// watch every PR, which stands as [state].
class FakePullRequestWatchService() implements PullRequestWatchService {
  Set<String> watchedBy = {};
  PullRequestWatchState state = PullRequestWatchState.open;

  @override
  Future<PullRequestWatchState> watchStateIn({
    required Set<String> sessionIds,
    required PullRequestTarget target,
  }) async => sessionIds.any(watchedBy.contains) ? state : PullRequestWatchState.none;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
