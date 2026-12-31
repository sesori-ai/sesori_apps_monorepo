import "dart:convert";
import "dart:math";

import "package:crypto/crypto.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sign_in_with_apple/sign_in_with_apple.dart";

/// Shows Apple's sign-in sheet. Null when the user closed it; the id token is
/// null when Apple gave none.
Future<({String? idToken, String nonce, String? authorizationCode})?> showAppleSignInSheet({
  required List<AppleIDAuthorizationScopes> scopes,
}) async {
  final rawNonce = _generateNonce();
  try {
    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: scopes,
      nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
    );
    final code = credential.authorizationCode;
    return (idToken: credential.identityToken, nonce: rawNonce, authorizationCode: code.isEmpty ? null : code);
  } on SignInWithAppleAuthorizationException catch (error) {
    if (error.code != AuthorizationErrorCode.canceled) rethrow;
    logd("Apple Sign-In cancelled by user");
    return null;
  }
}

/// The sheet as the proof that deletes an Apple account.
Future<AppleSignInProof?> showAppleDeletionSheet() async {
  final credential = await showAppleSignInSheet(scopes: const []);
  if (credential == null) return null;
  final idToken = credential.idToken;
  if (idToken == null) throw StateError("Apple gave no identity token");
  return AppleSignInProof(
    idToken: idToken,
    nonce: credential.nonce,
    authorizationCode: credential.authorizationCode,
  );
}

String _generateNonce() {
  const charset = "0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._";
  final random = Random.secure();
  return List.generate(32, (_) => charset[random.nextInt(charset.length)]).join();
}
