import "package:freezed_annotation/freezed_annotation.dart";

part "permission_reply_error_response.freezed.dart";
part "permission_reply_error_response.g.dart";

/// Why a reply to a permission request changed nothing: the request had ended.
enum PermissionReplyErrorCode() {
  /// Nobody answered in time, so the step was not run.
  unanswered,

  /// The step was not run, and the harness does not say whether someone
  /// refused it elsewhere or nobody answered.
  refusedOrUnanswered,

  /// Someone answered it elsewhere.
  alreadyAnswered,
  unknown,
}

/// The 409 body of `POST /permission/reply`. Older bridges answer such a late
/// reply as if it had worked, and older apps read any 409 as "no longer
/// pending".
@Freezed(fromJson: true, toJson: true)
sealed class PermissionReplyErrorResponse with _$PermissionReplyErrorResponse {
  const factory({
    @JsonKey(unknownEnumValue: PermissionReplyErrorCode.unknown) required PermissionReplyErrorCode code,
  }) = _PermissionReplyErrorResponse;

  factory fromJson(Map<String, dynamic> json) => _$PermissionReplyErrorResponseFromJson(json);
}
