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
  /// together; any other answer, or anything thrown, is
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
      return DesktopLinkEmailUnexpected(
        answer: DesktopLinkEmailUnexpectedAnswer(
          kind: DesktopLinkEmailUnexpectedKind.thrown,
          status: null,
          serverError: null,
          thrownType: error.runtimeType.toString(),
        ),
        stackTrace: stackTrace,
      );
    }
    return switch (response) {
      SuccessResponse(:final data) when data.email.trim().isNotEmpty => DesktopLinkEmailSent(email: data.email),
      SuccessResponse() => _unexpected(kind: DesktopLinkEmailUnexpectedKind.blankEmail, status: null, errorKind: null),
      ErrorResponse(:final error) => _failure(error: error),
    };
  }

  static DesktopLinkEmailResult _failure({required ApiError error}) {
    switch (error) {
      case NonSuccessCodeError(:final errorCode, :final rawErrorString):
        final errorKind = _errorKind(rawErrorString: rawErrorString);
        final reason = switch ((errorCode, errorKind)) {
          (409, DesktopLinkEmailApiErrorKind.accountEmailMissing) => DesktopLinkEmailNotSentReason.accountEmailMissing,
          (429, DesktopLinkEmailApiErrorKind.quotaExceeded) => DesktopLinkEmailNotSentReason.dailyLimitReached,
          (502, DesktopLinkEmailApiErrorKind.badGateway) => DesktopLinkEmailNotSentReason.sendFailed,
          _ => null,
        };
        if (reason == null) {
          return _unexpected(kind: DesktopLinkEmailUnexpectedKind.refusal, status: errorCode, errorKind: errorKind);
        }
        if (reason == DesktopLinkEmailNotSentReason.sendFailed) {
          logw("Emailing the desktop link failed: HTTP ${errorCode.toString()}");
        }
        return DesktopLinkEmailNotSent(reason: reason);
      case DartHttpClientError(:final innerError):
        // A network failure has no response body.
        logw("Emailing the desktop link failed on the network", innerError);
        return const DesktopLinkEmailNotSent(reason: DesktopLinkEmailNotSentReason.sendFailed);
      case JsonParsingError() || EmptyResponseError():
        return _unexpected(kind: DesktopLinkEmailUnexpectedKind.unreadableResponse, status: null, errorKind: null);
      case NotAuthenticatedError():
        return _unexpected(kind: DesktopLinkEmailUnexpectedKind.notAuthenticated, status: null, errorKind: null);
      case GenericError():
        return _unexpected(kind: DesktopLinkEmailUnexpectedKind.generic, status: null, errorKind: null);
    }
  }

  static DesktopLinkEmailUnexpected _unexpected({
    required DesktopLinkEmailUnexpectedKind kind,
    required int? status,
    required DesktopLinkEmailApiErrorKind? errorKind,
  }) => DesktopLinkEmailUnexpected(
    answer: DesktopLinkEmailUnexpectedAnswer(
      kind: kind,
      status: status,
      serverError: errorKind?.wireValue,
      thrownType: null,
    ),
    stackTrace: StackTrace.current,
  );

  /// The error a refusal names; null when the body is missing or not the
  /// server's error shape, which leaves the refusal unexpected.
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
