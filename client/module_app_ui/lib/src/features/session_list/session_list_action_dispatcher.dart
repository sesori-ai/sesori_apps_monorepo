import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart" show ScheduledTaskKind, Session, SessionScheduledTaskMark;
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";

/// Opens a recurring task's page, whose Runs list its past runs.
typedef TaskRunsOpener = void Function({required BuildContext context, required String taskId});

/// A session page's menu actions.
class const SessionListActionDispatcher({
  /// Opens the task page of the recurring task that started a session, from
  /// its Past runs entry.
  required final TaskRunsOpener openTaskRuns,
}) {
  /// A session page's menu for [session]: [surfaceEntries], the page's own
  /// actions, then the session's.
  List<PregoMenuEntry> sessionMenuEntries({
    required BuildContext context,
    required Session session,
    required List<PregoMenuEntry> surfaceEntries,
  }) => [
    ...surfaceEntries,
    if (session.scheduledTask case SessionScheduledTaskMark(:final taskId, kind: ScheduledTaskKind.recurring))
      PregoMenuItem(
        leadingIcon: TablerRegular.history,
        title: context.loc.sessionListPastRuns,
        subtitle: null,
        isSelected: false,
        shortcutLabel: null,
        onTap: () => openTaskRuns(context: context, taskId: taskId),
      ),
  ];
}
