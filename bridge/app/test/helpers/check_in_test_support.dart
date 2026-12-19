import "package:clock/clock.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/check_in_service.dart";

import "scripted_session_notices.dart";
import "sesori_roster_test_support.dart";

/// Check-ins that let every wake-up through, or hold the sessions in [held],
/// and that are in quiet hours while [quiet].
class FakeCheckIns({final Set<String> held = const {}}) implements CheckInService {
  final List<String> asked = [];
  bool quiet = false;

  @override
  bool isQuietHours() => quiet;

  @override
  Future<bool> allowProactive({required String sessionId}) async {
    asked.add(sessionId);
    return !held.contains(sessionId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A check-in service over [settings] with no profiles, for tests that only
/// change the settings.
CheckInService settingsOnlyCheckIns({required BridgeSettingsRepository settings}) => CheckInService(
  profiles: const _NoProfiles(),
  agents: const FakeSesoriAgents(),
  work: const _NoWork(),
  settings: settings,
  notices: ScriptedSessionNotices(),
  clock: clock,
);

class const _NoProfiles() implements SesoriProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _NoWork() implements WorkListRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
