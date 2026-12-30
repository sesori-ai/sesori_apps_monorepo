import "package:flutter/services.dart";
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:url_launcher/url_launcher.dart";

/// Desktop [UrlLauncher] — opens URLs and local file resources in their system default application.
///
/// The OAuth browser open goes through this adapter; the bridge workspace's
/// own browser opener must never be imported by the desktop shell.
@LazySingleton(as: UrlLauncher)
class DesktopUrlLauncher() implements UrlLauncher {
  /// Desktop platforms have no in-app browser surface, so
  /// [UrlLaunchMode.inAppBrowser] degrades to the system browser.
  @override
  Future<bool> launch(Uri url, {UrlLaunchMode mode = UrlLaunchMode.externalApp}) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } on Object catch (error, stackTrace) {
      // launchUrl throws (rather than returning false) when no default
      // application is configured, e.g. a Linux box without xdg-open. Callers
      // only see the boolean, so log the cause before degrading.
      // The error itself may contain an OAuth or transcript-derived URL, so only
      // its type and code are logged.
      final code = error is PlatformException ? ", code=${error.code}" : "";
      logw(
        "Failed to open a desktop resource (${url.diagnosticOrigin}; ${error.runtimeType.toString()}$code)",
        null,
        stackTrace,
      );
      return false;
    }
  }
}
