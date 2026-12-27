import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs, isSshSession;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, StartAbortSignal;
import "package:sesori_shared/sesori_shared.dart" show FullDiskAccessSteps;

import "../repositories/system_settings_repository.dart";
import "../repositories/terminal_prompt_repository.dart";

/// Who macOS gives Full Disk Access to for a command-line bridge: the
/// responsible process, which depends on how the bridge was started.
enum FullDiskAccessHost() {
  /// Started in a terminal app (Terminal, iTerm2, Ghostty, an editor's
  /// terminal…): stdin and stdout are TTYs and no SSH variables are set.
  terminalApp,

  /// Started over SSH: `SSH_CONNECTION`, `SSH_CLIENT` or `SSH_TTY` is set.
  /// The grant goes to the Remote Login service (`sshd-keygen-wrapper`), and
  /// its switch sits under Sharing rather than in Privacy & Security.
  remoteLogin,

  /// Started without a terminal (a launchd agent, `nohup`…): the grant goes
  /// to the binary itself.
  bridgeBinary;

  static FullDiskAccessHost detect({required Map<String, String> environment, required bool isInteractive}) {
    if (isSshSession(environment: environment)) return FullDiskAccessHost.remoteLogin;
    return isInteractive ? FullDiskAccessHost.terminalApp : FullDiskAccessHost.bridgeBinary;
  }

  String get subject => switch (this) {
    FullDiskAccessHost.terminalApp => "your terminal app",
    FullDiskAccessHost.remoteLogin => "Remote Login (sshd-keygen-wrapper)",
    FullDiskAccessHost.bridgeBinary => "sesori-bridge (~/.local/share/sesori/bin/sesori-bridge)",
  };

  String get restart => switch (this) {
    FullDiskAccessHost.terminalApp => "reopen the terminal and sesori-bridge",
    FullDiskAccessHost.remoteLogin => "start sesori-bridge again",
    FullDiskAccessHost.bridgeBinary => "restart it",
  };

  /// Where the switch lives. Remote Login has its own, under Sharing.
  String get settingsPath => switch (this) {
    FullDiskAccessHost.terminalApp ||
    FullDiskAccessHost.bridgeBinary => "System Settings › Privacy & Security › Full Disk Access",
    FullDiskAccessHost.remoteLogin =>
      "System Settings › General › Sharing › Remote Login › Allow full disk access for remote users",
  };

  /// Fits the steps in two lines of an 80-column terminal. macOS shows its red
  /// warning for every app that is added by hand.
  String explanation({required FullDiskAccessSteps steps}) {
    final instructions = switch ((this, steps)) {
      (remoteLogin, FullDiskAccessSteps.turnOnInList || FullDiskAccessSteps.addByHand) =>
        "Turn it on in $settingsPath, then $restart.",
      (terminalApp || bridgeBinary, FullDiskAccessSteps.turnOnInList) =>
        "Turn it on in $settingsPath (not in the list? press + and choose it), then $restart.",
      (terminalApp || bridgeBinary, FullDiskAccessSteps.addByHand) =>
        'Privacy & Security › Full Disk Access: press +, choose it, then "Bypass System Protections" '
            "(red warning is normal); $restart.",
    };
    return "Full Disk Access is off for $subject.\n"
        "Without it, macOS stops agents at folder prompts you can't answer from your phone.\n"
        "$instructions";
  }

  String reminder({required FullDiskAccessSteps steps}) {
    final instructions = switch ((this, steps)) {
      (remoteLogin, FullDiskAccessSteps.turnOnInList || FullDiskAccessSteps.addByHand) =>
        "Turn it on in $settingsPath.",
      (terminalApp || bridgeBinary, FullDiskAccessSteps.turnOnInList) =>
        "Turn it on (or add it with +) in $settingsPath.",
      (terminalApp || bridgeBinary, FullDiskAccessSteps.addByHand) =>
        'Add it with +, then "Bypass System Protections", in $settingsPath.',
    };
    return "Full Disk Access is off for $subject: agents may wait at macOS prompts. $instructions";
  }
}

/// Tells a command-line bridge user on macOS that Full Disk Access is off,
/// because agents then stop at macOS folder prompts nobody on the phone can
/// answer.
///
/// It asks to open System Settings only right after an interactive login,
/// when the user is at the keyboard anyway, and never over SSH, where the pane
/// would open on a screen the user can't see. Every other start prints one
/// line and never waits.
class FullDiskAccessPromptService({
  required final PlatformOs _platform,
  required final FullDiskAccessSteps _steps,
  required final Map<String, String> _environment,
  required final TerminalPromptRepository _prompt,
  required final SystemSettingsRepository _systemSettings,
  required final StartAbortSignal _abortSignal,
}) {
  Future<void> remind({required bool accessOpen, required bool interactiveLogin}) async {
    switch (_platform) {
      case PlatformOs.macos:
        break;
      case PlatformOs.linux:
      case PlatformOs.windows:
        return;
    }
    // Startup is being stopped (Ctrl+C or SIGTERM): no reminder, no question.
    if (accessOpen || _abortSignal.isAborted) return;

    final isInteractive = _prompt.isInteractive;
    final host = FullDiskAccessHost.detect(environment: _environment, isInteractive: isInteractive);
    if (!interactiveLogin || !isInteractive) {
      _prompt.showLine(message: host.reminder(steps: _steps));
      return;
    }

    switch (host) {
      case FullDiskAccessHost.remoteLogin:
        // System Settings would open on the Mac's own screen, which an SSH
        // user can't see: explain without offering to open it.
        _prompt.showLine(message: host.explanation(steps: _steps));
        return;
      case FullDiskAccessHost.terminalApp:
      case FullDiskAccessHost.bridgeBinary:
        break;
    }
    final open = await _prompt.askOpenSystemSettings(
      explanation: host.explanation(steps: _steps),
      cancel: _abortSignal.whenAborted,
    );
    if (!open || _abortSignal.isAborted) return;
    try {
      await _systemSettings.openFullDiskAccess();
    } on Object catch (error, stackTrace) {
      Log.w("Could not open System Settings for Full Disk Access", error, stackTrace);
    }
  }
}
