import "package:freezed_annotation/freezed_annotation.dart";

part "hermes_session_update_dto.freezed.dart";
part "hermes_session_update_dto.g.dart";

/// The parts of a `session/update` update that Hermes marks with its `_meta`.
@freezed
sealed class HermesSessionUpdateDto with _$HermesSessionUpdateDto {
  const factory({
    required String? sessionUpdate,
    @JsonKey(name: "_meta") required HermesUpdateMetaDto? meta,
    required HermesTextContentDto? content,
  }) = _HermesSessionUpdateDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesSessionUpdateDtoFromJson(json);
}

@freezed
sealed class HermesUpdateMetaDto with _$HermesUpdateMetaDto {
  const factory({required HermesMetaDto? hermes}) = _HermesUpdateMetaDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesUpdateMetaDtoFromJson(json);
}

@freezed
sealed class HermesMetaDto with _$HermesMetaDto {
  const factory({
    required bool? compactionSummary,
    required bool? containsCompactionSummary,
    required HermesSessionProvenanceDto? sessionProvenance,
  }) = _HermesMetaDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesMetaDtoFromJson(json);
}

@freezed
sealed class HermesTextContentDto with _$HermesTextContentDto {
  const factory({required String? type, required String? text}) = _HermesTextContentDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesTextContentDtoFromJson(json);
}

/// Hermes's `sessionProvenance` on a `session_info_update`
/// (`acp_adapter/provenance.py`).
@freezed
sealed class HermesSessionProvenanceDto with _$HermesSessionProvenanceDto {
  const factory({required String? reason}) = _HermesSessionProvenanceDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesSessionProvenanceDtoFromJson(json);
}

/// The parts of a `tool_call` or `tool_call_update` that name the tool Hermes
/// calls: its title is `<tool name>` or `<tool name>: <preview>`
/// (`acp_adapter/tools.py::build_tool_title`), and the input it echoes for a
/// tool it has no renderer for, `tool_call` included. That input is any
/// tool's own arguments, so it is read as [HermesToolCallInputDto] only for
/// `tool_call`.
@freezed
sealed class HermesToolUpdateDto with _$HermesToolUpdateDto {
  const factory({required String? title, required Map<String, dynamic>? rawInput}) = _HermesToolUpdateDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesToolUpdateDtoFromJson(json);
}

/// The input of Hermes's `tool_call` bridge, which calls a tool found through
/// `tool_search`: a batch `{"calls": [{name, arguments}]}`, a batch of one
/// as `{"calls": {name, arguments}}`, or the single `{name, arguments}`
/// (`tools/deferral.py::normalize_tool_call_entries`).
/// `arguments` stays untyped: Hermes takes an object, a JSON string of one,
/// or nothing.
@freezed
sealed class HermesToolCallInputDto with _$HermesToolCallInputDto {
  const factory({
    required String? name,
    required Object? arguments,
    @JsonKey(fromJson: _callsFromJson) required List<HermesToolCallEntryDto>? calls,
  }) = _HermesToolCallInputDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesToolCallInputDtoFromJson(json);
}

@freezed
sealed class HermesToolCallEntryDto with _$HermesToolCallEntryDto {
  const factory({required String? name, required Object? arguments}) = _HermesToolCallEntryDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesToolCallEntryDtoFromJson(json);
}

/// Reads `calls` as Hermes does: one object counts as a batch of one.
/// ponytail: a batch sent as a JSON string, which Hermes also takes, is
/// rejected here, so that call goes unmarked.
List<HermesToolCallEntryDto>? _callsFromJson(Object? json) => switch (json) {
  null => null,
  final Map<dynamic, dynamic> call => [HermesToolCallEntryDto.fromJson(Map<String, dynamic>.from(call))],
  final List<dynamic> calls => [
    for (final call in calls)
      switch (call) {
        final Map<dynamic, dynamic> entry => HermesToolCallEntryDto.fromJson(Map<String, dynamic>.from(entry)),
        _ => throw FormatException("a tool_call entry is a ${call.runtimeType}, not an object"),
      },
  ],
  // Names the type only: the value is the model's own input.
  _ => throw FormatException("tool_call calls is a ${json.runtimeType}, not a list or an object"),
};
