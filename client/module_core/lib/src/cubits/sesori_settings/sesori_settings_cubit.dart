import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";
import "../../repositories/models/bridge_settings_result.dart";
import "../../services/bridge_settings_service.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/sesori_profile_service.dart";
import "sesori_settings_state.dart";

/// Sesori's settings for the open profile: which harness Sesori runs on, the
/// check-ins of the whole computer, and the profile's agents and skills.
///
/// The check-ins load when a computer's profile opens, the agents and skills
/// whenever another profile opens, and both again on [refresh] or when a
/// reconnect follows a failed load. The check-ins also follow every save,
/// so a Settings page under the one edited shows the edit on return. An
/// edit shows at once and saves once the edits settle, so turning a time
/// wheel saves once.
class SesoriSettingsCubit({
  required final SesoriProfileService _profileService,
  required final BridgeSettingsService _bridgeSettings,
  required final SesoriAgentsService _agentsService,
}) extends Cubit<SesoriSettingsState> {
  /// How long the check-ins wait after an edit before they save.
  static const Duration checkInsSaveDelay = Duration(milliseconds: 600);

  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<CheckInSettings> _savedCheckInsSubscription;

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

  /// Bumped by every load, so only the newest one lands.
  int _checkInLoads = 0;
  int _agentLoads = 0;

  this : super(const SesoriSettingsState.closed()) {
    // The open profile is known now, so the first frame already shows it.
    _onComputer(_profileService.computer.value);
    _computerSubscription = _profileService.computer.skip(1).listen(_onComputer);
    _savedCheckInsSubscription = _bridgeSettings.savedCheckIns.listen(_onSavedCheckIns);
  }

  /// Loads the check-ins, agents and skills again.
  Future<void> refresh() async {
    if (_profile == null) return;
    await (_loadCheckIns(), _loadAgents()).wait;
  }

  /// Shows [settings] at once and saves them once the edits settle.
  void editCheckIns({required CheckInSettings settings}) {
    if (_checkIns is! SesoriCheckInsLoaded) return;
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

  /// Shows check-ins the bridge confirmed, unless an edit is on screen.
  void _onSavedCheckIns(CheckInSettings settings) {
    if (_profile == null) return;
    _savedCheckIns = settings;
    final editing = switch (_checkIns) {
      SesoriCheckInsLoaded(problem: SesoriCheckInsProblem.emptyWindow) => true,
      SesoriCheckInsLoaded() || SesoriCheckInsLoading() || SesoriCheckInsLoadFailed() => _saveTimer?.isActive ?? false,
    };
    if (editing) return;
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
  Future<void> _saveCheckIns() async {
    final settings = _unsavedCheckIns;
    if (settings == null) return;
    _unsavedCheckIns = null;
    final result = await _bridgeSettings.updateCheckIns(settings: settings);
    // A newer edit is on screen and saves on its own.
    if (isClosed || (_saveTimer?.isActive ?? false)) return;
    switch (result) {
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
