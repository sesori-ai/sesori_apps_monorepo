import "package:freezed_annotation/freezed_annotation.dart";

part "claude_interrupt_response_dto.freezed.dart";
part "claude_interrupt_response_dto.g.dart";

/// The success payload of an `interrupt` control request sent with
/// `cancel_queued` (verified on CLI 2.1.353): [cancelled] lists the uuids of
/// the stdin frames it dropped unread. Null from a CLI that answers without it.
@Freezed(copyWith: false, fromJson: true, toJson: false, toStringOverride: false)
sealed class ClaudeInterruptResponseDto with _$ClaudeInterruptResponseDto {
  const factory({required List<String>? cancelled}) = _ClaudeInterruptResponseDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeInterruptResponseDtoFromJson(json);
}
