import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "di/injection.dart";
import "routing/desktop_router.dart";

/// Desktop-shell entry point for outbound links, including transcript links.
Future<bool> openDesktopExternalLink({required Uri url, required UrlLaunchMode mode}) => launchExternalLink(
  launcher: getIt<UrlLauncher>(),
  navigatorKey: desktopRootNavigatorKey,
  url: url,
  mode: mode,
);
