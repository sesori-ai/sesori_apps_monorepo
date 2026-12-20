import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/system_settings_api.dart";
import "../foundation/ssh_session.dart";
import "../server/repositories/terminal_prompt_repository.dart";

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
    FullDiskAccessHost.terminalApp => "quit and reopen the terminal and start sesori-bridge again",
    FullDiskAccessHost.remoteLogin => "start sesori-bridge again",
    FullDiskAccessHost.bridgeBinary => "restart it",
  };

  /// Where the switch lives. Remote Login has its own, under Sharing.
  String get settingsPath => switch (this) {
    FullDiskAccessHost.terminalApp ||
    FullDiskAccessHost.bridgeBinary => "System Settings › Privacy & Security › Full Disk Access",
    FullDiskAccessHost.remoteLogin =>
      "System Settings › General › Sharing › Remote Login (ⓘ) › Allow full disk access for remote users",
  };

  SystemSettingsPane get settingsPane => switch (this) {
    FullDiskAccessHost.terminalApp || FullDiskAccessHost.bridgeBinary => SystemSettingsPane.fullDiskAccess,
    FullDiskAccessHost.remoteLogin => SystemSettingsPane.sharing,
  };

  String get explanation =>
      "Full Disk Access is off for $subject.\n"
      "When an agent opens a folder like Desktop or Documents, macOS asks on this Mac.\n"
      "If you're on your phone, nobody can answer, and the agent waits.\n"
      "Turn it on in $settingsPath, then $restart.";

  String get reminder =>
      "Full Disk Access is off for $subject: agents may wait at macOS prompts. "
      "See $settingsPath.";
}

/// Tells a command-line bridge user on macOS that Full Disk Access is off,
/// because agents then stop at macOS folder prompts nobody on the phone can
/// answer.
///
/// It asks to open System Settings only right after an interactive login,
/// when the user is at the keyboard anyway. Every other start prints one line
/// and never waits.
class FullDiskAccessPromptService({
  required final PlatformOs _platform,
  required final Map<String, String> _environment,
  required final TerminalPromptRepository _prompt,
  required final SystemSettingsApi _systemSettings,
}) {
  Future<void> remind({required bool accessOpen, required bool interactiveLogin}) async {
    switch (_platform) {
      case PlatformOs.macos:
        break;
      case PlatformOs.linux:
      case PlatformOs.windows:
        return;
    }
    if (accessOpen) return;

    final isInteractive = _prompt.isInteractive;
    final host = FullDiskAccessHost.detect(environment: _environment, isInteractive: isInteractive);
    if (!interactiveLogin || !isInteractive) {
      _prompt.showLine(message: host.reminder);
      return;
    }

    if (!await _prompt.askOpenSystemSettings(explanation: host.explanation)) return;
    try {
      await _systemSettings.open(pane: host.settingsPane);
    } on Object catch (error, stackTrace) {
      Log.w("Could not open System Settings for Full Disk Access", error, stackTrace);
    }
  }
}
