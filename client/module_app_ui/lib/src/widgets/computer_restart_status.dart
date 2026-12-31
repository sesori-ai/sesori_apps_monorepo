import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "../l10n/app_localizations.dart";

/// What the app says about a computer that restarts into an update, by how
/// long that has taken. It never names a cause, which it can't know.
extension ComputerRestartWording on AppLocalizations {
  String computerRestartTitle({required String computerName, required BridgeRestartStep step}) => switch (step) {
    BridgeRestartStep.restarting => connectionRestartingTitle(computerName),
    BridgeRestartStep.slow => connectionRestartSlowTitle,
    BridgeRestartStep.notBack => connectionRestartNotBackTitle(computerName),
  };

  /// What to do about it; null while the restart takes its usual time.
  String? computerRestartAdvice({
    required String computerName,
    required RestartingApp app,
    required BridgeRestartStep step,
  }) => switch ((step, app)) {
    (BridgeRestartStep.restarting, _) => null,
    (BridgeRestartStep.slow, RestartingApp.sesoriDesktop) => connectionRestartSlowDesktop(computerName),
    (BridgeRestartStep.slow, RestartingApp.bridge) => connectionRestartSlowBridge(computerName),
    (BridgeRestartStep.notBack, RestartingApp.sesoriDesktop) => connectionRestartNotBackDesktop(computerName),
    (BridgeRestartStep.notBack, RestartingApp.bridge) => connectionRestartNotBackBridge(computerName),
  };
}

/// The restart in the middle of a page with no chat to show yet, instead of
/// the computer being offline. The banner says the same over an open chat.
class const ComputerRestartStatus({
  super.key,
  required final String computerName,
  required final RestartingApp app,
  required final BridgeRestartStep step,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        switch (step) {
          BridgeRestartStep.restarting => const PregoActivityIndicator(color: null),
          BridgeRestartStep.slow || BridgeRestartStep.notBack => Icon(
            TablerRegular.alert_triangle,
            size: PregoIconSize.lg,
            color: prego.colors.textWarningPrimary,
          ),
        },
        const SizedBox(height: PregoSpacing.lg),
        Text(
          loc.computerRestartTitle(computerName: computerName, step: step),
          textAlign: TextAlign.center,
          style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary),
        ),
        const SizedBox(height: PregoSpacing.sm),
        Text(
          loc.computerRestartAdvice(computerName: computerName, app: app, step: step) ?? loc.sesoriComputerOfflineBody,
          textAlign: TextAlign.center,
          style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
        ),
      ],
    );
  }
}
