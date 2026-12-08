import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../errors/remote_failure_reason.dart";
import "../../services/models/session_list_quick_filter.dart";
import "../../services/models/session_scheduled_mark.dart";
import "../../services/models/session_sending.dart";
import "../../services/models/session_window_state.dart";

part "all_sessions_state.freezed.dart";

/// One session of the all-projects list, with its project and what its row
/// shows of its live state.
@Freezed()
sealed class AllSessionsRow with _$AllSessionsRow {
  const factory({
    required Session session,
    required ProjectSummary project,
    required bool isRunning,
    required bool isUnseen,
    required bool isAwaitingInput,
    required bool isRetrying,

    /// A bridge stop cut the session's last turn off and the user has not
    /// opened the session or sent anything since; never while it runs again.
    required bool isInterrupted,
    required int backgroundTaskCount,

    /// A send of the session into another, while it lasts: this app's own,
    /// or one the bridge reports from any device.
    required SessionSending? sending,

    /// What the row says about Sesori waking the session again by itself.
    required SessionScheduledMark scheduledMark,

    /// The recurring task the row stands for, as the newest of its listed
    /// runs, while the list folds each task's settled older runs into it.
    /// Null for a row that stands for its session alone.
    required AllSessionsTaskFold? taskFold,
  }) = _AllSessionsRow;
}

/// A recurring task's row: its newest listed run, standing in for its
/// settled older runs, which have no rows of their own.
@Freezed()
sealed class AllSessionsTaskFold with _$AllSessionsTaskFold {
  const factory({
    required String taskId,

    /// Archived with the row, so the task leaves the list until its next run.
    required List<Session> foldedRuns,
  }) = _AllSessionsTaskFold;
}

/// How many sessions each chip would show under the current query.
@Freezed()
sealed class const SessionListChipCounts._() with _$SessionListChipCounts {
  const factory({
    required int all,
    required int running,
    required int unread,
  }) = _SessionListChipCounts;

  int of({required SessionListQuickFilter filter}) => switch (filter) {
    SessionListQuickFilter.all => all,
    SessionListQuickFilter.running => running,
    SessionListQuickFilter.unread => unread,
  };
}

/// An unchanged resolve is an equal state, so the cubit emits nothing. The
/// lists stay the ones the cubit made, so a list identical to the previous
/// state's is unchanged.
@Freezed(makeCollectionsUnmodifiable: false)
sealed class AllSessionsState with _$AllSessionsState {
  const factory({
    /// The project the list is filtered to, or null for every project.
    required String? projectId,
    required String query,
    required SessionListQuickFilter quickFilter,

    /// The loaded sessions, newest first, by last update (archived: by archive
    /// time) and never by status, narrowed by the filter, the query, the chip
    /// and the hidden sessions. Date headings are the presentation's, over
    /// this order.
    ///
    /// Without a query or a chip, each recurring task's runs fold into one
    /// row, its newest run's; an older run keeps its own row while it is
    /// pinned, works, waits for the user or was cut off.
    required List<AllSessionsRow> rows,

    /// The bridge's counts under the filter and the query. A hidden session
    /// stays counted until the change that hides it reaches the bridge.
    required SessionListChipCounts counts,

    /// The page after [rows], or null when every matching session is listed.
    required SessionWindowLoadMore? loadMore,

    /// Whether [rows] are the previous search, filter or chip narrowed to
    /// this one until the bridge answers: rows it lacks may still come.
    required bool awaitingAnswer,

    /// Whether any session of a listed project waits for the user's answer,
    /// whether or not the filter, the query, the chip or the loaded pages list
    /// it. A hidden session, such as one inside its archive's Undo window,
    /// does not count.
    required bool anySessionAwaitingInput,

    /// Why the sessions could not be loaded, with none to show.
    required RemoteFailureReason? failure,

    /// Whether the project list or the sessions are still loading for the
    /// first time, or a retry after a failure has not answered yet.
    required bool isLoading,

    /// The bridge's "No project" project, or null on a bridge without one.
    required String? scratchProjectId,

    /// The new-session default: the filter, otherwise [scratchProjectId],
    /// otherwise the project of the newest session, otherwise null. On a
    /// bridge without [scratchProjectId] and without a filter, the default
    /// stays null until the newest session is known, so a consumer that holds
    /// the first default it sees never holds a guess. The newest session is
    /// read only while nothing narrows the list, and kept through a search or
    /// a chip.
    required String? defaultProjectId,
  }) = _AllSessionsState;
}
