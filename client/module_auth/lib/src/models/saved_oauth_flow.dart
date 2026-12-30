import "package:sesori_shared/sesori_shared.dart";

import "oauth_handoff.dart";

/// A started browser sign-in as kept on this device, so it survives a restart
/// of the app.
final class const SavedOAuthFlow({
  required final OAuthProvider provider,
  required final OAuthHandoff handoff,
});
