// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_profile_config_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_HermesProfileConfigDto _$HermesProfileConfigDtoFromJson(Map json) =>
    _HermesProfileConfigDto(
      mcpServers: (json['mcp_servers'] as Map?)?.map(
        (k, e) => MapEntry(
          k as String,
          HermesMcpServerConfigDto.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        ),
      ),
      plugins: json['plugins'] == null
          ? null
          : HermesPluginsConfigDto.fromJson(
              Map<String, dynamic>.from(json['plugins'] as Map),
            ),
    );

Map<String, dynamic> _$HermesProfileConfigDtoToJson(
  _HermesProfileConfigDto instance,
) => <String, dynamic>{
  'mcp_servers': ?instance.mcpServers?.map((k, e) => MapEntry(k, e.toJson())),
  'plugins': ?instance.plugins?.toJson(),
};

_HermesMcpServerConfigDto _$HermesMcpServerConfigDtoFromJson(Map json) =>
    _HermesMcpServerConfigDto(
      enabled: json['enabled'],
      disabled: json['disabled'],
    );

Map<String, dynamic> _$HermesMcpServerConfigDtoToJson(
  _HermesMcpServerConfigDto instance,
) => <String, dynamic>{
  'enabled': ?instance.enabled,
  'disabled': ?instance.disabled,
};

_HermesPluginsConfigDto _$HermesPluginsConfigDtoFromJson(Map json) =>
    _HermesPluginsConfigDto(
      enabled: json['enabled'] as List<dynamic>?,
      disabled: json['disabled'] as List<dynamic>?,
    );

Map<String, dynamic> _$HermesPluginsConfigDtoToJson(
  _HermesPluginsConfigDto instance,
) => <String, dynamic>{
  'enabled': ?instance.enabled,
  'disabled': ?instance.disabled,
};

_HermesAgentPluginManifestDto _$HermesAgentPluginManifestDtoFromJson(
  Map json,
) => _HermesAgentPluginManifestDto(name: json['name'] as String);

Map<String, dynamic> _$HermesAgentPluginManifestDtoToJson(
  _HermesAgentPluginManifestDto instance,
) => <String, dynamic>{'name': instance.name};

_HermesAgentPluginMcpDto _$HermesAgentPluginMcpDtoFromJson(Map json) =>
    _HermesAgentPluginMcpDto(
      mcpServers: Map<String, Object?>.from(json['mcpServers'] as Map),
    );

Map<String, dynamic> _$HermesAgentPluginMcpDtoToJson(
  _HermesAgentPluginMcpDto instance,
) => <String, dynamic>{'mcpServers': instance.mcpServers};
