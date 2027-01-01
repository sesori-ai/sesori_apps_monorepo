import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

const _sessionTokenHeader = "X-Sesori-Session-Token";
const _requestDeadline = Duration(seconds: 20);

/// The status request is held open by the server until there is a result.
const _statusDeadline = Duration(seconds: 35);

/// The auth server's account deletion routes: a proof that it's the account's
/// owner gives a pass, and the pass deletes the account.
@lazySingleton
class AccountDeletionApi({required final AuthenticatedHttpApiClient _client}) {
  Future<ApiResponse<AuthMeResponse>> me() => _client
      .get(
        Uri.parse("$authBaseUrl/auth/me"),
        fromJson: (dynamic json) => AuthMeResponse.fromJson(jsonCastMap(json)),
      )
      .timeout(_requestDeadline);

  Future<ApiResponse<AccountDeletionBrowserResponse>> startBrowserProof({
    required String sessionToken,
    required AuthInitRequest request,
  }) => _client
      .post(
        Uri.parse("$authBaseUrl/auth/account-deletion/browser"),
        headers: {_sessionTokenHeader: sessionToken},
        body: request.toJson(),
        fromJson: (dynamic json) => AccountDeletionBrowserResponse.fromJson(jsonCastMap(json)),
      )
      .timeout(_requestDeadline);

  Future<ApiResponse<AccountDeletionBrowserStatus>> browserProofStatus({required String sessionToken}) => _client
      .get(
        Uri.parse("$authBaseUrl/auth/account-deletion/browser/status"),
        headers: {_sessionTokenHeader: sessionToken},
        fromJson: (dynamic json) => AccountDeletionBrowserStatus.fromJson(jsonCastMap(json)),
      )
      .timeout(_statusDeadline);

  Future<ApiResponse<AccountDeletionPassResponse>> proveWithApple({required AccountDeletionAppleRequest request}) =>
      _prove(method: "apple", body: request.toJson());

  Future<ApiResponse<AccountDeletionPassResponse>> proveWithPassword({
    required AccountDeletionPasswordRequest request,
  }) => _prove(method: "password", body: request.toJson());

  Future<ApiResponse<AccountDeletionPassResponse>> _prove({
    required String method,
    required Map<String, dynamic> body,
  }) => _client
      .post(
        Uri.parse("$authBaseUrl/auth/account-deletion/$method"),
        body: body,
        fromJson: (dynamic json) => AccountDeletionPassResponse.fromJson(jsonCastMap(json)),
      )
      .timeout(_requestDeadline);

  Future<ApiResponse<DeleteAccountResponse>> deleteAccount({required DeleteAccountRequest request}) => _client
      .post(
        Uri.parse("$authBaseUrl/auth/account-deletion"),
        body: request.toJson(),
        fromJson: (dynamic json) => DeleteAccountResponse.fromJson(jsonCastMap(json)),
      )
      .timeout(_requestDeadline);
}
