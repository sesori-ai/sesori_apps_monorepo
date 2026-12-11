// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'omp_user_mcp_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OmpUserMcpConfigDto _$OmpUserMcpConfigDtoFromJson(Map json) => _OmpUserMcpConfigDto(
  mcpServers: (json['mcpServers'] as Map?)?.map(
    (k, e) => MapEntry(k as String, e),
  ),
);

Map<String, dynamic> _$OmpConfigOverlayToJson(_OmpConfigOverlay instance) => <String, dynamic>{
  'mcp': instance.mcp.toJson(),
};

Map<String, dynamic> _$OmpMcpOverlaySettingsToJson(
  _OmpMcpOverlaySettings instance,
) => <String, dynamic>{'acpServers': instance.acpServers};
