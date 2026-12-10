// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'omp_retry_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OmpRetryStartDto _$OmpRetryStartDtoFromJson(Map json) => _OmpRetryStartDto(
  sessionId: json['sessionId'] as String,
  attempt: (json['attempt'] as num).toInt(),
  delayMs: (json['delayMs'] as num).toInt(),
  errorMessage: json['errorMessage'] as String?,
);

_OmpRetryEndDto _$OmpRetryEndDtoFromJson(Map json) => _OmpRetryEndDto(
  sessionId: json['sessionId'] as String,
  success: json['success'] as bool,
  finalError: json['finalError'] as String?,
);
