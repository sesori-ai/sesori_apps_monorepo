import '../api/terminal_prompt_api.dart';
import '../foundation/bridge_replace_prompt.dart';
import '../foundation/terminal_prompt_decision.dart';

class TerminalPromptRepository({required final TerminalPromptApi _api}) implements BridgeReplacePrompt {
  @override
  Future<TerminalPromptDecision> askReplaceExistingBridge({required int bridgeCount}) async {
    return await _askYesNo(
      message: '${BridgeReplacePrompt.replaceExistingBridgeMessage} [y/N]',
    );
  }

  @override
  Future<TerminalPromptDecision> askReplaceStartingBridge({required int holderPid}) async {
    return await _askYesNo(
      message: '${BridgeReplacePrompt.replaceStartingBridgeMessage(holderPid: holderPid)} [y/N]',
    );
  }

  Future<TerminalPromptDecision> askStopBridgesBeforeLogout({required int bridgeCount}) async {
    return await _askYesNo(
      message: '$bridgeCount bridge instance(s) are currently running. Stop them before logging out? [y/N]',
    );
  }

  bool get isInteractive => _api.isInteractive;

  /// Prints [explanation], then asks whether to open System Settings. Only an
  /// explicit yes opens it: Enter, any other answer, EOF and a missing terminal
  /// all skip.
  Future<bool> askOpenSystemSettings({required String explanation}) async {
    final decision = await _askYesNo(message: '$explanation\nOpen System Settings now? [y/N]');
    switch (decision) {
      case TerminalPromptDecision.replace:
        return true;
      case TerminalPromptDecision.decline:
      case TerminalPromptDecision.nonInteractive:
        return false;
    }
  }

  void showLine({required String message}) => _api.writeLine(message: message);

  Future<TerminalPromptDecision> _askYesNo({required String message}) async {
    if (!_api.isInteractive) {
      return TerminalPromptDecision.nonInteractive;
    }

    final rawAnswer = _api.readLine(message: message);
    final answer = rawAnswer?.trim().toLowerCase();
    if (answer == 'y' || answer == 'yes') {
      return TerminalPromptDecision.replace;
    }
    return TerminalPromptDecision.decline;
  }

  ({String email, String password}) promptForEmailCredentials() {
    if (!_api.isInteractive) {
      // No usable terminal (e.g. a legacy post-update relaunch): fail with clear
      // guidance instead of blocking on stdin for credentials no one can enter.
      throw Exception(
        'Email login required, but no interactive terminal is available. '
        'Run sesori-bridge again from a terminal to log in.',
      );
    }

    final email = _api.readLine(message: "Email: ");
    if (email == null) {
      throw Exception('EOF reached while reading email');
    }

    final password = _api.readLine(
      message: "Password: ",
      disableEcho: true, // to not print the pwd to console as user is writing
    );
    if (password == null) {
      throw Exception('EOF reached while reading password');
    }

    return (email: email, password: password);
  }
}
