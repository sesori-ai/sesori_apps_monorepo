import "dart:async";

import "package:bloc/bloc.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../logging/logging.dart";
import "../../repositories/models/agent_account_switch.dart";
import "../../repositories/models/agent_harness_switch.dart";
import "../../repositories/models/bridge_settings_result.dart";
import "../../services/bridge_settings_service.dart";
import "../../services/models/sesori_agent_activity.dart";
import "../../services/models/sesori_agent_loads.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/models/session_activity_info.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/sesori_profile_service.dart";
import "../../services/sse_event_tracker.dart";
import "sesori_settings_state.dart";

/// Sesori's settings for the open profile: the harness, model, effort and
/// account Sesori runs on, the check-ins of the whole computer, and the
/// profile's agents and skills.
///
/// The check-ins load when a computer's profile opens, the agents and skills
/// whenever another profile opens, Sesori's AI whenever its chat moves too,
/// and all of them again on [refresh] or a reconnect. Sesori's model follows
/// every change made elsewhere, such as in its chat's composer. The check-ins also follow every save, so a Settings page under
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
  late final StreamSubscription<SseEvent> _sessionEventsSubscription;

  /// The computer and profile shown, or null while no profile is open.
  String? _bridgeId;
  SesoriProfileSummary? _profile;

  /// Sesori on the computer shown, or null while no profile is open.
  SesoriState? _sesori;

  SesoriSettingsAi _ai = const SesoriSettingsAi.loading();

  /// Whether an account switch awaits the bridge.
  bool _switchingAccount = false;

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
  int _aiLoads = 0;

  /// Counts model changes the bridge confirmed, the last one kept, so a read
  /// of Sesori's session that one overtook shows it.
  int _modelChanges = 0;
  ({String sessionId, AgentModel? model})? _lastModelChange;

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
    _sessionEventsSubscription = _connectionService.events.listen(_onSessionEvent);
  }

  /// Loads Sesori's AI, the check-ins, agents and skills again.
  Future<void> refresh() async {
    if (_profile == null) return;
    await (_loadAi(), _loadCheckIns(), _loadAgents()).wait;
  }

  /// Whether Sesori's turn runs, which a harness switch stops, now and as it
  /// changes.
  ValueStream<bool> orchestratorBusy() {
    final sessionId = _profile?.orchestrator?.sessionId;
    bool busyIn(Map<String, Map<String, SessionActivityInfo>> activity) =>
        sessionId != null && activity.activityOf(sessionId: sessionId) is! SesoriAgentIdle;
    return _sseEventTracker.sessionActivity
        .map(busyIn)
        .shareValueSeeded(busyIn(_sseEventTracker.currentSessionActivity));
  }

  /// The models the harness [pluginId] offers in Sesori's project, as the
  /// composer's picker lists them, or null when they cannot load.
  Future<List<ProviderInfo>?> loadModels({required String pluginId}) async {
    final orchestrator = _profile?.orchestrator;
    if (orchestrator == null) return null;
    return await _agentsService.loadModels(projectId: orchestrator.projectId, pluginId: pluginId);
  }

  /// Sets the model and effort Sesori runs on from its next turn, and says
  /// whether that took. Refused once Sesori moved on from [sessionId], the
  /// chat the AI sheet shows.
  Future<bool> setModel({required String sessionId, required AgentModel model}) async {
    final orchestrator = _orchestratorIn(sessionId: sessionId);
    if (orchestrator == null) return false;
    switch (await _agentsService.setModel(agentId: orchestrator.agentId, model: model)) {
      case SuccessResponse(data: final applied):
        _modelChanged(sessionId: sessionId, model: applied);
        return true;
      case ErrorResponse(:final error):
        logw("Could not set the model of Sesori ${orchestrator.agentId}", error);
        return false;
    }
  }

  /// Puts Sesori on its harness's added account [accountId], or on the
  /// computer's own login when it is null, from its next turn. Its running
  /// turn stops first. A switch while another one awaits the bridge is not
  /// sent, nor one once Sesori moved on from [sessionId].
  Future<AgentAccountSwitchOutcome> setAccount({required String sessionId, required String? accountId}) async {
    final orchestrator = _orchestratorIn(sessionId: sessionId);
    if (orchestrator == null) return AgentAccountSwitchOutcome.notFound;
    if (_switchingAccount) return AgentAccountSwitchOutcome.busy;
    _switchingAccount = true;
    try {
      switch (await _agentsService.setAccount(agentId: orchestrator.agentId, accountId: accountId)) {
        case AgentAccountSwitched(:final session):
          _updateAi(
            sessionId: sessionId,
            update: (ai) => ai.copyWith(accountId: session.accountId),
          );
          return AgentAccountSwitchOutcome.done;
        case AgentAccountSwitchNotDone(:final outcome):
          return outcome;
      }
    } finally {
      _switchingAccount = false;
    }
  }

  /// Moves Sesori from [sessionId] to a new conversation on the harness
  /// [pluginId], on [model] or the harness's default and its added account
  /// [accountId] or the computer's own login, and says how that went. Its
  /// running turn stops first; Sesori's chat then follows the new
  /// conversation. Refused once Sesori moved on from [sessionId].
  Future<AgentHarnessSwitchOutcome> setHarness({
    required String sessionId,
    required String pluginId,
    required AgentModel? model,
    required String? accountId,
  }) async {
    final orchestrator = _orchestratorIn(sessionId: sessionId);
    if (orchestrator == null) return AgentHarnessSwitchOutcome.notFound;
    switch (await _agentsService.setHarness(
      agentId: orchestrator.agentId,
      pluginId: pluginId,
      model: model,
      accountId: accountId,
    )) {
      case AgentHarnessSwitched():
        // The new chat reloads Sesori's AI through [_onComputer].
        await _profileService.refresh();
        return AgentHarnessSwitchOutcome.done;
      case AgentHarnessSwitchNotDone(:final outcome):
        return outcome;
    }
  }

  /// The open profile's orchestrator while its chat is still [sessionId].
  SesoriOrchestratorSummary? _orchestratorIn({required String sessionId}) => switch (_profile?.orchestrator) {
    final orchestrator? when orchestrator.sessionId == sessionId => orchestrator,
    _ => null,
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
    // A harness switch moves Sesori to a new chat in the same profile.
    final otherChat = otherProfile || profile?.orchestrator?.sessionId != _profile?.orchestrator?.sessionId;
    _bridgeId = bridgeId;
    _sesori = sesori;
    _profile = profile;
    if (profile == null) {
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
    if (otherChat) {
      _ai = const SesoriSettingsAi.loading();
      unawaited(_loadAi());
    } else if (_ai case SesoriSettingsAiLoaded(:final ai) when sesori != null) {
      // Which harnesses can start changes without a reload.
      _ai = SesoriSettingsAi.loaded(ai: ai, harnesses: sesori.eligibleHarnesses);
    }
    _emitOpen();
  }

  void _closeProfile() {
    _forgetEdits();
    _savedCheckIns = null;
    _checkIns = const SesoriCheckIns.loading();
    _agents = const SesoriSettingsAgents.loading();
    _ai = const SesoriSettingsAi.loading();
    // Loads still on their way belong to the profile that closed.
    _checkInLoads++;
    _agentLoads++;
    _aiLoads++;
    if (!isClosed) emit(const SesoriSettingsState.closed());
  }

  /// Drops the edits not saved yet and ignores the saves still on their way.
  void _forgetEdits() {
    _saveTimer?.cancel();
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

  Future<void> _loadAi() async {
    final sesori = _sesori;
    final orchestrator = _profile?.orchestrator;
    if (sesori == null) return;
    final load = ++_aiLoads;
    if (!sesori.supportsOrchestratorHarness) {
      _ai = const SesoriSettingsAi.olderBridge();
      _emitOpen();
      return;
    }
    if (orchestrator == null) {
      _ai = const SesoriSettingsAi.loadFailed();
      _emitOpen();
      return;
    }
    final modelChangesBefore = _modelChanges;
    final result = await _agentsService.loadOrchestratorAi(
      orchestrator: orchestrator,
      harnesses: sesori.eligibleHarnesses,
    );
    if (isClosed || load != _aiLoads) return;
    switch (result) {
      case SuccessResponse(data: final read):
        // A model change that arrived during the read is newer than it.
        final ai = switch (_lastModelChange) {
          (:final sessionId, :final model) when _modelChanges != modelChangesBefore && sessionId == read.sessionId =>
            read.copyWith(model: model),
          _ => read,
        };
        _ai = SesoriSettingsAi.loaded(ai: ai, harnesses: _sesori?.eligibleHarnesses ?? sesori.eligibleHarnesses);
      case ErrorResponse(:final error):
        logw("Could not load what Sesori ${orchestrator.agentId} runs on", error);
        if (_ai is! SesoriSettingsAiLoaded) _ai = const SesoriSettingsAi.loadFailed();
    }
    _emitOpen();
  }

  /// Shows a change of Sesori's AI the bridge confirmed for [sessionId], when
  /// that is still the chat shown.
  void _updateAi({
    required String sessionId,
    required SesoriOrchestratorAi Function(SesoriOrchestratorAi ai) update,
  }) {
    if (_ai case SesoriSettingsAiLoaded(:final ai, :final harnesses) when ai.sessionId == sessionId) {
      _ai = SesoriSettingsAi.loaded(ai: update(ai), harnesses: harnesses);
      _emitOpen();
    }
  }

  /// Shows a model the bridge confirmed for [sessionId], and keeps it for a
  /// read of that session already on its way.
  void _modelChanged({required String sessionId, required AgentModel? model}) {
    _modelChanges++;
    _lastModelChange = (sessionId: sessionId, model: model);
    _updateAi(
      sessionId: sessionId,
      update: (ai) => ai.copyWith(model: model),
    );
  }

  /// Follows changes made to Sesori's chat elsewhere, such as in its
  /// composer or on another device. Other chats' changes are not Sesori's.
  void _onSessionEvent(SseEvent event) {
    final sesoriSessionId = _profile?.orchestrator?.sessionId;
    if (sesoriSessionId == null) return;
    switch (event.data) {
      case SesoriSessionPromptDefaultsChanged(:final sessionID, :final promptDefaults)
          when sessionID == sesoriSessionId:
        _modelChanged(sessionId: sessionID, model: promptDefaults.model);
      case SesoriSessionUpdated(:final info) when info.id == sesoriSessionId:
        _updateAi(
          sessionId: info.id,
          update: (ai) => ai.copyWith(accountId: info.accountId),
        );
      default:
        return;
    }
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
    await _sessionEventsSubscription.cancel();
    await super.close();
  }

  Future<void> _saveOnClose({required CheckInSettings settings}) async {
    switch (await _bridgeSettings.updateCheckIns(settings: settings)) {
      case CheckInsSettingsMutationFailure(:final error):
        logw("Could not save the check-in settings edited last", error);
      case CheckInsSettingsMutationCommitted() || CheckInsSettingsMutationUncertain():
        break;
    }
  }
}
