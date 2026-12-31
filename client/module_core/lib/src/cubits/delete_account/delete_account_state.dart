import "package:freezed_annotation/freezed_annotation.dart";

part "delete_account_state.freezed.dart";

/// Why the user has to prove it's them once more.
enum DeleteAccountProofProblem() {
  differentAccount,
  wrongPassword,
}

@Freezed()
sealed class DeleteAccountState with _$DeleteAccountState {
  /// The server can't delete accounts, or hasn't said so yet.
  const factory unavailable() = DeleteAccountUnavailable;

  /// Not started, or asking for confirmation.
  const factory confirming() = DeleteAccountConfirming;

  const factory signingIn({
    required DeleteAccountProofProblem? problem,

    /// Whether a proof is under way, for example in the browser.
    required bool waiting,
  }) = DeleteAccountSigningIn;

  const factory deleting() = DeleteAccountDeleting;

  /// Nothing was deleted.
  const factory failed() = DeleteAccountFailed;
}
