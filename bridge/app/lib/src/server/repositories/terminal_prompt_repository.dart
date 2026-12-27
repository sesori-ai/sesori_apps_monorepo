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
  /// explicit yes opens it: Enter, any other answer, EOF, a missing terminal
  /// and [cancel] completing first (shutdown) all skip. The wait never blocks
  /// the isolate, so Ctrl+C still stops the bridge.
  Future<bool> askOpenSystemSettings({required String explanation, required Future<void> cancel}) async {
    if (!_api.isInteractive) return false;
    final answer = await _api.readLineUnlessCancelled(
      message: '$explanation\nOpen System Settings now? [y/N]',
      cancel: cancel,
    );
    return _isYes(answer: answer);
  }

  void showLine({required String message}) => _api.writeLine(message: message);

  Future<TerminalPromptDecision> _askYesNo({required String message}) async {
    if (!_api.isInteractive) {
      return TerminalPromptDecision.nonInteractive;
    }

    final rawAnswer = await _api.readLine(message: message);
    return _isYes(answer: rawAnswer) ? TerminalPromptDecision.replace : TerminalPromptDecision.decline;
  }

  bool _isYes({required String? answer}) {
    final normalized = answer?.trim().toLowerCase();
    return normalized == 'y' || normalized == 'yes';
  }

  /// Returns null at EOF.
  Future<String?> askLoginMethod() => _api.readLine(
    message: 'Select login method: [1] GitHub [2] Google [3] Apple [4] Email\nEnter choice (1-4): ',
  );

  Future<({String email, String password})> promptForEmailCredentials() async {
    if (!_api.isInteractive) {
      // No usable terminal (e.g. a legacy post-update relaunch): fail with clear
      // guidance instead of blocking on stdin for credentials no one can enter.
      throw Exception(
        'Email login required, but no interactive terminal is available. '
        'Run sesori-bridge again from a terminal to log in.',
      );
    }

    final email = await _api.readLine(message: "Email: ");
    if (email == null) {
      throw Exception('EOF reached while reading email');
    }

    final password = await _api.readLine(
      message: "Password: ",
      disableEcho: true, // to not print the pwd to console as user is writing
    );
    if (password == null) {
      throw Exception('EOF reached while reading password');
    }

    return (email: email, password: password);
  }
}
