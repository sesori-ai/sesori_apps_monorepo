import "package:meta/meta.dart";

import "../../repositories/models/pull_request_auto_merge_source.dart";

/// Whether auto-merge applies to a PR, as one watcher's reports show it, and
/// which choice decides that.
@immutable
class const PullRequestEffectiveAutoMerge({
  required final bool enabled,

  /// Where the deciding choice came from: the watcher's own, or with
  /// [fromOtherWatch] the choice of another session's watch that turns it on.
  required final PullRequestAutoMergeSource source,

  /// Another session's watch of the PR turns auto-merge on while this
  /// watcher's own choice is off.
  required final bool fromOtherWatch,
}) {
  @override
  bool operator ==(Object other) =>
      other is PullRequestEffectiveAutoMerge &&
      other.enabled == enabled &&
      other.source == source &&
      other.fromOtherWatch == fromOtherWatch;

  @override
  int get hashCode => Object.hash(enabled, source, fromOtherWatch);
}
