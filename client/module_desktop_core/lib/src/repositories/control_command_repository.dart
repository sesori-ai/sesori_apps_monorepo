import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/control_channel_api.dart";
import "../foundation/models/desktop_update_state.dart";

/// Layer-2 owner of outbound desktop-to-helper control commands.
///
/// Expected process shutdown remains the bridge-process repository's atomic
/// operation. This repository exposes prompt answers, the logout-specific
/// unregister request, the ready update Desktop could restart into, and the
/// answer to a client's update check.
@lazySingleton
class ControlCommandRepository({required final ControlChannelApi _api}) {
  void answerPrompt({required String id, required bool accepted}) {
    _api.send(
      message: ControlMessage.promptResponse(id: id, accepted: accepted),
    );
  }

  /// Requests the supervised helper to unregister and then exit.
  void unregisterAndExit() {
    _api.send(message: const ControlMessage.unregisterAndExit());
  }

  /// Tells the helper which verified update Desktop could restart into; every
  /// state but Ready reports none.
  void reportUpdateAvailability({required DesktopUpdateState state}) {
    final DesktopUpdateVersion? ready = switch (state) {
      DesktopUpdateReady(:final version, :final internalBuildNumber) => DesktopUpdateVersion(
        version: version,
        internalBuildNumber: internalBuildNumber,
      ),
      DesktopUpdateIdle() || DesktopUpdateManagedBySystem() || DesktopUpdateUnavailable() => null,
    };
    _api.send(message: ControlMessage.updateAvailability(ready: ready));
  }

  /// Asks the helper what a restart would stop right now.
  void requestRestartImpact({required String id}) {
    _api.send(message: ControlMessage.restartImpactRequest(id: id));
  }

  /// Restarts into the ready update once that loses nothing.
  void requestRestartWhenIdle() => _api.send(message: const ControlMessage.restartWhenIdle());

  /// Withdraws a waiting restart.
  void cancelScheduledRestart() => _api.send(message: const ControlMessage.cancelScheduledRestart());

  /// Answers the helper's update check, which a client asked for.
  void reportCheckFinished({required DesktopUpdateCheckResult result}) {
    _api.send(message: ControlMessage.updateCheckFinished(result: result));
  }
}
