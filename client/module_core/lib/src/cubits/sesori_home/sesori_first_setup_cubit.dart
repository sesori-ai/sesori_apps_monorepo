import "dart:async";

import "package:bloc/bloc.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../platform/lifecycle_source.dart";
import "../../repositories/models/plugin_management_result.dart";
import "../../services/models/plugin_install_state.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/plugin_management_service.dart";
import "../../services/sesori_profile_service.dart";
import "sesori_first_setup_state.dart";

/// Installs a tool from Sesori's first run and follows it until it is signed
/// in and ready.
///
/// Every step comes from what the computer reports, so an install shows again
/// after the page or the app was closed, and on another device. It installs
/// through [PluginManagementService], as harness settings do.
class SesoriFirstSetupCubit({
  required final PluginManagementService _managementService,
  required final SesoriProfileService _profileService,
  required final LifecycleSource _lifecycleSource,
}) extends Cubit<SesoriFirstSetupState> {
  /// How often a tool the user may be installing by hand is looked for.
  static const checkInterval = Duration(seconds: 4);

  final CompositeSubscription _subscriptions = CompositeSubscription();
  SesoriComputerNotSetUp? _computer;

  /// The computer the open page is for. It outlives a lost connection, so the
  /// page is still there once the same computer is back.
  String? _bridgeId;
  Timer? _checks;
  bool _checking = false;

  /// The user asked to install the open tool, and the request was not sent yet.
  bool _wantsInstall = false;

  /// The user can install or update the open tool with a command, if the
  /// computer can't.
  bool _installsByHand = false;

  /// Why the computer did not take the last request to install the open tool.
  SesoriInstallProblem? _refusal;

  /// The open tool's install ended, and the computer's next answer says how
  /// the tool is now.
  bool _settling = false;

  /// The computer is starting the open tool.
  bool _starting = false;

  /// The computer was asked to start the open tool, and still can't.
  bool _startTried = false;

  /// The open page came up by itself for a tool being set up elsewhere, such
  /// as on the computer, so it goes on to the next tool picked there.
  bool _follows = false;

  this : super(const SesoriFirstSetupState.closed()) {
    _subscriptions
      ..add(_profileService.computer.listen(_onComputer))
      ..add(
        _managementService.snapshots.listen((_) {
          _settling = false;
          _update();
        }),
      )
      ..add(_managementService.installStates.pairwise().listen((pair) => _onInstalls(was: pair.first, now: pair.last)))
      ..add(_managementService.authenticationChallenges.listen((_) => _update()))
      ..add(_lifecycleSource.lifecycleStateStream.listen((_) => _update()));
  }

  /// Opens the pick between the suggested tools.
  void choose() => _open(page: const SesoriFirstSetupState.choosing(installable: {}));

  /// Sets [pluginId] up, installing it if it is missing. Returns false, and
  /// opens nothing, when only the tool's settings can help. [installsByHand]
  /// says the page has a command that installs or updates the tool.
  bool open({required String pluginId, required bool installsByHand}) {
    if (_stepOf(pluginId: pluginId, installsByHand: installsByHand) is SesoriFirstSetupNeedsSettings) return false;
    _open(
      page: SesoriFirstSetupState.tool(pluginId: pluginId, step: const SesoriFirstSetupStep.checking()),
      install: true,
      installsByHand: installsByHand,
    );
    return true;
  }

  /// Installs the open tool again after a failure.
  void retryInstall() {
    if (state is! SesoriFirstSetupTool) return;
    _refusal = null;
    _wantsInstall = true;
    _update();
  }

  /// Has the computer turn the open tool on, look at it again and start it.
  Future<void> start() async {
    final current = state;
    if (current is! SesoriFirstSetupTool || _starting) return;
    _starting = true;
    _update();
    await _managementService.command(
      pluginId: current.pluginId,
      request: const PluginLifecycleCommandRequest.enable(),
      computer: _managementService.computer,
    );
    await _profileService.refresh();
    if (isClosed) return;
    if (state case SesoriFirstSetupTool(:final pluginId) when pluginId == current.pluginId) {
      _starting = false;
      _startTried = true;
      _update();
    }
  }

  /// Has the computer look at the open tool again, such as after its sign-in,
  /// and returns once its answer shows.
  Future<void> recheck() async {
    await _check();
    await _profileService.refresh();
  }

  /// Back to the first run.
  void leave() => _open(page: const SesoriFirstSetupState.closed());

  void _open({
    required SesoriFirstSetupState page,
    bool install = false,
    bool installsByHand = false,
    bool follows = false,
  }) {
    _refusal = null;
    _settling = false;
    _starting = false;
    _startTried = false;
    _wantsInstall = install;
    _installsByHand = installsByHand;
    _follows = follows;
    emit(page);
    _update();
  }

  void _onComputer(SesoriComputerState computer) {
    _computer = switch (computer) {
      SesoriComputerNotSetUp() => computer,
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerReady() => null,
    };
    // The page stays as it was while the first run gives way to the chat, and
    // starts over when a first run comes next.
    if (computer is SesoriComputerReady) _bridgeId = null;
    final next = _computer;
    if (next != null && next.bridgeId != _bridgeId) {
      _bridgeId = next.bridgeId;
      _open(page: const SesoriFirstSetupState.closed());
    } else {
      _update();
    }
  }

  void _onInstalls({required Map<String, PluginInstallState> was, required Map<String, PluginInstallState> now}) {
    if (state case SesoriFirstSetupTool(:final pluginId)
        when was[pluginId] is PluginInstallInProgress && now[pluginId] == null) {
      _settling = true;
      unawaited(_managementService.refresh());
    }
    _update();
  }

  void _update() {
    if (isClosed) return;
    if (_computer == null) return _runChecks(pluginId: null);
    final current = state;
    if (current is SesoriFirstSetupChoosing) {
      emit(SesoriFirstSetupState.choosing(installable: _installable));
    }
    final running = _runningTools();
    final next = switch (current) {
      SesoriFirstSetupClosed() => running.firstOrNull,
      SesoriFirstSetupTool(:final pluginId) when _follows && !running.contains(pluginId) => running.firstOrNull,
      SesoriFirstSetupChoosing() || SesoriFirstSetupTool() => null,
    };
    if (next != null) {
      return _open(
        page: SesoriFirstSetupState.tool(pluginId: next, step: const SesoriFirstSetupStep.checking()),
        follows: true,
      );
    }
    final page = switch (current) {
      SesoriFirstSetupClosed() || SesoriFirstSetupChoosing() => null,
      SesoriFirstSetupTool(:final pluginId) => pluginId,
    };
    if (page == null) return _runChecks(pluginId: null);
    // The computer takes one request for a tool at a time, so an install waits
    // for a running check.
    if (_wantsInstall && !_checking && _canStartInstall(pluginId: page)) {
      _wantsInstall = false;
      unawaited(_install(pluginId: page));
    }
    final reported = _stepOf(pluginId: page, installsByHand: _installsByHand);
    final unreachable = _managementService.snapshots.valueOrNull is PluginManagementLoadResultFailure;
    final step = switch ((current, reported)) {
      // Between two answers, such as while the app reconnects, and after a
      // lost one, the page stays where it was.
      (
        SesoriFirstSetupTool(step: final shown && (SesoriFirstSetupInstalling() || SesoriFirstSetupSignIn())),
        SesoriFirstSetupChecking(),
      ) =>
        shown,
      _ => reported,
    };
    if (_managementService.installStates.value[page] is PluginInstallInProgress ||
        step is SesoriFirstSetupSignIn ||
        step is SesoriFirstSetupReady) {
      _wantsInstall = false;
    }
    emit(SesoriFirstSetupState.tool(pluginId: page, step: step));
    final missing = step is SesoriFirstSetupInstallFailed || step is SesoriFirstSetupInstallByHand;
    _runChecks(pluginId: missing || unreachable ? page : null);
  }

  /// The tools being installed or signed in to while no tool can start Sesori
  /// yet, such as after the app was opened again.
  List<String> _runningTools() {
    final harnesses = _computer?.eligibleHarnesses ?? const [];
    if (harnesses.any((harness) => harness.available)) return const [];
    final installs = _managementService.installStates.value;
    final challenges = _managementService.authenticationChallenges.value;
    return harnesses
        .map((harness) => harness.pluginId)
        .where((id) => installs[id] is PluginInstallInProgress || challenges.containsKey(id))
        .toList();
  }

  /// The tools the computer can install.
  Set<String> get _installable => {
    for (final SesoriEligibleHarness(:pluginId) in _computer?.eligibleHarnesses ?? const [])
      if (_pluginOf(pluginId: pluginId)?.managementCapabilities.contains(PluginManagementCapability.install) ?? false)
        pluginId,
  };

  bool _canStartInstall({required String pluginId}) {
    final plugin = _pluginOf(pluginId: pluginId);
    return plugin != null &&
        plugin.setup.state == PluginSetupState.runtimeMissing &&
        plugin.managementCapabilities.contains(PluginManagementCapability.install) &&
        _managementService.installStates.value[pluginId] is! PluginInstallInProgress;
  }

  Future<void> _install({required String pluginId}) async {
    final result = await _managementService.command(
      pluginId: pluginId,
      request: const PluginLifecycleCommandRequest.install(),
      computer: _managementService.computer,
    );
    final refusal = switch (result) {
      // A lost answer may still have started the install.
      PluginManagementMutationResultSuccess() || PluginManagementMutationResultUncertain() => null,
      PluginManagementMutationResultNotFound() ||
      PluginManagementMutationResultConflict() ||
      PluginManagementMutationResultFailure() => SesoriInstallProblem.refused,
    };
    if (refusal == null || isClosed) return;
    if (state case SesoriFirstSetupTool(pluginId: final open) when open == pluginId) {
      _refusal = refusal;
      _update();
    }
  }

  PluginManagementMetadata? _pluginOf({required String pluginId}) => switch (_managementService.snapshots.valueOrNull) {
    PluginManagementLoadResultSupported(:final response) =>
      response.plugins.where((plugin) => plugin.setup.id == pluginId).firstOrNull,
    PluginManagementLoadResultLoading() ||
    PluginManagementLoadResultUnsupported() ||
    PluginManagementLoadResultFailure() ||
    null => null,
  };

  SesoriFirstSetupStep _stepOf({required String pluginId, required bool installsByHand}) {
    final harness = _computer?.eligibleHarnesses.where((harness) => harness.pluginId == pluginId).firstOrNull;
    if (harness != null && harness.available) return const SesoriFirstSetupStep.ready();
    final reason = harness?.unavailableReason;
    final install = _managementService.installStates.value[pluginId];
    if (install is PluginInstallInProgress) {
      _refusal = null;
      return const SesoriFirstSetupStep.installing();
    }
    final plugin = _pluginOf(pluginId: pluginId);
    if (plugin == null) {
      return switch (_managementService.snapshots.valueOrNull) {
        // A failed load says nothing about the tool, and is asked again.
        PluginManagementLoadResultLoading() ||
        PluginManagementLoadResultFailure() ||
        null => const SesoriFirstSetupStep.checking(),
        PluginManagementLoadResultSupported() ||
        PluginManagementLoadResultUnsupported() => SesoriFirstSetupStep.needsSettings(reason: reason),
      };
    }
    final capabilities = plugin.managementCapabilities;
    return switch (plugin.setup.state) {
      PluginSetupState.runtimeMissing when _settling && _refusal == null => const SesoriFirstSetupStep.installing(),
      PluginSetupState.runtimeMissing when capabilities.contains(PluginManagementCapability.install) =>
        _wantsInstall
            ? const SesoriFirstSetupStep.installing()
            : SesoriFirstSetupStep.installFailed(problem: _refusal ?? SesoriInstallProblem.stopped),
      PluginSetupState.runtimeMissing when installsByHand => const SesoriFirstSetupStep.installByHand(update: false),
      // The bridge installs no second copy next to an old one, so the user
      // updates that one.
      PluginSetupState.runtimeOutdated when installsByHand => const SesoriFirstSetupStep.installByHand(update: true),
      PluginSetupState.authenticationRequired when capabilities.contains(PluginManagementCapability.authentication) =>
        const SesoriFirstSetupStep.signIn(),
      PluginSetupState.runtimeMissing ||
      PluginSetupState.authenticationRequired ||
      PluginSetupState.runtimeOutdated ||
      PluginSetupState.unavailable => _blocked(plugin: plugin, reason: reason),
      // The setup is fine or not known, so what keeps Sesori off it decides.
      PluginSetupState.ready || PluginSetupState.notInspected || PluginSetupState.unknown => switch (reason) {
        SesoriHarnessUnavailableReason.outdated ||
        SesoriHarnessUnavailableReason.unusable ||
        SesoriHarnessUnavailableReason.failed ||
        SesoriHarnessUnavailableReason.turnedOff ||
        SesoriHarnessUnavailableReason.setupUnknown ||
        SesoriHarnessUnavailableReason.unknown => _blocked(plugin: plugin, reason: reason),
        // These pass, or Sesori's own state is about to catch up.
        SesoriHarnessUnavailableReason.checking ||
        SesoriHarnessUnavailableReason.installing ||
        SesoriHarnessUnavailableReason.notInstalled ||
        SesoriHarnessUnavailableReason.signInRequired ||
        SesoriHarnessUnavailableReason.stopping ||
        null => const SesoriFirstSetupStep.checking(),
      },
    };
  }

  /// A tool that can't start, with a start to try where the computer takes one.
  SesoriFirstSetupStep _blocked({
    required PluginManagementMetadata plugin,
    required SesoriHarnessUnavailableReason? reason,
  }) {
    if (!plugin.managementCapabilities.contains(PluginManagementCapability.lifecycle)) {
      return SesoriFirstSetupStep.needsSettings(reason: reason);
    }
    if (_starting) return const SesoriFirstSetupStep.checking();
    return SesoriFirstSetupStep.blocked(
      reason: reason,
      hint: plugin.failureReason ?? plugin.setup.actionHint,
      tried: _startTried,
    );
  }

  /// Looks for [pluginId] on the computer every [checkInterval], since only a
  /// fresh inspection notices a tool installed outside Sesori. Null stops, and
  /// so does an app in the background.
  void _runChecks({required String? pluginId}) {
    final inBackground = switch (_lifecycleSource.lifecycleState) {
      LifecycleState.hidden || LifecycleState.paused || LifecycleState.detached => true,
      LifecycleState.resumed || LifecycleState.inactive => false,
    };
    if (pluginId == null || inBackground) {
      _checks?.cancel();
      _checks = null;
      return;
    }
    _checks ??= Timer.periodic(checkInterval, (_) => unawaited(_check()));
  }

  Future<void> _check() async {
    final current = state;
    if (_checking || current is! SesoriFirstSetupTool) return;
    _checking = true;
    try {
      await _managementService.checkSetup(pluginId: current.pluginId);
    } finally {
      _checking = false;
      _update();
    }
  }

  @override
  Future<void> close() async {
    _checks?.cancel();
    await _subscriptions.dispose();
    await super.close();
  }
}
