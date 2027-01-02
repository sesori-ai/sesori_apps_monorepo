import "dart:math";

import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show sesoriMcpServerName, sesoriToolNameAfter;

part "cursor_mcp_tool_dto.freezed.dart";
part "cursor_mcp_tool_dto.g.dart";

/// How Cursor names the MCP tools it calls (verified live on 2026.09.23 and
/// 2026.12.04).
abstract final class CursorMcpProtocol() {
  static const int _launchSuffixBytes = 6;

  /// Sesori's server as Cursor sees it in one session: `sesori_bridge_` and 12
  /// random hex digits. Cursor's permission request names the server only in
  /// its title, so a name of its own per session is what keeps a server the
  /// user or a repository configured from ever matching it.
  static String launchServerName({required Random random}) {
    final suffix = [
      for (var i = 0; i < _launchSuffixBytes; i++) random.nextInt(256).toRadixString(16).padLeft(2, "0"),
    ].join();
    return "${sesoriMcpServerName}_$suffix";
  }

  static final RegExp _launchServerNamePattern = RegExp(
    "^${sesoriMcpServerName}_[0-9a-f]{${_launchSuffixBytes * 2}}\$",
  );

  /// Whether [name] is one [launchServerName] draws.
  static bool isLaunchServerName({required String name}) => _launchServerNamePattern.hasMatch(name);

  /// The bare Sesori tool a tool update calls, from the `rawInput` Cursor
  /// sends once it resolved the call: `{providerIdentifier, toolName, args}`.
  /// Only labels the transcript, so it accepts any session's server name, and
  /// the plain `sesori_bridge` that sessions before those names used.
  static String? sesoriToolOfInput({required CursorMcpToolInputDto input}) {
    final toolName = input.toolName;
    final server = input.providerIdentifier;
    if (server == null || toolName == null) return null;
    if (server != sesoriMcpServerName && !isLaunchServerName(name: server)) return null;
    return sesoriToolNameAfter(prefix: "", qualifiedName: toolName);
  }

  /// The bare Sesori tool a permission request asks for, when its title is
  /// `<serverName>-<tool>: <tool>` for the session's own [serverName]. Its
  /// only field naming the tool is the title, so both halves must agree.
  static String? sesoriToolOfPermissionTitle({required String title, required String serverName}) {
    final separator = title.indexOf(": ");
    if (separator < 0) return null;
    final tool = sesoriToolNameAfter(
      prefix: "$serverName-",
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
