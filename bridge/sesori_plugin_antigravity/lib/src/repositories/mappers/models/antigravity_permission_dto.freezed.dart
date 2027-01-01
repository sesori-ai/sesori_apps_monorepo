// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'antigravity_permission_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AntigravityPermissionRequestDto {

 String get sessionId; AntigravityPermissionToolDto get toolCall;@JsonKey(fromJson: _optionsFromJson) List<AntigravityPermissionOptionDto> get options;







}





/// @nodoc

@JsonSerializable(checked: true, createToJson: false)
class _AntigravityPermissionRequestDto implements AntigravityPermissionRequestDto {
  const _AntigravityPermissionRequestDto({required this.sessionId, required this.toolCall, @JsonKey(fromJson: _optionsFromJson) required  List<AntigravityPermissionOptionDto> options}): _options = options;
  factory _AntigravityPermissionRequestDto.fromJson(Map<String, dynamic> json) => _$AntigravityPermissionRequestDtoFromJson(json);

@override final  String sessionId;
@override final  AntigravityPermissionToolDto toolCall;
 final  List<AntigravityPermissionOptionDto> _options;
@override@JsonKey(fromJson: _optionsFromJson) List<AntigravityPermissionOptionDto> get options {
  if (_options is EqualUnmodifiableListView) return _options;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_options);
}









}





/// @nodoc
mixin _$AntigravityPermissionToolDto {

 String get toolCallId; String? get title;@JsonKey(unknownEnumValue: AntigravityPermissionToolKind.unknown) AntigravityPermissionToolKind? get kind; List<AntigravityPermissionPathDto>? get locations; List<AntigravityPermissionPathDto>? get content;@JsonKey(unknownEnumValue: AntigravityPermissionToolName.unknown) AntigravityPermissionToolName? get name;@JsonKey(fromJson: _mcpCallOrNull) AntigravityPermissionMcpCallDto? get rawInput;







}





/// @nodoc

@JsonSerializable(checked: true, createToJson: false)
class _AntigravityPermissionToolDto implements AntigravityPermissionToolDto {
  const _AntigravityPermissionToolDto({required this.toolCallId, required this.title, @JsonKey(unknownEnumValue: AntigravityPermissionToolKind.unknown) required this.kind, required  List<AntigravityPermissionPathDto>? locations, required  List<AntigravityPermissionPathDto>? content, @JsonKey(unknownEnumValue: AntigravityPermissionToolName.unknown) required this.name, @JsonKey(fromJson: _mcpCallOrNull) required this.rawInput}): _locations = locations,_content = content;
  factory _AntigravityPermissionToolDto.fromJson(Map<String, dynamic> json) => _$AntigravityPermissionToolDtoFromJson(json);

@override final  String toolCallId;
@override final  String? title;
@override@JsonKey(unknownEnumValue: AntigravityPermissionToolKind.unknown) final  AntigravityPermissionToolKind? kind;
 final  List<AntigravityPermissionPathDto>? _locations;
@override List<AntigravityPermissionPathDto>? get locations {
  final value = _locations;
  if (value == null) return null;
  if (_locations is EqualUnmodifiableListView) return _locations;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<AntigravityPermissionPathDto>? _content;
@override List<AntigravityPermissionPathDto>? get content {
  final value = _content;
  if (value == null) return null;
  if (_content is EqualUnmodifiableListView) return _content;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override@JsonKey(unknownEnumValue: AntigravityPermissionToolName.unknown) final  AntigravityPermissionToolName? name;
@override@JsonKey(fromJson: _mcpCallOrNull) final  AntigravityPermissionMcpCallDto? rawInput;








}





/// @nodoc
mixin _$AntigravityPermissionMcpCallDto {

@JsonKey(name: "ServerName", fromJson: _textOrNull) String? get serverName;@JsonKey(name: "ToolName", fromJson: _textOrNull) String? get toolName;@JsonKey(name: "Arguments", fromJson: _fieldsOrNull) Map<String, Object?>? get arguments;







}





/// @nodoc

@JsonSerializable(checked: true, createToJson: false)
class _AntigravityPermissionMcpCallDto implements AntigravityPermissionMcpCallDto {
  const _AntigravityPermissionMcpCallDto({@JsonKey(name: "ServerName", fromJson: _textOrNull) required this.serverName, @JsonKey(name: "ToolName", fromJson: _textOrNull) required this.toolName, @JsonKey(name: "Arguments", fromJson: _fieldsOrNull) required  Map<String, Object?>? arguments}): _arguments = arguments;
  factory _AntigravityPermissionMcpCallDto.fromJson(Map<String, dynamic> json) => _$AntigravityPermissionMcpCallDtoFromJson(json);

@override@JsonKey(name: "ServerName", fromJson: _textOrNull) final  String? serverName;
@override@JsonKey(name: "ToolName", fromJson: _textOrNull) final  String? toolName;
 final  Map<String, Object?>? _arguments;
@override@JsonKey(name: "Arguments", fromJson: _fieldsOrNull) Map<String, Object?>? get arguments {
  final value = _arguments;
  if (value == null) return null;
  if (_arguments is EqualUnmodifiableMapView) return _arguments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}









}





/// @nodoc
mixin _$AntigravityPermissionPathDto {

 String? get path;







}





/// @nodoc

@JsonSerializable(checked: true, createToJson: false)
class _AntigravityPermissionPathDto implements AntigravityPermissionPathDto {
  const _AntigravityPermissionPathDto({required this.path});
  factory _AntigravityPermissionPathDto.fromJson(Map<String, dynamic> json) => _$AntigravityPermissionPathDtoFromJson(json);

@override final  String? path;








}





/// @nodoc
mixin _$AntigravityPermissionOptionDto {

 String get optionId; String get name;@JsonKey(unknownEnumValue: AntigravityPermissionKind.unknown) AntigravityPermissionKind get kind;@JsonKey(name: "_meta") AntigravityPermissionMetadataDto? get metadata;







}





/// @nodoc

@JsonSerializable(checked: true, createToJson: false)
class _AntigravityPermissionOptionDto implements AntigravityPermissionOptionDto {
  const _AntigravityPermissionOptionDto({required this.optionId, required this.name, @JsonKey(unknownEnumValue: AntigravityPermissionKind.unknown) required this.kind, @JsonKey(name: "_meta") required this.metadata});
  factory _AntigravityPermissionOptionDto.fromJson(Map<String, dynamic> json) => _$AntigravityPermissionOptionDtoFromJson(json);

@override final  String optionId;
@override final  String name;
@override@JsonKey(unknownEnumValue: AntigravityPermissionKind.unknown) final  AntigravityPermissionKind kind;
@override@JsonKey(name: "_meta") final  AntigravityPermissionMetadataDto? metadata;








}





/// @nodoc
mixin _$AntigravityPermissionMetadataDto {

@JsonKey(name: "agy.security.warning", fromJson: _warningPresent) bool get hasWarning;







}





/// @nodoc

@JsonSerializable(checked: true, createToJson: false)
class _AntigravityPermissionMetadataDto implements AntigravityPermissionMetadataDto {
  const _AntigravityPermissionMetadataDto({@JsonKey(name: "agy.security.warning", fromJson: _warningPresent) this.hasWarning = false});
  factory _AntigravityPermissionMetadataDto.fromJson(Map<String, dynamic> json) => _$AntigravityPermissionMetadataDtoFromJson(json);

@override@JsonKey(name: "agy.security.warning", fromJson: _warningPresent) final  bool hasWarning;








}




// dart format on
