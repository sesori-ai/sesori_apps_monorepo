import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";

/// Why "Restart to update" can't run while [activity] holds the controls, or
/// null when it can. A blocked tap shows this rather than doing nothing.
String? desktopRestartLockedReason({required AppLocalizations loc, required BridgeControlActivity activity}) =>
    switch (activity) {
      BridgeControlActivity.idle => null,
      BridgeControlActivity.toggling => loc.desktopUpdatesRestartLockedToggling,
      BridgeControlActivity.signingOut => loc.desktopUpdatesRestartLockedSigningOut,
      BridgeControlActivity.configuringLaunchAtLogin => loc.desktopUpdatesRestartLockedLaunchAtLogin,
      BridgeControlActivity.quitting => loc.desktopUpdatesRestartLockedQuitting,
      BridgeControlActivity.checkingRestart => loc.desktopUpdatesRestartChecking,
      BridgeControlActivity.restartingToUpdate => loc.desktopUpdatesRestartLockedRestarting,
    };
