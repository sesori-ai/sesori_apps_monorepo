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
  /// together; any other answer, or anything thrown, is a
  /// [DesktopLinkEmailUnexpected]. Never throws. Response bodies can carry the
  /// address, so nothing here logs one.
  Future<DesktopLinkEmailResult> send() async {
    final ApiResponse<DesktopLinkEmailApiResponse> response;
    try {
      response = await _api.send();
    } on TimeoutException catch (error, stackTrace) {
      logw("Emailing the desktop link timed out", error, stackTrace);
      return const DesktopLinkEmailNotSent(reason: DesktopLinkEmailNotSentReason.sendFailed);
    } on Object catch (error, stackTrace) {
      // An empty success body fails to parse before the client can wrap it.
      return DesktopLinkEmailThrown(cause: error, stackTrace: stackTrace);
    }
    return switch (response) {
      SuccessResponse(:final data) when data.email.trim().isNotEmpty => DesktopLinkEmailSent(email: data.email),
      SuccessResponse() => DesktopLinkEmailBlankAddress(stackTrace: StackTrace.current),
      ErrorResponse(:final error) => _failure(error: error),
    };
  }

  static DesktopLinkEmailResult _failure({required ApiError error}) => switch (error) {
    NonSuccessCodeError(:final errorCode, :final rawErrorString) => _refusal(
      status: errorCode,
      errorKind: _errorKind(rawErrorString: rawErrorString),
    ),
    DartHttpClientError(:final innerError) => _networkFailure(innerError: innerError),
    JsonParsingError() || EmptyResponseError() => DesktopLinkEmailUnreadableResponse(stackTrace: StackTrace.current),
    NotAuthenticatedError() => DesktopLinkEmailNotAuthenticated(stackTrace: StackTrace.current),
    GenericError() => DesktopLinkEmailClientFailure(stackTrace: StackTrace.current),
  };

  static DesktopLinkEmailResult _refusal({required int status, required DesktopLinkEmailApiErrorKind? errorKind}) {
    final reason = switch ((status, errorKind)) {
      (409, DesktopLinkEmailApiErrorKind.accountEmailMissing) => DesktopLinkEmailNotSentReason.accountEmailMissing,
      (429, DesktopLinkEmailApiErrorKind.quotaExceeded) => DesktopLinkEmailNotSentReason.dailyLimitReached,
      (502, DesktopLinkEmailApiErrorKind.badGateway) => DesktopLinkEmailNotSentReason.sendFailed,
      _ => null,
    };
    if (reason != null) {
      if (reason == DesktopLinkEmailNotSentReason.sendFailed) logw("Emailing the desktop link failed: HTTP 502");
      return DesktopLinkEmailNotSent(reason: reason);
    }
    return switch (errorKind) {
      final kind? => DesktopLinkEmailUnknownRefusal(
        status: status,
        serverError: kind.wireValue,
        stackTrace: StackTrace.current,
      ),
      null => DesktopLinkEmailUnreadableRefusal(status: status, stackTrace: StackTrace.current),
    };
  }

  static DesktopLinkEmailResult _networkFailure({required Object innerError}) {
    // A network failure has no response body.
    logw("Emailing the desktop link failed on the network", innerError);
    return const DesktopLinkEmailNotSent(reason: DesktopLinkEmailNotSentReason.sendFailed);
  }

  /// The error a refusal names; null when the body is missing or not the
  /// server's error shape.
  static DesktopLinkEmailApiErrorKind? _errorKind({required String? rawErrorString}) {
    if (rawErrorString == null) return null;
    try {
      return DesktopLinkEmailApiError.fromJson(jsonDecodeMap(rawErrorString)).error;
    } on Object catch (error) {
      // The parse error can quote the body, so only its type is logged.
      logw("Desktop link email error body did not parse: ${error.runtimeType.toString()}");
      return null;
    }
  }
}
