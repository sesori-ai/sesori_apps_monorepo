import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/desktop_link_email_api.dart";
import "../logging/logging.dart";
import "models/desktop_link_email_result.dart";

@lazySingleton
class DesktopLinkEmailRepository({required final DesktopLinkEmailApi _api}) {
  /// Asks the auth server to email the Sesori Desktop link to the account's
  /// own address. Each known refusal is matched by its status and error
  /// together; any other answer is [DesktopLinkEmailUnexpected].
  Future<DesktopLinkEmailResult> send() async {
    final ApiResponse<DesktopLinkEmailApiResponse> response;
    try {
      response = await _api.send();
    } on TimeoutException catch (error, stackTrace) {
      logw("Emailing the desktop link timed out", error, stackTrace);
      return const DesktopLinkEmailNotSent(reason: DesktopLinkEmailNotSentReason.sendFailed);
    }
    return switch (response) {
      SuccessResponse(:final data) => DesktopLinkEmailSent(email: data.email),
      ErrorResponse(:final error) => _failure(error: error),
    };
  }

  static DesktopLinkEmailResult _failure({required ApiError error}) {
    final reason = switch (error) {
      NonSuccessCodeError(:final errorCode, :final rawErrorString) => switch ((
        errorCode,
        _errorKind(rawErrorString: rawErrorString),
      )) {
        (409, DesktopLinkEmailApiErrorKind.accountEmailMissing) => DesktopLinkEmailNotSentReason.accountEmailMissing,
        (429, DesktopLinkEmailApiErrorKind.quotaExceeded) => DesktopLinkEmailNotSentReason.dailyLimitReached,
        (502, DesktopLinkEmailApiErrorKind.badGateway) => DesktopLinkEmailNotSentReason.sendFailed,
        _ => null,
      },
      DartHttpClientError() => DesktopLinkEmailNotSentReason.sendFailed,
      JsonParsingError() || GenericError() || NotAuthenticatedError() || EmptyResponseError() => null,
    };
    if (reason == null) return DesktopLinkEmailUnexpected(error: error, stackTrace: StackTrace.current);
    if (reason == DesktopLinkEmailNotSentReason.sendFailed) logw("Emailing the desktop link failed", error);
    return DesktopLinkEmailNotSent(reason: reason);
  }

  /// The error a refusal names; null when the body is missing or not the
  /// server's error shape, which leaves the refusal unexpected.
  static DesktopLinkEmailApiErrorKind? _errorKind({required String? rawErrorString}) {
    if (rawErrorString == null) return null;
    try {
      return DesktopLinkEmailApiError.fromJson(jsonDecodeMap(rawErrorString)).error;
    } on Object catch (error, stackTrace) {
      logw("Desktop link email error body did not parse", error, stackTrace);
      return null;
    }
  }
}
