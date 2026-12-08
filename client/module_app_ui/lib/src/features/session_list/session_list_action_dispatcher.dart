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
import "rename_session_dialog.dart";
import "send_session_sheet.dart";

part "session_cleanup_alerts.dart";
part "session_cleanup_dialogs.dart";
part "session_force_dialog.dart";
part "session_list_actions.dart";
part "session_send_flow.dart";

typedef SessionDeletedRouteHandler = void Function({
  required BuildContext context,
  required String sessionId,
});

typedef SessionMarkedUnreadHandler = void Function({
  required BuildContext context,
  required Session session,
});

/// Opens a recurring task's page, whose Runs list its past runs.
typedef TaskRunsOpener = void Function({required BuildContext context, required String taskId});

/// How a surface asks before deleting. Archive asks first only for a running
/// or pinned session; otherwise it happens at once behind the shell's Undo
/// window.
enum SessionDeleteConfirmation() {
  /// The phone: a bottom sheet.
  sheet,

  /// A pointer surface: a centred dialog that asks before the delete starts.
  alert,
}

/// Which read action a session menu offers.
sealed class const SessionReadMenuEntry();

/// A list row: flips the row's read state, [unseen].
final class const SessionReadMenuToggle({required final bool unseen}) extends SessionReadMenuEntry;

/// An open session page: always Mark as unread. The page is marked seen
/// asynchronously, so a toggle could read "unseen" and mark it read instead.
final class const SessionReadMenuMarkUnread() extends SessionReadMenuEntry;

/// The surface offers Mark unread on its own, as the desktop session page
/// does with its shortcut.
final class const SessionReadMenuNone() extends SessionReadMenuEntry;

class const SessionListActionDispatcher({
  required final SessionDeleteConfirmation deleteConfirmation,

  /// Told once an archive enters its Undo window, so an open page can close.
  required final SessionDeletedRouteHandler? onSessionArchived,
  required final SessionDeletedRouteHandler? onSessionDeleted,

  /// Told when the user marks a session unread, never when they mark it read.
  required final SessionMarkedUnreadHandler? onSessionMarkedUnread,

  /// Opens the session a send went into, from the sent alert.
  required final SentSessionOpener openSession,

  /// Builds the send sheet's session search.
  required final SessionSearchCubitFactory createSessionSearch,

  /// Opens the task page of the recurring task that started a session, from
  /// its Past runs entry.
  required final TaskRunsOpener openTaskRuns,
}) {
  /// The long-press actions for [session], rendered by [SessionTile] in a
  /// [PregoAnchorMenu] anchored to the row, and a session page's menu.
  ///
  /// [context] must belong to the stable list/sidebar owner rather than the
  /// row: archive/delete can remove that row before their follow-up UI runs.
  /// [isRunning] is whether the session works right now, so archive asks first.
  /// [surfaceEntries] are a page's own actions, listed right after Pin.
  /// [canFork] is whether [session]'s harness forks it. [archivesAlongside]
  /// are archived with [session], as a recurring task row's folded runs.
  List<PregoMenuEntry> sessionMenuEntries({
    required BuildContext context,
    required SessionActionsCubit actions,
    required Session session,
    required bool isRunning,
    required bool canFork,
    required SessionReadMenuEntry readEntry,
    required List<PregoMenuEntry> surfaceEntries,
    required List<Session> archivesAlongside,
  }) {
    final loc = context.loc;
    final isArchived = session.time?.archived != null;
    final markRead = readEntry is SessionReadMenuToggle && readEntry.unseen;

    return [
      // Only an unarchived top-level session can be pinned; archiving drops
      // the pin.
      if (!isArchived && session.parentID == null)
        PregoMenuItem(
          leadingIcon: session.pinned ? TablerRegular.pinned_off : TablerRegular.pin,
          title: session.pinned ? loc.sessionListUnpin : loc.sessionListPin,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => _setPinned(context: context, actions: actions, session: session, pinned: !session.pinned),
        ),
      ...surfaceEntries,
      // The list folds a recurring task's older runs into one row; its task
      // page lists them all.
      if (session.scheduledTask case SessionScheduledTaskMark(:final taskId, kind: ScheduledTaskKind.recurring))
        PregoMenuItem(
          leadingIcon: TablerRegular.history,
          title: loc.sessionListPastRuns,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => openTaskRuns(context: context, taskId: taskId),
        ),
      if (!isArchived)
        PregoMenuItem(
          leadingIcon: TablerRegular.pencil,
          title: loc.rename,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => unawaited(showRenameSessionDialog(context: context, session: session, actions: actions)),
        ),
      if (readEntry is! SessionReadMenuNone)
        PregoMenuItem(
          leadingIcon: markRead ? TablerRegular.mail_opened : TablerRegular.mail,
          title: markRead ? loc.sessionListMarkRead : loc.sessionListMarkUnread,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => _setRead(context: context, actions: actions, session: session, read: markRead),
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
            alongside: archivesAlongside,
          ),
        ),
      ?forkMenuEntry(context: context, actions: actions, session: session, canFork: canFork),
      // Archiving is permanent, so an already-archived row has no archive
      // action left to offer.
      if (!isArchived)
        PregoMenuItem(
          leadingIcon: TablerRegular.archive,
          title: loc.sessionListArchive,
          subtitle: null,
          isSelected: false,
          shortcutLabel: null,
          onTap: () => _archive(
            context: context,
            session: session,
            isRunning: isRunning,
            alongside: archivesAlongside,
          ),
        ),
      // Delete is the only entry here that also destroys the work itself —
      // archiving is permanent but keeps the session readable — so it is set
      // apart and tinted.
      const PregoMenuDivider(),
      PregoMenuItem(
        leadingIcon: TablerRegular.trash,
        title: loc.sessionListDelete,
        subtitle: null,
        isSelected: false,
        shortcutLabel: null,
        isDestructive: true,
        onTap: () => _delete(context: context, actions: actions, session: session),
      ),
    ];
  }

  /// Archives [session], from the row's trailing swipe pill or its full-swipe
  /// commit. [context], [isRunning] and [archivesAlongside] are as for
  /// [sessionMenuEntries].
  void handleSessionArchive({
    required BuildContext context,
    required Session session,
    required bool isRunning,
    required List<Session> archivesAlongside,
  }) => _archive(context: context, session: session, isRunning: isRunning, alongside: archivesAlongside);

  /// Deletes [session] behind the same confirmation flow as the menu entry,
  /// from the row's trailing swipe pill.
  void handleSessionDelete({
    required BuildContext context,
    required SessionActionsCubit actions,
    required Session session,
  }) => _delete(context: context, actions: actions, session: session);

  /// Pins or unpins [session]. The row moves once the bridge answers; a tap
  /// the bridge cannot honour is answered with why.
  void _setPinned({
    required BuildContext context,
    required SessionActionsCubit actions,
    required Session session,
    required bool pinned,
  }) {
    unawaited(() async {
      final result = await actions.setPinned(sessionId: session.id, pinned: pinned);
      if (!context.mounted) return;
      final loc = context.loc;
      switch (result) {
        case SessionPinUpdated():
          break;
        case SessionPinUnsupported():
          PregoPopupAlertPresenter.of(context).show(
            title: loc.sessionListPinUnsupported,
            variant: PregoPopupAlertsNotificationsVariant.warning,
          );
        case SessionPinFailure():
          PregoPopupAlertPresenter.of(context).show(
            title: pinned ? loc.sessionListPinFailed : loc.sessionListUnpinFailed,
            variant: PregoPopupAlertsNotificationsVariant.error,
          );
      }
    }());
  }

  /// Archiving always asks the bridge to remove a dedicated worktree. The user
  /// never chooses otherwise: the bridge's cleanup refusal is what protects
  /// unfinished work. A running or pinned session asks first, in one
  /// question; a full swipe's row springs back while it is open.
  void _archive({
    required BuildContext context,
    required Session session,
    required bool isRunning,
    required List<Session> alongside,
  }) {
    unawaited(() async {
      if ((session.pinned || isRunning) &&
          !await _confirmArchive(context: context, session: session, isRunning: isRunning)) {
        return;
      }
      if (!context.mounted) return;
      context.read<PendingSessionArchiveCubit>().archive(
        session: session,
        deleteWorktree: session.hasWorktree,
        callerOffersUndo: false,
        alongside: alongside,
      );
      onSessionArchived?.call(context: context, sessionId: session.id);
    }());
  }

  void _delete({required BuildContext context, required SessionActionsCubit actions, required Session session}) {
    final deletesFolder = _isNoProject(context: context, session: session);
    switch (deleteConfirmation) {
      case SessionDeleteConfirmation.sheet:
        _showDeleteSheet(
          context: context,
          actions: actions,
          session: session,
          deletesFolder: deletesFolder,
          onSessionDeleted: onSessionDeleted,
        );
      case SessionDeleteConfirmation.alert:
        unawaited(() async {
          if (!await _confirmDelete(context: context, session: session, deletesFolder: deletesFolder) ||
              !context.mounted) {
            return;
          }
          await _deleteSession(
            context: context,
            actions: actions,
            sessionId: session.id,
            deleteWorktree: session.hasWorktree,
            deleteSessionFolder: deletesFolder,
            onSessionDeleted: onSessionDeleted,
          );
        }());
    }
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

  /// Whether [session] is a "No project" one, in its own folder that deleting
  /// the session removes with its files.
  bool _isNoProject({required BuildContext context, required Session session}) =>
      context.read<ProjectListCubit>().state.kindOf(projectId: session.projectID) == ProjectKind.scratch;

  /// Flips [session]'s read state, [unseen], from the row's leading swipe.
  void handleSessionToggleUnread({
    required BuildContext context,
    required SessionActionsCubit actions,
    required Session session,
    required bool unseen,
  }) => _setRead(context: context, actions: actions, session: session, read: unseen);

  /// Marks [session] unread whatever the local state says. An open session is
  /// marked seen asynchronously, so local state can still read "unseen" and a
  /// toggle would mark it read instead.
  void handleSessionMarkUnread({
    required BuildContext context,
    required SessionActionsCubit actions,
    required Session session,
  }) => _setRead(context: context, actions: actions, session: session, read: false);

  void _setRead({
    required BuildContext context,
    required SessionActionsCubit actions,
    required Session session,
    required bool read,
  }) {
    unawaited(actions.markSessionSeen(projectId: session.projectID, sessionId: session.id, read: read));
    if (!read) onSessionMarkedUnread?.call(context: context, session: session);
  }
}
