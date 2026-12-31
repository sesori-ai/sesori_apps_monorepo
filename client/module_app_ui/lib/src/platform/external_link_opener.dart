import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";

/// Product-owned policy for opening links from shared presentation code. It
/// tells the user itself when a link doesn't open; the result is only for
/// callers that record an opened link.
typedef ExternalLinkOpener = Future<bool> Function({
  required Uri url,
  required UrlLaunchMode mode,
});

/// Opens [url] through [launcher] for both product shells. A link that doesn't
/// open is logged without its address and answered with [showLinkOpenFailed].
///
/// [mode] picks the presentation: links that hand off to another app (mail,
/// Discord) leave Sesori, while first-party pages can stay in an in-app
/// browser.
Future<bool> launchExternalLink({
  required UrlLauncher launcher,
  required GlobalKey<NavigatorState> navigatorKey,
  required Uri url,
  required UrlLaunchMode mode,
}) async {
  try {
    if (await launcher.launch(url, mode: mode)) return true;
    logw("Could not open external link (${url.diagnosticOrigin})");
  } on Object catch (error, stackTrace) {
    logw("Failed to open external link", ExternalLinkLaunchFailure(url: url, innerError: error), stackTrace);
  }
  showLinkOpenFailed(navigatorKey: navigatorKey);
  return false;
}

/// Says that a link didn't open, above whatever [navigatorKey]'s navigator
/// shows, so it also answers a tap whose own screen or sheet is gone.
void showLinkOpenFailed({required GlobalKey<NavigatorState> navigatorKey}) {
  final overlay = navigatorKey.currentState?.overlay;
  if (overlay == null) {
    logw("Cannot say that a link did not open before the navigator is ready");
    return;
  }
  PregoPopupAlertPresenter.fromOverlayState(overlay).show(
    title: overlay.context.loc.externalLinkOpenFailed,
    variant: PregoPopupAlertsNotificationsVariant.error,
  );
}
