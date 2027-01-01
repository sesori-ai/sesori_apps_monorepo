import "package:freezed_annotation/freezed_annotation.dart";

part "account_deletion.freezed.dart";
part "account_deletion.g.dart";

/// Answer of `POST /auth/account-deletion/browser`. The request's body is an
/// `AuthInitRequest`, as for a sign-in.
@Freezed(fromJson: true, toJson: false)
sealed class AccountDeletionBrowserResponse with _$AccountDeletionBrowserResponse {
  const factory({
    required String authUrl,

    /// Seconds.
    required int expiresIn,
  }) = _AccountDeletionBrowserResponse;

  factory fromJson(Map<String, dynamic> json) => _$AccountDeletionBrowserResponseFromJson(json);
}

/// Answer of `GET /auth/account-deletion/browser/status`. Everything but
/// [AccountDeletionBrowserPending] is final.
@Freezed(unionKey: "status", unionValueCase: FreezedUnionCase.snake, fromJson: true, toJson: false)
sealed class AccountDeletionBrowserStatus with _$AccountDeletionBrowserStatus {
  const factory pending() = AccountDeletionBrowserPending;
  const factory complete({required String deletionPass}) = AccountDeletionBrowserComplete;
  const factory differentAccount() = AccountDeletionBrowserDifferentAccount;
  const factory denied() = AccountDeletionBrowserDenied;
  const factory expired() = AccountDeletionBrowserExpired;
  const factory error() = AccountDeletionBrowserError;

  factory fromJson(Map<String, dynamic> json) => _$AccountDeletionBrowserStatusFromJson(json);
}

@Freezed(fromJson: false, toJson: true)
sealed class AccountDeletionAppleRequest with _$AccountDeletionAppleRequest {
  const factory({
    required String idToken,
    required String nonce,

    /// Lets the server remove Sesori's access at Apple. The sheet may give none.
    @JsonKey(includeIfNull: false) required String? authorizationCode,
  }) = _AccountDeletionAppleRequest;
}

@Freezed(fromJson: false, toJson: true)
sealed class AccountDeletionPasswordRequest with _$AccountDeletionPasswordRequest {
  const factory({required String password}) = _AccountDeletionPasswordRequest;
}

/// Answer of the Apple and password proofs.
@Freezed(fromJson: true, toJson: false)
sealed class AccountDeletionPassResponse with _$AccountDeletionPassResponse {
  const factory({required String deletionPass}) = _AccountDeletionPassResponse;

  factory fromJson(Map<String, dynamic> json) => _$AccountDeletionPassResponseFromJson(json);
}

@Freezed(fromJson: false, toJson: true)
sealed class DeleteAccountRequest with _$DeleteAccountRequest {
  const factory({required String deletionPass}) = _DeleteAccountRequest;
}

@Freezed(fromJson: true, toJson: false)
sealed class DeleteAccountResponse with _$DeleteAccountResponse {
  const factory({
    @JsonKey(unknownEnumValue: AppleAccess.unknown) required AppleAccess appleAccess,
  }) = _DeleteAccountResponse;

  factory fromJson(Map<String, dynamic> json) => _$DeleteAccountResponseFromJson(json);
}

/// What became of Sesori's access to a deleted account's Apple sign-in.
@JsonEnum(fieldRename: FieldRename.snake)
enum AppleAccess() {
  removed,

  /// Apple didn't confirm it.
  notRemoved,

  /// The account had no Apple sign-in.
  notApplicable,
  unknown,
}

/// The body of a refused account deletion request.
@Freezed(fromJson: true, toJson: false)
sealed class AccountDeletionErrorResponse with _$AccountDeletionErrorResponse {
  const factory({
    @JsonKey(unknownEnumValue: AccountDeletionErrorCode.unknown) required AccountDeletionErrorCode error,
  }) = _AccountDeletionErrorResponse;

  factory fromJson(Map<String, dynamic> json) => _$AccountDeletionErrorResponseFromJson(json);
}

@JsonEnum(fieldRename: FieldRename.snake)
enum AccountDeletionErrorCode() {
  differentAccount,
  proofRejected,
  deletionPassInvalid,
  unknown,
}
