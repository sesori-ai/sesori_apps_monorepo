// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'claude_interrupt_response_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ClaudeInterruptResponseDto {

 List<String>? get cancelled;



@override
bool operator ==(Object other) {
  final _this = this as ClaudeInterruptResponseDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ClaudeInterruptResponseDto&&const DeepCollectionEquality().equals(other.cancelled, _this.cancelled));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ClaudeInterruptResponseDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.cancelled));
}



}





/// @nodoc
@JsonSerializable(createToJson: false)

class _ClaudeInterruptResponseDto implements ClaudeInterruptResponseDto {
  const _ClaudeInterruptResponseDto({required  List<String>? cancelled}): _cancelled = cancelled;
  factory _ClaudeInterruptResponseDto.fromJson(Map<String, dynamic> json) => _$ClaudeInterruptResponseDtoFromJson(json);

 final  List<String>? _cancelled;
@override List<String>? get cancelled {
  final value = _cancelled;
  if (value == null) return null;
  if (_cancelled is EqualUnmodifiableListView) return _cancelled;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ClaudeInterruptResponseDto&&const DeepCollectionEquality().equals(other.cancelled, _cancelled));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_cancelled));
}



}




// dart format on
