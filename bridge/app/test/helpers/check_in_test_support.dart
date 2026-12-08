import "package:clock/clock.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:sesori_bridge/src/services/check_in_service.dart";

import "scripted_session_notices.dart";
import "sesori_roster_test_support.dart";

/// Check-ins that let every wake-up through, or hold the sessions in [held],
/// or those in [heldAtSend] only when asked right before the send.
class FakeCheckIns({final Set<String> held = const {}, final Set<String> heldAtSend = const {}})
    implements CheckInService {
  final List<String> asked = [];
  final List<String> counted = [];

  @override
  Future<bool> mayWake({required String sessionId}) async {
    asked.add(sessionId);
    return !held.contains(sessionId);
  }

  @override
  Future<bool> allowProactive({required String sessionId}) async {
    if (held.contains(sessionId) || heldAtSend.contains(sessionId)) return false;
    counted.add(sessionId);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A check-in service over [settings] with no profiles, for tests that only
/// change the settings.
CheckInService settingsOnlyCheckIns({required BridgeSettingsRepository settings}) => CheckInService(
  profiles: const _NoProfiles(),
  agents: const FakeSesoriAgents(),
  settings: settings,
  notices: ScriptedSessionNotices(),
  clock: clock,
);

class const _NoProfiles() implements SesoriProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
