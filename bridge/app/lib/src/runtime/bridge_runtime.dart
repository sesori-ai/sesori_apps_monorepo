import "dart:async";
import "dart:io";

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show FailureReporter;

import "../api/database/database.dart";
import "../api/database/history/chat_history_database.dart";
import "../debug_server.dart";
import "../foundation/bandwidth_tracker.dart";
import "../listeners/plugin_catalog_hydration_listener.dart";
import "../listeners/running_turn_listener.dart";
import "../orchestrator.dart";
import "../routing/routed_request_dispatcher.dart";
import "../services/catalog_import_service.dart";
import "../services/chat_history_service.dart";
import "../services/restart_notice_service.dart";
import "../services/waiting_prompt_service.dart";
import "bridge_shutdown_coordinator.dart";

class BridgeRuntime({
  required final AppDatabase _database,
  required final ChatHistoryDatabase _chatHistoryDatabase,
  required final FailureReporter _failureReporter,
  required final OrchestratorComposition _composition,
}) {
  final RoutedRequestDispatcher _routedRequestDispatcher = _composition.routedRequestDispatcher;
  Future<void>? _closeFuture;

  OrchestratorSession get session => _composition.session;
  CatalogImportService get catalogImportService => _composition.catalogImportService;
  ChatHistoryService get chatHistoryService => _composition.chatHistoryService;
  PluginCatalogHydrationListener get catalogHydrationListener => _composition.catalogHydrationListener;
  RunningTurnListener get runningTurnListener => _composition.runningTurnListener;
  RestartNoticeService get restartNoticeService => _composition.restartNoticeService;
  WaitingPromptService get waitingPromptService => _composition.waitingPromptService;

  Future<void> ensureScratchProject() {
    return _composition.scratchRepository.ensureScratchProject();
  }

  Future<void> reconcileDeletedSessionStorage() {
    return _composition.deletedSessionStorageCleanupService.reconcile();
  }

  /// Starts the age sweeps of the uploads and the command output without
  /// waiting for them; a failure is only logged.
  void sweepExpiredUploads() {
    unawaited(_composition.promptPartDeliveryService.sweepExpiredUploads());
    unawaited(_composition.scheduledCommandService.sweepExpiredOutputs());
  }

  Future<void> reconcileChatHistory() {
    return _composition.chatHistoryReconcileService.reconcile();
  }

  /// Starts to prepare the search of Sesori's chats without waiting for it; a
  /// failure is only logged.
  void prepareChatSearch() {
    // First, so no message written during the comparison is missed.
    _composition.chatSearchListener.start();
    _composition.chatSearchService.start();
  }

  BandwidthTracker createBandwidthTracker() {
    return BandwidthTracker(bytesSent: session.bytesSent);
  }

  DebugServer createDebugServer({required int port}) {
    return DebugServer(
      localWireEvents: session.localWireEvents,
      routedRequestDispatcher: _routedRequestDispatcher,
      port: port,
      failureReporter: _failureReporter,
    );
  }

  Future<void> close() => _closeFuture ??= _close();

  Future<void> _close() async {
    (Object, StackTrace)? firstFailure;

    Future<void> step(Future<void> Function() dispose) async {
      try {
        await dispose();
      } on Object catch (error, stackTrace) {
        firstFailure ??= (error, stackTrace);
      }
    }

    await step(_composition.sessionUnseenService.dispose);
    await step(_composition.sessionViewTracker.dispose);
    await step(_composition.sessionRepository.dispose);
    await step(_composition.catalogHydrationListener.dispose);
    await step(_composition.catalogImportService.dispose);
    await step(_composition.chatHistoryService.dispose);
    await step(_composition.chatSearchListener.dispose);
    await step(_composition.chatSearchService.dispose);
    await step(_database.close);
    await step(_chatHistoryDatabase.close);

    if (firstFailure case (final error, final stackTrace)) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

Future<void> startDebugServerIfRequested({
  required int? debugPort,
  required BridgeRuntime runtime,
  required BridgeShutdownCoordinator shutdownCoordinator,
}) async {
  if (debugPort == null) return;

  final bandwidthTracker = runtime.createBandwidthTracker();
  shutdownCoordinator.add(disposable: bandwidthTracker.dispose);

  try {
    final debugServer = runtime.createDebugServer(port: debugPort);
    await debugServer.start();
    // Registered only once the server is listening, so the coordinator's
    // phase closures never capture a half-started server.
    shutdownCoordinator
      ..addPhase(
        phase: BridgeShutdownPhase.signal,
        action: debugServer.beginShutdown,
      )
      ..addPhase(
        phase: BridgeShutdownPhase.drain,
        action: debugServer.drain,
      );
  } on Object catch (error, stackTrace) {
    Log.w("failed to start debug server", error, stackTrace);
  }
}

void registerSignalHandlers({
  required Future<void> Function() requestShutdown,
  required CompositeSubscription subscriptions,
}) {
  var shutdownSignalCount = 0;
  void handleShutdownSignal(String name) {
    shutdownSignalCount++;
    if (shutdownSignalCount >= 2) {
      Log.e("[shutdown] $name received (#$shutdownSignalCount) - forcing immediate exit");
      exit(1);
    }
    Log.i("[shutdown] $name received (#$shutdownSignalCount) - cancelling session");
    unawaited(requestShutdown());
  }

  ProcessSignal.sigint.watch().listen((_) => handleShutdownSignal("SIGINT")).addTo(subscriptions);
  if (!Platform.isWindows) {
    ProcessSignal.sigterm.watch().listen((_) => handleShutdownSignal("SIGTERM")).addTo(subscriptions);
  }
}
