import "package:freezed_annotation/freezed_annotation.dart";

part "open_code_run_event_dto.freezed.dart";
part "open_code_run_event_dto.g.dart";

/// The kinds of `opencode run --format json` lines Sesori reads.
enum OpenCodeRunEventType() {
  @JsonValue("step_start")
  stepStart,
  text,
  error,
  unknown,
}

/// One line of `opencode run --format json`: its kind, and for a text line
/// the text part. No generated `toString`, so reply
/// text cannot reach a log.
@Freezed(fromJson: true, toJson: false, toStringOverride: false)
sealed class OpenCodeRunEventDto with _$OpenCodeRunEventDto {
  const factory({
    @JsonKey(unknownEnumValue: OpenCodeRunEventType.unknown) required OpenCodeRunEventType? type,
    required OpenCodeRunPartDto? part,
  }) = _OpenCodeRunEventDto;

  factory fromJson(Map<String, dynamic> json) => _$OpenCodeRunEventDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false, toStringOverride: false)
sealed class OpenCodeRunPartDto with _$OpenCodeRunPartDto {
  const factory({required String? text}) = _OpenCodeRunPartDto;

  factory fromJson(Map<String, dynamic> json) => _$OpenCodeRunPartDtoFromJson(json);
}
