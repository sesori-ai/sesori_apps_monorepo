// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'start_session_process_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
StartSessionProcessResponse _$StartSessionProcessResponseFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'started':
          return StartSessionProcessStarted.fromJson(
            json
          );
                case 'refused':
          return StartSessionProcessRefused.fromJson(
            json
          );
        
          default:
            return StartSessionProcessUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$StartSessionProcessResponse {



  /// Serializes this StartSessionProcessResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StartSessionProcessResponse);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'StartSessionProcessResponse()';
}


}





/// @nodoc
@JsonSerializable()

class StartSessionProcessStarted implements StartSessionProcessResponse {
  const StartSessionProcessStarted({ String? $type}): $type = $type ?? 'started';
  factory StartSessionProcessStarted.fromJson(Map<String, dynamic> json) => _$StartSessionProcessStartedFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$StartSessionProcessStartedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StartSessionProcessStarted);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'StartSessionProcessResponse.started()';
}


}




/// @nodoc
@JsonSerializable()

class StartSessionProcessRefused implements StartSessionProcessResponse {
  const StartSessionProcessRefused({required this.message,  String? $type}): $type = $type ?? 'refused';
  factory StartSessionProcessRefused.fromJson(Map<String, dynamic> json) => _$StartSessionProcessRefusedFromJson(json);

 final  String? message;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$StartSessionProcessRefusedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StartSessionProcessRefused&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,message);
}

@override
String toString() {
    return 'StartSessionProcessResponse.refused(message: $message)';
}


}




/// @nodoc
@JsonSerializable()

class StartSessionProcessUnknown implements StartSessionProcessResponse {
  const StartSessionProcessUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory StartSessionProcessUnknown.fromJson(Map<String, dynamic> json) => _$StartSessionProcessUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$StartSessionProcessUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StartSessionProcessUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'StartSessionProcessResponse.unknown()';
}


}




// dart format on
