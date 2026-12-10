import "package:meta/meta.dart";

import "../../repositories/models/pull_request_auto_merge_source.dart";

/// Whether auto-merge applies to a PR, as one watcher's reports show it, and
/// which choice decides that.
@immutable
sealed class const PullRequestEffectiveAutoMerge() {
  bool get enabled;
}

/// The watcher's own choice decides, on or off.
final class const PullRequestOwnAutoMerge({
  @override required final bool enabled,
  required final PullRequestAutoMergeSource source,
}) extends PullRequestEffectiveAutoMerge {
  @override
  bool operator ==(Object other) =>
      other is PullRequestOwnAutoMerge && other.enabled == enabled && other.source == source;

  @override
  int get hashCode => Object.hash(enabled, source);
}

/// The watcher's own choice is off, but another session's watch of the PR
/// turns auto-merge on, from [source].
final class const PullRequestOtherWatchAutoMerge({required final PullRequestAutoMergeSource source})
    extends PullRequestEffectiveAutoMerge {
  @override
  bool get enabled => true;

  @override
  bool operator ==(Object other) => other is PullRequestOtherWatchAutoMerge && other.source == source;

  @override
  int get hashCode => source.hashCode;
}
