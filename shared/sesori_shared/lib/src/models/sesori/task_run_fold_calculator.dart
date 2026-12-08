/// One unpinned run of a recurring task, as the session list folds them.
/// [keepsRow] is whether it works, waits for the user or was cut off.
typedef TaskRunFoldInput = ({String sessionId, String taskId, int createdAt, bool keepsRow});

/// How the session list shows a recurring task once: its newest run stands
/// for it, and each older run folds into that row unless it keeps a row of its
/// own. The bridge's All count and the apps' rows apply this one rule, so the
/// count matches the rows.
class const TaskRunFoldCalculator() {
  /// Each task's row, keyed by its newest run's session id, with the runs
  /// folded into it in [runs]' order. Ties in creation go to the greater id.
  Map<String, ({String taskId, List<String> foldedIds})> fold({required List<TaskRunFoldInput> runs}) {
    final newest = <String, TaskRunFoldInput>{};
    for (final run in runs) {
      final current = newest[run.taskId];
      if (current == null ||
          run.createdAt > current.createdAt ||
          (run.createdAt == current.createdAt && run.sessionId.compareTo(current.sessionId) > 0)) {
        newest[run.taskId] = run;
      }
    }
    return {
      for (final MapEntry(key: taskId, value: head) in newest.entries)
        head.sessionId: (
          taskId: taskId,
          foldedIds: [
            for (final run in runs)
              if (run.taskId == taskId && run.sessionId != head.sessionId && !run.keepsRow) run.sessionId,
          ],
        ),
    };
  }
}
