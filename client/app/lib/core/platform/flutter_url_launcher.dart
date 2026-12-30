import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:url_launcher/url_launcher.dart";

@LazySingleton(as: UrlLauncher)
class FlutterUrlLauncher() implements UrlLauncher {
  @override
  Future<bool> launch(Uri url, {UrlLaunchMode mode = UrlLaunchMode.externalApp}) async {
    try {
      return await launchUrl(
        url,
        mode: switch (mode) {
          UrlLaunchMode.externalApp => LaunchMode.externalApplication,
          UrlLaunchMode.inAppBrowser => LaunchMode.inAppBrowserView,
        },
      );
    } on Object catch (error, stackTrace) {
      // Android throws (rather than returning false) when no app can open the
      // address.
      // Any field of the error may contain an OAuth or transcript-derived URL, so
      // only its type is logged.
      logw(
        "Failed to open an address (${url.diagnosticOrigin}; ${error.runtimeType.toString()})",
        null,
        stackTrace,
      );
      return false;
    }
  }
}
