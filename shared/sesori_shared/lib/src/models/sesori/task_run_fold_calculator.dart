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
    final byTask = <String, List<TaskRunFoldInput>>{};
    for (final run in runs) {
      (byTask[run.taskId] ??= []).add(run);
    }
    final rows = <String, ({String taskId, List<String> foldedIds})>{};
    for (final MapEntry(key: taskId, value: taskRuns) in byTask.entries) {
      final head = taskRuns.reduce(_newer);
      rows[head.sessionId] = (
        taskId: taskId,
        foldedIds: [
          for (final run in taskRuns)
            if (run.sessionId != head.sessionId && !run.keepsRow) run.sessionId,
        ],
      );
    }
    return rows;
  }

  static TaskRunFoldInput _newer(TaskRunFoldInput a, TaskRunFoldInput b) {
    if (b.createdAt != a.createdAt) return b.createdAt > a.createdAt ? b : a;
    return b.sessionId.compareTo(a.sessionId) > 0 ? b : a;
  }
}
