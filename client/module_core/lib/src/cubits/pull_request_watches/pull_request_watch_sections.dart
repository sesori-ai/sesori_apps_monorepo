import "package:sesori_shared/sesori_shared.dart";

import "../../services/models/pull_request_watch_stage.dart";
import "../../utils/held_sections.dart";
import "pull_request_watch_list_state.dart";

/// One group's rows, as the list shows them; the group is the stage it
/// gathers, which orders the groups.
typedef PullRequestWatchSection = HeldSection<PullRequestWatchStage, PullRequestWatchListItem>;

/// The list's rows under their groups, only [sessionId]'s when it is set.
/// A session's list keeps every merged row; the list of all sessions only
/// those merged since [now]'s local midnight, so it does not grow forever.
///
/// While a list stays open it passes the sections it [shown] last, so rows
/// keep their places (see [arrangeHeldSections]). Open rows join by
/// repository and number, merged ones newest first.
List<PullRequestWatchSection> arrangePullRequestWatches({
  required List<PullRequestWatchListItem> watches,
  required String? sessionId,
  required DateTime now,
  required List<PullRequestWatchSection>? shown,
}) {
  final todayStart = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
  return arrangeHeldSections(
    groups: PullRequestWatchStage.values,
    rows: [
      for (final item in watches)
        if (_listed(item: item, sessionId: sessionId, todayStart: todayStart)) item,
    ],
    shown: shown,
    keyOf: (item) => item.key,
    groupOf: _groupOf,
    order: _listOrder,
  );
}

/// Whether a row is out of place: under another group than its status's, as
/// one whose status changed while the list stayed open, or out of its group's
/// order, as one that joined the end. The list regroups once left alone.
bool pullRequestWatchesMisgrouped({required List<PullRequestWatchSection> sections}) =>
    heldSectionsOutOfPlace(sections: sections, groupOf: _groupOf, order: _listOrder);

PullRequestWatchStage _groupOf(PullRequestWatchListItem item) => PullRequestWatchStage.of(status: item.watch.status);

bool _listed({required PullRequestWatchListItem item, required String? sessionId, required int todayStart}) =>
    switch ((sessionId, item.watch.status)) {
      (final only?, _) => item.sessionId == only,
      (null, PullRequestWatchStatusMerged(:final mergedAt)) => mergedAt >= todayStart,
      (null, _) => true,
    };

int _listOrder(PullRequestWatchListItem a, PullRequestWatchListItem b) {
  if ((a.watch.status, b.watch.status)
      case (
        PullRequestWatchStatusMerged(mergedAt: final aMergedAt),
        PullRequestWatchStatusMerged(mergedAt: final bMergedAt),
      )
      when aMergedAt != bMergedAt) {
    return bMergedAt.compareTo(aMergedAt);
  }
  final byRepository = a.watch.repository.compareTo(b.watch.repository);
  if (byRepository != 0) return byRepository;
  final byNumber = a.watch.number.compareTo(b.watch.number);
  return byNumber != 0 ? byNumber : a.sessionId.compareTo(b.sessionId);
}
