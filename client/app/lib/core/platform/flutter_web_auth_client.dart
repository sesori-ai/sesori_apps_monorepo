import "package:flutter/services.dart";
import "package:flutter_web_auth_2/flutter_web_auth_2.dart";
import "package:injectable/injectable.dart";

/// PROTOTYPE ONLY (proposal/mcp-signin-ux walkthrough): headless simulators take no native taps, so the
/// walkthrough can skip the ASWebAuthenticationSession consent alert ("ephemeral") or act as if the user
/// closed the browser ("cancel").
const _walkthroughWebAuth = String.fromEnvironment("SESORI_WALKTHROUGH_WEB_AUTH");

@lazySingleton
class FlutterWebAuthClient() {
  Future<String> authenticate({required String url, required String callbackUrlScheme}) async {
    if (_walkthroughWebAuth == "cancel") {
      await Future<void>.delayed(const Duration(seconds: 3));
      throw PlatformException(code: "CANCELED", message: "User canceled login (simulated)");
    }
    return FlutterWebAuth2.authenticate(
      url: url,
      callbackUrlScheme: callbackUrlScheme,
      options: FlutterWebAuth2Options(preferEphemeral: _walkthroughWebAuth == "ephemeral"),
    );
  }
}
