import "package:freezed_annotation/freezed_annotation.dart";

part "cursor_sesori_server_names_dto.freezed.dart";
part "cursor_sesori_server_names_dto.g.dart";

/// The file `CursorSesoriServerNameRepository` keeps: each Cursor session's
/// name for Sesori's MCP server, by session id.
@Freezed(fromJson: true, toJson: true, toStringOverride: false)
sealed class CursorSesoriServerNamesDto with _$CursorSesoriServerNamesDto {
  const factory({required Map<String, String> names}) = _CursorSesoriServerNamesDto;

  factory fromJson(Map<String, dynamic> json) => _$CursorSesoriServerNamesDtoFromJson(json);
}
