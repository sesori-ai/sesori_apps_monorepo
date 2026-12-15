// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'gh_codex_review_state_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GhCodexReviewStateDto _$GhCodexReviewStateDtoFromJson(Map json) =>
    _GhCodexReviewStateDto(
      codeReview: json['code_review'] == null
          ? null
          : GhCodexCodeReviewDto.fromJson(
              Map<String, dynamic>.from(json['code_review'] as Map),
            ),
    );

_GhCodexCodeReviewDto _$GhCodexCodeReviewDtoFromJson(Map json) =>
    _GhCodexCodeReviewDto(
      commitSha: json['commit_sha'] as String?,
      status: $enumDecodeNullable(
        _$GhCodexReviewStatusDtoEnumMap,
        json['status'],
        unknownValue: GhCodexReviewStatusDto.unknown,
      ),
    );

const _$GhCodexReviewStatusDtoEnumMap = {
  GhCodexReviewStatusDto.completed: 'completed',
  GhCodexReviewStatusDto.failed: 'failed',
  GhCodexReviewStatusDto.unknown: 'unknown',
};
