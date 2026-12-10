// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cursor_mcp_tool_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CursorMcpToolInputDto _$CursorMcpToolInputDtoFromJson(Map json) =>
    _CursorMcpToolInputDto(
      providerIdentifier: json['providerIdentifier'] as String?,
      toolName: json['toolName'] as String?,
    );

_CursorPermissionRequestDto _$CursorPermissionRequestDtoFromJson(Map json) =>
    _CursorPermissionRequestDto(
      toolCall: json['toolCall'] == null
          ? null
          : CursorPermissionToolCallDto.fromJson(
              Map<String, dynamic>.from(json['toolCall'] as Map),
            ),
    );

_CursorPermissionToolCallDto _$CursorPermissionToolCallDtoFromJson(Map json) =>
    _CursorPermissionToolCallDto(title: json['title'] as String?);
