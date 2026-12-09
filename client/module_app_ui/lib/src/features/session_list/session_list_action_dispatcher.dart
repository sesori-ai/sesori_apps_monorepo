import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" hide SessionCleanupRejection;
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../widgets/bridge_update_sheet.dart";
import "../project_list/project_path_labels.dart";
import "../session_detail/widgets/session_fork_flow.dart";
import "send_session_sheet.dart";

part "session_cleanup_alerts.dart";
part "session_send_flow.dart";

/// Told once a session the user archived enters its Undo window, so a page
/// showing it can close.
typedef SessionArchivedRouteHandler = void Function({
  required BuildContext context,
  required String sessionId,
});

/// Opens a recurring task's page, whose Runs list its past runs.
typedef TaskRunsOpener = void Function({required BuildContext context, required String taskId});

/// A session page's menu actions.
class const SessionListActionDispatcher({
  /// Told once a send archives its source, so the source's page can close.
  required final SessionArchivedRouteHandler? onSessionArchived,

  /// Opens the session a send went into, from the sent alert.
  required final SentSessionOpener openSession,

  /// Builds the send sheet's session search.
  required final SessionSearchCubitFactory createSessionSearch,

  /// Opens the task page of the recurring task that started a session, from
  /// its Past runs entry.
  required final TaskRunsOpener openTaskRuns,
}) {
  /// A session page's menu for [session]: [surfaceEntries], the page's own
  /// actions, then the session's.
  ///
  /// [context] must belong to the stable page owner: a send can archive the
  /// session before its follow-up UI runs. [isRunning] is whether the session
  /// works right now. [canFork] is whether [session]'s harness forks it.
  List<PregoMenuEntry> sessionMenuEntries({
    required BuildContext context,
    required SessionActionsCubit actions,
    required Session session,
    required bool isRunning,
    required bool canFork,
    required List<PregoMenuEntry> surfaceEntries,
  }) {
    final loc = context.loc;
    final isArchived = session.time?.archived != null;

    return [
      ...surfaceEntries,
      if (session.scheduledTask case SessionScheduledTaskMark(:final taskId, kind: ScheduledTaskKind.recurring))
        PregoMenuItem(
          leadingIcon: TablerRegular.history,
          title: loc.sessionListPastRuns,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => openTaskRuns(context: context, taskId: taskId),
        ),
      // Only an unarchived top-level session has a conversation of its own
      // to hand on.
      if (!isArchived && session.parentID == null)
        PregoMenuItem(
          leadingIcon: TablerRegular.arrow_merge,
          title: loc.sessionListSendToSession,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => _sendToAnother(
            context: context,
            actions: actions,
            source: session,
            isRunning: isRunning,
            createSearch: createSessionSearch,
            openSession: openSession,
            onSessionArchived: onSessionArchived,
            alongside: const [],
          ),
        ),
      ?forkMenuEntry(context: context, actions: actions, session: session, canFork: canFork),
    ];
  }

  /// Fork, which [sessionMenuEntries] lists, archived sessions included, for
  /// a page that lists no other session action; null unless [canFork].
  PregoMenuItem? forkMenuEntry({
    required BuildContext context,
    required SessionActionsCubit actions,
    required Session session,
    required bool canFork,
  }) => canFork
      ? PregoMenuItem(
          leadingIcon: TablerRegular.git_fork,
          title: context.loc.sessionListFork,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => _fork(context: context, actions: actions, session: session),
        )
      : null;

  /// Forks [session] after its latest finished reply and opens the fork.
  void _fork({required BuildContext context, required SessionActionsCubit actions, required Session session}) {
    unawaited(
      runSessionFork(
        context: context,
        fork: ({required recreateFromBase}) =>
            actions.forkSession(session: session, recreateFromBase: recreateFromBase),
        open: ({required fork}) => openSession(
          projectId: fork.projectID,
          projectName: switch (context.read<ProjectListCubit>().state) {
            ProjectListLoaded(:final projects) => switch (projects
                .where((project) => project.id == fork.projectID)
                .firstOrNull) {
              final project? => projectDisplayName(loc: context.loc, project: project),
              null => context.loc.projectListDefaultName,
            },
            _ => context.loc.projectListDefaultName,
          },
          session: fork,
        ),
      ),
    );
  }
}
