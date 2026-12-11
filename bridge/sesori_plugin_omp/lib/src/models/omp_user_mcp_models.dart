import "package:freezed_annotation/freezed_annotation.dart";

part "omp_user_mcp_models.freezed.dart";
part "omp_user_mcp_models.g.dart";

/// The user's own `~/.omp/agent/mcp.json`. Sesori reads only the server
/// names: each entry stays opaque because OMP resolves it itself (env
/// expansion, auth, `enabled`, `disabledServers`) once the overlay names it.
@Freezed(toJson: false)
sealed class OmpUserMcpConfigDto with _$OmpUserMcpConfigDto {
  const factory({required Map<String, Object?>? mcpServers}) = _OmpUserMcpConfigDto;

  factory fromJson(Map<String, dynamic> json) => _$OmpUserMcpConfigDtoFromJson(json);
}

/// The user's global `~/.omp/agent/config.yml`, read only for
/// `mcp.acpServers`.
@Freezed(toJson: false)
sealed class OmpUserSettingsDto with _$OmpUserSettingsDto {
  const factory({required OmpUserMcpSettingsDto? mcp}) = _OmpUserSettingsDto;

  factory fromJson(Map<String, dynamic> json) => _$OmpUserSettingsDtoFromJson(json);
}

@Freezed(toJson: false)
sealed class OmpUserMcpSettingsDto with _$OmpUserMcpSettingsDto {
  const factory({required List<String>? acpServers}) = _OmpUserMcpSettingsDto;

  factory fromJson(Map<String, dynamic> json) => _$OmpUserMcpSettingsDtoFromJson(json);
}

/// An `omp acp --config` overlay. JSON is valid YAML, so it is written as JSON.
@Freezed(fromJson: false, toJson: true)
sealed class OmpConfigOverlay with _$OmpConfigOverlay {
  const factory({required OmpMcpOverlaySettings mcp}) = _OmpConfigOverlay;
}

/// `mcp.acpServers` (OMP 19.4.3+): on-disk servers every ACP session loads
/// next to the host's `session/new` `mcpServers`; a host server of the same
/// name wins.
@Freezed(fromJson: false, toJson: true)
sealed class OmpMcpOverlaySettings with _$OmpMcpOverlaySettings {
  const factory({required List<String> acpServers}) = _OmpMcpOverlaySettings;
}
