import "dart:async";
import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/control_channel_client.dart";
import "host_update_service.dart";

/// A Desktop-supervised bridge's [HostUpdateCheckService]: Sesori Desktop owns the
/// update, so a check asks it over the control channel to run its one shared
/// check, which also downloads and verifies what it finds. A ready update
/// reaches clients as the restart offer instead.
class DesktopHostUpdateCheckService({required final ControlChannelClient _client}) implements HostUpdateCheckService {
  /// How long a check waits for Desktop's answer. A Velopack or Sparkle
  /// download can take minutes; this only covers a lost answer, since the
  /// bridge exits when the channel stays down.
  static const Duration answerTimeout = Duration(minutes: 15);

  Completer<DesktopUpdateCheckResult>? _pending;

  /// The install kind arrives only with a check's answer, so a Desktop rests
  /// at idle until its first check.
  @override
  Future<HostUpdateStatus> restingStatus() async => const HostUpdateStatus.idle();

  @override
  Future<HostUpdateStatus> check() async {
    final pending = Completer<DesktopUpdateCheckResult>();
    _pending = pending;
    try {
      _client.send(frame: jsonEncode(const ControlMessage.checkForUpdates().toJson()));
    } on ControlChannelNotConnectedException catch (error, stackTrace) {
      Log.w("Sesori Desktop is not reachable for an update check", error, stackTrace);
      _pending = null;
      return const HostUpdateStatus.failed(detail: "couldn't reach Sesori Desktop");
    }
    final DesktopUpdateCheckResult result;
    try {
      result = await pending.future.timeout(answerTimeout);
    } on TimeoutException {
      Log.w("Sesori Desktop didn't answer an update check within $answerTimeout");
      return const HostUpdateStatus.failed(detail: "Sesori Desktop didn't answer the update check");
    } finally {
      _pending = null;
    }
    return switch (result) {
      // The ready update arrived first as update_availability; the restart
      // offer shows it.
      DesktopUpdateCheckResult.ready => const HostUpdateStatus.idle(),
      DesktopUpdateCheckResult.upToDate => const HostUpdateStatus.upToDate(),
      DesktopUpdateCheckResult.systemManaged => const HostUpdateStatus.systemManaged(),
      DesktopUpdateCheckResult.developmentBuild => const HostUpdateStatus.cannotUpdate(
        reason: HostUpdateBlocker.developmentBuild,
      ),
      DesktopUpdateCheckResult.needsAuthorization => const HostUpdateStatus.needsActionOnComputer(),
      DesktopUpdateCheckResult.failed => const HostUpdateStatus.failed(
        detail: "Sesori Desktop couldn't check for updates",
      ),
    };
  }

  /// Desktop's answer to the check in flight.
  void handleCheckFinished({required DesktopUpdateCheckResult result}) {
    final Completer<DesktopUpdateCheckResult>? pending = _pending;
    if (pending == null || pending.isCompleted) {
      Log.w("Ignoring an update check answer nobody waits for: ${result.name}");
      return;
    }
    pending.complete(result);
  }

  /// Desktop restarts into its update through `DesktopUpdateRestartService`.
  @override
  Future<bool> restart() async => false;

  @override
  Stream<void> get hostChanged => const Stream<void>.empty();

  @override
  Future<void> dispose() async {}
}
