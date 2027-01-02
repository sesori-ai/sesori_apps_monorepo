import "dart:async";
import "dart:io" as io;

import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/plugin_unavailable_after_check_exception.dart";
import "../models/session_stop_source.dart";
import "plugin_generation_factory.dart";
import "plugin_generation_residency.dart";
import "setup_check_processes.dart";

export "plugin_generation_residency.dart";

/// A harness's display name and where it keeps its session history.
typedef HarnessSessionHistoryStore = ({String harnessName, PluginSessionHistoryStore store});

enum PluginRuntimeAccessGate() {
  enabled,
  draining,
  disabled,
}

class const PluginRuntimeAccess({
  required final String pluginId,
  required final PluginRuntimeAccessGate gate,
  required final bool startAllowed,
});

/// Runtime state of one plugin. Only [PluginRuntimeDegraded] and
/// [PluginRuntimeFailed] carry data.
@immutable
sealed class const PluginRuntimeState() {
  /// Short state name for logs.
  String get name;

  @override
  bool operator ==(Object other) => other is PluginRuntimeState && other.runtimeType == runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => name;
}

final class const PluginRuntimeDisabled() extends PluginRuntimeState {
  @override
  String get name => "disabled";
}

final class const PluginRuntimeBlocked() extends PluginRuntimeState {
  @override
  String get name => "blocked";
}

final class const PluginRuntimeDormant() extends PluginRuntimeState {
  @override
  String get name => "dormant";
}

final class const PluginRuntimeStarting() extends PluginRuntimeState {
  @override
  String get name => "starting";
}

final class const PluginRuntimeActive() extends PluginRuntimeState {
  @override
  String get name => "active";
}

/// The plugin runs but reported an impairment, or is restarting.
final class const PluginRuntimeDegraded({
  /// What the plugin asked the user to do, when it said.
  required final String? actionHint,
}) extends PluginRuntimeState {
  @override
  String get name => "degraded";

  @override
  bool operator ==(Object other) => other is PluginRuntimeDegraded && other.actionHint == actionHint;

  @override
  int get hashCode => Object.hash(runtimeType, actionHint);

  @override
  String toString() => "degraded(actionHint: $actionHint)";
}

final class const PluginRuntimeStopping() extends PluginRuntimeState {
  @override
  String get name => "stopping";
}

final class const PluginRuntimeFailed({
  /// Why the plugin failed, in words the plugin wrote for the user, when it
  /// said. Only a failed start carries one.
  required final String? userFacingReason,
}) extends PluginRuntimeState {
  @override
  String get name => "failed";

  @override
  bool operator ==(Object other) => other is PluginRuntimeFailed && other.userFacingReason == userFacingReason;

  @override
  int get hashCode => Object.hash(runtimeType, userFacingReason);
}

/// Who recorded a plugin's current setup status.
enum PluginSetupSource() {
  /// Setup inspection, or no inspection yet.
  inspection,

  /// An operation the running plugin performed failed authentication, which
  /// stopped it. It lasts until an inspection finds the login or access no
  /// longer refused.
  authenticationFailure,
}

enum PluginRuntimeTransition() {
  none,
  starting,
  stopping,
  restarting,
}

enum PluginStopIntent() {
  safe,
  force,
}

enum PluginRuntimeConflictReason() {
  inFlight,
  busy,
  workStateUnknown,
  transitioning,
  notEligible,
}

class const PluginRuntimeSnapshot({
  required final String pluginId,
  required final PluginProjectOwnership projectOwnership,
  required final PluginSetupStatus setup,
  required final PluginSetupSource setupSource,
  required final PluginRuntimeAccessGate accessGate,
  required final bool startAllowed,
  required final int? generation,
  required final PluginRuntimeState state,
  required final PluginWorkState workState,
  required final int leaseCount,
  required final PluginRuntimeTransition transition,
  required final PluginGenerationResidency? generationResidency,

  /// Whether the harness should be checked again by itself: a turn's sign-in
  /// was refused, or the first check found it signed out, and no check has
  /// confirmed it yet, or a check has. False once a refusal has proven the check wrong, as with an expired
  /// login the harness still reports as signed in.
  required final bool signInCheckDue,
});

typedef SourcedPluginRuntimeEvent = ({
  String pluginId,
  int generation,
  BridgeSseEvent event,
  bool allowDuringStop,
  Completer<void>? terminalHandoffConsumed,
});
typedef SourcedPluginProvisionProgress = ({String pluginId, RuntimeProvisionProgress event});

class const PluginRuntimeAuthenticationOperation({
  required final Stream<PluginAuthenticationEvent> events,
  required final void Function() abort,
  required final int generation,
});

enum PluginRuntimeAuthenticationContinuationConflictReason() {
  staleGeneration,
  wrongKind,
  alreadySubmitted,
}

sealed class const PluginRuntimeAuthenticationContinuationResult();

final class const PluginRuntimeAuthenticationContinuationApplied()
    extends PluginRuntimeAuthenticationContinuationResult;

final class const PluginRuntimeAuthenticationContinuationConflict({
  required final PluginRuntimeAuthenticationContinuationConflictReason reason,
}) extends PluginRuntimeAuthenticationContinuationResult;

abstract interface class PluginCatalogImportAuthority();

sealed class const PluginCatalogImportSource({
  required final PluginCatalogImportAuthority authority,
  required final PluginCatalogCancellationSignal cancellation,
});

final class const PluginCatalogImportLiveSource({
  required super.authority,
  required super.cancellation,
  required final BridgePluginApi api,
}) extends PluginCatalogImportSource;

final class const PluginCatalogImportSnapshotSource({
  required super.authority,
  required super.cancellation,
  required final PluginCatalogSnapshot snapshot,
}) extends PluginCatalogImportSource;

sealed class const PluginRuntimeCommandResult({required final PluginRuntimeSnapshot snapshot});

final class const PluginRuntimeCommandApplied({required super.snapshot}) extends PluginRuntimeCommandResult;

final class const PluginRuntimeCommandCurrent({required super.snapshot}) extends PluginRuntimeCommandResult;

final class const PluginRuntimeCommandConflict({
  required super.snapshot,
  required final List<PluginRuntimeConflictReason> reasons,
}) extends PluginRuntimeCommandResult;

final class const PluginRuntimeCommandFailed({required super.snapshot, required final String message})
    extends PluginRuntimeCommandResult;

class PluginRuntime({
  required List<PluginRuntimeRegistration> registrations,
  required final PluginGenerationFactory _generationFactory,
  required final HostProcessService _setupProcesses,
  required Map<String, String> environment,
  required final ServerClock _clock,
  required final Duration _shutdownBudget,
}) {
  this {
    if (_slots.length != registrations.length) {
      throw ArgumentError.value(registrations, "registrations", "must not contain duplicate plugin ids");
    }
    for (final registration in registrations) {
      final descriptor = registration.descriptor;
      if (descriptor is! PluginAccountsDescriptor &&
          descriptor.managementCapabilities(config: registration.config).contains(PluginControlCapability.accounts)) {
        throw ArgumentError.value(
          descriptor.id,
          "registrations",
          "declares the accounts capability without implementing PluginAccountsDescriptor",
        );
      }
      if (descriptor is! PluginSignInAgainDescriptor &&
          descriptor
              .managementCapabilities(config: registration.config)
              .contains(PluginControlCapability.signInAgain)) {
        throw ArgumentError.value(
          descriptor.id,
          "registrations",
          "declares the signInAgain capability without implementing PluginSignInAgainDescriptor",
        );
      }
    }
    _snapshotsSubject = BehaviorSubject<List<PluginRuntimeSnapshot>>.seeded(_buildSnapshots());
  }

  /// How long all checks of one harness may take together. Stays under the
  /// app's 30 second request limit, so a refresh always gets an answer.
  static const Duration _setupCheckLimit = Duration(seconds: 25);

  /// How long after a check found the login fine another refusal still counts
  /// against that check.
  static const Duration _goodSignInCheckTrust = Duration(minutes: 5);

  final Map<String, String> _environment = Map<String, String>.unmodifiable(environment);
  final Map<String, _PluginRuntimeSlot> _slots = <String, _PluginRuntimeSlot>{
    for (final registration in registrations)
      registration.descriptor.id: _PluginRuntimeSlot(registration: registration),
  };
  late final BehaviorSubject<List<PluginRuntimeSnapshot>> _snapshotsSubject;
  late final SetupCheckProcesses _setupCheckProcesses = SetupCheckProcesses(processes: _setupProcesses);
  final ReplaySubject<SourcedPluginRuntimeEvent> _backendEventsSubject = ReplaySubject<SourcedPluginRuntimeEvent>(
    maxSize: 1024,
  );
  final PublishSubject<SourcedPluginProvisionProgress> _provisionProgressSubject =
      PublishSubject<SourcedPluginProvisionProgress>();
  bool _shuttingDown = false;
  Future<void>? _shutdownStartedPluginsFuture;
  Future<void>? _shutdownInterrupts;
  Future<void>? _disposeFuture;
  final Set<_RuntimeMutation> _runtimeMutations = <_RuntimeMutation>{};
  final Set<StartAbortController> _authenticationAbortControllers = <StartAbortController>{};

  Stream<List<PluginRuntimeSnapshot>> get snapshots => _snapshotsSubject.stream;
  List<PluginRuntimeSnapshot> get snapshot => _buildSnapshots();
  Stream<SourcedPluginRuntimeEvent> get backendEvents => _backendEventsSubject.stream;
  Stream<SourcedPluginProvisionProgress> get provisionProgress => _provisionProgressSubject.stream;

  Set<String> get activePluginIds => {
    for (final slot in _slots.values)
      if (_isRoutable(slot)) slot.registration.descriptor.id,
  };

  Set<String> get eligiblePluginIds => {
    for (final slot in _slots.values)
      if (slot.accessGate != PluginRuntimeAccessGate.disabled) slot.registration.descriptor.id,
  };

  Set<String> get startAllowedPluginIds => {
    for (final slot in _slots.values)
      if (slot.accessGate == PluginRuntimeAccessGate.enabled && slot.startAllowed) slot.registration.descriptor.id,
  };

  PluginDiagnostics? describe({required String pluginId}) => _requireSlot(pluginId).plugin?.describe();

  PluginQuotaReportingSupport quotaReportingSupport({required String pluginId}) =>
      _slots[pluginId]?.registration.descriptor.quotaReportingSupport ?? PluginQuotaReportingSupport.unavailable;

  bool supportsPromptAttachments({required String pluginId}) =>
      _slots[pluginId]?.registration.descriptor.supportsPromptAttachments ?? false;

  /// Whether [pluginId]'s sessions get Sesori's tools: its descriptor declares
  /// it, and a running backend too old to carry them has not said otherwise.
  bool injectsSesoriTools({required String pluginId}) {
    final slot = _slots[pluginId];
    if (slot == null || !slot.registration.descriptor.injectsSesoriTools) return false;
    return switch (slot.plugin?.api) {
      final SesoriToolsPluginApi api => api.carriesSesoriTools,
      null || NativeProjectsPluginApi() || BridgeDerivedProjectsPluginApi() => true,
    };
  }

  /// Whether [pluginId]'s harness is known to connect to Sesori's tools when a
  /// session starts.
  bool connectsSesoriToolsAtStart({required String pluginId}) =>
      injectsSesoriTools(pluginId: pluginId) &&
      (_slots[pluginId]?.registration.descriptor.connectsSesoriToolsAtStart ?? false);

  bool namesCommandInvocations({required String pluginId}) =>
      _slots[pluginId]?.registration.descriptor.namesCommandInvocations ?? false;

  bool replaysHistoryDuringTurn({required String pluginId}) =>
      _slots[pluginId]?.registration.descriptor.replaysHistoryDuringTurn ?? true;

  String? historyMessageId({required String pluginId, required String promptId}) =>
      _slots[pluginId]?.registration.descriptor.historyMessageId(promptId: promptId);

  bool modelLimitCovers({required String pluginId, required String limitedModel, required String modelId}) =>
      _slots[pluginId]?.registration.descriptor.modelLimitCovers(limitedModel: limitedModel, modelId: modelId) ?? true;

  bool supportsSideQuestions({required String pluginId}) =>
      _slots[pluginId]?.registration.descriptor.supportsSideQuestions ?? false;

  bool reportsWeeklyAllowance({required String pluginId}) =>
      _slots[pluginId]?.registration.descriptor.reportsWeeklyAllowance ?? false;

  /// Declared MCP support, readable whether or not the plugin is running.
  Set<PluginMcpCapability> mcpCapabilities({required String pluginId, required Enum operation}) =>
      _requireOperationSlot(pluginId: pluginId, operation: operation).registration.descriptor.mcpCapabilities;

  /// Checks whether [pluginIds] can start. While a harness without an earlier
  /// result is checked, an operation that needs it waits for the check.
  Future<Map<String, PluginSetupStatus>> inspectSetup({
    required Set<String> pluginIds,
    required bool markUnselectedNotInspected,
  }) => _runSetupCheck(
    pluginIds: pluginIds,
    markUnselectedNotInspected: markUnselectedNotInspected,
    keepsSignedOutWhenUnknown: false,
  );

  Future<Map<String, PluginSetupStatus>> _runSetupCheck({
    required Set<String> pluginIds,
    required bool markUnselectedNotInspected,
    required bool keepsSignedOutWhenUnknown,
  }) async {
    final check = _inspectSetup(
      pluginIds: pluginIds,
      markUnselectedNotInspected: markUnselectedNotInspected,
      keepsSignedOutWhenUnknown: keepsSignedOutWhenUnknown,
    );
    final slots = [for (final pluginId in pluginIds) ?_slots[pluginId]];
    for (final slot in slots) {
      slot.setupCheck = check;
    }
    try {
      return await check;
    } finally {
      for (final slot in slots) {
        if (identical(slot.setupCheck, check)) slot.setupCheck = null;
      }
    }
  }

  /// Checks a harness that is waiting for its sign-in again, joining a check
  /// that already runs. A check that can't tell, as after a timeout, changes
  /// nothing about a harness found signed out.
  Future<void> recheckSignIn({required String pluginId}) async {
    final slot = _requireSlot(pluginId);
    if (!_isSignInCheckDue(slot)) return;
    await (slot.setupCheck ??
        _runSetupCheck(pluginIds: {pluginId}, markUnselectedNotInspected: false, keepsSignedOutWhenUnknown: true));
  }

  bool _isSignInCheckDue(_PluginRuntimeSlot slot) =>
      slot.accessGate == PluginRuntimeAccessGate.enabled &&
      (_pendingRefusal(slot) != null ||
          slot.firstCheckSignedOut ||
          (slot.setup is PluginSetupAuthenticationRequired && !slot.onlyUserClearsRefusal));

  /// The refused sign-in of the running generation no check has judged yet.
  _RefusedSignIn? _pendingRefusal(_PluginRuntimeSlot slot) {
    final refusal = slot.refusedSignIn;
    return refusal != null && refusal.generation == slot.generation ? refusal : null;
  }

  /// Waits while [slot] is checked for the first time, and returns whether the
  /// first check took that long; a newer check can replace the one waited for.
  /// The wait for a second look at a missing login doesn't count: a caller that
  /// only waited for that is refused as if the harness was known signed out.
  Future<bool> _waitForFirstSetupCheck(_PluginRuntimeSlot slot) async {
    var waited = false;
    while (slot.setup is PluginSetupNotInspected) {
      final check = slot.setupCheck;
      if (check == null) {
        if (!_isSignInCheckDue(slot)) break;
        await _snapshotsSubject.firstWhere((_) => !_isSignInCheckDue(slot) || slot.setup is! PluginSetupNotInspected);
        break;
      }
      waited = waited || !slot.firstCheckSignedOut;
      await check;
      if (identical(slot.setupCheck, check)) break;
    }
    return waited;
  }

  Future<Map<String, PluginSetupStatus>> _inspectSetup({
    required Set<String> pluginIds,
    required bool markUnselectedNotInspected,
    required bool keepsSignedOutWhenUnknown,
  }) async {
    final selectedIds = Set<String>.unmodifiable(pluginIds);
    final unknownIds = selectedIds.difference(_slots.keys.toSet());
    if (unknownIds.isNotEmpty) {
      throw ArgumentError.value(pluginIds, "pluginIds", "contains unknown plugin ids: $unknownIds");
    }
    if (markUnselectedNotInspected) {
      for (final slot in _slots.values) {
        if (!selectedIds.contains(slot.registration.descriptor.id)) {
          slot.setupInspectionRevision++;
          slot
            ..firstCheckSignedOut = false
            ..setup = const PluginSetupNotInspected()
            ..setupSource = PluginSetupSource.inspection;
        }
      }
    }
    final inspections = [
      for (final pluginId in selectedIds)
        () {
          final slot = _requireSlot(pluginId);
          return (
            pluginId: pluginId,
            slot: slot,
            revision: ++slot.setupInspectionRevision,
            generation: slot.generation,
          );
        }(),
    ];
    final results = await Future.wait(
      inspections.map((inspection) async {
        final pluginId = inspection.pluginId;
        final slot = inspection.slot;
        final descriptor = slot.registration.descriptor;
        try {
          return (
            inspection: inspection,
            setup: await _setupCheckProcesses.run(
              limit: _setupCheckLimit,
              check: (processes) => descriptor.inspectSetup(
                config: slot.registration.config,
                processes: processes,
                environment: _environment,
                stateDirectory: slot.registration.stateDirectory,
              ),
            ),
          );
        } on Object catch (error, stackTrace) {
          Log.w('Plugin "$pluginId" setup inspection failed', error, stackTrace);
          return (
            inspection: inspection,
            setup: const PluginSetupUnknown(
              actionHint: "Plugin setup could not be determined. Check the bridge console and retry.",
            ),
          );
        }
      }),
    );
    for (final (:inspection, :setup) in results) {
      final slot = inspection.slot;
      if (slot.setupInspectionRevision == inspection.revision && slot.generation == inspection.generation) {
        // A harness can say it is signed out for a moment, as when the computer
        // just started. It stays "being checked" until the next check.
        if (slot.setup is PluginSetupNotInspected &&
            setup is PluginSetupAuthenticationRequired &&
            slot.accessGate != PluginRuntimeAccessGate.draining &&
            !slot.firstCheckSignedOut) {
          slot.firstCheckSignedOut = true;
          continue;
        }
        slot.firstCheckSignedOut = false;
        final refusal = _pendingRefusal(slot);
        slot.refusedSignIn = null;
        if (refusal != null && setup is! PluginSetupReady) {
          _stopForRefusedSignIn(slot: slot, failure: refusal.failure);
          // Only a check that also finds the login missing says more.
          if (setup is! PluginSetupAuthenticationRequired) continue;
        }
        if (keepsSignedOutWhenUnknown &&
            setup is PluginSetupUnknown &&
            slot.setup is PluginSetupAuthenticationRequired) {
          continue;
        }
        if (setup is PluginSetupReady) {
          slot.onlyUserClearsRefusal = false;
          for (final sessionId in refusal?.sessionIds ?? const <String?>{}) {
            slot.refusalsClearedAt[sessionId] = _clock.now();
          }
        }
        // A check that still finds the login or access refused leaves the
        // harness held back by the failure; any other result replaces it.
        final stillRefused = setup is PluginSetupAuthenticationRequired || setup is PluginSetupUnavailable;
        // Enabled before its first check finished, as at a bridge start, or
        // signed in again.
        if ((slot.setup is PluginSetupNotInspected || slot.setup is PluginSetupAuthenticationRequired) &&
            setup is PluginSetupReady &&
            slot.accessGate == PluginRuntimeAccessGate.enabled) {
          slot.startAllowed = true;
        }
        slot
          ..setup = setup
          ..setupSource = slot.setupSource == PluginSetupSource.authenticationFailure && stillRefused
              ? PluginSetupSource.authenticationFailure
              : PluginSetupSource.inspection;
      }
    }
    _publishSnapshots();
    return Map<String, PluginSetupStatus>.unmodifiable({
      for (final slot in _slots.values) slot.registration.descriptor.id: slot.setup,
    });
  }

  /// Runs the plugin descriptor's managed-runtime install and forwards its
  /// progress. Purely file-level: it never starts, stops, or mutates slot
  /// state — the caller re-inspects setup after a terminal [ProvisionReady].
  /// A shutdown aborts the install cooperatively via the returned stream's
  /// abort signal.
  ///
  /// An install may overlap a generation running from an older managed runtime
  /// version, so the descriptor also receives the slot's live in-use fact to
  /// gate its cleanup.
  Stream<RuntimeProvisionProgress> installRuntime({required String pluginId, required bool isUpgrade}) async* {
    final slot = _requireSlot(pluginId);
    if (_shuttingDown) {
      yield const ProvisionFailed(message: "The bridge is shutting down.");
      return;
    }
    final mutation = _RuntimeMutation();
    _runtimeMutations.add(mutation);
    final descriptor = slot.registration.descriptor;
    try {
      yield* (isUpgrade ? descriptor.upgradeRuntime : descriptor.installRuntime)(
        config: slot.registration.config,
        processes: _setupProcesses,
        environment: _environment,
        stateDirectory: slot.registration.stateDirectory,
        startAborted: mutation.abortController.signal,
        runtimeInUse: _SlotRuntimeInUseSignal(slot: slot),
      );
    } finally {
      _runtimeMutations.remove(mutation);
      mutation.settled.complete();
    }
  }

  /// Whether a bridge start should install this plugin's pinned managed runtime
  /// in the background because Sesori already manages an older one.
  ///
  /// The descriptor owns the decision and may run a bounded inert PATH probe;
  /// it must not mutate a runtime or use the network.
  Future<bool> needsManagedRuntimeUpgrade({required String pluginId}) async {
    final slot = _requireSlot(pluginId);
    await _waitForFirstSetupCheck(slot);
    return await slot.registration.descriptor.needsManagedRuntimeUpgrade(
      config: slot.registration.config,
      processes: _setupCheckProcesses,
      environment: _environment,
      stateDirectory: slot.registration.stateDirectory,
    );
  }

  /// One session's current backend activity, read by the descriptor whether
  /// or not the plugin is started. Never starts it and takes no lease: the
  /// read is local and read-only, so there is no generation to fence.
  ///
  /// A failed read is logged and reported as unavailable, so the caller keeps
  /// what it already knew. So is a plugin this build no longer registers,
  /// whose stored sessions still open from the store.
  Future<PluginSessionActivityResult> readSessionActivity({
    required String pluginId,
    required String sessionId,
    required String directory,
  }) async {
    final slot = _slots[pluginId];
    if (slot == null) return const PluginSessionActivityUnavailable();
    try {
      return await slot.registration.descriptor.readSessionActivity(
        config: slot.registration.config,
        environment: _environment,
        sessionId: sessionId,
        directory: directory,
      );
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" could not read activity for session $sessionId', error, stackTrace);
      return const PluginSessionActivityUnavailable();
    }
  }

  /// Where each registered harness keeps its session history on this
  /// computer, in registration order, leaving out harnesses that keep none or
  /// whose store is missing. Each descriptor reads it without starting the
  /// plugin; a failed read is logged and left out.
  Future<List<HarnessSessionHistoryStore>> sessionHistoryStores() async {
    final stores = <HarnessSessionHistoryStore>[];
    for (final slot in _slots.values) {
      final descriptor = slot.registration.descriptor;
      try {
        final store = await descriptor.sessionHistoryStore(config: slot.registration.config, environment: _environment);
        if (store != null) stores.add((harnessName: descriptor.displayName, store: store));
      } on Object catch (error, stackTrace) {
        Log.w('Plugin "${descriptor.id}" could not locate its session history', error, stackTrace);
      }
    }
    return stores;
  }

  /// The email the login of [accountId], or of the computer when null, reports
  /// in [pluginId]'s harness, read from this computer only. Null when the
  /// plugin has no accounts or keeps no email.
  Future<String?> accountEmail({required String pluginId, required String? accountId}) async {
    if (_slots[pluginId]?.registration case PluginRuntimeRegistration(
      descriptor: final PluginAccountsDescriptor accounts,
      :final stateDirectory,
    )) {
      return await accounts.accountEmail(
        accountId: accountId,
        environment: _environment,
        stateDirectory: stateDirectory,
      );
    }
    return null;
  }

  /// Deletes the stored sign-in of the added account [accountId] when the
  /// plugin keeps one, then stops the running plugin's processes on it. Works
  /// whether or not the plugin is running; an unregistered plugin has nothing
  /// to forget.
  Future<void> forgetAccount({required String pluginId, required String accountId}) async {
    final registration = _slots[pluginId]?.registration;
    if (registration == null) return;
    if (registration.descriptor case final PluginAccountsDescriptor accounts) {
      await accounts.forgetAccount(
        accountId: accountId,
        store: registration.store,
        stateDirectory: registration.stateDirectory,
      );
    }
    // After the secret is gone, so a process restarting now cannot read it.
    if (_slots[pluginId]?.plugin?.api case final AccountProcessesPluginApi api) {
      await api.stopAccountProcesses(accountId: accountId);
    }
  }

  /// Restarts a running plugin whose harness keeps the computer's login it
  /// started with, so it uses the one just signed in. The restart is safe: it
  /// is refused while work runs, and the login then applies on the next start.
  Future<PluginRuntimeCommandResult> restartAfterSignInAgain({required String pluginId}) async {
    final slot = _requireSlot(pluginId);
    if (slot.registration.descriptor case PluginSignInAgainDescriptor(restartsAfterSignInAgain: true)) {
      return await restart(pluginId: pluginId, intent: PluginStopIntent.safe);
    }
    return PluginRuntimeCommandCurrent(snapshot: _snapshotFor(slot));
  }

  PluginRuntimeAuthenticationOperation authenticate({
    required String pluginId,
    required PluginAuthenticationTarget target,
    required bool acceptsBrowserReturn,
  }) {
    final slot = _requireSlot(pluginId);
    if (_shuttingDown) throw const PluginStartAbortedException();
    if (slot.authentication != null) {
      throw StateError('Plugin "$pluginId" already has an active authentication operation.');
    }
    final authenticationDescriptor = switch (slot.registration.descriptor) {
      final InteractivePluginAuthenticationDescriptor interactive => interactive,
      _ => throw StateError('Plugin "$pluginId" does not support interactive authentication.'),
    };
    // A harness that never started on this computer has no state folder yet:
    // only a start creates it otherwise, and a start needs the login.
    io.Directory(slot.registration.stateDirectory).createSync(recursive: true);
    final abortController = StartAbortController();
    final descriptorOperation = authenticationDescriptor.authenticate(
      target: target,
      acceptsBrowserReturn: acceptsBrowserReturn,
      config: slot.registration.config,
      processes: _setupProcesses,
      environment: _environment,
      stateDirectory: slot.registration.stateDirectory,
      store: slot.registration.store,
      aborted: abortController.signal,
    );
    final authentication = _PluginRuntimeAuthentication(
      generation: ++slot.authenticationGeneration,
      abortController: abortController,
      operation: descriptorOperation,
    );
    slot.authentication = authentication;
    _authenticationAbortControllers.add(abortController);
    final events = (() async* {
      try {
        yield* descriptorOperation.events;
      } finally {
        authentication.acceptingContinuations = false;
        _authenticationAbortControllers.remove(abortController);
        if (identical(slot.authentication, authentication)) {
          slot.authentication = null;
        }
      }
    })();
    return PluginRuntimeAuthenticationOperation(
      events: events,
      abort: () => _abortAuthentication(slot: slot, authentication: authentication),
      generation: authentication.generation,
    );
  }

  Future<PluginRuntimeAuthenticationContinuationResult> submitAuthenticationRedirect({
    required String pluginId,
    required int generation,
    required Uri redirectUri,
  }) async {
    final authentication = _continuableAuthentication(pluginId: pluginId, generation: generation);
    if (authentication == null) return _staleContinuation;
    switch (authentication.operation) {
      case PluginAuthenticationDeviceCodeOperation() ||
          PluginAuthenticationPastedCodeOperation() ||
          PluginAuthenticationLinkOperation():
        return _wrongKindContinuation;
      case PluginAuthenticationBrowserOperation(:final submitRedirect) ||
          PluginAuthenticationBrowserOrPastedCodeOperation(:final submitRedirect):
        return await _submitContinuation(
          authentication: authentication,
          submit: () => submitRedirect(redirectUri: redirectUri),
        );
    }
  }

  Future<PluginRuntimeAuthenticationContinuationResult> submitAuthenticationCode({
    required String pluginId,
    required int generation,
    required String code,
  }) async {
    final authentication = _continuableAuthentication(pluginId: pluginId, generation: generation);
    if (authentication == null) return _staleContinuation;
    switch (authentication.operation) {
      case PluginAuthenticationDeviceCodeOperation() ||
          PluginAuthenticationBrowserOperation() ||
          PluginAuthenticationLinkOperation():
        return _wrongKindContinuation;
      case PluginAuthenticationPastedCodeOperation(:final submitCode) ||
          PluginAuthenticationBrowserOrPastedCodeOperation(:final submitCode):
        return await _submitContinuation(
          authentication: authentication,
          submit: () => submitCode(code: code),
        );
    }
  }

  static const _staleContinuation = PluginRuntimeAuthenticationContinuationConflict(
    reason: PluginRuntimeAuthenticationContinuationConflictReason.staleGeneration,
  );

  static const _wrongKindContinuation = PluginRuntimeAuthenticationContinuationConflict(
    reason: PluginRuntimeAuthenticationContinuationConflictReason.wrongKind,
  );

  /// The active authentication [generation] names, or null once it is stale.
  _PluginRuntimeAuthentication? _continuableAuthentication({required String pluginId, required int generation}) {
    final authentication = _requireSlot(pluginId).authentication;
    if (_shuttingDown ||
        authentication == null ||
        authentication.generation != generation ||
        !authentication.acceptingContinuations) {
      return null;
    }
    return authentication;
  }

  /// Hands the operation its one continuation. The flag is set before the
  /// plugin call, so any later submission is `alreadySubmitted`.
  Future<PluginRuntimeAuthenticationContinuationResult> _submitContinuation({
    required _PluginRuntimeAuthentication authentication,
    required Future<void> Function() submit,
  }) async {
    if (authentication.continuationSubmitted) {
      return const PluginRuntimeAuthenticationContinuationConflict(
        reason: PluginRuntimeAuthenticationContinuationConflictReason.alreadySubmitted,
      );
    }
    authentication.continuationSubmitted = true;
    await submit();
    if (_shuttingDown || authentication.aborted) return _staleContinuation;
    return const PluginRuntimeAuthenticationContinuationApplied();
  }

  void _abortAuthentication({
    required _PluginRuntimeSlot slot,
    required _PluginRuntimeAuthentication authentication,
  }) {
    authentication.aborted = true;
    if (identical(slot.authentication, authentication)) {
      authentication.acceptingContinuations = false;
    }
    authentication.abortController.abort();
  }

  void applyAccess({required List<PluginRuntimeAccess> entries}) {
    final byId = <String, PluginRuntimeAccess>{for (final entry in entries) entry.pluginId: entry};
    if (byId.length != entries.length || byId.keys.toSet().difference(_slots.keys.toSet()).isNotEmpty) {
      throw ArgumentError.value(entries, "entries", "must contain unique registered plugin ids");
    }
    for (final slot in _slots.values) {
      final entry = byId[slot.registration.descriptor.id];
      if (slot.accessGate == PluginRuntimeAccessGate.draining) continue;
      slot
        ..accessGate = entry?.gate ?? PluginRuntimeAccessGate.disabled
        // Authentication loss sets one of these until setup is re-inspected.
        ..startAllowed =
            (entry?.startAllowed ?? false) &&
            slot.setup is! PluginSetupAuthenticationRequired &&
            slot.setup is! PluginSetupUnavailable;
    }
    _publishSnapshots();
  }

  Future<void> startEager({required List<String> pluginIds}) async {
    await Future.wait([
      for (final pluginId in pluginIds)
        _ensureStarted(slot: _requireSlot(pluginId), residency: PluginGenerationResidency.normal),
    ]);
  }

  Future<T> use<T>({
    required String pluginId,
    required Enum operation,
    required Future<T> Function(BridgePluginApi api) body,
  }) async => (await useWithGeneration(
    pluginId: pluginId,
    operation: operation,
    residency: PluginGenerationResidency.normal,
    body: body,
  )).value;

  /// Runs [body] on the plugin, starting it if needed. A generation this call
  /// starts with [PluginGenerationResidency.transient] idles out sooner; a
  /// normal call promotes it, and a transient call never demotes one.
  Future<({T value, int generation})> useWithGeneration<T>({
    required String pluginId,
    required Enum operation,
    required PluginGenerationResidency residency,
    required Future<T> Function(BridgePluginApi api) body,
  }) async {
    final lease = await _acquire(
      pluginId: pluginId,
      operation: operation,
      startIfNeeded: true,
      acquisitionResidency: residency,
    );
    try {
      final result = await body(lease.api);
      _requireCurrentGeneration(lease: lease, operation: operation);
      return (value: result, generation: lease.generation);
    } on PluginAuthenticationRequiredException catch (error) {
      _handleAuthenticationRequired(lease: lease, failure: error);
      rethrow;
    } finally {
      _release(lease);
    }
  }

  /// Runs interruptible plugin work, then linearizes a short durable commit
  /// before this generation can be replaced. Force-stop remains able to
  /// interrupt [prepare], but waits for an entered [commit] to finish. The
  /// commit receives the protected generation so durable follow-up events can
  /// retain generation fencing after the lease is released.
  Future<R> useAndCommit<P, R>({
    required String pluginId,
    required Enum operation,
    required Future<P> Function(BridgePluginApi api) prepare,
    required Future<R> Function(P prepared, int generation) commit,
  }) async {
    final lease = await _acquire(
      pluginId: pluginId,
      operation: operation,
      startIfNeeded: true,
      acquisitionResidency: PluginGenerationResidency.normal,
    );
    var commitProtected = false;
    try {
      final prepared = await prepare(lease.api);
      _beginDurableCommit(lease: lease, operation: operation);
      commitProtected = true;
      final result = await commit(prepared, lease.generation);
      _requireSameGeneration(lease: lease, operation: operation);
      return result;
    } on PluginAuthenticationRequiredException catch (error) {
      _handleAuthenticationRequired(lease: lease, failure: error);
      rethrow;
    } finally {
      if (commitProtected) _endDurableCommit(lease.slot);
      _release(lease);
    }
  }

  /// Runs a short durable commit only while [generation] is current and keeps
  /// replacement from crossing the commit boundary once it has been entered.
  Future<R> commitCurrentGeneration<R>({
    required String pluginId,
    required int generation,
    required Enum operation,
    required Future<R> Function() commit,
  }) async {
    if (_shuttingDown) {
      throw PluginOperationException(operation: operation.name, statusCode: 503, message: "bridge is shutting down");
    }
    final slot = _requireOperationSlot(pluginId: pluginId, operation: operation);
    final plugin = slot.plugin;
    if (plugin == null || slot.generation != generation || !_isRoutable(slot)) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin generation changed before durable commit",
      );
    }
    final lease = _PluginLease(slot: slot, generation: generation, api: plugin.api);
    slot.leaseCount++;
    var commitProtected = false;
    try {
      _beginDurableCommit(lease: lease, operation: operation);
      commitProtected = true;
      _publishSnapshots();
      final result = await commit();
      _requireSameGeneration(lease: lease, operation: operation);
      return result;
    } finally {
      if (commitProtected) _endDurableCommit(slot);
      _release(lease);
    }
  }

  Stream<T> useCatalogImportStream<T>({
    required String pluginId,
    required Enum operation,
    required PluginCatalogCancellationSignal cancellation,
    required Stream<T> Function(PluginCatalogImportSource source) body,
  }) async* {
    final slot = _requireOperationSlot(pluginId: pluginId, operation: operation);
    if (_shuttingDown) {
      throw PluginOperationException(operation: operation.name, statusCode: 503, message: "bridge is shutting down");
    }
    if (slot.accessGate != PluginRuntimeAccessGate.enabled || !slot.startAllowed) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin $pluginId is unavailable",
      );
    }

    if (slot.plugin != null || slot.startFuture != null) {
      yield* _useStream(
        pluginId: pluginId,
        operation: operation,
        startIfNeeded: true,
        acquisitionResidency: PluginGenerationResidency.transient,
        body: (api, generation) => body(
          PluginCatalogImportLiveSource(
            authority: _LiveCatalogImportAuthority(slot: slot, generation: generation, api: api),
            cancellation: cancellation,
            api: api,
          ),
        ),
      );
      return;
    }
    if (_blocksAcquisition(slot) || slot.catalogSnapshotPermit != null) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin $pluginId is transitioning",
      );
    }

    final permit = _CatalogSnapshotPermit(slot: slot);
    slot
      ..catalogSnapshotPermit = permit
      ..leaseCount += 1;
    Future<void> cancelPermit() {
      permit.cancelled = true;
      return permit.settled.future;
    }

    slot.operationStreamCancellations.add(cancelPermit);
    _publishSnapshots();

    final combinedCancellation = _CombinedCatalogCancellationSignal(external: cancellation, permit: permit);
    PluginCatalogSnapshotResult result;
    try {
      result = await slot.registration.descriptor.readCatalogSnapshot(
        config: slot.registration.config,
        environment: _environment,
        cancellation: combinedCancellation,
      );
    } on PluginStartAbortedException {
      if (!permit.cancelled && !cancellation.isCancelled) {
        _releaseCatalogSnapshotPermit(permit: permit, cancellation: cancelPermit);
        rethrow;
      }
      result = const PluginCatalogSnapshotUnavailable();
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" pre-start catalog snapshot failed; using live import', error, stackTrace);
      result = const PluginCatalogSnapshotUnavailable();
    }

    try {
      if (permit.cancelled || cancellation.isCancelled) return;
      switch (result) {
        case PluginCatalogSnapshotAvailable(:final snapshot):
          yield* body(
            PluginCatalogImportSnapshotSource(
              authority: _SnapshotCatalogImportAuthority(permit: permit),
              cancellation: combinedCancellation,
              snapshot: snapshot,
            ),
          );
          return;
        case PluginCatalogSnapshotUnavailable():
          break;
      }
    } finally {
      _releaseCatalogSnapshotPermit(permit: permit, cancellation: cancelPermit);
    }

    if (permit.cancelled || cancellation.isCancelled) return;
    yield* _useStream(
      pluginId: pluginId,
      operation: operation,
      startIfNeeded: true,
      acquisitionResidency: PluginGenerationResidency.transient,
      body: (api, generation) => body(
        PluginCatalogImportLiveSource(
          authority: _LiveCatalogImportAuthority(slot: slot, generation: generation, api: api),
          cancellation: cancellation,
          api: api,
        ),
      ),
    );
  }

  void requireCatalogImportAuthority({
    required PluginCatalogImportAuthority authority,
    required Enum operation,
  }) {
    switch (authority) {
      case _LiveCatalogImportAuthority(:final slot, :final generation, :final api):
        final pluginId = slot.registration.descriptor.id;
        requireCurrentGeneration(pluginId: pluginId, generation: generation, operation: operation);
        if (!identical(slot.plugin?.api, api)) {
          throw PluginOperationException(
            operation: operation.name,
            statusCode: 503,
            message: "plugin generation changed during catalog import",
          );
        }
      case _SnapshotCatalogImportAuthority(:final permit):
        final slot = permit.slot;
        if (_shuttingDown ||
            permit.cancelled ||
            !identical(slot.catalogSnapshotPermit, permit) ||
            slot.accessGate != PluginRuntimeAccessGate.enabled ||
            !slot.startAllowed) {
          throw PluginOperationException(
            operation: operation.name,
            statusCode: 503,
            message: "plugin catalog snapshot authority changed during import",
          );
        }
      default:
        throw ArgumentError.value(authority, "authority", "was not issued by this runtime");
    }
  }

  Future<R> commitCatalogImport<R>({
    required PluginCatalogImportAuthority authority,
    required Enum operation,
    required Future<R> Function() commit,
  }) async {
    requireCatalogImportAuthority(authority: authority, operation: operation);
    switch (authority) {
      case _LiveCatalogImportAuthority(:final slot, :final generation):
        return await commitCurrentGeneration(
          pluginId: slot.registration.descriptor.id,
          generation: generation,
          operation: operation,
          commit: commit,
        );
      case _SnapshotCatalogImportAuthority(:final permit):
        final slot = permit.slot;
        slot.durableCommitCount++;
        try {
          return await commit();
        } finally {
          _endDurableCommit(slot);
        }
      default:
        throw ArgumentError.value(authority, "authority", "was not issued by this runtime");
    }
  }

  void _releaseCatalogSnapshotPermit({
    required _CatalogSnapshotPermit permit,
    required Future<void> Function() cancellation,
  }) {
    final slot = permit.slot;
    slot.operationStreamCancellations.remove(cancellation);
    if (identical(slot.catalogSnapshotPermit, permit)) slot.catalogSnapshotPermit = null;
    if (slot.leaseCount > 0) slot.leaseCount--;
    if (!permit.settled.isCompleted) permit.settled.complete();
    _publishSnapshots();
  }

  /// Holds an existing generation for a stream without starting a plugin.
  /// An inactive plugin produces an empty stream.
  Stream<T> useStreamIfActive<T>({
    required String pluginId,
    required Enum operation,
    required Stream<T> Function(BridgePluginApi api, int generation) body,
  }) async* {
    final slot = _requireOperationSlot(pluginId: pluginId, operation: operation);
    if (!_isRoutable(slot)) return;
    yield* _useStream(
      pluginId: pluginId,
      operation: operation,
      startIfNeeded: false,
      acquisitionResidency: PluginGenerationResidency.transient,
      body: body,
    );
  }

  Stream<T> _useStream<T>({
    required String pluginId,
    required Enum operation,
    required bool startIfNeeded,
    required PluginGenerationResidency acquisitionResidency,
    required Stream<T> Function(BridgePluginApi api, int generation) body,
  }) {
    StreamSubscription<T>? sourceSubscription;
    _PluginLease? lease;
    Future<void>? termination;
    Future<void> Function()? generationCancellation;
    var cancelled = false;
    var released = false;

    void releaseLease() {
      if (released) return;
      final activeLease = lease;
      if (activeLease == null) return;
      released = true;
      _release(activeLease);
    }

    late final StreamController<T> controller;

    Future<void> finish({
      required Object? error,
      required StackTrace? stackTrace,
      required bool cancelSource,
      bool surfaceCancellationError = false,
    }) {
      return termination ??= () async {
        if (error is PluginAuthenticationRequiredException) {
          final activeLease = lease;
          if (activeLease != null) _handleAuthenticationRequired(lease: activeLease, failure: error);
        }
        if (error != null && !cancelled && !controller.isClosed) {
          controller.addError(error, stackTrace);
        }
        // A synchronous source can invoke its callback before listen() returns
        // the subscription. Yield once so the retained subscription is visible
        // before terminal cancellation reads it.
        await Future<void>.value();
        try {
          if (cancelSource) await sourceSubscription?.cancel();
        } on Object catch (cancelError, cancelStackTrace) {
          if (surfaceCancellationError) rethrow;
          if (error == null && !cancelled && !controller.isClosed) {
            controller.addError(cancelError, cancelStackTrace);
          } else {
            Log.w(
              'Plugin "$pluginId" stream cancellation failed during ${operation.name}',
              cancelError,
              cancelStackTrace,
            );
          }
        } finally {
          final activeLease = lease;
          final cancellation = generationCancellation;
          if (activeLease != null && cancellation != null) {
            activeLease.slot.operationStreamCancellations.remove(cancellation);
          }
          generationCancellation = null;
          releaseLease();
          if (!cancelled && !controller.isClosed) unawaited(controller.close());
        }
      }();
    }

    controller = StreamController<T>(
      onListen: () async {
        try {
          final acquired = await _acquire(
            pluginId: pluginId,
            operation: operation,
            startIfNeeded: startIfNeeded,
            acquisitionResidency: acquisitionResidency,
          );
          lease = acquired;
          if (cancelled) {
            releaseLease();
            return;
          }
          Future<void> cancellation() => finish(error: null, stackTrace: null, cancelSource: true);
          generationCancellation = cancellation;
          acquired.slot.operationStreamCancellations.add(cancellation);
          sourceSubscription = body(acquired.api, acquired.generation).listen(
            (value) {
              try {
                _requireCurrentGeneration(lease: acquired, operation: operation);
                controller.add(value);
              } on Object catch (error, stackTrace) {
                unawaited(finish(error: error, stackTrace: stackTrace, cancelSource: true));
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              unawaited(finish(error: error, stackTrace: stackTrace, cancelSource: true));
            },
            onDone: () {
              try {
                _requireCurrentGeneration(lease: acquired, operation: operation);
                unawaited(finish(error: null, stackTrace: null, cancelSource: false));
              } on Object catch (error, stackTrace) {
                unawaited(finish(error: error, stackTrace: stackTrace, cancelSource: false));
              }
            },
          );
          if (cancelled) await finish(error: null, stackTrace: null, cancelSource: true);
        } on Object catch (error, stackTrace) {
          await finish(error: error, stackTrace: stackTrace, cancelSource: true);
        }
      },
      onPause: () => sourceSubscription?.pause(),
      onResume: () => sourceSubscription?.resume(),
      onCancel: () async {
        cancelled = true;
        if (termination != null) return;
        await finish(error: null, stackTrace: null, cancelSource: true, surfaceCancellationError: true);
      },
    );
    return controller.stream;
  }

  Future<T?> useIfActive<T>({
    required String pluginId,
    required Enum operation,
    required Future<T> Function(BridgePluginApi api, int generation) body,
  }) async {
    final slot = _requireOperationSlot(pluginId: pluginId, operation: operation);
    if (!_isRoutable(slot)) return null;
    final lease = await _acquire(
      pluginId: pluginId,
      operation: operation,
      startIfNeeded: false,
      acquisitionResidency: PluginGenerationResidency.transient,
    );
    try {
      final result = await body(lease.api, lease.generation);
      _requireCurrentGeneration(lease: lease, operation: operation);
      return result;
    } on PluginAuthenticationRequiredException catch (error) {
      _handleAuthenticationRequired(lease: lease, failure: error);
      rethrow;
    } finally {
      _release(lease);
    }
  }

  bool isCurrentGeneration({required String pluginId, required int generation}) {
    final slot = _slots[pluginId];
    return slot != null && slot.generation == generation && _isRoutable(slot);
  }

  /// Runtime-authorized events stay valid through a stop, while their generation exists.
  /// A successor generation fences any older event still queued for delivery.
  bool _isCurrentEventGeneration({required String pluginId, required int generation}) {
    final slot = _slots[pluginId];
    return slot != null && slot.generation == generation;
  }

  bool isCurrentEvent({
    required String pluginId,
    required int generation,
    required bool allowDuringStop,
  }) {
    return isCurrentGeneration(pluginId: pluginId, generation: generation) ||
        (allowDuringStop && _isCurrentEventGeneration(pluginId: pluginId, generation: generation));
  }

  void requireCurrentGeneration({
    required String pluginId,
    required int generation,
    required Enum operation,
  }) {
    if (!isCurrentGeneration(pluginId: pluginId, generation: generation)) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin generation changed during operation",
      );
    }
  }

  Future<PluginRuntimeCommandResult> start({required String pluginId}) async {
    final slot = _requireSlot(pluginId);
    if (slot.accessGate == PluginRuntimeAccessGate.disabled) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.notEligible],
      );
    }
    if (slot.accessGate == PluginRuntimeAccessGate.draining) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.transitioning],
      );
    }
    if (slot.catalogSnapshotPermit != null) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.inFlight],
      );
    }
    _promoteGenerationResidency(slot);
    if (_isRoutable(slot)) return PluginRuntimeCommandCurrent(snapshot: _snapshotFor(slot));
    if (slot.transition != PluginRuntimeTransition.none && slot.transition != PluginRuntimeTransition.starting) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.transitioning],
      );
    }
    final plugin = await _ensureStarted(slot: slot, residency: PluginGenerationResidency.normal);
    if (plugin == null || !_isRoutable(slot)) {
      return PluginRuntimeCommandFailed(snapshot: _snapshotFor(slot), message: "plugin failed to start");
    }
    return PluginRuntimeCommandApplied(snapshot: _snapshotFor(slot));
  }

  Future<PluginRuntimeCommandResult> stop({
    required String pluginId,
    required PluginStopIntent intent,
  }) async {
    final slot = _requireSlot(pluginId);
    if (_stopPreconditionConflict(slot: slot, intent: intent) case final conflict?) return conflict;
    final hadPlugin = slot.plugin != null || slot.startFuture != null || slot.catalogSnapshotPermit != null;
    if (!hadPlugin) return PluginRuntimeCommandCurrent(snapshot: _snapshotFor(slot));

    final generationLabel = slot.generation?.toString() ?? "pending";
    Log.d('Stopping plugin "$pluginId" generation $generationLabel (${intent.name})');
    final commandTransition = _beginCommandTransition(
      slot: slot,
      transition: PluginRuntimeTransition.stopping,
    );
    String? failureMessage;
    try {
      await _stopCurrentGeneration(slot: slot, intent: intent);
      if (!_ownsCommandTransition(slot: slot, commandTransition: commandTransition)) {
        return PluginRuntimeCommandConflict(
          snapshot: _snapshotFor(slot),
          reasons: const [PluginRuntimeConflictReason.transitioning],
        );
      }
      slot.state = const PluginRuntimeDormant();
    } on Object catch (error) {
      if (!_ownsCommandTransition(slot: slot, commandTransition: commandTransition)) {
        return PluginRuntimeCommandConflict(
          snapshot: _snapshotFor(slot),
          reasons: const [PluginRuntimeConflictReason.transitioning],
        );
      }
      slot.state = const PluginRuntimeFailed(userFacingReason: null);
      failureMessage = "$error";
    } finally {
      _settleCommandTransition(slot: slot, commandTransition: commandTransition);
    }
    if (failureMessage != null) {
      return PluginRuntimeCommandFailed(snapshot: _snapshotFor(slot), message: failureMessage);
    }
    Log.d('Plugin "$pluginId" generation $generationLabel stopped');
    return PluginRuntimeCommandApplied(snapshot: _snapshotFor(slot));
  }

  Future<PluginRuntimeCommandResult> prepareDisable({
    required String pluginId,
    required PluginStopIntent intent,
  }) async {
    final slot = _requireSlot(pluginId);
    if (_stopPreconditionConflict(slot: slot, intent: intent) case final conflict?) return conflict;
    final hadPlugin = slot.plugin != null || slot.startFuture != null || slot.catalogSnapshotPermit != null;
    slot.accessGate = PluginRuntimeAccessGate.draining;
    slot.setupInspectionRevision++;
    _publishSnapshots();

    final commandTransition = _beginCommandTransition(
      slot: slot,
      transition: PluginRuntimeTransition.stopping,
    );
    if (!hadPlugin) return PluginRuntimeCommandCurrent(snapshot: _snapshotFor(slot));

    final generationLabel = slot.generation?.toString() ?? "pending";
    Log.d('Preparing plugin "$pluginId" generation $generationLabel for disable (${intent.name})');
    try {
      await _stopCurrentGeneration(slot: slot, intent: intent);
      if (!_ownsCommandTransition(slot: slot, commandTransition: commandTransition)) {
        throw StateError('Plugin "$pluginId" disable preparation lost transition ownership.');
      }
      slot.state = const PluginRuntimeDormant();
      _publishSnapshots();
      return PluginRuntimeCommandApplied(snapshot: _snapshotFor(slot));
    } on Object catch (error) {
      if (_ownsCommandTransition(slot: slot, commandTransition: commandTransition)) {
        slot
          ..state = const PluginRuntimeFailed(userFacingReason: null)
          ..accessGate = PluginRuntimeAccessGate.enabled;
        _settleCommandTransition(slot: slot, commandTransition: commandTransition);
      }
      return PluginRuntimeCommandFailed(snapshot: _snapshotFor(slot), message: "$error");
    }
  }

  void commitDisable({required String pluginId}) {
    final slot = _requireSlot(pluginId);
    final wasPrepared = _isPreparedDisableSlot(slot);
    slot
      ..accessGate = PluginRuntimeAccessGate.disabled
      ..startAllowed = false
      ..state = const PluginRuntimeDormant();
    _settlePreparedDisable(slot);
    if (!wasPrepared) {
      throw StateError('Plugin "$pluginId" did not have a valid prepared disable; settled disabled.');
    }
  }

  void rollbackDisable({required String pluginId}) {
    final slot = _requireSlot(pluginId);
    final wasPrepared = _isPreparedDisableSlot(slot);
    slot
      ..accessGate = PluginRuntimeAccessGate.enabled
      ..state = const PluginRuntimeDormant();
    _settlePreparedDisable(slot);
    if (!wasPrepared) {
      throw StateError('Plugin "$pluginId" did not have a valid prepared disable; settled enabled.');
    }
  }

  Future<PluginRuntimeCommandResult> restart({
    required String pluginId,
    required PluginStopIntent intent,
  }) async {
    final slot = _requireSlot(pluginId);
    if (!_shuttingDown && slot.accessGate == PluginRuntimeAccessGate.enabled && !slot.startAllowed) {
      return PluginRuntimeCommandFailed(
        snapshot: _snapshotFor(slot),
        message: "plugin $pluginId is unavailable",
      );
    }
    if (_stopPreconditionConflict(slot: slot, intent: intent) case final conflict?) return conflict;

    final commandTransition = _beginCommandTransition(
      slot: slot,
      transition: PluginRuntimeTransition.restarting,
    );
    String? failureMessage;
    try {
      await _stopCurrentGeneration(slot: slot, intent: intent);
      if (!_ownsCommandTransition(slot: slot, commandTransition: commandTransition)) {
        return PluginRuntimeCommandConflict(
          snapshot: _snapshotFor(slot),
          reasons: const [PluginRuntimeConflictReason.transitioning],
        );
      }
      slot.state = const PluginRuntimeDormant();
      if (_shuttingDown) {
        failureMessage = "bridge is shutting down";
      } else {
        final plugin = await _beginStart(
          slot: slot,
          transition: PluginRuntimeTransition.restarting,
          clearTransitionOnSettle: false,
          residency: PluginGenerationResidency.normal,
        );
        if (!_ownsCommandTransition(slot: slot, commandTransition: commandTransition)) {
          return PluginRuntimeCommandConflict(
            snapshot: _snapshotFor(slot),
            reasons: const [PluginRuntimeConflictReason.transitioning],
          );
        }
        if (plugin == null || !_hasOperationalGeneration(slot)) failureMessage = "plugin failed to restart";
      }
    } on Object catch (error) {
      if (!_ownsCommandTransition(slot: slot, commandTransition: commandTransition)) {
        return PluginRuntimeCommandConflict(
          snapshot: _snapshotFor(slot),
          reasons: const [PluginRuntimeConflictReason.transitioning],
        );
      }
      slot.state = const PluginRuntimeFailed(userFacingReason: null);
      failureMessage = "$error";
    } finally {
      _settleCommandTransition(slot: slot, commandTransition: commandTransition);
    }
    if (failureMessage != null) {
      return PluginRuntimeCommandFailed(snapshot: _snapshotFor(slot), message: failureMessage);
    }
    return PluginRuntimeCommandApplied(snapshot: _snapshotFor(slot));
  }

  PluginRuntimeCommandResult? _stopPreconditionConflict({
    required _PluginRuntimeSlot slot,
    required PluginStopIntent intent,
  }) {
    if (_shuttingDown) {
      return PluginRuntimeCommandFailed(snapshot: _snapshotFor(slot), message: "bridge is shutting down");
    }
    if (slot.accessGate == PluginRuntimeAccessGate.disabled) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.notEligible],
      );
    }
    if (slot.accessGate == PluginRuntimeAccessGate.draining) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.transitioning],
      );
    }
    final forceCanTakeOverTransition =
        intent == PluginStopIntent.force &&
        slot.commandTransition == null &&
        slot.cleanupFuture == null &&
        (slot.transition == PluginRuntimeTransition.starting ||
            (slot.transition == PluginRuntimeTransition.stopping && slot.plugin != null));
    if (slot.commandTransition != null ||
        (slot.transition != PluginRuntimeTransition.none && !forceCanTakeOverTransition)) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.transitioning],
      );
    }
    final hadPlugin = slot.plugin != null || slot.startFuture != null || slot.catalogSnapshotPermit != null;
    final hasLiveGeneration = slot.plugin != null;
    if (intent == PluginStopIntent.safe && hadPlugin && slot.leaseCount > 0) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.inFlight],
      );
    }
    if (intent == PluginStopIntent.safe && hasLiveGeneration && slot.workState == PluginWorkState.busy) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.busy],
      );
    }
    if (intent == PluginStopIntent.safe && hasLiveGeneration && slot.workState == PluginWorkState.unknown) {
      return PluginRuntimeCommandConflict(
        snapshot: _snapshotFor(slot),
        reasons: const [PluginRuntimeConflictReason.workStateUnknown],
      );
    }
    return null;
  }

  _CommandTransition _beginCommandTransition({
    required _PluginRuntimeSlot slot,
    required PluginRuntimeTransition transition,
  }) {
    final commandTransition = (owner: Object(), completer: Completer<void>());
    slot
      ..commandTransition = commandTransition
      ..transition = transition;
    _publishSnapshots();
    return commandTransition;
  }

  bool _ownsCommandTransition({
    required _PluginRuntimeSlot slot,
    required _CommandTransition commandTransition,
  }) => identical(slot.commandTransition?.owner, commandTransition.owner);

  void _settleCommandTransition({
    required _PluginRuntimeSlot slot,
    required _CommandTransition commandTransition,
  }) {
    if (_ownsCommandTransition(slot: slot, commandTransition: commandTransition)) {
      slot
        ..commandTransition = null
        ..transition = PluginRuntimeTransition.none;
    }
    _publishSnapshots();
    if (!commandTransition.completer.isCompleted) commandTransition.completer.complete();
  }

  void beginShutdown() {
    if (_shuttingDown) return;
    _shuttingDown = true;
    unawaited(_setupCheckProcesses.end());
    for (final mutation in _runtimeMutations) {
      mutation.abortController.abort();
    }
    for (final controller in _authenticationAbortControllers) {
      controller.abort();
    }
    for (final slot in _slots.values) {
      slot.startAbortController?.abort();
      final leaseDrainCompleter = slot.leaseDrainCompleter;
      slot.leaseDrainCompleter = null;
      if (leaseDrainCompleter != null && !leaseDrainCompleter.isCompleted) {
        leaseDrainCompleter.complete();
      }
    }
  }

  /// Best-effort, budgeted cancellation of in-flight agent work across every
  /// started plugin. Invoked by the composition root's shutdown coordinator
  /// as a signal-phase action — after [beginShutdown] has fenced new lease
  /// acquisitions, and awaited before the drain phase — so session-teardown
  /// drains (relay completions, session operations, plugin-event tails) are
  /// not held open by agent-coupled requests — an ACP `session/prompt`
  /// awaiting a busy agent, a `session/load`/`session/resume` replay, or a
  /// lazy agent respawn — while the agent process is still alive and can
  /// answer a cancellation.
  ///
  /// Unlike the forced-stop path ([_interruptActiveWork]) there is no barrier
  /// drain of pre-fence operations first (interrupting them is the point) and
  /// no terminal handoff afterwards; the concurrently tearing-down session
  /// waits for [shutdownInterruptsSettled] to store what the cut-off turns had
  /// written. Never throws; isolates and logs per-plugin failures.
  Future<void> interruptActiveWorkForShutdown() {
    return _shutdownInterrupts ??= Future.wait([
      for (final slot in _slots.values)
        if (slot.plugin case final plugin?) _interruptPluginForShutdown(slot: slot, plugin: plugin),
    ]);
  }

  /// Completes once the shutdown's interrupts ended, at once when none were
  /// sent. Never throws.
  Future<void> get shutdownInterruptsSettled => _shutdownInterrupts ?? Future<void>.value();

  Future<void> _interruptPluginForShutdown({
    required _PluginRuntimeSlot slot,
    required BridgePlugin plugin,
  }) async {
    // Before the interrupt, so a timeout after the cancel went out still names its source.
    final loggedSessionIds = _snapshotActiveSessionIds(slot: slot, plugin: plugin);
    _logStops(sessionIds: loggedSessionIds, source: SessionStopSource.bridgeShutdown);
    try {
      final interruptedSessionIds = await plugin.interruptActiveWork(budget: _shutdownBudget).timeout(_shutdownBudget);
      // The summary misses some sessions the harness still stops, such as a
      // pending turn start or an untracked permission.
      _logStops(
        sessionIds: interruptedSessionIds.difference(loggedSessionIds),
        source: SessionStopSource.bridgeShutdown,
      );
    } on Object catch (error, stackTrace) {
      Log.w(
        'Plugin "${slot.registration.descriptor.id}" could not interrupt active work during shutdown',
        error,
        stackTrace,
      );
    }
  }

  Future<void> shutdownStartedPlugins() => _shutdownStartedPluginsFuture ??= _shutdownStartedPlugins();

  Future<void> _shutdownStartedPlugins() async {
    final errors = <({Object error, StackTrace stackTrace})>[];
    final shutdowns = Map<BridgePlugin, Future<void>>.identity();

    Future<void> capture(Future<void> operation) async {
      try {
        await operation;
      } on PluginStartAbortedException {
        // Expected when beginShutdown aborts an in-flight generation start.
      } on Object catch (error, stackTrace) {
        errors.add((error: error, stackTrace: stackTrace));
      }
    }

    Future<void> shutdown(BridgePlugin plugin) {
      if (shutdowns.containsKey(plugin)) {
        return Future<void>.value();
      }
      final operation = Future<void>.sync(() => plugin.shutdown(budget: _shutdownBudget));
      shutdowns[plugin] = operation;
      return capture(operation);
    }

    final starts = [for (final slot in _slots.values) ?slot.startFuture];
    await Future.wait([
      for (final slot in _slots.values)
        if (slot.plugin case final plugin?) shutdown(plugin),
      for (final start in starts) capture(start.then<void>((_) {})),
    ]);
    await Future.wait([
      for (final slot in _slots.values)
        if (slot.plugin case final plugin?) shutdown(plugin),
    ]);
    if (errors case [final first, ...]) {
      Error.throwWithStackTrace(first.error, first.stackTrace);
    }
  }

  Future<void> dispose() => _disposeFuture ??= _dispose();

  Future<void> _dispose() async {
    beginShutdown();
    final errors = <({Object error, StackTrace stackTrace})>[];
    // Do not let disposal overtake code still using this runtime's subjects and
    // slots. The bridge shutdown coordinator owns the process-level backstop;
    // direct callers may bound their wait without releasing mutation ownership.
    await Future.wait([
      for (final mutation in _runtimeMutations.toList(growable: false)) mutation.settled.future,
    ]);
    await Future.wait([
      for (final slot in _slots.values)
        () async {
          try {
            await slot.startFuture;
          } on PluginStartAbortedException {
            // Expected after beginShutdown aborts an in-flight generation start.
          } on Object catch (error, stackTrace) {
            errors.add((error: error, stackTrace: stackTrace));
          }
          try {
            await slot.cleanupFuture;
            await slot.commandTransition?.completer.future;
            await _waitForDurableCommits(slot);
            await _cancelAndShutdownGeneration(slot: slot, plugin: slot.plugin);
          } on Object catch (error, stackTrace) {
            errors.add((error: error, stackTrace: stackTrace));
          }
        }(),
    ]);
    await _backendEventsSubject.close();
    await _provisionProgressSubject.close();
    await _snapshotsSubject.close();
    if (errors case [final first, ...]) {
      Error.throwWithStackTrace(first.error, first.stackTrace);
    }
  }

  bool _isPreparedDisableSlot(_PluginRuntimeSlot slot) {
    return slot.accessGate == PluginRuntimeAccessGate.draining &&
        slot.commandTransition != null &&
        slot.transition == PluginRuntimeTransition.stopping &&
        slot.plugin == null &&
        slot.startFuture == null;
  }

  void _settlePreparedDisable(_PluginRuntimeSlot slot) {
    final commandTransition = slot.commandTransition;
    slot
      ..commandTransition = null
      ..transition = PluginRuntimeTransition.none;
    try {
      _publishSnapshots();
    } finally {
      if (commandTransition != null && !commandTransition.completer.isCompleted) {
        commandTransition.completer.complete();
      }
    }
  }

  Future<void> _stopCurrentGeneration({
    required _PluginRuntimeSlot slot,
    required PluginStopIntent intent,
  }) async {
    var dormantSnapshotBarrierAttempted = false;
    if (intent == PluginStopIntent.force) {
      slot.startAbortController?.abort();
      if (slot.plugin == null && slot.catalogSnapshotPermit != null) {
        dormantSnapshotBarrierAttempted = true;
        await _drainForcedStopBarrier(
          slot: slot,
          budgetElapsed: Stopwatch()..start(),
        );
      }
    }
    (Object, StackTrace)? startFailure;
    try {
      await slot.startFuture;
    } on PluginStartAbortedException catch (error, stackTrace) {
      if (intent != PluginStopIntent.force && !_shuttingDown) {
        startFailure = (error, stackTrace);
      }
    } on Object catch (error, stackTrace) {
      startFailure = (error, stackTrace);
    }
    await slot.cleanupFuture;
    final plugin = slot.plugin;
    if (intent == PluginStopIntent.force && plugin != null) {
      final budgetElapsed = Stopwatch()..start();
      final activeSessionIds = _snapshotActiveSessionIds(slot: slot, plugin: plugin);
      final barrierDrained = await _drainForcedStopBarrier(
        slot: slot,
        budgetElapsed: budgetElapsed,
      );
      if (barrierDrained) {
        if (plugin.currentWorkState == PluginWorkState.idle) {
          await _emitTerminalHandoff(
            slot: slot,
            sessionIds: activeSessionIds,
            emitProjectSentinel: activeSessionIds.isNotEmpty,
            budgetElapsed: budgetElapsed,
          );
        } else {
          await _interruptActiveWork(
            slot: slot,
            plugin: plugin,
            activeSessionIds: activeSessionIds,
            budgetElapsed: budgetElapsed,
          );
        }
      }
    } else if (!dormantSnapshotBarrierAttempted) {
      await _waitForDurableCommits(slot);
    }
    slot
      ..plugin = null
      ..state = const PluginRuntimeStopping()
      ..workState = PluginWorkState.unknown;
    _publishSnapshots();
    (Object, StackTrace)? cleanupFailure;
    try {
      await _cancelAndShutdownGeneration(slot: slot, plugin: plugin);
    } on Object catch (error, stackTrace) {
      cleanupFailure = (error, stackTrace);
    }
    if (startFailure case (final error, final stackTrace)) Error.throwWithStackTrace(error, stackTrace);
    if (cleanupFailure case (final error, final stackTrace)) Error.throwWithStackTrace(error, stackTrace);
  }

  Set<String> _snapshotActiveSessionIds({
    required _PluginRuntimeSlot slot,
    required BridgePlugin plugin,
  }) {
    try {
      return {
        for (final summary in plugin.api.getActiveSessionsSummary())
          for (final session in summary.activeSessions) ...[
            session.id,
            ...session.childSessionIds,
          ],
      };
    } on Object catch (error, stackTrace) {
      Log.w(
        'Plugin "${slot.registration.descriptor.id}" active-session snapshot failed before forced stop',
        error,
        stackTrace,
      );
      return const {};
    }
  }

  Future<void> _interruptActiveWork({
    required _PluginRuntimeSlot slot,
    required BridgePlugin plugin,
    required Set<String> activeSessionIds,
    required Stopwatch budgetElapsed,
  }) async {
    final pluginId = slot.registration.descriptor.id;
    final Set<String> interruptedSessionIds;
    slot.allowPendingInputResolutionsDuringStop = true;
    // Before the interrupt, so a timeout after the cancel went out still names its source.
    _logStops(sessionIds: activeSessionIds, source: SessionStopSource.forcedPluginStop);
    try {
      final remaining = _remainingShutdownBudget(budgetElapsed: budgetElapsed);
      interruptedSessionIds = await plugin.interruptActiveWork(budget: remaining).timeout(remaining);
      _logStops(
        sessionIds: interruptedSessionIds.difference(activeSessionIds),
        source: SessionStopSource.forcedPluginStop,
      );
      // Plugin event streams are asynchronous. Let cancellation resolutions
      // already emitted by the completed interruption reach the runtime before
      // the final handoff sentinel is enqueued.
      await Future<void>.delayed(Duration.zero);
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" could not quiesce active work before forced stop', error, stackTrace);
      return;
    } finally {
      slot.allowPendingInputResolutionsDuringStop = false;
    }
    await _emitTerminalHandoff(
      slot: slot,
      sessionIds: {...activeSessionIds, ...interruptedSessionIds},
      emitProjectSentinel: true,
      budgetElapsed: budgetElapsed,
    );
  }

  /// Harnesses tell the agent any stop came from the user; this says who. It
  /// logs the attempt: the stop may still fail or time out.
  static void _logStops({required Set<String> sessionIds, required SessionStopSource source}) {
    for (final sessionId in sessionIds) {
      Log.i("Stopping session $sessionId (source: ${source.name})");
    }
  }

  Future<void> _emitTerminalHandoff({
    required _PluginRuntimeSlot slot,
    required Set<String> sessionIds,
    required bool emitProjectSentinel,
    required Stopwatch budgetElapsed,
  }) async {
    final pluginId = slot.registration.descriptor.id;
    final generation = slot.generation;
    if (generation == null || _backendEventsSubject.isClosed) return;
    for (final sessionId in sessionIds.toList()..sort()) {
      _backendEventsSubject.add((
        pluginId: pluginId,
        generation: generation,
        event: BridgeSseTerminalHandoff(
          event: BridgeSseSessionIdle(sessionID: sessionId),
        ),
        allowDuringStop: true,
        terminalHandoffConsumed: null,
      ));
    }
    if (emitProjectSentinel) {
      final consumed = Completer<void>();
      _backendEventsSubject.add((
        pluginId: pluginId,
        generation: generation,
        event: const BridgeSseTerminalHandoff(
          event: BridgeSseProjectUpdated(),
        ),
        allowDuringStop: true,
        terminalHandoffConsumed: consumed,
      ));
      try {
        await consumed.future.timeout(_remainingShutdownBudget(budgetElapsed: budgetElapsed));
      } on Object catch (error, stackTrace) {
        Log.w('Plugin "$pluginId" terminal handoff was not consumed before forced stop', error, stackTrace);
      }
    }
  }

  Future<bool> _drainForcedStopBarrier({
    required _PluginRuntimeSlot slot,
    required Stopwatch budgetElapsed,
  }) async {
    final pluginId = slot.registration.descriptor.id;
    try {
      await _cancelOperationStreams(slot).timeout(_remainingShutdownBudget(budgetElapsed: budgetElapsed));
      await _waitForLeaseDrain(slot).timeout(_remainingShutdownBudget(budgetElapsed: budgetElapsed));
      await _waitForDurableCommits(slot).timeout(_remainingShutdownBudget(budgetElapsed: budgetElapsed));
      return true;
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" still had in-flight operations at forced stop', error, stackTrace);
      return false;
    }
  }

  Duration _remainingShutdownBudget({required Stopwatch budgetElapsed}) {
    final remaining = _shutdownBudget - budgetElapsed.elapsed;
    if (remaining <= Duration.zero) {
      throw TimeoutException("Plugin forced-stop budget elapsed");
    }
    return remaining;
  }

  void _promoteGenerationResidency(_PluginRuntimeSlot slot) {
    final controller = slot.residencyController;
    if (controller == null || controller.value == PluginGenerationResidency.normal) return;
    controller.promoteToNormal();
    _publishSnapshots();
  }

  Future<_PluginLease> _acquire({
    required String pluginId,
    required Enum operation,
    required bool startIfNeeded,
    required PluginGenerationResidency acquisitionResidency,
  }) async {
    if (_shuttingDown) {
      throw PluginOperationException(operation: operation.name, statusCode: 503, message: "bridge is shutting down");
    }
    final slot = _requireOperationSlot(pluginId: pluginId, operation: operation);
    final waited =
        startIfNeeded && slot.accessGate == PluginRuntimeAccessGate.enabled && await _waitForFirstSetupCheck(slot);
    PluginOperationException refusal({required String message}) => waited
        ? PluginUnavailableAfterCheckException(operation: operation.name, message: message)
        : PluginOperationException(operation: operation.name, statusCode: 503, message: message);
    if (_shuttingDown) throw refusal(message: "bridge is shutting down");
    if (acquisitionResidency == PluginGenerationResidency.normal) _promoteGenerationResidency(slot);
    if (slot.accessGate != PluginRuntimeAccessGate.enabled || !slot.startAllowed) {
      throw refusal(message: "plugin $pluginId is unavailable");
    }
    if (_blocksAcquisition(slot)) {
      throw refusal(message: "plugin $pluginId is transitioning");
    }
    if (!_isRoutable(slot) && startIfNeeded) {
      await _ensureStarted(slot: slot, residency: acquisitionResidency);
    }
    if (_blocksAcquisition(slot)) {
      throw refusal(message: "plugin $pluginId is transitioning");
    }
    final plugin = slot.plugin;
    final generation = slot.generation;
    if (plugin == null || generation == null || !_isRoutable(slot)) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin $pluginId is not running",
      );
    }
    slot.leaseCount++;
    _publishSnapshots();
    return _PluginLease(slot: slot, generation: generation, api: plugin.api);
  }

  void _release(_PluginLease lease) {
    if (lease.slot.leaseCount > 0) lease.slot.leaseCount--;
    if (lease.slot.leaseCount == 0) {
      final leaseDrainCompleter = lease.slot.leaseDrainCompleter;
      lease.slot.leaseDrainCompleter = null;
      if (leaseDrainCompleter != null && !leaseDrainCompleter.isCompleted) {
        leaseDrainCompleter.complete();
      }
    }
    _publishSnapshots();
  }

  void _beginDurableCommit({required _PluginLease lease, required Enum operation}) {
    _requireCurrentGeneration(lease: lease, operation: operation);
    lease.slot.durableCommitCount++;
  }

  void _endDurableCommit(_PluginRuntimeSlot slot) {
    if (slot.durableCommitCount > 0) slot.durableCommitCount--;
    if (slot.durableCommitCount != 0) return;
    slot.durableCommitsDrained?.complete();
    slot.durableCommitsDrained = null;
  }

  Future<void> _waitForDurableCommits(_PluginRuntimeSlot slot) {
    if (slot.durableCommitCount == 0) return Future<void>.value();
    return (slot.durableCommitsDrained ??= Completer<void>()).future;
  }

  Future<void> _waitForLeaseDrain(_PluginRuntimeSlot slot) {
    if (_shuttingDown || slot.leaseCount == 0) return Future<void>.value();
    return (slot.leaseDrainCompleter ??= Completer<void>()).future;
  }

  void _requireCurrentGeneration({required _PluginLease lease, required Enum operation}) {
    requireCurrentGeneration(
      pluginId: lease.slot.registration.descriptor.id,
      generation: lease.generation,
      operation: operation,
    );
    if (!identical(lease.slot.plugin?.api, lease.api)) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin generation changed during operation",
      );
    }
  }

  void _requireSameGeneration({required _PluginLease lease, required Enum operation}) {
    if (lease.slot.generation != lease.generation || !identical(lease.slot.plugin?.api, lease.api)) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin generation changed during operation",
      );
    }
  }

  Future<BridgePlugin?> _ensureStarted({
    required _PluginRuntimeSlot slot,
    required PluginGenerationResidency residency,
  }) {
    if (residency == PluginGenerationResidency.normal) _promoteGenerationResidency(slot);
    if (_isRoutable(slot)) return Future<BridgePlugin?>.value(slot.plugin);
    final existing = slot.startFuture;
    if (existing != null) return existing;
    if (_shuttingDown ||
        slot.accessGate != PluginRuntimeAccessGate.enabled ||
        !slot.startAllowed ||
        slot.transition != PluginRuntimeTransition.none ||
        slot.catalogSnapshotPermit != null) {
      return Future<BridgePlugin?>.value();
    }
    return _beginStart(
      slot: slot,
      transition: PluginRuntimeTransition.starting,
      clearTransitionOnSettle: true,
      residency: residency,
    );
  }

  Future<BridgePlugin?> _beginStart({
    required _PluginRuntimeSlot slot,
    required PluginRuntimeTransition transition,
    required bool clearTransitionOnSettle,
    required PluginGenerationResidency residency,
  }) {
    final pluginId = slot.registration.descriptor.id;
    final generation = (slot.generation ?? 0) + 1;
    Log.d('Starting plugin "$pluginId" generation $generation at ${_clock.now().toIso8601String()}');
    final abortController = StartAbortController();
    if (slot.residencyController case final previous?) unawaited(previous.dispose());
    final residencyController = PluginGenerationResidencyController(initial: residency);
    slot
      ..generation = generation
      ..residencyController = residencyController
      ..transition = transition
      ..state = const PluginRuntimeStarting()
      ..workState = PluginWorkState.unknown
      ..startAbortController = abortController;
    _publishSnapshots();

    late final Future<BridgePlugin?> tracked;
    tracked =
        _startGeneration(
          slot: slot,
          generation: generation,
          abortController: abortController,
          residencyController: residencyController,
        ).whenComplete(() {
          if (identical(slot.startFuture, tracked)) slot.startFuture = null;
          if (identical(slot.startAbortController, abortController)) slot.startAbortController = null;
          if (clearTransitionOnSettle && slot.transition == transition) {
            slot.transition = PluginRuntimeTransition.none;
          }
          _publishSnapshots();
        });
    slot.startFuture = tracked;
    return tracked;
  }

  Future<BridgePlugin?> _startGeneration({
    required _PluginRuntimeSlot slot,
    required int generation,
    required StartAbortController abortController,
    required PluginGenerationResidencyController residencyController,
  }) async {
    final pluginId = slot.registration.descriptor.id;
    BridgePlugin? started;
    try {
      await for (final event in _generationFactory.start(
        registration: slot.registration,
        startAborted: abortController.signal,
        residency: residencyController,
      )) {
        switch (event) {
          case PluginGenerationProvisionProgress(:final event):
            _provisionProgressSubject.add((pluginId: pluginId, event: event));
          case PluginGenerationStarted(:final plugin):
            started = plugin;
        }
      }
      if (started == null) {
        throw PluginGenerationStartFailedException(
          pluginId: pluginId,
          cause: StateError('Plugin "$pluginId" start produced no terminal plugin.'),
        );
      }
      if (_shuttingDown || abortController.isAborted) {
        await started.shutdown(budget: _shutdownBudget);
        throw const PluginStartAbortedException();
      }
      _validateStartedPlugin(slot: slot, plugin: started);
      slot.plugin = started;
      final startedApi = started.api;
      slot.statusSubscription = started.status.listen(
        (status) => _applyStatus(slot: slot, generation: generation, status: status),
        onError: (Object error, StackTrace stackTrace) {
          if (slot.generation != generation) return;
          if (_shuttingDown) return;
          Log.w('Plugin "$pluginId" status stream failed', error, stackTrace);
          _retireGeneration(
            slot: slot,
            generation: generation,
            reason: "status stream failed",
            stoppedCleanly: false,
          );
        },
        onDone: () {
          if (slot.generation != generation || slot.plugin == null) return;
          if (_shuttingDown) return;
          Log.w('Plugin "$pluginId" status stream closed before the generation stopped');
          _retireGeneration(
            slot: slot,
            generation: generation,
            reason: "status stream closed",
            stoppedCleanly: false,
          );
        },
      );
      slot.workState = started.currentWorkState;
      slot.workSubscription = started.workState.listen(
        (workState) {
          if (slot.generation != generation) return;
          slot.workState = workState;
          _publishSnapshots();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (slot.generation != generation) return;
          Log.w('Plugin "$pluginId" work-state stream failed; treating work state as unknown', error, stackTrace);
          slot.workState = PluginWorkState.unknown;
          _publishSnapshots();
        },
        onDone: () {
          if (slot.generation != generation || slot.plugin == null) return;
          slot.workState = PluginWorkState.unknown;
          _publishSnapshots();
        },
      );
      String? refusedSessionId;
      slot.eventSubscription = started.api.events.listen(
        (event) {
          // Its failure follows on this stream without the session.
          if (event case BridgeSseSessionSignInFailed(:final sessionID)) refusedSessionId = sessionID;
          if (slot.generation == generation && !_backendEventsSubject.isClosed) {
            _backendEventsSubject.add((
              pluginId: pluginId,
              generation: generation,
              event: event,
              allowDuringStop:
                  // The same sign-in failure can stop the generation at once.
                  event is BridgeSseSessionSignInFailed ||
                  // What the harness said before a stop still counts.
                  (_isRoutable(slot) && _isRowOrTurnEnd(event)) ||
                  // The stop is what left it unread, and it goes out again.
                  (event is BridgeSseMessageRemoved && event.isUnreadNotice) ||
                  (slot.allowPendingInputResolutionsDuringStop && _isPendingInputResolution(event)),
              terminalHandoffConsumed: null,
            ));
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (_shuttingDown) return;
          if (error is PluginAuthenticationRequiredException) {
            _handleGenerationAuthenticationRequired(
              slot: slot,
              generation: generation,
              api: startedApi,
              sessionId: refusedSessionId,
              failure: error,
            );
            refusedSessionId = null;
            return;
          }
          if (slot.generation == generation && !_backendEventsSubject.isClosed) {
            _backendEventsSubject.addError(error, stackTrace);
          }
          if (slot.generation == generation) {
            Log.w('Plugin "$pluginId" event stream failed', error, stackTrace);
            _retireGeneration(
              slot: slot,
              generation: generation,
              reason: "event stream failed",
              stoppedCleanly: false,
            );
          }
        },
        onDone: () {
          if (slot.generation != generation || slot.plugin == null) return;
          if (_shuttingDown) return;
          Log.w('Plugin "$pluginId" event stream closed before the generation stopped');
          _retireGeneration(
            slot: slot,
            generation: generation,
            reason: "event stream closed",
            stoppedCleanly: false,
          );
        },
      );
      _applyStatus(slot: slot, generation: generation, status: started.currentStatus);
      Log.d('Plugin "$pluginId" generation $generation started (${slot.state.name})');
      _runStartWarmUp(pluginId: pluginId, plugin: started);
      return started;
    } on PluginStartAbortedException {
      slot.state = const PluginRuntimeFailed(userFacingReason: null);
      if (started != null && !identical(slot.plugin, started)) {
        await _shutdownFailedStart(pluginId: pluginId, plugin: started);
      }
      rethrow;
    } on PluginGenerationStartFailedException catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" failed to start', error, stackTrace);
      slot.state = PluginRuntimeFailed(
        userFacingReason: switch (error.cause) {
          PluginStartException(:final userFacingReason) => userFacingReason,
          _ => null,
        },
      );
      if (started != null) await _discardStartedPlugin(slot: slot, pluginId: pluginId, plugin: started);
      return null;
    } on Object catch (error, stackTrace) {
      slot.state = const PluginRuntimeFailed(userFacingReason: null);
      if (started == null) rethrow;
      if (_shuttingDown || abortController.isAborted) {
        await _discardStartedPlugin(slot: slot, pluginId: pluginId, plugin: started);
        Error.throwWithStackTrace(error, stackTrace);
      }
      Log.w('Plugin "$pluginId" returned an invalid generation', error, stackTrace);
      await _discardStartedPlugin(slot: slot, pluginId: pluginId, plugin: started);
      return null;
    }
  }

  /// Starts the plugin's own warm-up without joining it to the start: nothing
  /// waits on it, so a slow or failing warm-up must not delay the request that
  /// triggered the start or retire a healthy generation.
  void _runStartWarmUp({required String pluginId, required BridgePlugin plugin}) {
    unawaited(
      Future<void>.sync(plugin.onStarted).catchError((Object error, StackTrace stackTrace) {
        Log.w('Plugin "$pluginId" start warm-up failed', error, stackTrace);
      }),
    );
  }

  Future<void> _discardStartedPlugin({
    required _PluginRuntimeSlot slot,
    required String pluginId,
    required BridgePlugin plugin,
  }) async {
    if (identical(slot.plugin, plugin)) slot.plugin = null;
    try {
      await _cancelGenerationSubscriptions(slot);
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" subscription cleanup after a failed start also failed', error, stackTrace);
    }
    await _shutdownFailedStart(pluginId: pluginId, plugin: plugin);
  }

  Future<void> _shutdownFailedStart({required String pluginId, required BridgePlugin plugin}) async {
    try {
      await plugin.shutdown(budget: _shutdownBudget);
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" cleanup after a failed start also failed', error, stackTrace);
    }
  }

  void _validateStartedPlugin({required _PluginRuntimeSlot slot, required BridgePlugin plugin}) {
    final descriptor = slot.registration.descriptor;
    if (plugin.api.id != descriptor.id) {
      throw StateError('Plugin "${descriptor.id}" returned API id "${plugin.api.id}".');
    }
    final matchesOwnership = switch (descriptor.projectOwnership) {
      PluginProjectOwnership.native => plugin.api is NativeProjectsPluginApi,
      PluginProjectOwnership.bridgeDerived => plugin.api is BridgeDerivedProjectsPluginApi,
    };
    if (!matchesOwnership) {
      throw StateError('Plugin "${descriptor.id}" returned an API that contradicts its project ownership declaration.');
    }
  }

  void _applyStatus({
    required _PluginRuntimeSlot slot,
    required int generation,
    required PluginStatus status,
  }) {
    if (slot.generation != generation) return;
    if (_shuttingDown) return;
    if (status case PluginFailed(:final reason, :final cause)) {
      Log.w('Plugin "${slot.registration.descriptor.id}" failed after startup: $reason', cause);
      _retireGeneration(slot: slot, generation: generation, reason: reason, stoppedCleanly: false);
      return;
    }
    if (status is PluginStopped) {
      _retireGeneration(
        slot: slot,
        generation: generation,
        reason: "plugin stopped",
        stoppedCleanly: true,
      );
      return;
    }
    if (status is PluginStopping) {
      slot.state = const PluginRuntimeStopping();
      if (slot.commandTransition == null) {
        slot.transition = PluginRuntimeTransition.stopping;
      }
      _publishSnapshots();
      return;
    }
    final previousState = slot.state;
    slot.state = switch (status) {
      PluginStarting() || PluginReady() => const PluginRuntimeActive(),
      PluginDegraded(:final requiresUserAction, :final userActionHint) => PluginRuntimeDegraded(
        actionHint: requiresUserAction ? userActionHint : null,
      ),
      PluginRestarting() => const PluginRuntimeDegraded(actionHint: null),
      PluginStopping() => throw StateError("handled above"),
      PluginFailed() || PluginStopped() => throw StateError("handled above"),
    };
    final pluginId = slot.registration.descriptor.id;
    if (slot.state is PluginRuntimeDegraded && previousState is! PluginRuntimeDegraded) {
      Log.w('Plugin "$pluginId" degraded: $status');
    } else if (slot.state is PluginRuntimeActive && previousState is PluginRuntimeDegraded) {
      Log.i('Plugin "$pluginId" recovered: $status');
    }
    _publishSnapshots();
  }

  void _retireGeneration({
    required _PluginRuntimeSlot slot,
    required int generation,
    required String reason,
    required bool stoppedCleanly,
  }) {
    if (slot.generation != generation) return;
    final plugin = slot.plugin;
    if (plugin == null || slot.cleanupFuture != null) return;
    slot
      ..state = const PluginRuntimeStopping()
      ..workState = PluginWorkState.unknown;
    if (slot.commandTransition == null) {
      slot.transition = PluginRuntimeTransition.stopping;
    }
    _publishSnapshots();

    late final Future<void> cleanup;
    cleanup = () async {
      try {
        await _waitForDurableCommits(slot);
        if (slot.generation != generation || !identical(slot.plugin, plugin)) return;
        // A plugin that stopped on its own stays stopping while it is torn
        // down and settles dormant only once that succeeds, so clients do not
        // read it as unavailable; the next request starts a fresh generation.
        slot
          ..plugin = null
          ..state = stoppedCleanly ? const PluginRuntimeStopping() : const PluginRuntimeFailed(userFacingReason: null)
          ..workState = PluginWorkState.unknown;
        _publishSnapshots();
        await _cancelAndShutdownGeneration(slot: slot, plugin: plugin);
        if (stoppedCleanly && slot.generation == generation && slot.state is PluginRuntimeStopping) {
          slot.state = const PluginRuntimeDormant();
        }
      } on Object catch (error, stackTrace) {
        if (stoppedCleanly && slot.generation == generation && slot.state is PluginRuntimeStopping) {
          slot.state = const PluginRuntimeFailed(userFacingReason: null);
        }
        Log.w(
          'Plugin "${slot.registration.descriptor.id}" cleanup after $reason failed',
          error,
          stackTrace,
        );
      } finally {
        try {
          await slot.startFuture;
        } on Object {
          // The initiating start failure is already surfaced by its owner.
        }
        if (identical(slot.cleanupFuture, cleanup)) slot.cleanupFuture = null;
        if (slot.commandTransition == null &&
            slot.generation == generation &&
            slot.transition == PluginRuntimeTransition.stopping) {
          slot.transition = PluginRuntimeTransition.none;
        }
        _publishSnapshots();
      }
    }();
    slot.cleanupFuture = cleanup;
    unawaited(cleanup);
  }

  void _handleAuthenticationRequired({
    required _PluginLease lease,
    required PluginAuthenticationRequiredException failure,
  }) {
    _handleGenerationAuthenticationRequired(
      slot: lease.slot,
      generation: lease.generation,
      api: lease.api,
      sessionId: null,
      failure: failure,
    );
  }

  /// Holds a refused login back until a check confirms it: a harness can refuse
  /// one turn while its other sessions keep working with the same login. Stops
  /// the harness at once when no check can help.
  void _handleGenerationAuthenticationRequired({
    required _PluginRuntimeSlot slot,
    required int generation,
    required BridgePluginApi api,
    required String? sessionId,
    required PluginAuthenticationRequiredException failure,
  }) {
    if (slot.generation != generation || !identical(slot.plugin?.api, api)) return;
    slot.onlyUserClearsRefusal =
        !slot.registration.descriptor.setupChecksLogin || _isRefusedAfterGoodCheck(slot: slot, sessionId: sessionId);
    final canCheck = switch (failure.recovery) {
      PluginAuthenticationRecovery.login =>
        slot.accessGate == PluginRuntimeAccessGate.enabled && !slot.onlyUserClearsRefusal,
      PluginAuthenticationRecovery.externalConfiguration => false,
    };
    if (!canCheck) {
      _stopForRefusedSignIn(slot: slot, failure: failure);
      return;
    }
    if (_pendingRefusal(slot) case final pending?) {
      pending.sessionIds.add(sessionId);
      return;
    }
    // A check that began before the refusal doesn't judge it.
    slot
      ..setupInspectionRevision += 1
      ..setupCheck = null
      ..refusedSignIn = (generation: generation, sessionIds: {sessionId}, failure: failure);
    Log.i('Plugin "${slot.registration.descriptor.id}" refused a sign-in; checking it before stopping');
    _publishSnapshots();
  }

  /// Whether the same session, or one the plugin doesn't name, is refused again
  /// soon after a check found the login fine. Another session can be a late
  /// refusal of the same moment.
  bool _isRefusedAfterGoodCheck({required _PluginRuntimeSlot slot, required String? sessionId}) {
    final now = _clock.now();
    slot.refusalsClearedAt.removeWhere((_, clearedAt) => now.difference(clearedAt) > _goodSignInCheckTrust);
    return sessionId == null ? slot.refusalsClearedAt.isNotEmpty : slot.refusalsClearedAt.containsKey(sessionId);
  }

  void _stopForRefusedSignIn({
    required _PluginRuntimeSlot slot,
    required PluginAuthenticationRequiredException failure,
  }) {
    final generation = slot.generation;
    slot
      ..refusedSignIn = null
      ..setupInspectionRevision += 1;
    slot
      ..setup = switch (failure.recovery) {
        PluginAuthenticationRecovery.login => PluginSetupAuthenticationRequired(actionHint: failure.actionHint),
        // A login cannot fix credentials owned elsewhere, so no login is offered.
        PluginAuthenticationRecovery.externalConfiguration => PluginSetupUnavailable(actionHint: failure.actionHint),
      }
      ..setupSource = PluginSetupSource.authenticationFailure
      ..startAllowed = false
      ..workState = PluginWorkState.unknown;
    final plugin = slot.plugin;
    if (plugin == null) {
      _publishSnapshots();
      return;
    }
    if (slot.cleanupFuture != null && slot.transition == PluginRuntimeTransition.stopping) {
      _publishSnapshots();
      return;
    }
    slot
      ..state = const PluginRuntimeStopping()
      ..transition = PluginRuntimeTransition.stopping;
    _publishSnapshots();

    late final Future<void> cleanup;
    cleanup = () async {
      try {
        // A stream-originated auth failure must finish retaining its terminal
        // future before generation cancellation can re-enter that stream.
        await Future<void>.value();
        await _cancelOperationStreams(slot);
        await _waitForLeaseDrain(slot);
        if (slot.generation != generation || !identical(slot.plugin, plugin)) return;
        slot.plugin = null;
        _publishSnapshots();
        await _cancelAndShutdownGeneration(slot: slot, plugin: plugin);
      } on Object catch (error, stackTrace) {
        Log.w('Plugin "${slot.registration.descriptor.id}" auth-loss cleanup failed', error, stackTrace);
      } finally {
        if (identical(slot.cleanupFuture, cleanup)) slot.cleanupFuture = null;
        if (slot.generation == generation) {
          slot
            ..state = const PluginRuntimeBlocked()
            ..workState = PluginWorkState.unknown;
          if (slot.commandTransition == null) {
            slot.transition = PluginRuntimeTransition.none;
          }
        }
        _publishSnapshots();
      }
    }();
    slot.cleanupFuture = cleanup;
    unawaited(cleanup);
  }

  Future<void> _cancelOperationStreams(_PluginRuntimeSlot slot) async {
    final cancellations = slot.operationStreamCancellations.toList(growable: false);
    slot.operationStreamCancellations.clear();
    await Future.wait([for (final cancel in cancellations) cancel()]);
  }

  bool _isPendingInputResolution(BridgeSseEvent event) {
    return event is BridgeSsePermissionReplied ||
        event is BridgeSseQuestionReplied ||
        event is BridgeSseQuestionRejected;
  }

  /// Whether [event] writes a message row or ends a turn. Neither starts
  /// anything nor shows a session as busy.
  bool _isRowOrTurnEnd(BridgeSseEvent event) {
    return event is BridgeSseMessageUpdated ||
        event is BridgeSseMessageRemoved ||
        event is BridgeSseMessagePartUpdated ||
        event is BridgeSseMessagePartRemoved ||
        event is BridgeSseSessionError ||
        event is BridgeSseSessionIdle ||
        (event is BridgeSseSessionStatus && event.status is PluginSessionStatusIdle);
  }

  Future<void> _cancelGenerationSubscriptions(_PluginRuntimeSlot slot) async {
    final subscriptions = [slot.statusSubscription, slot.workSubscription, slot.eventSubscription];
    slot
      ..statusSubscription = null
      ..workSubscription = null
      ..eventSubscription = null;
    await Future.wait([
      _cancelOperationStreams(slot),
      for (final subscription in subscriptions)
        if (subscription != null) subscription.cancel(),
    ]);
  }

  Future<void> _cancelAndShutdownGeneration({
    required _PluginRuntimeSlot slot,
    required BridgePlugin? plugin,
  }) async {
    (Object, StackTrace)? firstFailure;
    try {
      await _cancelGenerationSubscriptions(slot);
    } on Object catch (error, stackTrace) {
      firstFailure = (error, stackTrace);
    }
    try {
      await plugin?.shutdown(budget: _shutdownBudget);
      await slot.residencyController?.dispose();
      slot.residencyController = null;
    } on Object catch (error, stackTrace) {
      firstFailure ??= (error, stackTrace);
    }
    if (firstFailure case (final error, final stackTrace)) Error.throwWithStackTrace(error, stackTrace);
  }

  bool _isRoutable(_PluginRuntimeSlot slot) {
    return slot.accessGate == PluginRuntimeAccessGate.enabled &&
        slot.startAllowed &&
        !_blocksAcquisition(slot) &&
        _hasOperationalGeneration(slot);
  }

  bool _hasOperationalGeneration(_PluginRuntimeSlot slot) {
    return slot.plugin != null && (slot.state is PluginRuntimeActive || slot.state is PluginRuntimeDegraded);
  }

  bool _blocksAcquisition(_PluginRuntimeSlot slot) {
    if (slot.catalogSnapshotPermit != null) return true;
    return switch (slot.transition) {
      PluginRuntimeTransition.none || PluginRuntimeTransition.starting => false,
      PluginRuntimeTransition.stopping || PluginRuntimeTransition.restarting => true,
    };
  }

  _PluginRuntimeSlot _requireSlot(String pluginId) {
    final slot = _slots[pluginId];
    if (slot == null) throw ArgumentError.value(pluginId, "pluginId", "is not registered");
    return slot;
  }

  _PluginRuntimeSlot _requireOperationSlot({required String pluginId, required Enum operation}) {
    final slot = _slots[pluginId];
    if (slot == null) {
      throw PluginOperationException(
        operation: operation.name,
        statusCode: 503,
        message: "plugin $pluginId is unknown and unavailable",
      );
    }
    return slot;
  }

  List<PluginRuntimeSnapshot> _buildSnapshots() => List<PluginRuntimeSnapshot>.unmodifiable([
    for (final slot in _slots.values) _snapshotFor(slot),
  ]);

  PluginRuntimeSnapshot _snapshotFor(_PluginRuntimeSlot slot) {
    final PluginRuntimeState state = switch (slot.accessGate) {
      PluginRuntimeAccessGate.disabled => const PluginRuntimeDisabled(),
      PluginRuntimeAccessGate.draining => const PluginRuntimeStopping(),
      PluginRuntimeAccessGate.enabled when !slot.startAllowed => const PluginRuntimeBlocked(),
      PluginRuntimeAccessGate.enabled
          when slot.plugin == null && slot.startFuture == null && slot.state is! PluginRuntimeFailed =>
        const PluginRuntimeDormant(),
      PluginRuntimeAccessGate.enabled => slot.state,
    };
    return PluginRuntimeSnapshot(
      pluginId: slot.registration.descriptor.id,
      projectOwnership: slot.registration.descriptor.projectOwnership,
      setup: slot.setup,
      setupSource: slot.setupSource,
      accessGate: slot.accessGate,
      startAllowed: slot.startAllowed,
      generation: slot.generation,
      state: state,
      workState: slot.workState,
      leaseCount: slot.leaseCount,
      transition: slot.transition,
      generationResidency: slot.residencyController?.value,
      signInCheckDue: _isSignInCheckDue(slot),
    );
  }

  void _publishSnapshots() {
    if (!_snapshotsSubject.isClosed) _snapshotsSubject.add(_buildSnapshots());
  }
}

/// The sessions refused at about the same time, null for one the plugin didn't name.
typedef _RefusedSignIn = ({int generation, Set<String?> sessionIds, PluginAuthenticationRequiredException failure});

typedef _CommandTransition = ({Object owner, Completer<void> completer});

class _RuntimeMutation() {
  final StartAbortController abortController = StartAbortController();
  final Completer<void> settled = Completer<void>();
}

class _PluginRuntimeSlot({required final PluginRuntimeRegistration registration}) {
  PluginSetupStatus setup = const PluginSetupUnknown(actionHint: null);
  PluginSetupSource setupSource = PluginSetupSource.inspection;
  PluginRuntimeAccessGate accessGate = PluginRuntimeAccessGate.disabled;
  bool startAllowed = false;
  int setupInspectionRevision = 0;
  Future<void>? setupCheck;
  _RefusedSignIn? refusedSignIn;

  /// Whether the first check found the harness signed out and the next one has
  /// not answered yet.
  bool firstCheckSignedOut = false;

  /// When a check found the login fine after each session's refusal.
  final Map<String?, DateTime> refusalsClearedAt = {};

  /// Whether checking again by itself says nothing about the last refusal.
  bool onlyUserClearsRefusal = false;
  int? generation;
  PluginRuntimeState state = const PluginRuntimeDisabled();
  PluginWorkState workState = PluginWorkState.unknown;
  PluginRuntimeTransition transition = PluginRuntimeTransition.none;
  _CommandTransition? commandTransition;
  int leaseCount = 0;
  int durableCommitCount = 0;
  Completer<void>? durableCommitsDrained;
  Completer<void>? leaseDrainCompleter;
  BridgePlugin? plugin;
  Future<BridgePlugin?>? startFuture;
  Future<void>? cleanupFuture;
  StartAbortController? startAbortController;
  PluginGenerationResidencyController? residencyController;
  _CatalogSnapshotPermit? catalogSnapshotPermit;
  int authenticationGeneration = 0;
  _PluginRuntimeAuthentication? authentication;
  // ignore: cancel_subscriptions - generation ownership cancels these in PluginRuntime.
  StreamSubscription<PluginStatus>? statusSubscription;
  // ignore: cancel_subscriptions - generation ownership cancels these in PluginRuntime.
  StreamSubscription<PluginWorkState>? workSubscription;
  // ignore: cancel_subscriptions - generation ownership cancels these in PluginRuntime.
  StreamSubscription<BridgeSseEvent>? eventSubscription;
  bool allowPendingInputResolutionsDuringStop = false;
  final Set<Future<void> Function()> operationStreamCancellations = <Future<void> Function()>{};
}

/// Reports a slot's live generation to an in-flight managed-runtime install.
///
/// Read on each access rather than captured: a generation can start or stop
/// while a download runs, and the installer only cares about the moment it
/// decides whether to sweep. A starting generation counts — it has already
/// resolved the binary path it will launch.
class const _SlotRuntimeInUseSignal({required final _PluginRuntimeSlot _slot}) implements RuntimeInUseSignal {
  @override
  bool get isInUse => _slot.plugin != null || _slot.startFuture != null;
}

class _PluginRuntimeAuthentication({
  required final int generation,
  required final StartAbortController abortController,
  required final PluginAuthenticationOperation operation,
}) {
  bool acceptingContinuations = true;
  bool continuationSubmitted = false;
  bool aborted = false;
}

class const _PluginLease({
  required final _PluginRuntimeSlot slot,
  required final int generation,
  required final BridgePluginApi api,
});

final class _CatalogSnapshotPermit({required final _PluginRuntimeSlot slot}) {
  bool cancelled = false;
  final Completer<void> settled = Completer<void>();
}

final class const _LiveCatalogImportAuthority({
  required final _PluginRuntimeSlot slot,
  required final int generation,
  required final BridgePluginApi api,
}) implements PluginCatalogImportAuthority;

final class const _SnapshotCatalogImportAuthority({required final _CatalogSnapshotPermit permit})
    implements PluginCatalogImportAuthority;

class const _CombinedCatalogCancellationSignal({
  required final PluginCatalogCancellationSignal external,
  required final _CatalogSnapshotPermit permit,
}) implements PluginCatalogCancellationSignal {
  @override
  bool get isCancelled => external.isCancelled || permit.cancelled;
}
