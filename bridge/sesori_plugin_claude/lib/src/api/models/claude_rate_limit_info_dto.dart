import "package:freezed_annotation/freezed_annotation.dart";

import "../../models/claude_rate_limit_status.dart";
import "../../models/claude_rate_limit_type.dart";

part "claude_rate_limit_info_dto.freezed.dart";
part "claude_rate_limit_info_dto.g.dart";

/// `rate_limit_info` of a `rate_limit_event` frame. Every field is tolerant: an
/// odd value reads as missing or unknown and never fails the frame.
@Freezed(fromJson: true, toJson: false)
sealed class ClaudeRateLimitInfoDto with _$ClaudeRateLimitInfoDto {
  const factory({
    @JsonKey(fromJson: _status) required ClaudeRateLimitStatus status,
    @JsonKey(fromJson: _type) required ClaudeRateLimitType rateLimitType,

    /// The limit's name as sent, to log an unknown one.
    @JsonKey(readValue: _readRateLimitType, fromJson: _textOrNull) required String? rawRateLimitType,

    /// The share of that limit used. The SDK types leave the unit undocumented;
    /// it mirrors the API's unified rate-limit headers, a fraction from 0 to 1.
    @JsonKey(fromJson: _finiteOrNull) required double? utilization,

    /// When that limit's window resets, in Unix seconds as sent: read it with
    /// `resetTimeFromUnixSeconds`.
    @JsonKey(fromJson: _numOrNull) required num? resetsAt,
  }) = _ClaudeRateLimitInfoDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeRateLimitInfoDtoFromJson(json);
}

// ignore: no_slop_linter/prefer_required_named_parameters, json_serializable readValue signature
Object? _readRateLimitType(Map<dynamic, dynamic> json, String _) => json["rateLimitType"];

ClaudeRateLimitStatus _status(Object? value) => ClaudeRateLimitStatus.parse(raw: value);

ClaudeRateLimitType _type(Object? value) => ClaudeRateLimitType.parse(raw: value);

String? _textOrNull(Object? value) => value?.toString();

double? _finiteOrNull(Object? value) => value is num && value.isFinite ? value.toDouble() : null;

num? _numOrNull(Object? value) => value is num ? value : null;
