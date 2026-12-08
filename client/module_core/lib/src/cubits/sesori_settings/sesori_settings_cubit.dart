import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";
import "../../repositories/agents_repository.dart";
import "../../repositories/models/bridge_settings_result.dart";
import "../../services/bridge_settings_service.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_profile_service.dart";
import "sesori_settings_state.dart";

/// Sesori's settings for the open profile: which harness Sesori runs on, the
/// check-ins of the whole computer, and the profile's agents and skills.
///
/// The check-ins load when a computer's profile opens, the agents and skills
/// whenever another profile opens, and both again on [refresh] or when a
/// reconnect follows a failed load. An edit to the check-ins shows at once
/// and saves once the edits settle, so turning a time wheel saves once.
class SesoriSettingsCubit({
  required final SesoriProfileService _profileService,
  required final BridgeSettingsService _bridgeSettings,
  required final AgentsRepository _agentsRepository,
}) extends Cubit<SesoriSettingsState> {
  /// How long the check-ins wait after an edit before they save.
  static const Duration checkInsSaveDelay = Duration(milliseconds: 600);

  late final StreamSubscription<SesoriComputerState> _computerSubscription;

  /// The computer and profile shown, or null while no profile is open.
  String? _bridgeId;
  SesoriProfileSummary? _profile;

  SesoriCheckIns _checkIns = const SesoriCheckIns.loading();
  SesoriSettingsAgents _agents = const SesoriSettingsAgents.loading();

  /// The check-ins the bridge last confirmed, which a failed save restores.
  CheckInSettings? _savedCheckIns;

  /// An edit waiting for [_saveTimer].
  CheckInSettings? _unsavedCheckIns;
  Timer? _saveTimer;

  /// Bumped by every edit, so a load or save that an edit overtook does not
  /// replace it on screen.
  int _edits = 0;

  /// Bumped by every load, so only the newest one lands.
  int _checkInLoads = 0;
  int _agentLoads = 0;

  this : super(const SesoriSettingsState.closed()) {
    // The open profile is known now, so the first frame already shows it.
    _onComputer(_profileService.computer.value);
    _computerSubscription = _profileService.computer.skip(1).listen(_onComputer);
  }

  /// Loads the check-ins, agents and skills again.
  Future<void> refresh() async {
    if (_profile == null) return;
    await (_loadCheckIns(), _loadAgents()).wait;
  }

  /// Shows [settings] at once and saves them once the edits settle.
  void editCheckIns({required CheckInSettings settings}) {
    if (_checkIns is! SesoriCheckInsLoaded) return;
    _edits++;
    _saveTimer?.cancel();
    // The app offers only valid cadences and caps, so only quiet hours that
    // start when they end are refused.
    final valid = settings.isValid;
    _unsavedCheckIns = valid ? settings : null;
    if (valid) _saveTimer = Timer(checkInsSaveDelay, () => unawaited(_saveCheckIns()));
    _checkIns = SesoriCheckIns.loaded(
      settings: settings,
      problem: valid ? null : SesoriCheckInsProblem.emptyWindow,
    );
    _emitOpen();
  }

  void _onComputer(SesoriComputerState computer) {
    final (bridgeId, profile) = switch (computer) {
      SesoriComputerReady(:final bridgeId, :final openProfile) => (bridgeId, openProfile),
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => (null, null),
    };
    final otherComputer = bridgeId != _bridgeId;
    final otherProfile = otherComputer || profile?.id != _profile?.id;
    _bridgeId = bridgeId;
    _profile = profile;
    if (profile == null) {
      _closeProfile();
      return;
    }
    if (otherComputer) {
      // An edit belongs to the computer it was made on.
      _saveTimer?.cancel();
      _unsavedCheckIns = null;
      _savedCheckIns = null;
      _checkIns = const SesoriCheckIns.loading();
    }
    if (otherProfile) _agents = const SesoriSettingsAgents.loading();
    // A reload after a reconnect retries what failed to load.
    if (otherComputer || _checkIns is SesoriCheckInsLoadFailed) unawaited(_loadCheckIns());
    if (otherProfile || _agents is SesoriSettingsAgentsLoadFailed) unawaited(_loadAgents());
    _emitOpen();
  }

  void _closeProfile() {
    _saveTimer?.cancel();
    _unsavedCheckIns = null;
    _savedCheckIns = null;
    _checkIns = const SesoriCheckIns.loading();
    _agents = const SesoriSettingsAgents.loading();
    // Loads still on their way belong to the profile that closed.
    _checkInLoads++;
    _agentLoads++;
    if (!isClosed) emit(const SesoriSettingsState.closed());
  }

  Future<void> _loadCheckIns() async {
    final load = ++_checkInLoads;
    final edits = _edits;
    final result = await _bridgeSettings.load();
    if (isClosed || load != _checkInLoads || edits != _edits) return;
    switch (result) {
      case BridgeSettingsLoadSupported(response: BridgeSettingsResponse(:final checkIns?)):
        _savedCheckIns = checkIns;
        _checkIns = SesoriCheckIns.loaded(settings: checkIns, problem: null);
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

  Future<void> _saveCheckIns() async {
    final settings = _unsavedCheckIns;
    if (settings == null) return;
    _unsavedCheckIns = null;
    final edits = _edits;
    final result = await _bridgeSettings.updateCheckIns(settings: settings);
    if (result case CheckInsSettingsMutationCommitted(:final settings)) _savedCheckIns = settings;
    if (isClosed || edits != _edits) return;
    switch (result) {
      case CheckInsSettingsMutationCommitted(:final settings):
        _checkIns = SesoriCheckIns.loaded(settings: settings, problem: null);
      case CheckInsSettingsMutationUncertain():
        // What the bridge holds now shows whether the edit landed.
        await _loadCheckIns();
        return;
      case CheckInsSettingsMutationFailure(:final error):
        logw("Could not save the check-in settings", error);
        _checkIns = SesoriCheckIns.loaded(
          settings: _savedCheckIns ?? settings,
          problem: SesoriCheckInsProblem.saveFailed,
        );
    }
    _emitOpen();
  }

  Future<void> _loadAgents() async {
    final profileId = _profile?.id;
    if (profileId == null) return;
    final load = ++_agentLoads;
    final (agents, skills) = await (
      _agentsRepository.listAgents(profileId: profileId),
      _agentsRepository.listProfileSkills(profileId: profileId),
    ).wait;
    if (isClosed || load != _agentLoads) return;
    switch ((agents, skills)) {
      case (SuccessResponse(data: final agents), SuccessResponse(data: final skills)):
        _agents = _grouped(agents: agents, skills: skills);
      case (ErrorResponse(:final error), _) || (_, ErrorResponse(:final error)):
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

/// [skills] by who loads them, newest first. A skill whose audience this app
/// does not know shows nowhere.
SesoriSettingsAgentsLoaded _grouped({required List<SesoriAgentSummary> agents, required List<SesoriSkill> skills}) {
  final newestFirst = [...skills]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return SesoriSettingsAgentsLoaded(
    agents: agents,
    everyone: [
      for (final skill in newestFirst)
        if (skill.audience is SesoriSkillAudienceEveryone) skill,
    ],
    sesoriOnly: [
      for (final skill in newestFirst)
        if (skill.audience is SesoriSkillAudienceSesori) skill,
    ],
    byAgent: {
      for (final agent in agents)
        agent.id: [
          for (final skill in newestFirst)
            if (skill.audience case SesoriSkillAudienceAgents(:final agentIds) when agentIds.contains(agent.id)) skill,
        ],
    },
  );
}
