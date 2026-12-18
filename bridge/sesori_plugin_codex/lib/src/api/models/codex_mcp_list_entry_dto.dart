import "package:freezed_annotation/freezed_annotation.dart";

part "codex_mcp_list_entry_dto.freezed.dart";
part "codex_mcp_list_entry_dto.g.dart";

/// One configured MCP server of `codex mcp list --json`; Sesori reads only
/// its name.
@Freezed(fromJson: true, toJson: false)
sealed class CodexMcpListEntryDto with _$CodexMcpListEntryDto {
  const factory({required String name}) = _CodexMcpListEntryDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexMcpListEntryDtoFromJson(json);
}
