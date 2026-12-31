import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "di/injection.dart";
import "routing/app_router.dart";

/// The mobile shell's single entry point for outbound links from presentation
/// code: markdown link taps, support and contact links, booking a call.
Future<bool> openExternalLink({required Uri url, required UrlLaunchMode mode}) => launchExternalLink(
  launcher: getIt<UrlLauncher>(),
  navigatorKey: appRootNavigatorKey,
  url: url,
  mode: mode,
);
