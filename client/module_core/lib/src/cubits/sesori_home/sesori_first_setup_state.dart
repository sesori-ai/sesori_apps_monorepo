import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "sesori_first_setup_state.freezed.dart";

/// Which page of the first setup is open over Sesori's first run.
@Freezed()
sealed class SesoriFirstSetupState with _$SesoriFirstSetupState {
  /// None: the first run itself shows.
  const factory closed() = SesoriFirstSetupClosed;

  /// Picking between the suggested tools, of which the computer can install
  /// [installable].
  const factory choosing({required Set<String> installable}) = SesoriFirstSetupChoosing;

  /// Setting one tool up.
  const factory tool({required String pluginId, required SesoriFirstSetupStep step}) = SesoriFirstSetupTool;
}

/// How far a tool's setup is, as the computer reports it. Signing in happens
/// within [SesoriFirstSetupSignIn] and is `PluginManagementCubit`'s.
@Freezed()
sealed class SesoriFirstSetupStep with _$SesoriFirstSetupStep {
  /// The computer has not said yet how the tool is.
  const factory checking() = SesoriFirstSetupChecking;
  const factory installing() = SesoriFirstSetupInstalling;
  const factory installFailed({required SesoriInstallProblem problem}) = SesoriFirstSetupInstallFailed;

  /// The computer's bridge can't install this tool, or [update] an old one, so
  /// the user does.
  const factory installByHand({required bool update}) = SesoriFirstSetupInstallByHand;
  const factory signIn() = SesoriFirstSetupSignIn;

  /// The tool is there and can't start, such as while it is turned off. [hint]
  /// is what the computer says to do about it, and [tried] whether a start from
  /// here did not help.
  const factory blocked({
    required SesoriHarnessUnavailableReason? reason,
    required String? hint,
    required bool tried,
  }) = SesoriFirstSetupBlocked;

  /// Something this page can't help with, as the computer takes no start for
  /// the tool.
  const factory needsSettings({required SesoriHarnessUnavailableReason? reason}) = SesoriFirstSetupNeedsSettings;
  const factory ready() = SesoriFirstSetupReady;
}

/// Why a tool did not install.
enum SesoriInstallProblem() {
  /// The install ran and did not finish.
  stopped,

  /// The computer did not start it, such as while it is busy with the tool.
  refused,
}
