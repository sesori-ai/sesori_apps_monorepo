import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "pending_archive_alerts.dart";
import "session_launch_failure_alerts.dart";

/// The signed-in session scope: the project inventory, the active sessions
/// window, the cubits every signed-in surface shares, and the alerts they
/// raise.
///
/// Product shells mount it under auth, above every route that opens or
/// launches sessions, so no route creates its own inventory or active window.
/// It outlives each page, so an archive's Undo window and a launch's failure
/// alert survive navigation.
class const SessionScope({
  super.key,
  required final ProjectInventoryService Function() createProjectInventory,
  required final SessionWindowService Function({
    required AllSessionsMode mode,
    required ProjectInventoryService projectInventory,
  })
  createSessionWindow,
  required final SessionCleanupService sessionCleanupService,
  required final SessionLaunchService sessionLaunchService,
  required final ConnectionService connectionService,

  /// The current computer's watched pull requests, for the desktop row and
  /// the session pages.
  required final PullRequestWatchRepository pullRequestWatchRepository,
  required final SessionRepository sessionRepository,

  /// The navigator whose overlay shows the scope's alerts, so they share one
  /// alert slot with the pages' own alerts when the scope sits above that
  /// navigator. Null shows them on the nearest overlay.
  required final GlobalKey<NavigatorState>? alertNavigatorKey,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RepositoryProvider<ProjectInventoryService>(
    create: (_) => createProjectInventory(),
    dispose: (inventory) => unawaited(inventory.dispose()),
    // The active sessions window every all-projects surface shares.
    child: RepositoryProvider<SessionWindowService>(
      create: (context) => createSessionWindow(
        mode: AllSessionsMode.active,
        projectInventory: context.read<ProjectInventoryService>(),
      ),
      dispose: (window) => unawaited(window.dispose()),
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => ProjectListCubit(inventoryService: context.read<ProjectInventoryService>()),
          ),
          BlocProvider(create: (_) => PendingSessionArchiveCubit(cleanupService: sessionCleanupService)),
          BlocProvider(create: (_) => SessionLaunchCubit(launchService: sessionLaunchService)),
          BlocProvider(
            create: (_) => PullRequestWatchListCubit(
              repository: pullRequestWatchRepository,
              sessionRepository: sessionRepository,
              connectionService: connectionService,
            ),
          ),
          // For the folder browser, which every signed-in surface can open.
          RepositoryProvider<ConnectionService>.value(value: connectionService),
        ],
        child: PendingArchiveAlerts(
          navigatorKey: alertNavigatorKey,
          child: SessionLaunchFailureAlerts(
            navigatorKey: alertNavigatorKey,
            child: child,
          ),
        ),
      ),
    ),
  );
}
