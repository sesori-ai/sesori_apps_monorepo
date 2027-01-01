import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";

/// Why this computer's bridge can be taken over, on every page that offers it.
String otherBridgeMessage({required AppLocalizations loc, required BridgeControlState state}) {
  if (state.processState is! BridgeProcessContention) return loc.desktopBridgeCopyRuns;
  return state.otherBridgeSurvived ? loc.desktopBridgeOtherStillRuns : loc.desktopBridgeOtherRuns;
}
