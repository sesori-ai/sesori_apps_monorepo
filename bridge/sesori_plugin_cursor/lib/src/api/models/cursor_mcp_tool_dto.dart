import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show sesoriMcpServerName, sesoriToolNameAfter;

part "cursor_mcp_tool_dto.freezed.dart";
part "cursor_mcp_tool_dto.g.dart";

/// How Cursor names the MCP tools it calls (verified live on 2026.09.23 and
/// 2026.12.04).
abstract final class CursorMcpProtocol() {
  /// Cursor titles its permission request for an MCP tool
  /// `<server>-<tool>: <tool>`, such as `sesori_bridge-list_tasks: list_tasks`.
  static const String _sesoriPermissionTitlePrefix = "$sesoriMcpServerName-";

  /// The bare Sesori tool a tool update calls, from the `rawInput` Cursor
  /// sends once it resolved the call: `{providerIdentifier, toolName, args}`.
  static String? sesoriToolOfInput({required CursorMcpToolInputDto input}) {
    final toolName = input.toolName;
    if (input.providerIdentifier != sesoriMcpServerName || toolName == null) return null;
    return sesoriToolNameAfter(prefix: "", qualifiedName: toolName);
  }

  /// The bare Sesori tool a permission request asks for. Its only field naming
  /// the tool is the title, so both halves must agree.
  static String? sesoriToolOfPermissionTitle({required String title}) {
    final separator = title.indexOf(": ");
    if (separator < 0) return null;
    final tool = sesoriToolNameAfter(
      prefix: _sesoriPermissionTitlePrefix,
      qualifiedName: title.substring(0, separator),
    );
    return tool != null && title.substring(separator + 2) == tool ? tool : null;
  }
}

/// The `rawInput` of a Cursor MCP tool update.
@Freezed(fromJson: true, toJson: false)
sealed class CursorMcpToolInputDto with _$CursorMcpToolInputDto {
  const factory({required String? providerIdentifier, required String? toolName}) = _CursorMcpToolInputDto;

  factory fromJson(Map<String, dynamic> json) => _$CursorMcpToolInputDtoFromJson(json);
}

/// The parts of Cursor's `session/request_permission` params that name the tool.
@Freezed(fromJson: true, toJson: false)
sealed class CursorPermissionRequestDto with _$CursorPermissionRequestDto {
  const factory({required CursorPermissionToolCallDto? toolCall}) = _CursorPermissionRequestDto;

  factory fromJson(Map<String, dynamic> json) => _$CursorPermissionRequestDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class CursorPermissionToolCallDto with _$CursorPermissionToolCallDto {
  const factory({required String? title}) = _CursorPermissionToolCallDto;

  factory fromJson(Map<String, dynamic> json) => _$CursorPermissionToolCallDtoFromJson(json);
}
