import "dart:async";
import "dart:io" show TlsException;
import "dart:math";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/account_deletion_api.dart";
import "../logging/logging.dart";
import "models/account_deletion_models.dart";

@lazySingleton
class AccountDeletionRepository({
  required final AccountDeletionApi _api,
  required final OAuthDeviceDescriptorProvider _deviceDescriptorProvider,
}) {
  /// Whether this server can delete the signed-in account.
  Future<bool> isOffered() async => switch (await _answerOf(request: _api.me())) {
    SuccessResponse(:final data) => data.accountDeletion,
    ErrorResponse() => false,
  };

  /// Null when the server gave no sign-in page.
  Future<AccountDeletionBrowserProof?> startBrowserProof() async {
    final descriptor = await _deviceDescriptorProvider.describe();
    // A new one for each attempt: a finished attempt's token stays finished.
    final sessionToken = _newSessionToken();
    final response = await _answerOf(
      request: _api.startBrowserProof(
        sessionToken: sessionToken,
        request: AuthInitRequest(clientType: descriptor.clientType, device: descriptor.device),
      ),
    );
    switch (response) {
      case SuccessResponse(:final data):
        return AccountDeletionBrowserProof(
          sessionToken: sessionToken,
          authUrl: Uri.parse(data.authUrl),
          expiresIn: Duration(seconds: data.expiresIn),
        );
      case ErrorResponse(:final error):
        logw("Failed to start the account deletion sign-in", error);
        return null;
    }
  }

  /// Null while there is no result yet, also when the server didn't answer.
  Future<AccountProof?> readBrowserProof({required String sessionToken}) async {
    final response = await _answerOf(request: _api.browserProofStatus(sessionToken: sessionToken));
    switch (response) {
      case SuccessResponse(:final data):
        return switch (data) {
          AccountDeletionBrowserPending() => null,
          AccountDeletionBrowserComplete(:final deletionPass) => AccountProofPassed(deletionPass: deletionPass),
          AccountDeletionBrowserDifferentAccount() => const AccountProofDifferentAccount(),
          AccountDeletionBrowserDenied() || AccountDeletionBrowserExpired() => const AccountProofWithdrawn(),
          AccountDeletionBrowserError() => const AccountProofFailed(),
        };
      case ErrorResponse(error: (DartHttpClientError() || NotAuthenticatedError()) && final error):
        logw("No answer about the account deletion sign-in; asking again", error);
        return null;
      case ErrorResponse(error: NonSuccessCodeError(:final errorCode) && final error)
          when errorCode == 401 || errorCode >= 500:
        logw("No answer about the account deletion sign-in; asking again", error);
        return null;
      case ErrorResponse(:final error):
        logw("Failed to read the account deletion sign-in", error);
        return const AccountProofFailed();
    }
  }

  Future<AccountProof> proveWithApple({required AppleSignInProof proof}) async => _proofFrom(
    response: await _answerOf(
      request: _api.proveWithApple(
        request: AccountDeletionAppleRequest(
          idToken: proof.idToken,
          nonce: proof.nonce,
          authorizationCode: proof.authorizationCode,
        ),
      ),
    ),
    rejected: const AccountProofFailed(),
  );

  Future<AccountProof> proveWithPassword({required String password}) async => _proofFrom(
    response: await _answerOf(
      request: _api.proveWithPassword(request: AccountDeletionPasswordRequest(password: password)),
    ),
    rejected: const AccountProofWrongPassword(),
  );

  AccountProof _proofFrom({
    required ApiResponse<AccountDeletionPassResponse> response,
    required AccountProof rejected,
  }) {
    switch (response) {
      case SuccessResponse(:final data):
        return AccountProofPassed(deletionPass: data.deletionPass);
      case ErrorResponse(:final error):
        logw("The proof for deleting the account was refused", error);
        return switch (_codeOf(error: error)) {
          AccountDeletionErrorCode.differentAccount => const AccountProofDifferentAccount(),
          AccountDeletionErrorCode.proofRejected => rejected,
          AccountDeletionErrorCode.deletionPassInvalid ||
          AccountDeletionErrorCode.unknown ||
          null => const AccountProofFailed(),
        };
    }
  }

  Future<AccountDeletionAnswer> deleteAccount({required String deletionPass}) async {
    final response = await _answerOf(
      request: _api.deleteAccount(request: DeleteAccountRequest(deletionPass: deletionPass)),
    );
    switch (response) {
      case SuccessResponse(:final data):
        return AccountDeletionDone(appleAccess: data.appleAccess);
      // An unreadable answer may be a network's own page, not the server's.
      case ErrorResponse(error: (DartHttpClientError() || JsonParsingError()) && final error):
        logw("Deleting the account got no answer", error);
        return const AccountDeletionUnanswered();
      case ErrorResponse(error: (NotAuthenticatedError() || NonSuccessCodeError(errorCode: 401)) && final error):
        logw("Deleting the account had no valid session", error);
        return const AccountDeletionNotAuthenticated();
      case ErrorResponse(:final error):
        logw("Deleting the account was refused", error);
        return switch (_codeOf(error: error)) {
          // Without a code it isn't the server's own answer, but for example a
          // gateway's, and the request may have reached the server.
          null => const AccountDeletionUnanswered(),
          AccountDeletionErrorCode.deletionPassInvalid => const AccountDeletionPassInvalid(),
          AccountDeletionErrorCode.differentAccount ||
          AccountDeletionErrorCode.proofRejected ||
          AccountDeletionErrorCode.unknown => const AccountDeletionRefused(),
        };
    }
  }

  /// Null when the answer has no code.
  AccountDeletionErrorCode? _codeOf({required ApiError error}) {
    if (error case NonSuccessCodeError(:final rawErrorString?)) {
      try {
        return AccountDeletionErrorResponse.fromJson(jsonDecodeMap(rawErrorString)).error;
      } on Object catch (parseError) {
        logw("The auth server's refusal has no readable code", parseError);
      }
    }
    return null;
  }

  /// The client lets a timeout and a connection lost during the TLS handshake
  /// through; both mean there was no answer.
  Future<ApiResponse<T>> _answerOf<T>({required Future<ApiResponse<T>> request}) async {
    try {
      return await request;
    } on TimeoutException catch (error) {
      return ApiResponse.error(ApiError.dartHttpClient(error));
    } on TlsException catch (error) {
      return ApiResponse.error(ApiError.dartHttpClient(error));
    }
  }
}

String _newSessionToken() {
  final random = Random.secure();
  return List.generate(32, (_) => random.nextInt(256).toRadixString(16).padLeft(2, "0")).join();
}
