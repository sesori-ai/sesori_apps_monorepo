/// What the watches of some sessions know of a PR.
enum PullRequestWatchState() {
  /// None of them watches it.
  none,

  /// Watched, and neither approved at its current head nor ended.
  open,
  approved,
  merged,
  closed,
}
