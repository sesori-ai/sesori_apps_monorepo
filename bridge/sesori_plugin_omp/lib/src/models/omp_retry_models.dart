import "package:freezed_annotation/freezed_annotation.dart";

part "omp_retry_models.freezed.dart";
part "omp_retry_models.g.dart";

/// `_omp/retry/start` params (from 19.4.10): OMP waits [delayMs] before
/// re-sending a failed provider request. OMP also sends `maxAttempts`, which
/// no Sesori state depends on.
@Freezed(toJson: false)
sealed class OmpRetryStartDto with _$OmpRetryStartDto {
  const factory({
    required String sessionId,
    required int attempt,
    required int delayMs,
    required String? errorMessage,
  }) = _OmpRetryStartDto;

  factory fromJson(Map<String, dynamic> json) => _$OmpRetryStartDtoFromJson(json);
}

/// `_omp/retry/end` params (from 19.4.10). A failed retry also fails the
/// prompt, which ends the turn through the shared ACP path. OMP also sends
/// `attempt`, which no Sesori state depends on.
@Freezed(toJson: false)
sealed class OmpRetryEndDto with _$OmpRetryEndDto {
  const factory({
    required String sessionId,
    required bool success,
    required String? finalError,
  }) = _OmpRetryEndDto;

  factory fromJson(Map<String, dynamic> json) => _$OmpRetryEndDtoFromJson(json);
}
