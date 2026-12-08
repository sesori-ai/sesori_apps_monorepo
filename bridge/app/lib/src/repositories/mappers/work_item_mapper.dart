import "package:sesori_shared/sesori_shared.dart" show SesoriWorkCompletion, SesoriWorkItem, SesoriWorkSubtask;

import "../models/work_item.dart";

extension WorkItemMapper on WorkItem {
  /// The item as `GET /agents/:id/work` lists it; times in UTC milliseconds.
  SesoriWorkItem toWire() => SesoriWorkItem(
    id: id,
    name: name,
    summary: summary,
    details: details,
    subtasks: [
      for (final subtask in subtasks)
        SesoriWorkSubtask(
          id: subtask.id,
          text: subtask.text,
          completedAt: subtask.completedAt?.millisecondsSinceEpoch,
        ),
    ],
    createdAt: createdAt.millisecondsSinceEpoch,
    updatedAt: updatedAt.millisecondsSinceEpoch,
    completion: switch (completion) {
      final completion? => SesoriWorkCompletion(
        completedAt: completion.completedAt.millisecondsSinceEpoch,
        note: completion.note,
      ),
      null => null,
    },
  );
}
