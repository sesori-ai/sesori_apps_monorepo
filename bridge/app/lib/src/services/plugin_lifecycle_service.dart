import "dart:async";
import "dart:convert";
import "dart:math";

import "package:collection/collection.dart";
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show ParallelLock;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared show PluginRuntimeState;
import "package:sesori_shared/sesori_shared.dart" hide PluginRuntimeState;

import "../auth/bridge_id_provider.dart";
import "../repositories/bridge_settings.dart";
import "../repositories/bridge_settings_repository.dart";
import "../repositories/mappers/plugin_to_shared_mapping.dart";
import "../repositories/models/harness_start_blocker.dart";
import "../repositories/plugin_lifecycle_repository.dart";
import "../runtime/plugin_runtime.dart";
import "plugin_authentication_conflict_exception.dart";
import "plugin_management_plugin_not_found_exception.dart";
import "plugin_sign_in_target.dart";

typedef PluginCompositionView = ({
  Set<String> knownPluginIds,
  List<String> orderedPluginIds,
  List<String> eligiblePluginIds,
  String? defaultPluginId,
  Map<String, PluginProjectOwnership> projectOwnershipById,
  Map<String, PluginSessionOptionsScope> sessionOptionsScopeById,
});

typedef RegisteredPluginMetadata = ({
  String id,
  String displayName,
  PluginActivationPolicy activationPolicy,
  PluginResidencyPolicy residencyPolicy,
  PluginSessionOptionsScope sessionOptionsScope,
  Set<PluginControlCapability> managementCapabilities,
  bool supportsPromptAttachments,
  bool namesCommandInvocations,
  bool supportsSideQuestions,
  bool reportsWeeklyAllowance,
  bool supportsCompactionOnRequest,
  PluginBusyPromptHandling busyPromptHandling,
  Set<PluginMcpScopeKind> mcpScopes,
  Set<PluginSessionBranching> sessionBranching,

  /// Set when the plugin offers added accounts, on this platform or another.
  PluginAccountDefaultName? accountDefaultName,
  PluginAccountRemovalNotice? accountRemovalNotice,
});

typedef PluginStartupPolicy = ({
  List<String> eligiblePluginIds,
  List<String> eagerPluginIds,
});

/// One producer-coalesced install progress update, ready for wire mapping.
typedef PluginInstallProgressUpdate = ({
  String pluginId,
  PluginInstallPhase phase,
  int? percent,
  int? receivedBytes,
  int? totalBytes,
  String? message,
});

typedef PluginAuthenticationProgressUpdate = ({String pluginId, PluginAuthenticationProgress progress});

List<RegisteredPluginMetadata> _validateAndSortPlugins(List<RegisteredPluginMetadata> plugins) {
  final ids = plugins.map((plugin) => plugin.id).toList(growable: false);
  if (ids.toSet().length != ids.length) {
    throw ArgumentError.value(plugins, "plugins", "must not contain duplicate ids");
  }
  final sorted = [...plugins]
    ..sort((left, right) {
      final byName = left.displayName.toLowerCase().compareTo(right.displayName.toLowerCase());
      return byName != 0 ? byName : left.id.compareTo(right.id);
    });
  return List<RegisteredPluginMetadata>.unmodifiable(sorted);
}

Map<String, PluginSetupStatus> _validateSetupById({
  required List<RegisteredPluginMetadata> plugins,
  required Map<String, PluginSetupStatus> setupById,
}) {
  final pluginIds = {for (final plugin in plugins) plugin.id};
  if (!const SetEquality<String>().equals(setupById.keys.toSet(), pluginIds)) {
    throw ArgumentError.value(setupById, "setupById", "must contain exactly every registered plugin id");
  }
  return Map<String, PluginSetupStatus>.unmodifiable(setupById);
}

class const PluginIdleTimerScheduler() {
  Timer schedule({required Duration duration, required void Function() onElapsed}) {
    return Timer(duration, onElapsed);
  }
}

class PluginLifecycleService({
  required final PluginLifecycleRepository _lifecycleRepository,
  required final String _preferredDefaultPluginId,
  required final BridgeSettingsRepository _bridgeSettingsRepository,
  required final PluginIdleTimerScheduler _idleTimerScheduler,
  required final BridgeIdProvider _bridgeIdProvider,
  required List<RegisteredPluginMetadata> plugins,
  required Set<String> disabledPluginIds,
  required Map<String, PluginSetupStatus> setupById,
}) {
  /// Shown in the app for every harness. The reason is only logged.
  static const String signInFailedMessage = "The sign-in didn't work. Try again.";

  static const String accountOverriddenMessage =
      "This computer is set up with an API key, gateway or cloud provider that takes precedence over added "
      "accounts. Remove that setting to use accounts.";

  final List<RegisteredPluginMetadata> _registeredPlugins = _validateAndSortPlugins(plugins);
  final Set<String> _knownPluginIds = Set<String>.unmodifiable(plugins.map((plugin) => plugin.id));
  final Map<String, PluginResidencyPolicy> _residencyPolicyById = Map<String, PluginResidencyPolicy>.unmodifiable({
    for (final plugin in plugins) plugin.id: plugin.residencyPolicy,
  });
  final Map<String, PluginSessionOptionsScope> _sessionOptionsScopeById =
      Map<String, PluginSessionOptionsScope>.unmodifiable({
        for (final plugin in plugins) plugin.id: plugin.sessionOptionsScope,
      });
  final Map<String, Set<PluginControlCapability>> _managementCapabilitiesById =
      Map<String, Set<PluginControlCapability>>.unmodifiable({
        for (final plugin in plugins)
          plugin.id: Set<PluginControlCapability>.unmodifiable(plugin.managementCapabilities),
      });
  List<String> _eligiblePluginIds = List<String>.unmodifiable([
    for (final plugin in _validateAndSortPlugins(plugins))
      if (!disabledPluginIds.contains(plugin.id)) plugin.id,
  ]);
  Set<String> _startAllowedPluginIds = {
    for (final plugin in plugins)
      if (!disabledPluginIds.contains(plugin.id) && setupById[plugin.id] is PluginSetupReady) plugin.id,
  };
  Map<String, PluginMetadata> _metadataById = <String, PluginMetadata>{};
  Map<String, PluginSetupStatus> _setupById = _validateSetupById(plugins: plugins, setupById: setupById);
  final BehaviorSubject<List<PluginMetadata>> _metadataSubject = BehaviorSubject<List<PluginMetadata>>();
  final BehaviorSubject<List<String>> _readyPluginIdsSubject = BehaviorSubject<List<String>>();
  final StreamController<String> _stoppedPluginIdsController = StreamController<String>.broadcast(sync: true);
  Set<String> _stoppingPluginIds = {};
  final StreamController<String> _managementSnapshotTokenController = StreamController<String>.broadcast(sync: true);
  final StreamController<PluginInstallProgressUpdate> _installProgressController =
      StreamController<PluginInstallProgressUpdate>.broadcast(sync: true);
  final StreamController<PluginAuthenticationProgressUpdate> _authenticationProgressController =
      StreamController<PluginAuthenticationProgressUpdate>.broadcast(sync: true);
  final Map<String, DateTime> _lastInstallDownloadEmit = {};
  late final StreamSubscription<List<PluginRuntimeSnapshot>> _runtimeSubscription;
  Future<void>? _disposeFuture;
  final ParallelLock _settingsMutationLock = ParallelLock(maxParallelOperations: 1);
  final Map<String, _ActivePluginCommand> _activePluginCommands = {};

  /// Why the last vendor update of a harness failed, in text for its page.
  final Map<String, String> _vendorUpdateFailures = {};
  final Map<String, _ActivePluginAuthentication> _activePluginAuthentications = {};
  final Set<String> _removingAccountIds = {};
  final Set<String> _deferredReadyPluginIds = {};
  final Map<String, ({Duration duration, Timer timer})> _idleTimers = {};
  _PluginManagementSnapshot? _lastPublishedManagementSnapshot;
  Map<String, List<HarnessAccountSummary>> _accountsByPluginId = const {};
  Map<String, String> _computerAccountEmails = const {};
  final Random _random = Random.secure();
  bool _disposing = false;

  /// Fixed when the service is built, from the startup settings and inspection.
  late final PluginStartupPolicy startupPolicy;

  this {
    _applyAccess();
    _rebuildMetadata();
    startupPolicy = (
      eligiblePluginIds: _eligiblePluginIds,
      eagerPluginIds: List<String>.unmodifiable([
        for (final plugin in _registeredPlugins)
          if (_startAllowedPluginIds.contains(plugin.id) && plugin.activationPolicy == PluginActivationPolicy.eager)
            plugin.id,
      ]),
    );
    _metadataSubject.add(_orderedMetadata());
    _readyPluginIdsSubject.add(_buildReadyPluginIds(_lifecycleRepository.snapshot));
    if (_hasCompleteManagementRuntimeSnapshot) {
      _lastPublishedManagementSnapshot = _buildManagementSnapshot(snapshotToken: _newManagementSnapshotToken());
    }
    _runtimeSubscription = _lifecycleRepository.snapshots.listen(_applyRuntimeSnapshots);
  }

  /// Disabled plugins without lifecycle control: no client can re-enable them,
  /// so startup refuses to run while any is disabled.
  static Set<String> uncontrollableDisabledPluginIds({
    required List<RegisteredPluginMetadata> plugins,
    required Set<String> disabledPluginIds,
  }) {
    return Set<String>.unmodifiable({
      for (final plugin in plugins)
        if (disabledPluginIds.contains(plugin.id) &&
            !plugin.managementCapabilities.contains(PluginControlCapability.lifecycle))
          plugin.id,
    });
  }

  PluginCompositionView get compositionView {
    return (
      knownPluginIds: _knownPluginIds,
      orderedPluginIds: List<String>.unmodifiable(_registeredPlugins.map((plugin) => plugin.id)),
      eligiblePluginIds: _eligiblePluginIds,
      defaultPluginId: _selectableDefaultPluginId(),
      projectOwnershipById: Map<String, PluginProjectOwnership>.unmodifiable({
        for (final snapshot in _lifecycleRepository.snapshot) snapshot.pluginId: snapshot.projectOwnership,
      }),
      sessionOptionsScopeById: _sessionOptionsScopeById,
    );
  }

  /// The harnesses the new-session picker lists: those that can start a
  /// session, those whose first setup check still runs, those held back after a refused request, which carry their
  /// [PluginMetadata.failureBlock] so the user can see why and check setup,
  /// and enabled ones that failed to start, which carry their
  /// [PluginMetadata.failureReason] when their plugin explained it.
  List<PluginMetadata> get selectableMetadataSnapshot {
    final selectableIds = {
      for (final snapshot in _lifecycleRepository.snapshot)
        if (_isSelectable(snapshot) ||
            _isBeingChecked(snapshot) ||
            _failureBlockOf(snapshot) != null ||
            _isEnabledFailure(snapshot))
          snapshot.pluginId,
    };
    final defaultId = _selectableDefaultPluginId();
    return List<PluginMetadata>.unmodifiable([
      for (final metadata in _orderedMetadata())
        if (selectableIds.contains(metadata.id)) metadata.copyWith(isDefault: metadata.id == defaultId),
    ]);
  }

  /// Every harness the user has enabled on this bridge, ready or not, in
  /// presentation order. A disabled harness is not offered anywhere.
  List<PluginMetadata> get metadataSnapshot => _orderedMetadata();

  /// The version of [pluginId]'s harness its last setup check read; null
  /// when it read none or the plugin is not registered.
  String? runtimeVersion({required String pluginId}) => _setupById[pluginId]?.runtimeVersion;

  /// Why [pluginId]'s harness cannot start a session now, or null when it
  /// can, read from the state the bridge already tracks.
  HarnessStartBlocker? startBlocker({required String pluginId}) {
    final snapshot = _lifecycleRepository.snapshot.where((snapshot) => snapshot.pluginId == pluginId).firstOrNull;
    if (snapshot == null) return HarnessStartBlocker.turnedOff;
    if (_isSelectable(snapshot)) return null;
    if (_activePluginCommands[pluginId] is _ActiveRuntimeProvisionCommand) return HarnessStartBlocker.installing;
    if (snapshot.accessGate != PluginRuntimeAccessGate.enabled) return HarnessStartBlocker.turnedOff;
    return switch (snapshot.state) {
      PluginRuntimeFailed() => HarnessStartBlocker.failed,
      // A restart or idle stop; a stop after refused authentication is not
      // allowed to start again and is explained by its setup.
      PluginRuntimeStopping() when snapshot.startAllowed => HarnessStartBlocker.stopping,
      PluginRuntimeStopping() || PluginRuntimeBlocked() || PluginRuntimeDisabled() => switch (snapshot.setup) {
        PluginSetupRuntimeMissing() => HarnessStartBlocker.notInstalled,
        PluginSetupRuntimeOutdated() => HarnessStartBlocker.outdated,
        PluginSetupAuthenticationRequired() => HarnessStartBlocker.signInRequired,
        PluginSetupUnavailable() => HarnessStartBlocker.unusable,
        PluginSetupNotInspected() => HarnessStartBlocker.checking,
        PluginSetupReady() ||
        PluginSetupManagedInstallBlockedUnknown() ||
        PluginSetupUnknown() => HarnessStartBlocker.setupUnknown,
      },
      // Selectable with the gate enabled, so answered above.
      PluginRuntimeDormant() || PluginRuntimeStarting() || PluginRuntimeActive() || PluginRuntimeDegraded() => null,
    };
  }

  /// The name of [pluginId]'s harness, also of one turned off; its id when no
  /// such plugin is registered.
  String displayName({required String pluginId}) =>
      _registeredPlugins.where((plugin) => plugin.id == pluginId).firstOrNull?.displayName ?? pluginId;

  /// What [pluginId]'s harness does with a prompt sent while a turn runs, or
  /// null when no such plugin is registered.
  PluginBusyPromptHandling? busyPromptHandling({required String pluginId}) =>
      _registeredPlugins.where((plugin) => plugin.id == pluginId).firstOrNull?.busyPromptHandling;

  PluginManagementResponse get managementSnapshot {
    final snapshot = _requireManagementSnapshot();
    return _buildManagementResponse(snapshot: snapshot, bridgeId: _requireBridgeId());
  }

  _PluginManagementSnapshot _requireManagementSnapshot() {
    final snapshot = _lastPublishedManagementSnapshot;
    if (snapshot == null) throw StateError("Plugin management snapshot is not ready.");
    return snapshot;
  }

  PluginManagementResponse _buildManagementResponse({
    required _PluginManagementSnapshot snapshot,
    required String bridgeId,
  }) {
    return PluginManagementResponse(
      snapshotToken: snapshot.snapshotToken,
      bridgeId: bridgeId,
      defaultPluginId: snapshot.defaultPluginId,
      defaultIdleTimeoutMins: snapshot.defaultIdleTimeoutMins,
      // Download bytes move without republishing, so serve the latest ones.
      plugins: [
        for (final plugin in snapshot.plugins)
          plugin.installProgress == null
              ? plugin
              : plugin.copyWith(installProgress: _installProgressOf(pluginId: plugin.setup.id)),
      ],
    );
  }

  PluginManagementResponse get _managementSnapshotAfterMutation {
    final snapshot = _requireManagementSnapshot();
    final bridgeId = _bridgeIdProvider.bridgeId;
    if (bridgeId == null) throw const PluginManagementMutationOutcomeUncertainException();
    return _buildManagementResponse(snapshot: snapshot, bridgeId: bridgeId);
  }

  Stream<List<PluginMetadata>> get metadataSnapshots => _metadataSubject.stream;

  /// Takes the accounts added for each harness and the email of each
  /// harness's computer login, as the management snapshot lists them, and
  /// republishes the snapshot when they changed.
  void replaceAccounts({
    required Map<String, List<HarnessAccountSummary>> accountsByPluginId,
    required Map<String, String> computerAccountEmails,
  }) {
    _accountsByPluginId = accountsByPluginId;
    _computerAccountEmails = computerAccountEmails;
    _publishManagementIfChanged();
  }

  /// The email the login of [accountId], or of the computer when null, keeps
  /// in [pluginId]'s harness on this computer. Null when it keeps none or the
  /// read fails, which is logged without the file's contents.
  Future<String?> accountEmail({required String pluginId, required String? accountId}) async {
    final login = accountId == null ? "the computer's login" : "account $accountId";
    try {
      return await _lifecycleRepository.accountEmail(pluginId: pluginId, accountId: accountId);
    } on FormatException catch (error, stackTrace) {
      // Its source would quote the login file, tokens included.
      Log.w(
        'Plugin "$pluginId" email of $login could not be read',
        FormatException(error.message, null, error.offset),
        stackTrace,
      );
      return null;
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" email of $login could not be read', error, stackTrace);
      return null;
    }
  }

  Stream<List<String>> get readyPluginIds => _readyPluginIdsSubject.stream;

  /// Whether [pluginId] is stopping or restarting, so it takes nothing yet.
  bool isStopping({required String pluginId}) => _stoppingPluginIds.contains(pluginId);

  /// Each harness that finished stopping or restarting, whatever the reason.
  /// Not every one reports the end of the turns it ran.
  Stream<String> get stoppedPluginIds => _stoppedPluginIdsController.stream;

  Stream<String> get managementSnapshotTokens => _managementSnapshotTokenController.stream;

  void _requireAcceptingRequests() {
    if (_disposing) throw StateError("Plugin lifecycle is shutting down.");
  }

  /// Removes the added account [accountId] of [pluginId]: the plugin forgets
  /// its stored login, then [deleteRow] drops the account. Refused while that
  /// account is signing in or already being removed, and no sign-in of it can
  /// start until the removal ends, so no login outlives its account. A plugin
  /// the bridge doesn't know has nothing to forget.
  Future<void> removeAccount({
    required String pluginId,
    required String accountId,
    required Future<void> Function() deleteRow,
  }) async {
    _requireAcceptingRequests();
    final signingIn = switch (_activePluginAuthentications[pluginId]?.target) {
      PluginAccountSignInTarget(accountId: final id) => id == accountId,
      null || PluginComputerSignInTarget() => false,
    };
    if (signingIn || _removingAccountIds.contains(accountId)) {
      throw PluginAuthenticationConflictException(
        conflict: PluginAuthenticationConflict(
          pluginId: pluginId,
          reasons: const [PluginAuthenticationConflictReason.inFlight],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }
    _removingAccountIds.add(accountId);
    try {
      if (_knownPluginIds.contains(pluginId)) {
        await _lifecycleRepository.forgetAccount(pluginId: pluginId, accountId: accountId);
      }
      await deleteRow();
    } finally {
      _removingAccountIds.remove(accountId);
    }
  }

  Future<PluginManagementResponse> command({
    required String pluginId,
    required PluginLifecycleCommandRequest request,
  }) {
    _requireAcceptingRequests();
    if (!_knownPluginIds.contains(pluginId)) {
      throw PluginManagementPluginNotFoundException(pluginId: pluginId);
    }
    if (_lastPublishedManagementSnapshot == null) {
      throw StateError("Plugin management snapshot is not ready.");
    }
    _requireBridgeId();
    _requireManagementCapability(
      pluginId: pluginId,
      capability: switch (request) {
        PluginLifecycleEnableRequest() ||
        PluginLifecycleDisableRequest() ||
        PluginLifecycleRestartRequest() => PluginControlCapability.lifecycle,
        PluginLifecycleRefreshRequest() => PluginControlCapability.setupRefresh,
        PluginLifecycleInstallRequest() => PluginControlCapability.install,
      },
    );
    final active = _activePluginCommands[pluginId];
    if (active != null) {
      if (active.request == request) {
        // A joined install returns the accepted snapshot immediately; the
        // in-flight install keeps streaming progress and owns the slot.
        if (request is PluginLifecycleInstallRequest) {
          // The in-flight install may be a startup upgrade, which deliberately
          // does not start the harness. An explicit Install carries the user's
          // intent to enable and start it, so it takes over the completion.
          if (active case final _ActiveRuntimeProvisionCommand runtimeProvision) {
            runtimeProvision.installCompletion = InstallCompletion.enableAndStart;
            _publishManagementIfChanged();
            return Future<PluginManagementResponse>.value(_managementSnapshotAfterMutation);
          }
          throw StateError("An active install must own runtime-provision state.");
        }
        if (active case final _ActiveResponseCommand responseCommand) {
          return responseCommand.completer.future;
        }
        throw StateError("A non-install command must own response state.");
      }
      throw PluginManagementConflictException(
        conflict: PluginLifecycleConflict(
          pluginId: pluginId,
          reasons: [
            if (_isUpdating(pluginId: pluginId))
              PluginLifecycleConflictReason.updating
            else
              PluginLifecycleConflictReason.transitioning,
          ],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }
    if (_activePluginAuthentications.containsKey(pluginId)) {
      throw PluginManagementConflictException(
        conflict: PluginLifecycleConflict(
          pluginId: pluginId,
          reasons: const [PluginLifecycleConflictReason.transitioning],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }

    if (request is PluginLifecycleInstallRequest) {
      // Accepted-immediately: a download can run for minutes, far beyond any
      // relay request budget. The HTTP response is the current snapshot;
      // progress streams via SSE and the terminal outcome invalidates the
      // management snapshot. The slot stays occupied until the install ends.
      _admitInstall(pluginId: pluginId, request: request, completion: InstallCompletion.enableAndStart);
      return Future<PluginManagementResponse>.value(_managementSnapshotAfterMutation);
    }
    final command = _ActiveResponseCommand(request: request);
    _activePluginCommands[pluginId] = command;
    unawaited(_executeCommand(pluginId: pluginId, command: command));
    return command.completer.future;
  }

  /// Occupies [pluginId]'s command slot with an install and starts it.
  ///
  /// Shared by the explicit Install command and the startup upgrade so both
  /// join, conflict, and release the slot identically. Returns as soon as the
  /// install is admitted; the download runs on its own.
  void _admitInstall({
    required String pluginId,
    required PluginLifecycleInstallRequest request,
    required InstallCompletion completion,
  }) {
    if (_disposing) return;
    final command = _ActiveRuntimeProvisionCommand(
      request: request,
      installCompletion: completion,
      startedOnWorkingRuntime: _hasWorkingRuntime(setup: _setupOf(pluginId: pluginId)),
    );
    _activePluginCommands[pluginId] = command;
    _vendorUpdateFailures.remove(pluginId);
    _publishManagementIfChanged();
    unawaited(_executeInstall(pluginId: pluginId, command: command));
  }

  /// Installs the pinned managed runtime for every eligible plugin that still
  /// has an older Sesori-managed one on disk.
  ///
  /// Called once per bridge start, after single-live-bridge ownership is settled
  /// so no other bridge is using this machine's managed runtime directories.
  /// Waits for each plugin's first setup check, so a start must not await it. A
  /// managed refresh is admitted only when PATH is absent; Claude Code's own
  /// updater also runs for a copy below the minimum version. A plugin with a
  /// command already in flight is skipped; that command owns the slot.
  Future<void> upgradeManagedRuntimes() async {
    if (_disposing) return;
    final pluginIds = [
      for (final pluginId in _eligiblePluginIds)
        if (!_activePluginCommands.containsKey(pluginId)) pluginId,
    ];
    final decisions = await Future.wait(
      pluginIds.map((pluginId) async {
        try {
          return (
            pluginId: pluginId,
            shouldUpgrade: await _lifecycleRepository.needsManagedRuntimeUpgrade(pluginId: pluginId),
          );
        } on Object catch (error, stackTrace) {
          Log.w('Plugin "$pluginId" managed runtime upgrade eligibility failed', error, stackTrace);
          return (pluginId: pluginId, shouldUpgrade: false);
        }
      }),
    );
    if (_disposing) return;
    for (final decision in decisions) {
      if (_disposing) return;
      if (!decision.shouldUpgrade ||
          _activePluginCommands.containsKey(decision.pluginId) ||
          !_supportsManagementCapability(
            pluginId: decision.pluginId,
            capability: PluginControlCapability.install,
          ) ||
          _setupOf(pluginId: decision.pluginId) is PluginSetupManagedInstallBlockedUnknown) {
        continue;
      }
      Log.i('Plugin "${decision.pluginId}" has an outdated runtime; updating it in the background.');
      _admitInstall(
        pluginId: decision.pluginId,
        request: const PluginLifecycleInstallRequest(),
        completion: InstallCompletion.reinspectOnly,
      );
    }
  }

  /// Whether the startup upgrade of [pluginId] runs, and no user's Install
  /// joined it.
  bool _isUpdating({required String pluginId}) => switch (_activePluginCommands[pluginId]) {
    _ActiveRuntimeProvisionCommand(:final installCompletion) => installCompletion == InstallCompletion.reinspectOnly,
    _ActiveResponseCommand() || null => false,
  };

  Stream<PluginInstallProgressUpdate> get installProgress => _installProgressController.stream;

  Stream<PluginAuthenticationProgressUpdate> get authenticationProgress => _authenticationProgressController.stream;

  /// Starts a sign-in of [pluginId] for [target]. One sign-in runs per
  /// harness; starting the same one again returns its challenge.
  ///
  /// The computer's login is for a harness that requires it, or one that is
  /// ready and can sign in again, and its setup is inspected again afterwards. An added account's login needs a ready
  /// harness and leaves its setup alone.
  Future<PluginAuthenticationChallengeResponse> authenticate({
    required String pluginId,
    required PluginSignInTarget target,
    required bool acceptsBrowserReturn,
  }) {
    _requireAcceptingRequests();
    if (!_knownPluginIds.contains(pluginId)) {
      throw PluginManagementPluginNotFoundException(pluginId: pluginId);
    }
    _requireBridgeId();
    if (target case PluginAccountSignInTarget(:final accountId) when _removingAccountIds.contains(accountId)) {
      throw PluginAuthenticationConflictException(
        conflict: PluginAuthenticationConflict(
          pluginId: pluginId,
          reasons: const [PluginAuthenticationConflictReason.inFlight],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }
    final active = _activePluginAuthentications[pluginId];
    if (active != null && active.target.isSameLoginAs(target)) return active.challenge.future;
    final supported = switch (target) {
      PluginComputerSignInTarget() => _signsInComputer(pluginId: pluginId),
      PluginAccountSignInTarget() => _supportsManagementCapability(
        pluginId: pluginId,
        capability: PluginControlCapability.accounts,
      ),
    };
    if (!supported) {
      throw PluginAuthenticationConflictException(
        conflict: PluginAuthenticationConflict(
          pluginId: pluginId,
          reasons: const [PluginAuthenticationConflictReason.unsupported],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }
    if (active != null || _activePluginCommands.containsKey(pluginId)) {
      throw PluginAuthenticationConflictException(
        conflict: PluginAuthenticationConflict(
          pluginId: pluginId,
          reasons: [
            if (_isUpdating(pluginId: pluginId))
              PluginAuthenticationConflictReason.updating
            else
              PluginAuthenticationConflictReason.inFlight,
          ],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }
    final setupConflict = switch (target) {
      PluginComputerSignInTarget() when !_acceptsComputerSignIn(pluginId: pluginId) =>
        PluginAuthenticationConflictReason.setupNotRequired,
      PluginAccountSignInTarget() when _setupOf(pluginId: pluginId) is! PluginSetupReady =>
        PluginAuthenticationConflictReason.setupNotReady,
      PluginComputerSignInTarget() || PluginAccountSignInTarget() => null,
    };
    if (setupConflict != null) {
      throw PluginAuthenticationConflictException(
        conflict: PluginAuthenticationConflict(
          pluginId: pluginId,
          reasons: [setupConflict],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }

    return _beginAuthentication(
      pluginId: pluginId,
      target: target,
      acceptsBrowserReturn: acceptsBrowserReturn,
    ).challenge.future;
  }

  _ActivePluginAuthentication _beginAuthentication({
    required String pluginId,
    required PluginSignInTarget target,
    required bool acceptsBrowserReturn,
  }) {
    final operation = _lifecycleRepository.authenticate(
      pluginId: pluginId,
      target: target.pluginTarget,
      acceptsBrowserReturn: acceptsBrowserReturn,
    );
    final authentication = _ActivePluginAuthentication(
      operation: operation,
      target: target,
      acceptsBrowserReturn: acceptsBrowserReturn,
    );
    _activePluginAuthentications[pluginId] = authentication;
    _publishManagementIfChanged();
    unawaited(_executeAuthentication(pluginId: pluginId, authentication: authentication));
    return authentication;
  }

  /// Replaces [pluginId]'s running browser sign-in with the harness's way with
  /// a code, for the same login. Only the new attempt reports an outcome. A
  /// sign-in that already uses a code returns its challenge.
  Future<PluginAuthenticationChallengeResponse> useAuthenticationCode({required String pluginId}) async {
    _requireAcceptingRequests();
    if (!_knownPluginIds.contains(pluginId)) {
      throw PluginManagementPluginNotFoundException(pluginId: pluginId);
    }
    _requireBridgeId();
    final active = _activePluginAuthentications[pluginId];
    if (active != null && !active.acceptsBrowserReturn) return await active.challenge.future;
    if (active != null) {
      active.replaced = true;
      active.operation.abort();
      await active.settled.future;
    }
    // It may have finished, or been cancelled, meanwhile.
    if (active == null || !active.replaced || !identical(_activePluginAuthentications[pluginId], active)) {
      throw PluginAuthenticationConflictException(
        conflict: PluginAuthenticationConflict(
          pluginId: pluginId,
          reasons: const [PluginAuthenticationConflictReason.noActive],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }
    _activePluginAuthentications.remove(pluginId);
    return await _beginAuthentication(
      pluginId: pluginId,
      target: active.target,
      acceptsBrowserReturn: false,
    ).challenge.future;
  }

  /// A harness that requires the computer's login, or a ready one that can
  /// sign it in again, replacing the login it has.
  bool _acceptsComputerSignIn({required String pluginId}) => switch (_setupOf(pluginId: pluginId)) {
    PluginSetupAuthenticationRequired() => true,
    PluginSetupReady() => _supportsManagementCapability(
      pluginId: pluginId,
      capability: PluginControlCapability.signInAgain,
    ),
    PluginSetupNotInspected() ||
    PluginSetupRuntimeMissing() ||
    PluginSetupRuntimeOutdated() ||
    PluginSetupManagedInstallBlockedUnknown() ||
    PluginSetupUnavailable() ||
    PluginSetupUnknown() => false,
  };

  Future<void> submitAuthenticationRedirect({
    required String pluginId,
    required Uri redirectUri,
  }) => _submitAuthenticationContinuation(
    pluginId: pluginId,
    submit: ({required generation}) => _lifecycleRepository.submitAuthenticationRedirect(
      pluginId: pluginId,
      generation: generation,
      redirectUri: redirectUri,
    ),
  );

  /// Hands a pasted code, already validated by the route, to the active operation.
  Future<void> submitAuthenticationCode({
    required String pluginId,
    required String code,
  }) => _submitAuthenticationContinuation(
    pluginId: pluginId,
    submit: ({required generation}) => _lifecycleRepository.submitAuthenticationCode(
      pluginId: pluginId,
      generation: generation,
      code: code,
    ),
  );

  Future<void> _submitAuthenticationContinuation({
    required String pluginId,
    required Future<PluginRuntimeAuthenticationContinuationResult> Function({required int generation}) submit,
  }) async {
    _requireAcceptingRequests();
    if (!_knownPluginIds.contains(pluginId)) {
      throw PluginManagementPluginNotFoundException(pluginId: pluginId);
    }
    _requireBridgeId();
    final authentication = _activePluginAuthentications[pluginId];
    if (authentication == null) {
      throw _authenticationContinuationConflict(
        pluginId: pluginId,
        reason: PluginAuthenticationContinuationConflictReason.noActive,
      );
    }
    final result = await submit(generation: authentication.operation.generation);
    switch (result) {
      case PluginRuntimeAuthenticationContinuationApplied():
        return;
      case PluginRuntimeAuthenticationContinuationConflict(:final reason):
        throw _authenticationContinuationConflict(
          pluginId: pluginId,
          reason: switch (reason) {
            PluginRuntimeAuthenticationContinuationConflictReason.staleGeneration =>
              PluginAuthenticationContinuationConflictReason.noActive,
            PluginRuntimeAuthenticationContinuationConflictReason.wrongKind =>
              PluginAuthenticationContinuationConflictReason.wrongKind,
            PluginRuntimeAuthenticationContinuationConflictReason.alreadySubmitted =>
              PluginAuthenticationContinuationConflictReason.alreadySubmitted,
          },
        );
    }
  }

  PluginAuthenticationContinuationConflictException _authenticationContinuationConflict({
    required String pluginId,
    required PluginAuthenticationContinuationConflictReason reason,
  }) => PluginAuthenticationContinuationConflictException(
    reason: reason,
    conflict: PluginAuthenticationConflict(
      pluginId: pluginId,
      reasons: [
        switch (reason) {
          PluginAuthenticationContinuationConflictReason.noActive => PluginAuthenticationConflictReason.noActive,
          PluginAuthenticationContinuationConflictReason.wrongKind => PluginAuthenticationConflictReason.wrongKind,
          PluginAuthenticationContinuationConflictReason.alreadySubmitted =>
            PluginAuthenticationConflictReason.alreadySubmitted,
        },
      ],
      current: _managementRowForPluginId(pluginId),
    ),
  );

  /// Whether the app can sign the computer's own login in, in whichever way.
  bool _signsInComputer({required String pluginId}) =>
      _supportsManagementCapability(pluginId: pluginId, capability: PluginControlCapability.authentication) ||
      _supportsManagementCapability(pluginId: pluginId, capability: PluginControlCapability.linkAuthentication);

  Future<SuccessEmptyResponse> cancelAuthentication({required String pluginId}) async {
    _requireAcceptingRequests();
    if (!_knownPluginIds.contains(pluginId)) {
      throw PluginManagementPluginNotFoundException(pluginId: pluginId);
    }
    _requireBridgeId();
    if (!_signsInComputer(pluginId: pluginId)) {
      throw PluginAuthenticationConflictException(
        conflict: PluginAuthenticationConflict(
          pluginId: pluginId,
          reasons: const [PluginAuthenticationConflictReason.unsupported],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }
    final active = _activePluginAuthentications[pluginId];
    active?.replaced = false;
    active?.operation.abort();
    if (active != null) await active.settled.future;
    return const SuccessEmptyResponse();
  }

  Future<void> _executeAuthentication({
    required String pluginId,
    required _ActivePluginAuthentication authentication,
  }) async {
    PluginAuthenticationProgress progress;
    try {
      PluginAuthenticationProgress? terminal;
      await for (final event in authentication.operation.events) {
        terminal = switch (event) {
          PluginAuthenticationDeviceCodeChallenge(:final verificationUri, :final userCode) => () {
            if (verificationUri.scheme != "https") {
              throw StateError("Plugin authentication returned a non-HTTPS verification URL.");
            }
            if (!authentication.challenge.isCompleted) {
              authentication.challenge.complete(
                PluginAuthenticationChallengeResponse.deviceCode(
                  verificationUrl: verificationUri.toString(),
                  userCode: userCode,
                ),
              );
            }
            return terminal;
          }(),
          PluginAuthenticationBrowserChallenge(:final authorizationUri, :final expectedCallbackUri) => () {
            if (authorizationUri.scheme != "https" ||
                authorizationUri.host.isEmpty ||
                !expectedCallbackUri.isAbsolute ||
                expectedCallbackUri.host.isEmpty) {
              throw StateError("Plugin authentication returned invalid browser challenge URLs.");
            }
            if (!authentication.challenge.isCompleted) {
              authentication.challenge.complete(
                PluginAuthenticationChallengeResponse.browser(
                  authorizationUrl: authorizationUri.toString(),
                  expectedCallbackUrl: expectedCallbackUri.toString(),
                ),
              );
            }
            return terminal;
          }(),
          PluginAuthenticationPastedCodeChallenge(:final authorizationUri) => () {
            if (authorizationUri.scheme != "https" || authorizationUri.host.isEmpty) {
              throw StateError("Plugin authentication returned an invalid authorization URL.");
            }
            if (!authentication.challenge.isCompleted) {
              authentication.challenge.complete(
                PluginAuthenticationChallengeResponse.pastedCode(authorizationUrl: authorizationUri.toString()),
              );
            }
            return terminal;
          }(),
          PluginAuthenticationLinkChallenge(:final authorizationUri, :final matchingCode, :final showsHost) => () {
            if (authorizationUri.scheme != "https" || authorizationUri.host.isEmpty) {
              throw StateError("Plugin authentication returned an invalid sign-in link.");
            }
            if (!authentication.challenge.isCompleted) {
              authentication.challenge.complete(
                PluginAuthenticationChallengeResponse.link(
                  authorizationUrl: authorizationUri.toString(),
                  matchingCode: matchingCode,
                  showsHost: showsHost,
                ),
              );
            }
            return terminal;
          }(),
          PluginAuthenticationCompleted(:final suggestedLabel) => await _completeSignIn(
            pluginId: pluginId,
            target: authentication.target,
            suggestedLabel: suggestedLabel,
          ),
          // Retrying cannot help, so the user is told which setting to change.
          PluginAuthenticationAccountOverridden() => () {
            Log.w('Plugin "$pluginId" account sign-in is overridden by another credential');
            return const PluginAuthenticationProgress.failed(message: accountOverriddenMessage);
          }(),
          PluginAuthenticationFailed(:final message) => () {
            Log.w('Plugin "$pluginId" authentication failed: $message');
            return const PluginAuthenticationProgress.failed(message: signInFailedMessage);
          }(),
        };
      }
      if (terminal == null) Log.w('Plugin "$pluginId" authentication ended without a result');
      progress = terminal ?? const PluginAuthenticationProgress.failed(message: signInFailedMessage);
    } on PluginStartAbortedException {
      if (authentication.replaced) {
        if (!authentication.challenge.isCompleted) {
          authentication.challenge.completeError(const PluginAuthenticationChallengeUnavailableException());
        }
        authentication.settled.complete();
        return;
      }
      progress = const PluginAuthenticationProgress.cancelled();
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" authentication failed', error, stackTrace);
      progress = const PluginAuthenticationProgress.failed(message: signInFailedMessage);
    }

    // An added account's login does not change the harness's own setup.
    if (authentication.target is PluginComputerSignInTarget) {
      progress = await _inspectSetupAfterSignIn(pluginId: pluginId, progress: progress);
    }
    if (identical(_activePluginAuthentications[pluginId], authentication)) {
      _activePluginAuthentications.remove(pluginId);
    }
    if (!authentication.challenge.isCompleted) {
      authentication.challenge.completeError(
        const PluginAuthenticationChallengeUnavailableException(),
      );
    }
    if (!_authenticationProgressController.isClosed) {
      _authenticationProgressController.add((pluginId: pluginId, progress: progress));
    }
    _publishManagementIfChanged();
    authentication.settled.complete();
  }

  /// The computer's login counts as done only once setup is ready again.
  Future<PluginAuthenticationProgress> _inspectSetupAfterSignIn({
    required String pluginId,
    required PluginAuthenticationProgress progress,
  }) async {
    try {
      final (:setup, :restartDeferred) = await _inspectAfterAuthentication(
        pluginId: pluginId,
        signedIn: progress is PluginAuthenticationCompletedProgress,
      );
      if (progress is PluginAuthenticationCompletedProgress && setup is! PluginSetupReady) {
        return const PluginAuthenticationProgress.failed(
          message: "Authentication finished, but the harness still requires setup.",
        );
      }
      if (restartDeferred) return const PluginAuthenticationProgress.completed(appliesAfterRestart: true);
      return progress;
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" setup inspection after authentication failed', error, stackTrace);
      if (progress is PluginAuthenticationCancelledProgress) return progress;
      return const PluginAuthenticationProgress.failed(
        message: "Authentication finished, but setup could not be verified.",
      );
    }
  }

  /// Finishes a completed login: an added account's [PluginAccountSignInTarget.onSignedIn]
  /// runs first. When it fails, the plugin forgets the login it just stored,
  /// so no secret outlives its account, and the sign-in fails.
  Future<PluginAuthenticationProgress> _completeSignIn({
    required String pluginId,
    required PluginSignInTarget target,
    required String? suggestedLabel,
  }) async {
    if (target case PluginAccountSignInTarget(:final accountId, :final onSignedIn)) {
      try {
        await onSignedIn(suggestedLabel: suggestedLabel);
      } on Object catch (error, stackTrace) {
        Log.w('Plugin "$pluginId" signed in account $accountId, but it could not be added', error, stackTrace);
        await _lifecycleRepository.forgetAccount(pluginId: pluginId, accountId: accountId);
        rethrow;
      }
    }
    return const PluginAuthenticationProgress.completed();
  }

  /// [restartDeferred] says the harness keeps its old login until it restarts.
  Future<({PluginSetupStatus setup, bool restartDeferred})> _inspectAfterAuthentication({
    required String pluginId,
    required bool signedIn,
  }) async {
    final inspected = await _lifecycleRepository.inspect(
      pluginIds: {pluginId},
      markUnselectedNotInspected: false,
    );
    final setup = inspected[pluginId];
    if (setup == null) throw StateError('Plugin "$pluginId" inspection returned no result.');
    _applyInspectedSetup(pluginId: pluginId, setup: setup);
    if (setup is PluginSetupReady && _eligiblePluginIds.contains(pluginId)) {
      final started = await _lifecycleRepository.start(pluginId: pluginId);
      _handleRuntimeCommandResult(pluginId: pluginId, result: started);
      // A harness that was already running signed in again.
      if (signedIn && started is PluginRuntimeCommandCurrent) {
        return (setup: setup, restartDeferred: !await _restartAfterSignInAgain(pluginId: pluginId));
      }
    }
    return (setup: setup, restartDeferred: false);
  }

  /// Whether the harness now uses the new login. The login is stored either
  /// way, so a refused or failed restart leaves the sign-in done: the harness
  /// uses the login from its next start.
  Future<bool> _restartAfterSignInAgain({required String pluginId}) async {
    switch (await _lifecycleRepository.restartAfterSignInAgain(pluginId: pluginId)) {
      case PluginRuntimeCommandApplied():
        Log.i('Plugin "$pluginId" restarted to use the computer\'s new login');
        return true;
      case PluginRuntimeCommandCurrent():
        return true;
      case PluginRuntimeCommandConflict(:final reasons):
        Log.i('Plugin "$pluginId" uses the computer\'s new login from its next start; restart refused: $reasons');
        return false;
      case PluginRuntimeCommandFailed(:final message):
        Log.w('Plugin "$pluginId" restart after signing in again failed: $message');
        return false;
    }
  }

  Future<void> _executeInstall({
    required String pluginId,
    required _ActiveRuntimeProvisionCommand command,
  }) async {
    try {
      RuntimeProvisionProgress? terminal;
      // Stop at the terminal event instead of draining the stream: the install
      // service still sweeps superseded versions after yielding ProvisionReady,
      // and the phone should not wait on that housekeeping.
      await for (final event in _lifecycleRepository.installRuntime(
        pluginId: pluginId,
        isUpgrade: command.installCompletion == InstallCompletion.reinspectOnly,
      )) {
        switch (event) {
          case ProvisionDownloading():
            _emitInstallProgress(
              command: command,
              pluginId: pluginId,
              phase: PluginInstallPhase.downloading,
              download: event,
              message: null,
            );
          case ProvisionVerifying():
            _emitInstallProgress(
              command: command,
              pluginId: pluginId,
              phase: PluginInstallPhase.verifying,
              download: null,
              message: null,
            );
          case ProvisionExtracting():
            _emitInstallProgress(
              command: command,
              pluginId: pluginId,
              phase: PluginInstallPhase.extracting,
              download: null,
              message: null,
            );
          case ProvisionResolving() || ProvisionNotice():
            break;
          case ProvisionReady() || ProvisionFailed():
            terminal = event;
        }
        // The install service still sweeps superseded versions after yielding
        // its terminal event; the phone must not wait on that housekeeping.
        if (terminal != null) break;
      }
      switch (terminal) {
        case ProvisionReady():
          _emitInstallProgress(
            command: command,
            pluginId: pluginId,
            phase: PluginInstallPhase.finalizing,
            download: null,
            message: null,
          );
          // Read now, not at admission: an explicit Install may have joined a
          // startup upgrade while it was downloading.
          switch (command.installCompletion) {
            case InstallCompletion.enableAndStart:
              await _enable(pluginId: pluginId, command: command);
            case InstallCompletion.reinspectOnly:
              // A startup upgrade nobody asked for must not spawn a process.
              // Re-inspection is what flips a runtime-missing harness to ready
              // and routable; a running harness keeps its current generation.
              final setup = await _inspectForCommand(pluginId: pluginId, command: command);
              // An explicit Install can still join during that inspection — it
              // owns the same slot until this command releases it — so honour a
              // promotion that arrived too late for the branch above.
              if (command.installCompletion == InstallCompletion.enableAndStart && setup is PluginSetupReady) {
                _handleRuntimeCommandResult(
                  pluginId: pluginId,
                  result: await _lifecycleRepository.start(pluginId: pluginId),
                );
              }
          }
          // Authentication is a separate setup step, not an installation
          // failure. Keep the login-required card blocked without telling the
          // client to reinstall a runtime that was successfully provisioned.
          final installed = _hasWorkingRuntime(setup: _setupOf(pluginId: pluginId));
          _emitInstallProgress(
            command: command,
            pluginId: pluginId,
            phase: installed ? PluginInstallPhase.completed : PluginInstallPhase.failed,
            download: null,
            message: installed ? null : "The runtime installed, but the harness still needs setup. Check its status.",
          );
        case ProvisionVendorUpdateFailed(:final message):
          Log.w('Plugin "$pluginId" update failed: $message');
          _vendorUpdateFailures[pluginId] = message;
          _emitInstallProgress(
            command: command,
            pluginId: pluginId,
            phase: PluginInstallPhase.failed,
            download: null,
            message: message,
          );
        case ProvisionFailed():
          // Descriptor failure text is not a trusted wire payload; the phone
          // gets a fixed message and the detail stays in the bridge log.
          Log.w('Plugin "$pluginId" managed runtime install failed: ${terminal.message}');
          _emitInstallProgress(
            command: command,
            pluginId: pluginId,
            phase: PluginInstallPhase.failed,
            download: null,
            message: "The runtime could not be installed. Check the bridge logs for details.",
          );
        case null ||
            ProvisionResolving() ||
            ProvisionDownloading() ||
            ProvisionExtracting() ||
            ProvisionVerifying() ||
            ProvisionNotice():
          _emitInstallProgress(
            command: command,
            pluginId: pluginId,
            phase: PluginInstallPhase.failed,
            download: null,
            message: "The install ended without a result.",
          );
      }
    } on PluginStartAbortedException {
      // Shutdown aborted the install; the next attempt redoes it cleanly.
      _emitInstallProgress(
        command: command,
        pluginId: pluginId,
        phase: PluginInstallPhase.failed,
        download: null,
        message: "The install was interrupted by a bridge shutdown.",
      );
    } on Object catch (error, stackTrace) {
      // The wire message stays generic; the local log keeps the diagnostic
      // detail (post-install enable/start errors may contain paths).
      Log.w('Plugin "$pluginId" managed runtime install failed', error, stackTrace);
      _emitInstallProgress(
        command: command,
        pluginId: pluginId,
        phase: PluginInstallPhase.failed,
        download: null,
        message: "The runtime installed state could not be completed. Check the bridge logs.",
      );
    } finally {
      try {
        if (identical(_activePluginCommands[pluginId], command)) {
          _activePluginCommands.remove(pluginId);
        }
        _publishManagementIfChanged();
      } finally {
        command.settled.complete();
      }
    }
  }

  static const Duration _installPercentMinInterval = Duration(milliseconds: 250);

  void _emitInstallProgress({
    required _ActiveRuntimeProvisionCommand command,
    required String pluginId,
    required PluginInstallPhase phase,
    required ProvisionDownloading? download,
    required String? message,
  }) {
    if (_installProgressController.isClosed) return;
    // Producer-side coalescing: repeated downloading-percent updates are
    // rate-limited; phase changes and terminal events always emit.
    if (phase == PluginInstallPhase.downloading) {
      final now = DateTime.now();
      final last = _lastInstallDownloadEmit[pluginId];
      if (last != null && now.difference(last) < _installPercentMinInterval) return;
      _lastInstallDownloadEmit[pluginId] = now;
    } else {
      _lastInstallDownloadEmit.remove(pluginId);
    }
    final percent = switch (download) {
      ProvisionDownloading(:final receivedBytes, totalBytes: final totalBytes?) when totalBytes > 0 =>
        (receivedBytes * 100 ~/ totalBytes).clamp(0, 100),
      _ => null,
    };
    _recordSnapshotInstallProgress(
      command: command,
      progress: switch (phase) {
        PluginInstallPhase.downloading => PluginInstallProgress.downloading(
          percent: percent,
          receivedBytes: download?.receivedBytes,
          totalBytes: download?.totalBytes,
        ),
        PluginInstallPhase.verifying => const PluginInstallProgress.verifying(),
        PluginInstallPhase.extracting => const PluginInstallProgress.extracting(),
        PluginInstallPhase.finalizing => const PluginInstallProgress.finalizing(),
        // The command's removal ends the snapshot's install.
        PluginInstallPhase.completed || PluginInstallPhase.failed || PluginInstallPhase.unknown => null,
      },
    );
    if (!command.announced) return;
    _installProgressController.add((
      pluginId: pluginId,
      phase: phase,
      percent: percent,
      receivedBytes: download?.receivedBytes,
      totalBytes: download?.totalBytes,
      message: message,
    ));
  }

  /// Keeps [progress] on [command] for the management snapshot, republishing
  /// it only when the phase changes so a long download doesn't refetch the
  /// snapshot per chunk. Served snapshots still read the latest bytes; see
  /// [_buildManagementResponse].
  void _recordSnapshotInstallProgress({
    required _ActiveRuntimeProvisionCommand command,
    required PluginInstallProgress? progress,
  }) {
    if (progress == null) return;
    final stillDownloading =
        progress is PluginInstallProgressDownloading && command.progress is PluginInstallProgressDownloading;
    command.progress = progress;
    if (!stillDownloading) _publishManagementIfChanged();
  }

  Future<PluginManagementResponse> updateIdleTimeout({required PluginIdleTimeoutUpdateRequest request}) {
    _requireAcceptingRequests();
    if (_lastPublishedManagementSnapshot == null) {
      throw StateError("Plugin management snapshot is not ready.");
    }
    switch (request) {
      case PluginIdleTimeoutApplyAllRequest():
        break;
      case PluginIdleTimeoutSetOverrideRequest(:final pluginId) ||
          PluginIdleTimeoutClearOverrideRequest(:final pluginId):
        if (!_knownPluginIds.contains(pluginId)) {
          throw PluginManagementPluginNotFoundException(pluginId: pluginId);
        }
    }
    _requireBridgeId();
    switch (request) {
      case PluginIdleTimeoutApplyAllRequest():
        break;
      case PluginIdleTimeoutSetOverrideRequest(:final pluginId) ||
          PluginIdleTimeoutClearOverrideRequest(:final pluginId):
        _requireManagementCapability(
          pluginId: pluginId,
          capability: PluginControlCapability.idleTimeout,
        );
    }
    return _settingsMutationLock.use(
      operation: () async {
        _requireBridgeId();
        await _bridgeSettingsRepository.mutateSettings(
          mutation: ({required current}) {
            final plugins = switch (request) {
              PluginIdleTimeoutApplyAllRequest(:final idleTimeoutMins) => current.plugins.withDefaultIdleTimeout(
                idleTimeoutMins: idleTimeoutMins,
                clearOverridePluginIds: _pluginIdsSupporting(capability: PluginControlCapability.idleTimeout),
              ),
              PluginIdleTimeoutSetOverrideRequest(:final pluginId, :final idleTimeoutMins) =>
                current.plugins.withPluginIdleTimeout(pluginId: pluginId, idleTimeoutMins: idleTimeoutMins),
              PluginIdleTimeoutClearOverrideRequest(:final pluginId) => current.plugins.withPluginIdleTimeout(
                pluginId: pluginId,
                idleTimeoutMins: null,
              ),
            };
            _requireBridgeId();
            return current.copyWith(plugins: plugins);
          },
        );
        _syncIdleTimers(_lifecycleRepository.snapshot);
        _publishManagementIfChanged();
        return _managementSnapshotAfterMutation;
      },
    );
  }

  Future<void> _executeCommand({
    required String pluginId,
    required _ActiveResponseCommand command,
  }) async {
    Object? failure;
    StackTrace? failureStackTrace;
    try {
      switch (command.request) {
        case PluginLifecycleEnableRequest():
          await _enable(pluginId: pluginId, command: command);
        case PluginLifecycleDisableRequest(:final mode):
          await _disable(pluginId: pluginId, mode: mode);
        case PluginLifecycleRestartRequest(:final mode):
          await _restart(pluginId: pluginId, mode: mode, command: command);
        case PluginLifecycleRefreshRequest():
          await _refresh(pluginId: pluginId, command: command);
        case PluginLifecycleInstallRequest():
          throw StateError("install commands are dispatched through _executeInstall");
      }
    } on Object catch (error, stackTrace) {
      failure = error;
      failureStackTrace = stackTrace;
    }

    try {
      if (identical(_activePluginCommands[pluginId], command)) {
        _activePluginCommands.remove(pluginId);
      }
      _publishManagementIfChanged();
      if (failure == null) {
        try {
          command.completer.complete(_managementSnapshotAfterMutation);
        } on Object catch (error, stackTrace) {
          command.completer.completeError(error, stackTrace);
        }
      } else {
        command.completer.completeError(failure, failureStackTrace);
      }
    } on Object catch (error, stackTrace) {
      if (!command.completer.isCompleted) command.completer.completeError(error, stackTrace);
    } finally {
      command.settled.complete();
    }
  }

  String _requireBridgeId() {
    final bridgeId = _bridgeIdProvider.bridgeId;
    if (bridgeId == null) throw StateError("Bridge identity is not registered.");
    return bridgeId;
  }

  Future<void> _enable({required String pluginId, required _ActivePluginCommand command}) async {
    if (!_eligiblePluginIds.contains(pluginId)) {
      await _persistPluginDisabled(pluginId: pluginId, disabled: false);
      _setEligibility(pluginId: pluginId, eligible: true);
    }
    if (!_isPublishedReady(pluginId: pluginId)) _deferredReadyPluginIds.add(pluginId);
    final setup = await _inspectForCommand(pluginId: pluginId, command: command);
    if (setup is! PluginSetupReady) {
      _deferredReadyPluginIds.remove(pluginId);
      return;
    }
    _handleRuntimeCommandResult(
      pluginId: pluginId,
      result: await _lifecycleRepository.start(pluginId: pluginId),
    );
    _publishDeferredReadyPlugin(pluginId: pluginId);
  }

  Future<void> _disable({required String pluginId, required PluginStopMode mode}) async {
    if (!_eligiblePluginIds.contains(pluginId)) return;
    final result = await _lifecycleRepository.prepareDisable(
      pluginId: pluginId,
      intent: _mapStopIntent(mode: mode),
    );
    switch (result) {
      case PluginRuntimeCommandConflict(:final reasons):
        throw PluginManagementConflictException(
          conflict: PluginLifecycleConflict(
            pluginId: pluginId,
            reasons: reasons.map(_mapConflictReason).toList(growable: false),
            current: _managementRowForPluginId(pluginId),
          ),
        );
      case PluginRuntimeCommandFailed(:final message):
        throw PluginManagementCommandFailedException(message: message);
      case PluginRuntimeCommandApplied() || PluginRuntimeCommandCurrent():
        break;
    }

    try {
      await _persistPluginDisabled(pluginId: pluginId, disabled: true);
    } on Object catch (error) {
      try {
        _lifecycleRepository.rollbackDisable(pluginId: pluginId);
      } on Object catch (rollbackError) {
        throw PluginManagementCommandFailedException(
          message: "Plugin disable persistence failed ($error) and runtime rollback failed ($rollbackError).",
        );
      }
      _applyRuntimeSnapshots(_lifecycleRepository.snapshot);
      throw PluginManagementCommandFailedException(message: "Plugin disable persistence failed: $error");
    }

    try {
      _lifecycleRepository.commitDisable(pluginId: pluginId);
    } on Object catch (error) {
      _setEligibility(pluginId: pluginId, eligible: false);
      throw PluginManagementCommandFailedException(message: "Plugin disable commit failed: $error");
    }
    _setEligibility(pluginId: pluginId, eligible: false);
  }

  Future<void> _restart({
    required String pluginId,
    required PluginStopMode mode,
    required _ActivePluginCommand command,
  }) async {
    if (!_eligiblePluginIds.contains(pluginId)) {
      throw PluginManagementConflictException(
        conflict: PluginLifecycleConflict(
          pluginId: pluginId,
          reasons: const [PluginLifecycleConflictReason.notEnabled],
          current: _managementRowForPluginId(pluginId),
        ),
      );
    }
    if (!_isPublishedReady(pluginId: pluginId)) _deferredReadyPluginIds.add(pluginId);
    final setup = await _inspectForCommand(pluginId: pluginId, command: command);
    if (setup is! PluginSetupReady) {
      _deferredReadyPluginIds.remove(pluginId);
      return;
    }
    _handleRuntimeCommandResult(
      pluginId: pluginId,
      result: await _lifecycleRepository.restart(
        pluginId: pluginId,
        intent: _mapStopIntent(mode: mode),
      ),
    );
    _publishDeferredReadyPlugin(pluginId: pluginId);
  }

  Future<void> _refresh({required String pluginId, required _ActivePluginCommand command}) async {
    await _inspectForCommand(pluginId: pluginId, command: command);
  }

  Future<PluginSetupStatus> _inspectForCommand({
    required String pluginId,
    required _ActivePluginCommand command,
  }) async {
    final inspected = await _lifecycleRepository.inspect(
      pluginIds: {pluginId},
      markUnselectedNotInspected: false,
    );
    if (!identical(_activePluginCommands[pluginId], command)) {
      throw const PluginManagementCommandFailedException(message: "plugin command was superseded");
    }
    final setup = inspected[pluginId];
    if (setup == null) {
      throw PluginManagementCommandFailedException(message: 'Plugin "$pluginId" inspection returned no result.');
    }
    _applyInspectedSetup(pluginId: pluginId, setup: setup);
    return setup;
  }

  void _applyInspectedSetup({required String pluginId, required PluginSetupStatus setup}) {
    _setupById = Map<String, PluginSetupStatus>.unmodifiable({..._setupById, pluginId: setup});
    if (_eligiblePluginIds.contains(pluginId) && setup is PluginSetupReady) {
      _startAllowedPluginIds.add(pluginId);
    } else {
      _startAllowedPluginIds.remove(pluginId);
    }
    _applyAccess();
    _applyRuntimeSnapshots(_lifecycleRepository.snapshot);
  }

  Future<void> _persistPluginDisabled({required String pluginId, required bool disabled}) {
    return _settingsMutationLock.use(
      operation: () async {
        await _bridgeSettingsRepository.mutateSettings(
          mutation: ({required current}) => current.plugins.isDisabled(pluginId: pluginId) == disabled
              ? current
              : current.copyWith(
                  plugins: current.plugins.withPluginDisabled(pluginId: pluginId, disabled: disabled),
                ),
        );
      },
    );
  }

  void _handleRuntimeCommandResult({
    required String pluginId,
    required PluginRuntimeCommandResult result,
  }) {
    switch (result) {
      case PluginRuntimeCommandApplied() || PluginRuntimeCommandCurrent():
        return;
      case PluginRuntimeCommandConflict(:final reasons):
        throw PluginManagementConflictException(
          conflict: PluginLifecycleConflict(
            pluginId: pluginId,
            reasons: reasons.map(_mapConflictReason).toList(growable: false),
            current: _managementRowForPluginId(pluginId),
          ),
        );
      case PluginRuntimeCommandFailed(:final message):
        throw PluginManagementCommandFailedException(message: message);
    }
  }

  PluginStopIntent _mapStopIntent({required PluginStopMode mode}) => switch (mode) {
    PluginStopMode.safe => PluginStopIntent.safe,
    PluginStopMode.force => PluginStopIntent.force,
  };

  void _setEligibility({required String pluginId, required bool eligible}) {
    final eligibleIds = _eligiblePluginIds.toSet();
    if (eligible) {
      eligibleIds.add(pluginId);
    } else {
      eligibleIds.remove(pluginId);
      _startAllowedPluginIds.remove(pluginId);
    }
    _eligiblePluginIds = List<String>.unmodifiable([
      for (final plugin in _registeredPlugins)
        if (eligibleIds.contains(plugin.id)) plugin.id,
    ]);
    _rebuildMetadata();
    _applyAccess();
    _applyRuntimeSnapshots(_lifecycleRepository.snapshot);
  }

  void _applyAccess() {
    _lifecycleRepository.applyAccess(
      eligiblePluginIds: _eligiblePluginIds.toSet(),
      startAllowedPluginIds: _startAllowedPluginIds,
    );
  }

  PluginLifecycleConflictReason _mapConflictReason(PluginRuntimeConflictReason reason) => switch (reason) {
    PluginRuntimeConflictReason.inFlight => PluginLifecycleConflictReason.inFlight,
    PluginRuntimeConflictReason.busy => PluginLifecycleConflictReason.busy,
    PluginRuntimeConflictReason.workStateUnknown => PluginLifecycleConflictReason.workStateUnknown,
    PluginRuntimeConflictReason.transitioning => PluginLifecycleConflictReason.transitioning,
    PluginRuntimeConflictReason.notEligible => PluginLifecycleConflictReason.notEnabled,
  };

  void _applyRuntimeSnapshots(List<PluginRuntimeSnapshot> snapshots) {
    _setupById = Map<String, PluginSetupStatus>.unmodifiable({
      ..._setupById,
      for (final snapshot in snapshots) snapshot.pluginId: snapshot.setup,
    });
    _startAllowedPluginIds = {
      for (final snapshot in snapshots)
        if (snapshot.accessGate != PluginRuntimeAccessGate.disabled && snapshot.startAllowed) snapshot.pluginId,
    };
    for (final snapshot in snapshots) {
      final current = _metadataById[snapshot.pluginId];
      if (current == null) continue;
      final failureBlock = _failureBlockOf(snapshot);
      final state = failureBlock != null
          ? PluginLifecycleState.unavailable
          : _lifecycleState(
              runtimeState: snapshot.state,
              unavailableState: PluginLifecycleState.unavailable,
            );
      _metadataById[snapshot.pluginId] = current.copyWith(
        state: state,
        actionHint: _metadataActionHint(snapshot: snapshot, state: state),
        failureBlock: failureBlock,
        failureReason: _failureReason(snapshot: snapshot),
      );
    }
    if (!_metadataSubject.isClosed) _metadataSubject.add(_orderedMetadata());
    _publishReadyPluginIds(snapshots);
    _publishStoppedPluginIds(snapshots);
    _syncIdleTimers(snapshots);
    _publishManagementIfChanged();
  }

  void _rebuildMetadata() {
    final snapshots = {for (final snapshot in _lifecycleRepository.snapshot) snapshot.pluginId: snapshot};
    _metadataById = <String, PluginMetadata>{
      for (final plugin in _registeredPlugins)
        if (_eligiblePluginIds.contains(plugin.id))
          plugin.id: () {
            final snapshot = snapshots[plugin.id];
            final runtimeState = snapshot?.state;
            final failureBlock = snapshot == null ? null : _failureBlockOf(snapshot);
            final state = failureBlock != null
                ? PluginLifecycleState.unavailable
                : _lifecycleState(
                    runtimeState: runtimeState,
                    unavailableState: _setupById[plugin.id] is PluginSetupReady
                        ? PluginLifecycleState.ready
                        : PluginLifecycleState.unavailable,
                  );
            return PluginMetadata(
              id: plugin.id,
              displayName: plugin.displayName,
              isDefault: false,
              state: state,
              actionHint: _metadataActionHint(snapshot: snapshot, state: state),
              failureBlock: failureBlock,
              supportsPromptAttachments: plugin.supportsPromptAttachments,
              mcpScopes: {for (final scope in plugin.mcpScopes) _mapMcpScope(scope: scope)},
              failureReason: _failureReason(snapshot: snapshot),
              namesCommandInvocations: plugin.namesCommandInvocations,
              supportsSideQuestions: plugin.supportsSideQuestions,
              reportsWeeklyAllowance: plugin.reportsWeeklyAllowance,
              supportsCompactionOnRequest: plugin.supportsCompactionOnRequest,
              busyPromptHandling: plugin.busyPromptHandling.toShared(),
              sessionBranching: {for (final operation in plugin.sessionBranching) operation.toShared()},
            );
          }(),
    };
  }

  List<PluginMetadata> _orderedMetadata() {
    final defaultPluginId = _selectableDefaultPluginId();
    // _rebuildMetadata keys this map by the eligible IDs in registration order,
    // so its values are already the eligible metadata in presentation order.
    return List<PluginMetadata>.unmodifiable([
      for (final metadata in _metadataById.values) metadata.copyWith(isDefault: metadata.id == defaultPluginId),
    ]);
  }

  String? _selectableDefaultPluginId() {
    final selectableIds = {
      for (final snapshot in _lifecycleRepository.snapshot)
        // The default doesn't move to another harness while it is being checked.
        if (_isSelectable(snapshot) || _isBeingChecked(snapshot)) snapshot.pluginId,
    };
    return _defaultPluginIdFrom(candidateIds: selectableIds);
  }

  String? _defaultPluginIdFrom({required Set<String> candidateIds}) {
    if (candidateIds.contains(_preferredDefaultPluginId)) return _preferredDefaultPluginId;
    for (final pluginId in _eligiblePluginIds) {
      if (candidateIds.contains(pluginId)) return pluginId;
    }
    return null;
  }

  PluginLifecycleState _lifecycleState({
    required PluginRuntimeState? runtimeState,
    required PluginLifecycleState unavailableState,
  }) => switch (runtimeState) {
    // A stopping runtime (idle suspension, restart, disable drain) is a
    // deliberate transition like starting, not an impairment.
    PluginRuntimeDormant() ||
    PluginRuntimeActive() ||
    PluginRuntimeStarting() ||
    PluginRuntimeStopping() => PluginLifecycleState.ready,
    PluginRuntimeDegraded() => PluginLifecycleState.degraded,
    PluginRuntimeFailed() => PluginLifecycleState.failed,
    PluginRuntimeDisabled() || PluginRuntimeBlocked() || null => unavailableState,
  };

  /// Its first setup check since the start or since it was turned on runs.
  bool _isBeingChecked(PluginRuntimeSnapshot snapshot) =>
      snapshot.accessGate == PluginRuntimeAccessGate.enabled && snapshot.setup is PluginSetupNotInspected;

  bool _isEnabledFailure(PluginRuntimeSnapshot snapshot) =>
      snapshot.accessGate == PluginRuntimeAccessGate.enabled && snapshot.state is PluginRuntimeFailed;

  bool _isSelectable(PluginRuntimeSnapshot snapshot) {
    if (snapshot.accessGate != PluginRuntimeAccessGate.enabled) return false;
    return switch (snapshot.state) {
      PluginRuntimeDormant() || PluginRuntimeStarting() || PluginRuntimeActive() || PluginRuntimeDegraded() => true,
      PluginRuntimeDisabled() || PluginRuntimeBlocked() || PluginRuntimeStopping() || PluginRuntimeFailed() => false,
    };
  }

  /// What holds an enabled harness back after an operation it ran failed
  /// authentication, from the shutdown that failure starts until an
  /// inspection finds setup no longer blocked. A harness blocked by inspection
  /// alone, such as one never installed or logged in, has none.
  static PluginFailureBlock? _failureBlockOf(PluginRuntimeSnapshot snapshot) {
    final heldBack = switch (snapshot.state) {
      PluginRuntimeBlocked() => true,
      // The shutdown after the refusal; a restart's shutdown may start again.
      PluginRuntimeStopping() => !snapshot.startAllowed,
      PluginRuntimeDormant() ||
      PluginRuntimeStarting() ||
      PluginRuntimeActive() ||
      PluginRuntimeDegraded() ||
      PluginRuntimeDisabled() ||
      PluginRuntimeFailed() => false,
    };
    if (snapshot.accessGate != PluginRuntimeAccessGate.enabled ||
        !heldBack ||
        snapshot.setupSource != PluginSetupSource.authenticationFailure) {
      return null;
    }
    return switch (snapshot.setup) {
      PluginSetupAuthenticationRequired() => PluginFailureBlock.authenticationRequired,
      PluginSetupUnavailable() => PluginFailureBlock.unavailable,
      PluginSetupNotInspected() ||
      PluginSetupReady() ||
      PluginSetupRuntimeMissing() ||
      PluginSetupRuntimeOutdated() ||
      PluginSetupManagedInstallBlockedUnknown() ||
      PluginSetupUnknown() => null,
    };
  }

  /// The runtime is installed and runs; signing in is a separate setup step.
  static bool _hasWorkingRuntime({required PluginSetupStatus setup}) =>
      setup is PluginSetupReady || setup is PluginSetupAuthenticationRequired;

  PluginSetupStatus _setupOf({required String pluginId}) {
    return _setupById[pluginId] ?? (throw StateError('Plugin "$pluginId" is not registered.'));
  }

  PluginSetupMetadata _mapSetupMetadata({
    required RegisteredPluginMetadata plugin,
    required PluginSetupStatus setup,
  }) {
    return PluginSetupMetadata(
      id: plugin.id,
      displayName: plugin.displayName,
      state: switch (setup) {
        PluginSetupNotInspected() => PluginSetupState.notInspected,
        PluginSetupReady() => PluginSetupState.ready,
        PluginSetupRuntimeMissing() => PluginSetupState.runtimeMissing,
        PluginSetupRuntimeOutdated() => PluginSetupState.runtimeOutdated,
        PluginSetupManagedInstallBlockedUnknown() => PluginSetupState.unknown,
        PluginSetupAuthenticationRequired() => PluginSetupState.authenticationRequired,
        PluginSetupUnavailable() => PluginSetupState.unavailable,
        PluginSetupUnknown() => PluginSetupState.unknown,
      },
      runtimeVersion: setup.runtimeVersion,
      newerRuntimeVersion: setup.newerRuntimeVersion,
      actionHint: setup.actionHint,
    );
  }

  PluginManagementMetadata _managementRow({required RegisteredPluginMetadata plugin}) {
    final snapshot = _lifecycleRepository.snapshot.singleWhere((entry) => entry.pluginId == plugin.id);
    final setup = _mapSetupMetadata(
      plugin: plugin,
      setup: _setupOf(pluginId: plugin.id),
    );
    final runtimeState = _mapRuntimeState(snapshot.state);
    // Only while the harness works and stays behind, so the text shows on its
    // page and never as the reason a chat is blocked.
    final updateFailure = runtimeState.isRoutable && setup.newerRuntimeVersion != null
        ? _vendorUpdateFailures[plugin.id]
        : null;
    final settings = _bridgeSettingsRepository.currentSettings;
    return PluginManagementMetadata(
      setup: setup,
      runtimeState: runtimeState,
      workState: _mapWorkState(snapshot.workState),
      authenticationState: _activePluginAuthentications.containsKey(plugin.id)
          ? PluginAuthenticationState.inProgress
          : PluginAuthenticationState.idle,
      installActivity: switch (_activePluginCommands[plugin.id]) {
        _ActiveRuntimeProvisionCommand(announced: true) => PluginInstallActivity.inProgress,
        _ActiveRuntimeProvisionCommand() || _ActiveResponseCommand() || null => PluginInstallActivity.idle,
      },
      installProgress: _installProgressOf(pluginId: plugin.id),
      idleTimeoutMins: _effectiveIdleTimeoutMins(plugin.id),
      hasIdleTimeoutOverride: settings.plugins.settingsByPluginId[plugin.id]?.idleTimeoutMins != null,
      managementCapabilities: {
        for (final capability in _managementCapabilitiesForPluginId(pluginId: plugin.id))
          if (_isManagementCapabilityAvailable(pluginId: plugin.id, capability: capability))
            _mapManagementCapability(capability: capability),
      },
      mcpScopes: {for (final scope in plugin.mcpScopes) _mapMcpScope(scope: scope)},
      // The user has nothing to do while the check runs.
      actionHint: _isBeingChecked(snapshot)
          ? null
          // A missing runtime without a hint needs only Sesori's own install,
          // which the bridge console says nothing about.
          : setup.state == PluginSetupState.runtimeMissing
          ? setup.actionHint
          : setup.actionHint ?? _managementActionHint(snapshot.state) ?? updateFailure,
      failureReason: _failureReason(snapshot: snapshot),
      accounts: _accountsByPluginId[plugin.id] ?? const [],
      computerAccountEmail: _computerAccountEmails[plugin.id],
      accountsSupport: plugin.accountDefaultName == null
          ? null
          : _isManagementCapabilityAvailable(pluginId: plugin.id, capability: PluginControlCapability.accounts)
          ? HarnessAccountsSupport.supported
          : HarnessAccountsSupport.unavailableOnThisPlatform,
      accountDefaultName: switch (plugin.accountDefaultName) {
        PluginAccountDefaultName.accountEmail => HarnessAccountDefaultName.accountEmail,
        PluginAccountDefaultName.numbered => HarnessAccountDefaultName.numbered,
        null => null,
      },
      accountRemovalNotice: switch (plugin.accountRemovalNotice) {
        PluginAccountRemovalNotice.claudeAiSignInStaysActive => HarnessAccountRemovalNotice.claudeAiSignInStaysActive,
        null => null,
      },
    );
  }

  PluginManagementCapability _mapManagementCapability({required PluginControlCapability capability}) =>
      switch (capability) {
        PluginControlCapability.lifecycle => PluginManagementCapability.lifecycle,
        PluginControlCapability.setupRefresh => PluginManagementCapability.setupRefresh,
        PluginControlCapability.idleTimeout => PluginManagementCapability.idleTimeout,
        PluginControlCapability.install => PluginManagementCapability.install,
        PluginControlCapability.authentication => PluginManagementCapability.authentication,
        PluginControlCapability.linkAuthentication => PluginManagementCapability.linkAuthentication,
        PluginControlCapability.accounts => PluginManagementCapability.accounts,
        PluginControlCapability.signInAgain => PluginManagementCapability.signInAgain,
      };

  McpScopeKind _mapMcpScope({required PluginMcpScopeKind scope}) => switch (scope) {
    PluginMcpScopeKind.harness => McpScopeKind.harness,
    PluginMcpScopeKind.project => McpScopeKind.project,
    PluginMcpScopeKind.session => McpScopeKind.session,
  };

  Set<String> _pluginIdsSupporting({required PluginControlCapability capability}) {
    return {
      for (final MapEntry(key: pluginId, value: capabilities) in _managementCapabilitiesById.entries)
        if (capabilities.contains(capability)) pluginId,
    };
  }

  Set<PluginControlCapability> _managementCapabilitiesForPluginId({required String pluginId}) {
    return _managementCapabilitiesById[pluginId] ?? (throw StateError('Plugin "$pluginId" is not registered.'));
  }

  void _requireManagementCapability({required String pluginId, required PluginControlCapability capability}) {
    if (_isManagementCapabilityAvailable(pluginId: pluginId, capability: capability)) return;
    throw PluginManagementConflictException(
      conflict: PluginLifecycleConflict(
        pluginId: pluginId,
        reasons: const [PluginLifecycleConflictReason.unsupported],
        current: _managementRowForPluginId(pluginId),
      ),
    );
  }

  bool _supportsManagementCapability({required String pluginId, required PluginControlCapability capability}) {
    return _managementCapabilitiesForPluginId(pluginId: pluginId).contains(capability);
  }

  bool _isManagementCapabilityAvailable({required String pluginId, required PluginControlCapability capability}) {
    if (!_supportsManagementCapability(pluginId: pluginId, capability: capability)) return false;
    if (capability != PluginControlCapability.install) return true;
    final setup = _setupOf(pluginId: pluginId);
    return setup is! PluginSetupRuntimeOutdated && setup is! PluginSetupManagedInstallBlockedUnknown;
  }

  bool _supportsIdleSuspension({required String pluginId}) {
    return _supportsManagementCapability(
          pluginId: pluginId,
          capability: PluginControlCapability.lifecycle,
        ) &&
        _supportsManagementCapability(
          pluginId: pluginId,
          capability: PluginControlCapability.idleTimeout,
        );
  }

  PluginManagementMetadata _managementRowForPluginId(String pluginId) {
    final plugin = _registeredPlugins.singleWhere((candidate) => candidate.id == pluginId);
    return _managementRow(plugin: plugin);
  }

  _PluginManagementSnapshot _buildManagementSnapshot({required String snapshotToken}) {
    final settings = _bridgeSettingsRepository.currentSettings;
    return _PluginManagementSnapshot(
      snapshotToken: snapshotToken,
      defaultPluginId: _selectableDefaultPluginId(),
      defaultIdleTimeoutMins: settings.plugins.defaults.idleTimeoutMins ?? defaultPluginIdleTimeoutMins,
      plugins: [for (final plugin in _registeredPlugins) _managementRow(plugin: plugin)],
    );
  }

  PluginInstallProgress? _installProgressOf({required String pluginId}) => switch (_activePluginCommands[pluginId]) {
    _ActiveRuntimeProvisionCommand(announced: true, :final progress) => progress,
    _ActiveRuntimeProvisionCommand() || _ActiveResponseCommand() || null => null,
  };

  void _publishManagementIfChanged() {
    if (_managementSnapshotTokenController.isClosed || !_hasCompleteManagementRuntimeSnapshot) return;
    final previous = _lastPublishedManagementSnapshot;
    if (previous == null) {
      _lastPublishedManagementSnapshot = _buildManagementSnapshot(snapshotToken: _newManagementSnapshotToken());
      return;
    }
    final next = _buildManagementSnapshot(snapshotToken: previous.snapshotToken);
    if (previous == next) return;
    final snapshotToken = _newManagementSnapshotToken();
    _lastPublishedManagementSnapshot = next.withSnapshotToken(snapshotToken: snapshotToken);
    _managementSnapshotTokenController.add(snapshotToken);
  }

  String _newManagementSnapshotToken() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256), growable: false);
    return base64Url.encode(bytes).replaceAll("=", "");
  }

  bool get _hasCompleteManagementRuntimeSnapshot {
    final runtimePluginIds = _lifecycleRepository.snapshot.map((snapshot) => snapshot.pluginId).toSet();
    return _registeredPlugins.every((plugin) => runtimePluginIds.contains(plugin.id));
  }

  shared.PluginRuntimeState _mapRuntimeState(PluginRuntimeState state) => switch (state) {
    PluginRuntimeDisabled() => shared.PluginRuntimeState.disabled,
    PluginRuntimeBlocked() => shared.PluginRuntimeState.blocked,
    PluginRuntimeDormant() => shared.PluginRuntimeState.dormant,
    PluginRuntimeStarting() => shared.PluginRuntimeState.starting,
    PluginRuntimeActive() => shared.PluginRuntimeState.active,
    PluginRuntimeDegraded() => shared.PluginRuntimeState.degraded,
    PluginRuntimeStopping() => shared.PluginRuntimeState.stopping,
    PluginRuntimeFailed() => shared.PluginRuntimeState.failed,
  };

  PluginManagementWorkState _mapWorkState(PluginWorkState state) => switch (state) {
    PluginWorkState.idle => PluginManagementWorkState.idle,
    PluginWorkState.busy => PluginManagementWorkState.busy,
    PluginWorkState.unknown => PluginManagementWorkState.unknown,
  };

  String? _managementActionHint(PluginRuntimeState state) => switch (state) {
    PluginRuntimeFailed() => "Check the bridge console and restart the bridge to retry this plugin.",
    PluginRuntimeDegraded(:final actionHint) =>
      actionHint ?? "Check the bridge console if this plugin needs attention.",
    PluginRuntimeBlocked() => "Check the bridge console to make this plugin available.",
    PluginRuntimeDisabled() ||
    PluginRuntimeDormant() ||
    PluginRuntimeStarting() ||
    PluginRuntimeActive() ||
    PluginRuntimeStopping() => null,
  };

  Future<void> dispose() => _disposeFuture ??= _dispose();

  Future<void> _dispose() async {
    _disposing = true;
    for (final entry in _idleTimers.values) {
      entry.timer.cancel();
    }
    _idleTimers.clear();
    (Object, StackTrace)? firstFailure;
    try {
      await Future.wait([for (final command in _activePluginCommands.values) command.settled.future]);
    } on Object catch (error, stackTrace) {
      firstFailure = (error, stackTrace);
    }
    try {
      await _runtimeSubscription.cancel();
    } on Object catch (error, stackTrace) {
      firstFailure ??= (error, stackTrace);
    }
    try {
      await _metadataSubject.close();
    } on Object catch (error, stackTrace) {
      firstFailure ??= (error, stackTrace);
    }
    try {
      await _readyPluginIdsSubject.close();
      await _stoppedPluginIdsController.close();
    } on Object catch (error, stackTrace) {
      firstFailure ??= (error, stackTrace);
    }
    try {
      await _managementSnapshotTokenController.close();
    } on Object catch (error, stackTrace) {
      firstFailure ??= (error, stackTrace);
    }
    try {
      await _installProgressController.close();
    } on Object catch (error, stackTrace) {
      firstFailure ??= (error, stackTrace);
    }
    for (final authentication in _activePluginAuthentications.values) {
      authentication.operation.abort();
    }
    try {
      await Future.wait([
        for (final authentication in _activePluginAuthentications.values) authentication.settled.future,
      ]);
    } on Object catch (error, stackTrace) {
      firstFailure ??= (error, stackTrace);
    }
    try {
      await _authenticationProgressController.close();
    } on Object catch (error, stackTrace) {
      firstFailure ??= (error, stackTrace);
    }
    if (firstFailure case (final error, final stackTrace)) Error.throwWithStackTrace(error, stackTrace);
  }

  List<String> _buildReadyPluginIds(List<PluginRuntimeSnapshot> snapshots) {
    final byId = <String, PluginRuntimeSnapshot>{
      for (final snapshot in snapshots) snapshot.pluginId: snapshot,
    };
    return List<String>.unmodifiable([
      for (final pluginId in _eligiblePluginIds)
        if (!_deferredReadyPluginIds.contains(pluginId))
          if (byId[pluginId] case final snapshot?)
            if (snapshot.accessGate == PluginRuntimeAccessGate.enabled &&
                snapshot.startAllowed &&
                snapshot.setup is PluginSetupReady)
              pluginId,
    ]);
  }

  void _publishReadyPluginIds(List<PluginRuntimeSnapshot> snapshots) {
    if (_readyPluginIdsSubject.isClosed) return;
    final next = _buildReadyPluginIds(snapshots);
    if (const ListEquality<String>().equals(_readyPluginIdsSubject.value, next)) return;
    _readyPluginIdsSubject.add(next);
  }

  void _publishStoppedPluginIds(List<PluginRuntimeSnapshot> snapshots) {
    final stopping = {
      for (final snapshot in snapshots)
        if (switch (snapshot.transition) {
          PluginRuntimeTransition.stopping || PluginRuntimeTransition.restarting => true,
          PluginRuntimeTransition.none || PluginRuntimeTransition.starting => false,
        })
          snapshot.pluginId,
    };
    final stopped = _stoppingPluginIds.difference(stopping);
    _stoppingPluginIds = stopping;
    if (_stoppedPluginIdsController.isClosed) return;
    stopped.forEach(_stoppedPluginIdsController.add);
  }

  bool _isPublishedReady({required String pluginId}) => _readyPluginIdsSubject.value.contains(pluginId);

  void _publishDeferredReadyPlugin({required String pluginId}) {
    if (!_deferredReadyPluginIds.remove(pluginId)) return;
    _publishReadyPluginIds(_lifecycleRepository.snapshot);
  }

  void _syncIdleTimers(List<PluginRuntimeSnapshot> snapshots) {
    if (_disposing) return;
    final currentIds = snapshots.map((snapshot) => snapshot.pluginId).toSet();
    _idleTimers.keys.where((pluginId) => !currentIds.contains(pluginId)).toList().forEach(_cancelIdleTimer);
    for (final snapshot in snapshots) {
      final timeoutMins = _suspensionIdleTimeoutMins(snapshot);
      if (!_supportsIdleSuspension(pluginId: snapshot.pluginId) || timeoutMins <= 0 || !_isIdleCandidate(snapshot)) {
        _cancelIdleTimer(snapshot.pluginId);
        continue;
      }
      final duration = Duration(minutes: timeoutMins);
      final existing = _idleTimers[snapshot.pluginId];
      if (existing != null && existing.duration == duration) continue;
      _cancelIdleTimer(snapshot.pluginId);
      late final Timer timer;
      timer = _idleTimerScheduler.schedule(
        duration: duration,
        onElapsed: () => unawaited(
          _stopAfterIdleWindow(
            pluginId: snapshot.pluginId,
            timer: timer,
          ),
        ),
      );
      _idleTimers[snapshot.pluginId] = (duration: duration, timer: timer);
    }
  }

  void _cancelIdleTimer(String pluginId) {
    _idleTimers.remove(pluginId)?.timer.cancel();
  }

  bool _isIdleCandidate(PluginRuntimeSnapshot snapshot) {
    return snapshot.accessGate == PluginRuntimeAccessGate.enabled &&
        snapshot.workState == PluginWorkState.idle &&
        snapshot.leaseCount == 0 &&
        snapshot.transition == PluginRuntimeTransition.none &&
        (snapshot.state is PluginRuntimeActive || snapshot.state is PluginRuntimeDegraded);
  }

  /// The user-facing configured idle timeout, as shown and edited by clients.
  ///
  /// Independent of residency: a resident plugin that keeps the `idleTimeout`
  /// capability (Claude) consumes this value through
  /// `PluginHost.pluginIdleTimeout` for its own internal reclamation, so the
  /// knob stays real even though whole-plugin suspension never runs.
  int _effectiveIdleTimeoutMins(String pluginId) {
    return _bridgeSettingsRepository.currentSettings.plugins.idleTimeoutMinsFor(pluginId: pluginId);
  }

  /// The timeout driving whole-plugin idle suspension; `0` disables it.
  ///
  /// Positive configured timeouts are capped at five minutes while a generation
  /// remains transient, then normal residency restores the configured value.
  /// Resident plugins are never suspended: they either attach to an external
  /// backend the bridge does not own (OpenCode attach mode) or own idle
  /// reclamation internally (Claude's per-session process reap).
  int _suspensionIdleTimeoutMins(PluginRuntimeSnapshot snapshot) {
    final residencyPolicy = _residencyPolicyById[snapshot.pluginId];
    if (residencyPolicy == null) throw StateError("Plugin lifecycle has not been registered.");
    if (residencyPolicy == PluginResidencyPolicy.resident) return 0;
    final configured = _effectiveIdleTimeoutMins(snapshot.pluginId);
    return configured > 0 && snapshot.generationResidency == PluginGenerationResidency.transient
        ? configured.clamp(1, 5)
        : configured;
  }

  Future<void> _stopAfterIdleWindow({
    required String pluginId,
    required Timer timer,
  }) async {
    if (_disposing || !identical(_idleTimers[pluginId]?.timer, timer)) return;
    _idleTimers.remove(pluginId);
    if (!_supportsIdleSuspension(pluginId: pluginId)) return;
    final snapshot = _lifecycleRepository.snapshot.where((entry) => entry.pluginId == pluginId).firstOrNull;
    final timeoutMins = snapshot == null ? 0 : _suspensionIdleTimeoutMins(snapshot);
    if (snapshot == null || timeoutMins <= 0 || !_isIdleCandidate(snapshot)) return;
    Log.d('Plugin "$pluginId" idle timeout elapsed (${timeoutMins}m); requesting safe suspension');
    try {
      final result = await _lifecycleRepository.stopSafely(pluginId: pluginId);
      switch (result) {
        case PluginRuntimeCommandApplied():
          break;
        case PluginRuntimeCommandCurrent():
          Log.d('Idle suspension for plugin "$pluginId" was already current');
        case PluginRuntimeCommandConflict(:final reasons):
          Log.d(
            'Idle suspension deferred for plugin "$pluginId" (${reasons.map((reason) => reason.name).join(", ")})',
          );
        case PluginRuntimeCommandFailed(:final message):
          Log.w('Idle suspension failed for plugin "$pluginId": $message');
      }
    } on Object catch (error, stackTrace) {
      Log.w('Idle suspension failed for plugin "$pluginId"', error, stackTrace);
    }
    _syncIdleTimers(_lifecycleRepository.snapshot);
  }

  /// The setup's hint for a harness held back after a refused request, the
  /// plugin's own hint while it is degraded, otherwise the generic hint for
  /// [state].
  String? _metadataActionHint({
    required PluginRuntimeSnapshot? snapshot,
    required PluginLifecycleState state,
  }) {
    // A harness held back after a refused request says what to fix, such as
    // the credentials of the gateway it runs through.
    if (snapshot != null && _failureBlockOf(snapshot) != null) {
      if (snapshot.setup.actionHint case final actionHint?) return actionHint;
    }
    if (snapshot != null && _isBeingChecked(snapshot)) return "Sesori is still checking this harness.";
    if (snapshot?.state case PluginRuntimeDegraded(:final actionHint?)) return actionHint;
    return _actionHint(state);
  }

  /// Why a failed harness could not start, when its plugin explained it.
  static String? _failureReason({required PluginRuntimeSnapshot? snapshot}) => switch (snapshot?.state) {
    PluginRuntimeFailed(:final userFacingReason) => userFacingReason,
    null ||
    PluginRuntimeDisabled() ||
    PluginRuntimeBlocked() ||
    PluginRuntimeDormant() ||
    PluginRuntimeStarting() ||
    PluginRuntimeActive() ||
    PluginRuntimeDegraded() ||
    PluginRuntimeStopping() => null,
  };

  static String? _actionHint(PluginLifecycleState state) => switch (state) {
    PluginLifecycleState.unavailable => "Check the bridge console to make this plugin available.",
    PluginLifecycleState.degraded => "Check the bridge console if this plugin needs attention.",
    PluginLifecycleState.failed => "Check the bridge console and restart the bridge to retry this plugin.",
    PluginLifecycleState.ready => null,
  };
}

@immutable
final class const _PluginManagementSnapshot({
  required final String snapshotToken,
  required final String? defaultPluginId,
  required final int defaultIdleTimeoutMins,
  required final List<PluginManagementMetadata> plugins,
}) {
  static const _pluginsEquality = ListEquality<PluginManagementMetadata>();

  _PluginManagementSnapshot withSnapshotToken({required String snapshotToken}) {
    return _PluginManagementSnapshot(
      snapshotToken: snapshotToken,
      defaultPluginId: defaultPluginId,
      defaultIdleTimeoutMins: defaultIdleTimeoutMins,
      plugins: plugins,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is _PluginManagementSnapshot &&
            snapshotToken == other.snapshotToken &&
            defaultPluginId == other.defaultPluginId &&
            defaultIdleTimeoutMins == other.defaultIdleTimeoutMins &&
            _pluginsEquality.equals(plugins, other.plugins);
  }

  @override
  int get hashCode {
    return Object.hash(
      snapshotToken,
      defaultPluginId,
      defaultIdleTimeoutMins,
      _pluginsEquality.hash(plugins),
    );
  }
}

class const PluginManagementConflictException({required final PluginLifecycleConflict conflict}) implements Exception;

enum PluginAuthenticationContinuationConflictReason() {
  noActive,
  wrongKind,
  alreadySubmitted,
}

class const PluginAuthenticationContinuationConflictException({
  required final PluginAuthenticationContinuationConflictReason reason,
  required final PluginAuthenticationConflict conflict,
}) implements Exception;

class const PluginAuthenticationChallengeUnavailableException() implements Exception;

class const PluginManagementCommandFailedException({required final String message}) implements Exception {
  @override
  String toString() => message;
}

class const PluginManagementMutationOutcomeUncertainException() implements Exception;

/// What a finished install does with the plugin it just provisioned.
enum InstallCompletion() {
  /// An explicit Install: the user asked for this harness, so enable it,
  /// re-inspect, and start it.
  enableAndStart,

  /// A startup upgrade: re-inspect so a harness blocked on an old runtime
  /// becomes routable, but never spawn a process nobody asked for.
  reinspectOnly,
}

sealed class _ActivePluginCommand({required final PluginLifecycleCommandRequest request}) {
  final Completer<void> settled = Completer<void>();
}

final class _ActiveResponseCommand({required super.request}) extends _ActivePluginCommand {
  final Completer<PluginManagementResponse> completer = Completer<PluginManagementResponse>();
}

final class _ActiveRuntimeProvisionCommand({
  required super.request,

  /// Read at the terminal event so an explicit Install that joins a running
  /// startup upgrade can still promote it to enable-and-start behavior.
  required var InstallCompletion installCompletion,

  /// Whether the harness already had a working runtime when the install was
  /// admitted.
  required final bool startedOnWorkingRuntime,
}) extends _ActivePluginCommand {
  /// Whether clients see this install, through progress events and the
  /// management row. A background update of a harness that already works stays
  /// silent, so it keeps reading as installed while its replacement downloads;
  /// an explicit Install that joins it announces it from then on.
  bool get announced => installCompletion == InstallCompletion.enableAndStart || !startedOnWorkingRuntime;

  /// The latest progress the management snapshot shows; see
  /// [PluginLifecycleService._recordSnapshotInstallProgress].
  PluginInstallProgress? progress;
}

class _ActivePluginAuthentication({
  required final PluginRuntimeAuthenticationOperation operation,
  required final PluginSignInTarget target,
  required final bool acceptsBrowserReturn,
}) {
  /// Set while a sign-in with a code takes this attempt's place, so it reports no outcome of its own.
  bool replaced = false;
  final Completer<PluginAuthenticationChallengeResponse> challenge = Completer<PluginAuthenticationChallengeResponse>();
  final Completer<void> settled = Completer<void>();
}
