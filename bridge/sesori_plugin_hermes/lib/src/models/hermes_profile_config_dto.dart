import "package:freezed_annotation/freezed_annotation.dart";

part "hermes_profile_config_dto.freezed.dart";
part "hermes_profile_config_dto.g.dart";

/// The parts of a Hermes profile's `config.yaml` that decide which MCP
/// servers the profile runs of its own. Every other key is ignored.
@freezed
sealed class HermesProfileConfigDto with _$HermesProfileConfigDto {
  const factory({
    @JsonKey(name: "mcp_servers") required Map<String, HermesMcpServerConfigDto>? mcpServers,
    required HermesPluginsConfigDto? plugins,
  }) = _HermesProfileConfigDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesProfileConfigDtoFromJson(json);
}

/// One `mcp_servers` entry. Hermes reads both flags as loose booleans
/// (`true`, `"yes"`, `1`, `"off"`, ...); a server runs unless one turns it
/// off.
@freezed
sealed class HermesMcpServerConfigDto with _$HermesMcpServerConfigDto {
  const factory({
    required Object? enabled,
    required Object? disabled,
  }) = _HermesMcpServerConfigDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesMcpServerConfigDtoFromJson(json);
}

/// The `plugins` block: the plugin names the user turned on and off.
@freezed
sealed class HermesPluginsConfigDto with _$HermesPluginsConfigDto {
  const factory({
    required List<Object?>? enabled,
    required List<Object?>? disabled,
  }) = _HermesPluginsConfigDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesPluginsConfigDtoFromJson(json);
}

/// An Agent Plugin's `plugin.json`, read only for its name.
@freezed
sealed class HermesAgentPluginManifestDto with _$HermesAgentPluginManifestDto {
  const factory({
    required String name,
  }) = _HermesAgentPluginManifestDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesAgentPluginManifestDtoFromJson(json);
}

/// An Agent Plugin's `mcp.json`: the MCP servers the plugin adds to the
/// profile once the user enables it.
@freezed
sealed class HermesAgentPluginMcpDto with _$HermesAgentPluginMcpDto {
  const factory({
    required Map<String, Object?> mcpServers,
  }) = _HermesAgentPluginMcpDto;

  factory fromJson(Map<String, dynamic> json) => _$HermesAgentPluginMcpDtoFromJson(json);
}
