import "dart:async";

import "package:bloc/bloc.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../logging/logging.dart";
import "../../repositories/models/bridge_settings_result.dart";
import "../../services/bridge_settings_service.dart";
import "../../services/models/sesori_agent_activity.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/sesori_ai_write_service.dart";
import "../../services/sesori_profile_service.dart";
import "../../services/sse_event_tracker.dart";
import "sesori_settings_state.dart";

/// Sesori's settings for the open profile: how its AI sheet opens, the
/// check-ins of the whole computer, and the profile's agents and skills.
/// What Sesori runs on is not here: its [SesoriAiWrites], which the AI
/// sheet and Sesori's agent page share, holds it.
///
/// The check-ins load when a computer's profile opens, the agents and skills
/// whenever another profile opens, and both again on [refresh] or a
/// reconnect. The check-ins also follow every save, so a Settings page under
/// the one edited shows the edit on return. An edit shows at once and saves
/// once the edits settle, so turning a time wheel saves once.
class SesoriSettingsCubit({
  required final SesoriProfileService _profileService,
  required final BridgeSettingsService _bridgeSettings,
  required final SesoriAgentsService _agentsService,
  required final ConnectionService _connectionService,
  required final SseEventTracker _sseEventTracker,
}) extends Cubit<SesoriSettingsState> {
  /// How long the check-ins wait after an edit before they save.
  static const Duration checkInsSaveDelay = Duration(milliseconds: 600);

  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<CheckInSettings> _savedCheckInsSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  /// The computer and profile shown, or null while no profile is open.
  String? _bridgeId;
  SesoriProfileSummary? _profile;

  SesoriSettingsAi _ai = const SesoriSettingsAi.missing();
  bool _supportsAddedMcpServers = false;

  SesoriCheckIns _checkIns = const SesoriCheckIns.loading();
  SesoriSettingsAgents _agents = const SesoriSettingsAgents.loading();

  /// The check-ins the bridge last confirmed, which a failed save restores.
  CheckInSettings? _savedCheckIns;

  /// An edit waiting for [_saveTimer].
  CheckInSettings? _unsavedCheckIns;
  Timer? _saveTimer;

  /// Bumped by every edit. An edit settles once its own save returns, so
  /// what the bridge confirms meanwhile does not replace a newer edit.
  int _edits = 0;
  int _settledEdit = 0;
  bool get _editing => _settledEdit != _edits;

  /// Bumped by every load, so only the newest one lands.
  int _checkInLoads = 0;
  int _agentLoads = 0;

  this : super(const SesoriSettingsState.closed()) {
    // The open profile is known now, so the first frame already shows it.
    _onComputer(_profileService.computer.value);
    _computerSubscription = _profileService.computer.skip(1).listen(_onComputer);
    _savedCheckInsSubscription = _bridgeSettings.savedCheckIns.listen(_onSavedCheckIns);
    // Changes made while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(refresh()));
  }

  /// Loads the check-ins, agents and skills again.
  Future<void> refresh() async {
    if (_profile == null) return;
    await (_loadCheckIns(), _loadAgents()).wait;
  }

  /// Whether Sesori's turn runs, which a harness switch stops, now and as it
  /// changes, following Sesori's chat as it moves.
  ValueStream<bool> orchestratorBusy() {
    bool busy() => switch (_profile?.orchestrator?.sessionId) {
      final sessionId? => _sseEventTracker.currentSessionActivity.activityOf(sessionId: sessionId) is! SesoriAgentIdle,
      null => false,
    };
    return Rx.merge<void>([_sseEventTracker.sessionActivity, stream])
        .map((_) => busy())
        .distinct()
        .shareValueSeeded(busy());
  }

  /// The added accounts Sesori can run on beside the computer's own login,
  /// by harness plugin id, for its harness and every harness it can move to.
  Future<Map<String, List<HarnessAccountSummary>>> loadAccounts() async => switch (_ai) {
    SesoriSettingsAiReady(:final harnesses) => await _agentsService.switchableAccounts(
      pluginIds: {?_profile?.pluginId, for (final harness in harnesses) harness.pluginId},
    ),
    SesoriSettingsAiOlderBridge() || SesoriSettingsAiMissing() => const {},
  };

  /// Shows [settings] at once and saves them once the edits settle.
  void editCheckIns({required CheckInSettings settings}) {
    if (_checkIns is! SesoriCheckInsLoaded) return;
    _saveTimer?.cancel();
    // The app offers only valid cadences and caps, so only quiet hours that
    // start when they end are refused.
    final valid = settings.isValid;
    final edit = ++_edits;
    _unsavedCheckIns = valid ? settings : null;
    if (valid) _saveTimer = Timer(checkInsSaveDelay, () => unawaited(_saveCheckIns(edit: edit)));
    _checkIns = SesoriCheckIns.loaded(
      settings: settings,
      problem: valid ? null : SesoriCheckInsProblem.emptyWindow,
    );
    _emitOpen();
  }

  void _onComputer(SesoriComputerState computer) {
    final (bridgeId, sesori, profile) = switch (computer) {
      SesoriComputerReady(:final bridgeId, :final sesori, :final openProfile) => (bridgeId, sesori, openProfile),
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => (null, null, null),
    };
    final otherComputer = bridgeId != _bridgeId;
    final otherProfile = otherComputer || profile?.id != _profile?.id;
    _bridgeId = bridgeId;
    _profile = profile;
    if (profile == null || sesori == null) {
      _closeProfile();
      return;
    }
    if (otherComputer) {
      // An edit belongs to the computer it was made on.
      _forgetEdits();
      _savedCheckIns = null;
      _checkIns = const SesoriCheckIns.loading();
      unawaited(_loadCheckIns());
    }
    if (otherProfile) {
      _agents = const SesoriSettingsAgents.loading();
      unawaited(_loadAgents());
    }
    _supportsAddedMcpServers = sesori.supportsAddedMcpServers;
    _ai = switch (profile.orchestrator) {
      _ when !sesori.supportsOrchestratorHarness => const SesoriSettingsAi.olderBridge(),
      SesoriOrchestratorSummary(:final agentId, :final projectId) => SesoriSettingsAi.ready(
        agentId: agentId,
        projectId: projectId,
        harnesses: sesori.eligibleHarnesses,
      ),
      null => const SesoriSettingsAi.missing(),
    };
    _emitOpen();
  }

  void _closeProfile() {
    _forgetEdits();
    _savedCheckIns = null;
    _checkIns = const SesoriCheckIns.loading();
    _agents = const SesoriSettingsAgents.loading();
    _ai = const SesoriSettingsAi.missing();
    // Loads still on their way belong to the profile that closed.
    _checkInLoads++;
    _agentLoads++;
    if (!isClosed) emit(const SesoriSettingsState.closed());
  }

  /// Drops the edits not saved yet, which the app announces since the page may
  /// be gone, and ignores the saves still on their way.
  void _forgetEdits() {
    _saveTimer?.cancel();
    final unsaved = _unsavedCheckIns;
    if (unsaved != null && unsaved != _savedCheckIns) _bridgeSettings.reportDroppedCheckIns();
    _unsavedCheckIns = null;
    _settledEdit = ++_edits;
  }

  /// Shows check-ins the bridge confirmed, unless an edit is on screen.
  void _onSavedCheckIns(CheckInSettings settings) {
    if (_profile == null) return;
    _savedCheckIns = settings;
    if (_editing) return;
    _checkIns = SesoriCheckIns.loaded(settings: settings, problem: null);
    _emitOpen();
  }

  /// A load that finds check-ins shows them through [_onSavedCheckIns].
  Future<void> _loadCheckIns() async {
    final load = ++_checkInLoads;
    final result = await _bridgeSettings.load();
    if (isClosed || load != _checkInLoads) return;
    switch (result) {
      case BridgeSettingsLoadSupported(response: BridgeSettingsResponse(checkIns: _?)):
        return;
      case BridgeSettingsLoadFailure(:final error):
        logw("Could not load the check-in settings", error);
        if (_checkIns is! SesoriCheckInsLoaded) _checkIns = const SesoriCheckIns.loadFailed();
      // Every bridge that runs Sesori has check-ins.
      case BridgeSettingsLoadSupported() || BridgeSettingsLoadUnsupported():
        logw("The bridge sent no check-in settings");
        _checkIns = const SesoriCheckIns.loadFailed();
    }
    _emitOpen();
  }

  /// A committed save shows through [_onSavedCheckIns].
  Future<void> _saveCheckIns({required int edit}) async {
    final settings = _unsavedCheckIns;
    if (settings == null) return;
    _unsavedCheckIns = null;
    final result = await _bridgeSettings.updateCheckIns(settings: settings);
    // A newer edit is on screen and settles with its own save.
    if (isClosed || edit != _edits) return;
    _settledEdit = edit;
    switch (result) {
      // The edit on screen is what the bridge holds now.
      case CheckInsSettingsMutationCommitted():
        break;
      case CheckInsSettingsMutationUncertain():
        // What the bridge holds now shows whether the edit landed.
        await _loadCheckIns();
      case CheckInsSettingsMutationFailure(:final error):
        logw("Could not save the check-in settings", error);
        _checkIns = SesoriCheckIns.loaded(
          settings: _savedCheckIns ?? settings,
          problem: SesoriCheckInsProblem.saveFailed,
        );
        _emitOpen();
    }
  }

  Future<void> _loadAgents() async {
    final profileId = _profile?.id;
    if (profileId == null) return;
    final load = ++_agentLoads;
    final result = await _agentsService.loadProfileSkills(profileId: profileId);
    if (isClosed || load != _agentLoads) return;
    switch (result) {
      case SuccessResponse(data: final skills):
        _agents = SesoriSettingsAgents.loaded(skills: skills);
      case ErrorResponse(:final error):
        logw("Could not load the agents and skills of Sesori profile $profileId", error);
        if (_agents is! SesoriSettingsAgentsLoaded) _agents = const SesoriSettingsAgents.loadFailed();
    }
    _emitOpen();
  }

  void _emitOpen() {
    final profile = _profile;
    if (isClosed || profile == null) return;
    emit(
      SesoriSettingsState.open(
        profileName: profile.name,
        pluginId: profile.pluginId,
        ai: _ai,
        checkIns: _checkIns,
        agents: _agents,
        supportsAddedMcpServers: _supportsAddedMcpServers,
      ),
    );
  }

  @override
  Future<void> close() async {
    // Leaving the page right after an edit still saves it.
    final unsaved = _unsavedCheckIns;
    _unsavedCheckIns = null;
    _saveTimer?.cancel();
    if (unsaved != null) unawaited(_saveOnClose(settings: unsaved));
    await _computerSubscription.cancel();
    await _savedCheckInsSubscription.cancel();
    await _statusSubscription.cancel();
    await super.close();
  }

  Future<void> _saveOnClose({required CheckInSettings settings}) async {
    switch (await _bridgeSettings.updateCheckIns(settings: settings)) {
      case CheckInsSettingsMutationFailure(:final error):
        logw("Could not save the check-in settings edited last", error);
        _bridgeSettings.reportDroppedCheckIns();
      case CheckInsSettingsMutationCommitted() || CheckInsSettingsMutationUncertain():
        break;
    }
  }
}
