import "package:sesori_shared/sesori_shared.dart" show AppleAccess;

/// What the native Apple sheet returned.
final class const AppleSignInProof({
  required final String idToken,
  required final String nonce,
  required final String? authorizationCode,
});

/// A browser proof the server is waiting for.
final class const AccountDeletionBrowserProof({
  required final String sessionToken,
  required final Uri authUrl,
  required final Duration expiresIn,
});

/// The result of proving that it's the account's owner.
sealed class const AccountProof();

final class const AccountProofPassed({required final String deletionPass}) extends AccountProof;

final class const AccountProofDifferentAccount() extends AccountProof;

final class const AccountProofWrongPassword() extends AccountProof;

/// The user stepped back, or let it expire.
final class const AccountProofWithdrawn() extends AccountProof;

final class const AccountProofFailed() extends AccountProof;

/// The server's answer to one delete request.
sealed class const AccountDeletionAnswer();

final class const AccountDeletionDone({required final AppleAccess appleAccess}) extends AccountDeletionAnswer;

/// The pass expired or was used. Nothing was deleted.
final class const AccountDeletionPassInvalid() extends AccountDeletionAnswer;

/// This request deleted nothing; the same pass may work later.
final class const AccountDeletionRefused() extends AccountDeletionAnswer;

/// The access token was refused, or there was none to send.
final class const AccountDeletionNotAuthenticated() extends AccountDeletionAnswer;

/// The request may have arrived.
final class const AccountDeletionUnanswered() extends AccountDeletionAnswer;
