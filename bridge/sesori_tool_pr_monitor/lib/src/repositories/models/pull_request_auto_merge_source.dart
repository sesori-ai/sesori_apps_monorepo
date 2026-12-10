/// Where a watch's auto-merge choice came from, so reports can say why it is
/// on or off.
enum PullRequestAutoMergeSource() {
  /// An agent chose it: `watch_pr` with `auto_merge`, or `set_pr_auto_merge`.
  requested,

  /// The repository's own setting in `configure_pr_monitor`.
  repositorySetting,

  /// The default setting in `configure_pr_monitor`.
  defaultSetting,

  /// The user's auto-merge switch in the app.
  appSwitch,

  /// A watch saved before sources were recorded.
  unrecorded,
}
