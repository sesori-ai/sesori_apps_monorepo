import "package:freezed_annotation/freezed_annotation.dart";
import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonCastMap;

part "desktop_link_email_api.freezed.dart";
part "desktop_link_email_api.g.dart";

// The button shows the send as under way, so a stalled request must fail
// rather than leave the user waiting.
const _sendDeadline = Duration(seconds: 15);

/// The auth server's `POST /desktop-link/email`: emails the Sesori Desktop link
/// to the signed-in account's own address. A stalled request throws a
/// `TimeoutException`.
@lazySingleton
class DesktopLinkEmailApi({required final AuthenticatedHttpApiClient _client}) {
  Future<ApiResponse<DesktopLinkEmailApiResponse>> send() => _client
      .post(
        Uri.parse("$authBaseUrl/desktop-link/email"),
        fromJson: (dynamic json) => DesktopLinkEmailApiResponse.fromJson(jsonCastMap(json)),
        // The server reads the recipient from the account, never the request.
        body: null,
      )
      .timeout(_sendDeadline);
}

/// A sent email: the address it went to.
@Freezed(fromJson: true, toJson: false)
sealed class DesktopLinkEmailApiResponse with _$DesktopLinkEmailApiResponse {
  const factory({required String email}) = _DesktopLinkEmailApiResponse;

  factory fromJson(Map<String, dynamic> json) => _$DesktopLinkEmailApiResponseFromJson(json);
}

/// The body of a refused send.
@Freezed(fromJson: true, toJson: false)
sealed class DesktopLinkEmailApiError with _$DesktopLinkEmailApiError {
  const factory({
    @JsonKey(unknownEnumValue: DesktopLinkEmailApiErrorKind.unknown) required DesktopLinkEmailApiErrorKind error,
  }) = _DesktopLinkEmailApiError;

  factory fromJson(Map<String, dynamic> json) => _$DesktopLinkEmailApiErrorFromJson(json);
}

@JsonEnum(valueField: "wireValue")
enum DesktopLinkEmailApiErrorKind({required final String wireValue}) {
  /// 409: the account has no email address.
  accountEmailMissing(wireValue: "account_email_missing"),

  /// 429: the account's daily cap is used up.
  quotaExceeded(wireValue: "quota_exceeded"),

  /// 502: the email provider failed.
  badGateway(wireValue: "bad_gateway"),

  // A value this client does not know.
  unknown(wireValue: "unknown"),
}
