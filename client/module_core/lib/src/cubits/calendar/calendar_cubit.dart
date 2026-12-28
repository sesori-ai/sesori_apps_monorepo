import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../logging/logging.dart";
import "../../services/models/sesori_agent_loads.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/sesori_profile_service.dart";
import "calendar_state.dart";

/// The open profile's calendar: when its duties fire over the next two weeks,
/// grouped by local day, optionally only those of one owner: Sesori or one of
/// its agents. It opens on Sesori's own duties, because everyone's at once is
/// too much to read. It loads again on every connect and when another profile
/// opens.
class CalendarCubit({
  required final SesoriProfileService _profileService,
  required final SesoriAgentsService _agentsService,
  required final ConnectionService _connectionService,
}) extends Cubit<CalendarState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<ConnectionStatus> _statusSubscription;

  /// The open profile's id, or null while the computer has none.
  String? _profileId;

  /// Bumped by every load, so only the newest one lands.
  int _loads = 0;

  /// The newest load, whose outcome a load it replaced reports instead.
  Future<bool>? _latest;

  /// The calendar and owner names last loaded, which the chosen owner filters.
  SesoriProfileCalendar? _loaded;
  CalendarOwner? _owner = _openingOwner;

  /// Whose duties show when the calendar opens, when another profile does,
  /// and when the chosen agent goes away.
  static const CalendarOwner _openingOwner = CalendarOwner.sesori();

  this : super(const CalendarState.loading()) {
    _computerSubscription = _profileService.computer.listen(_onComputer);
    // Changes made while the app was away are not replayed.
    _statusSubscription = _connectionService.status
        .skip(1)
        .where((status) => status is ConnectionConnected)
        .listen((_) => unawaited(_load()));
  }

  /// Loads the calendar again, such as after a failed first load. False when
  /// the load failed while a calendar kept showing, for the page to say so; a
  /// failed first load shows as [CalendarLoadFailed] instead.
  Future<bool> refresh() {
    if (state is CalendarLoadFailed) emit(const CalendarState.loading());
    return _load();
  }

  /// Shows only the duties of [owner], or everyone's when null.
  void selectOwner({required CalendarOwner? owner}) {
    _owner = owner;
    _emitLoaded();
  }

  void _onComputer(SesoriComputerState computer) {
    final profileId = switch (computer) {
      SesoriComputerReady(:final openProfile) => openProfile.id,
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => null,
    };
    if (profileId == _profileId) return;
    _profileId = profileId;
    _loaded = null;
    _owner = _openingOwner;
    emit(const CalendarState.loading());
    // A load still on its way belongs to the profile that closed.
    if (profileId == null) {
      _loads++;
      _latest = null;
      return;
    }
    unawaited(_load());
  }

  /// False when the load failed while a calendar kept showing.
  Future<bool> _load() => _latest = _loadOnce();

  Future<bool> _loadOnce() async {
    final profileId = _profileId;
    if (profileId == null) return true;
    final load = ++_loads;
    final calendar = await _agentsService.loadCalendar(profileId: profileId);
    if (isClosed) return true;
    // A newer load replaced this one; its outcome is the one that shows.
    if (load != _loads) return await _latest ?? true;
    switch (calendar) {
      case SuccessResponse(:final data):
        _loaded = data;
        _emitLoaded();
        return true;
      case ErrorResponse(:final error):
        logw("Could not load the calendar of Sesori profile $profileId", error);
        if (state is CalendarLoaded) return false;
        emit(const CalendarState.loadFailed());
        return true;
    }
  }

  void _emitLoaded() {
    final loaded = _loaded;
    if (isClosed || loaded == null) return;
    final SesoriProfileCalendar(:calendar, :agentNames) = loaded;
    final duties = calendar.duties;
    // An agent that went away shows Sesori's duties again, and stays cleared
    // if it comes back.
    if (_owner case CalendarOwnerAgent(:final agentId) when !agentNames.containsKey(agentId)) {
      _owner = _openingOwner;
    }
    final owner = _owner;
    bool shown(SesoriCalendarDuty duty) =>
        owner == null || calendarOwnerOf(duty: duty, agentNames: agentNames) == owner;
    final dutiesById = {for (final duty in duties) duty.id: duty};
    final days = <CalendarDay>[];
    for (final occurrence in calendar.occurrences) {
      final duty = dutiesById[occurrence.dutyId];
      // A 2.0.0 bridge also lists times for a duty that is off.
      if (duty == null || !duty.enabled || !shown(duty)) continue;
      final at = DateTime.fromMillisecondsSinceEpoch(occurrence.at);
      final date = DateTime(at.year, at.month, at.day);
      final fire = CalendarFire(duty: duty, at: at);
      if (days.lastOrNull case final day? when day.date == date) {
        days[days.length - 1] = day.copyWith(fires: [...day.fires, fire]);
      } else {
        days.add(CalendarDay(date: date, fires: [fire]));
      }
    }
    emit(
      CalendarState.loaded(
        days: days,
        checks: [
          for (final duty in duties)
            if (duty.enabled && duty.cadence is SesoriDutyCadenceScript && shown(duty)) duty,
        ],
        off: [
          for (final duty in duties)
            if (!duty.enabled && shown(duty)) duty,
        ],
        agentNames: agentNames,
        owner: owner,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _statusSubscription.cancel();
    await super.close();
  }
}
