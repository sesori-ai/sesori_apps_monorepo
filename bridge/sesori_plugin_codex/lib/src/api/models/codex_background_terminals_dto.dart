import "package:freezed_annotation/freezed_annotation.dart";

part "codex_background_terminals_dto.freezed.dart";
part "codex_background_terminals_dto.g.dart";

/// The `thread/backgroundTerminals/list` response: the commands a thread's
/// turns left running after they ended. Unloading the thread kills them.
@Freezed(fromJson: true, toJson: false)
sealed class CodexBackgroundTerminalsDto with _$CodexBackgroundTerminalsDto {
  const factory({
    required List<CodexBackgroundTerminalDto> data,
  }) = _CodexBackgroundTerminalsDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexBackgroundTerminalsDtoFromJson(json);
}

/// One command of [CodexBackgroundTerminalsDto].
@Freezed(fromJson: true, toJson: false)
sealed class CodexBackgroundTerminalDto with _$CodexBackgroundTerminalDto {
  const factory({
    /// The command line, or null when Codex names none.
    required String? command,
  }) = _CodexBackgroundTerminalDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexBackgroundTerminalDtoFromJson(json);
}
