import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

part "codex_turn_dto.freezed.dart";
part "codex_turn_dto.g.dart";

@Freezed(fromJson: true, toJson: false)
sealed class CodexTurnStartResponseDto with _$CodexTurnStartResponseDto {
  const factory({
    required CodexTurnDto? turn,
  }) = _CodexTurnStartResponseDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexTurnStartResponseDtoFromJson(json);
}

/// One page of `thread/turns/list`.
@Freezed(fromJson: true, toJson: false)
sealed class CodexThreadTurnsPageDto with _$CodexThreadTurnsPageDto {
  const factory({
    required List<CodexTurnDto>? data,
  }) = _CodexThreadTurnsPageDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexThreadTurnsPageDtoFromJson(json);
}

/// A Codex app-server turn's lifecycle status.
enum CodexTurnStatus() {
  completed,
  interrupted,
  failed,
  inProgress,
  unknown,
}

/// Why a Codex app-server turn failed: `CodexErrorInfo` of the 0.180.0
/// protocol, by its string or the one key of its object.
enum CodexErrorKind() {
  contextWindowExceeded,
  sessionBudgetExceeded,
  usageLimitExceeded,
  apiKeySpendLimitExceeded,
  projectSpendLimitExceeded,
  organizationSpendLimitExceeded,
  gatewaySpendLimitExceeded,
  rateLimitExceeded,
  flexUnavailable,
  serverOverloaded,
  modelNotFound,
  policyCapacityUnavailable,
  cyberPolicy,
  bioPolicy,
  misalignmentPolicyViolation,
  tooManyDenials,
  internalServerError,
  unauthorized,
  badRequest,
  threadRollbackFailed,
  sandboxError,
  other,
  inferenceHookDenied,
  httpConnectionFailed,
  responseStreamConnectionFailed,
  responseStreamDisconnected,
  responseTooManyFailedAttempts,
  activeTurnNotSteerable,
  unknown,
}

/// The `error` of a failed turn; only the field Sesori reads.
@Freezed(fromJson: true, toJson: false)
sealed class CodexTurnErrorDto with _$CodexTurnErrorDto {
  const factory({
    @_CodexErrorKindConverter() required CodexErrorKind? codexErrorInfo,
  }) = _CodexTurnErrorDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexTurnErrorDtoFromJson(json);
}

/// Codex sends a kind without details as a string, and one with details as an
/// object with the kind as its one key. Never throws.
final class const _CodexErrorKindConverter() implements JsonConverter<CodexErrorKind, Object> {
  @override
  CodexErrorKind fromJson(Object json) {
    final name = switch (json) {
      final String kind => kind,
      final Map<dynamic, dynamic> info when info.length == 1 => "${info.keys.single}",
      _ => "${json.runtimeType}",
    };
    final kind = CodexErrorKind.values.asNameMap()[name] ?? CodexErrorKind.unknown;
    if (kind == CodexErrorKind.unknown) Log.e("[codex] a failed turn has an unknown error kind: $name");
    return kind;
  }

  @override
  Object toJson(CodexErrorKind object) => object.name;
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexTurnDto with _$CodexTurnDto {
  const factory({
    required String? id,
    @JsonKey(unknownEnumValue: CodexTurnStatus.unknown) required CodexTurnStatus? status,
  }) = _CodexTurnDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexTurnDtoFromJson(json);
}
