import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show FullDiskAccessSteps;

import "../../foundation/platform/file_access_permission.dart";
import "../../foundation/platform/window_host.dart";

import "file_access_state.dart";

/// One application-run presentation owner; no persisted permission or dismissal.
class FileAccessCubit({required final FileAccessPermission permission, required final WindowHost windowHost})
    extends Cubit<FileAccessState> {
  /// How often access is checked while the first setup waits for it.
  static const Duration waitingCheckInterval = Duration(seconds: 3);

  /// How long the first setup says access is on before it moves on.
  static const Duration grantedHold = Duration(milliseconds: 1500);

  late final StreamSubscription<WindowHostState> _subscription;
  Timer? _waitingChecks;
  Timer? _grantedHold;
  int _checkGeneration = 0;
  bool _dismissed = false;

  this : super(FileAccessState.unknown) {
    _subscription = windowHost.states.listen((event) {
      if (event == WindowHostState.focused) unawaited(refresh());
    });
    unawaited(refresh());
  }

  /// How the user turns access on; fixed for this computer's macOS version.
  FullDiskAccessSteps get steps => permission.steps;

  Future<void> refresh() async {
    final generation = ++_checkGeneration;
    FileAccessStatus status;
    try {
      status = await permission.check();
    } on Object catch (error, stackTrace) {
      logw("Failed to check desktop file access", error, stackTrace);
      status = FileAccessStatus.unknown;
    }
    if (isClosed || generation != _checkGeneration) return;
    if (status == FileAccessStatus.granted) unawaited(permission.hideGuide());
    final previous = state;
    final next = switch (status) {
      FileAccessStatus.unknown => FileAccessState.unknown,
      FileAccessStatus.unsupported => FileAccessState.unsupported,
      FileAccessStatus.denied when _dismissed => FileAccessState.dismissed,
      FileAccessStatus.denied when previous == FileAccessState.waiting => FileAccessState.waiting,
      FileAccessStatus.denied => FileAccessState.denied,
      FileAccessStatus.granted when previous.showsSetup => FileAccessState.justGranted,
      FileAccessStatus.granted => FileAccessState.granted,
    };
    if (next != FileAccessState.waiting) _waitingChecks?.cancel();
    emit(next);
    if (next == FileAccessState.justGranted && previous != FileAccessState.justGranted) {
      _grantedHold?.cancel();
      _grantedHold = Timer(grantedHold, () {
        if (state == FileAccessState.justGranted) emit(FileAccessState.granted);
      });
    }
  }

  void dismiss() {
    _waitingChecks?.cancel();
    _dismissed = true;
    unawaited(permission.hideGuide());
    if (state.showPrompt) emit(FileAccessState.dismissed);
  }

  /// Opens System Settings from the first setup's screen, which then waits for
  /// access until it is on, the user picks Not now, or [stopWaiting].
  Future<void> openSystemSettingsAndWait({required FullDiskAccessGuide guide}) async {
    _waitingChecks?.cancel();
    // An exception to "never poll" the owner asked for: macOS does not tell an
    // app that its access changed, and the setup has to move on while System
    // Settings, not Sesori, has the focus.
    _waitingChecks = Timer.periodic(waitingCheckInterval, (_) => unawaited(refresh()));
    emit(FileAccessState.waiting);
    await openSystemSettings(guide: guide);
  }

  /// Ends the wait once the screen that shows it is gone.
  void stopWaiting() {
    _waitingChecks?.cancel();
    if (!isClosed && state == FileAccessState.waiting) emit(FileAccessState.denied);
  }

  /// Opens System Settings, with [guide] beside it while access is not on.
  Future<void> openSystemSettings({required FullDiskAccessGuide guide}) async {
    try {
      await permission.openSystemSettings();
      if (state != FileAccessState.granted) await permission.showGuide(guide: guide);
    } on Object catch (error, stackTrace) {
      logw("Failed to open desktop file-access settings", error, stackTrace);
    }
  }

  @override
  Future<void> close() async {
    _checkGeneration++;
    _waitingChecks?.cancel();
    _grantedHold?.cancel();
    await _subscription.cancel();
    await super.close();
  }
}
