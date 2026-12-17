// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'harness_handoff.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
HarnessHandoff _$HarnessHandoffFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'summarized':
          return HarnessHandoffSummarized.fromJson(
            json
          );
                case 'failed':
          return HarnessHandoffFailed.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'HarnessHandoff',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$HarnessHandoff {

 String? get transcriptPath;

  /// Serializes this HarnessHandoff to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HarnessHandoff;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HarnessHandoff&&(identical(other.transcriptPath, _this.transcriptPath) || other.transcriptPath == _this.transcriptPath));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HarnessHandoff;
  return Object.hash(runtimeType,_this.transcriptPath);
}

@override
String toString() {
  final _this = this as HarnessHandoff;
  return 'HarnessHandoff(transcriptPath: ${_this.transcriptPath})';
}


}





/// @nodoc
@JsonSerializable()

class HarnessHandoffSummarized implements HarnessHandoff {
  const HarnessHandoffSummarized({required this.summary, required this.transcriptPath,  String? $type}): $type = $type ?? 'summarized';
  factory HarnessHandoffSummarized.fromJson(Map<String, dynamic> json) => _$HarnessHandoffSummarizedFromJson(json);

 final  String summary;
@override final  String transcriptPath;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$HarnessHandoffSummarizedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HarnessHandoffSummarized&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.transcriptPath, transcriptPath) || other.transcriptPath == transcriptPath));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,summary,transcriptPath);
}

@override
String toString() {
    return 'HarnessHandoff.summarized(summary: $summary, transcriptPath: $transcriptPath)';
}


}




/// @nodoc
@JsonSerializable()

class HarnessHandoffFailed implements HarnessHandoff {
  const HarnessHandoffFailed({required this.transcriptPath,  String? $type}): $type = $type ?? 'failed';
  factory HarnessHandoffFailed.fromJson(Map<String, dynamic> json) => _$HarnessHandoffFailedFromJson(json);

@override final  String? transcriptPath;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$HarnessHandoffFailedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HarnessHandoffFailed&&(identical(other.transcriptPath, transcriptPath) || other.transcriptPath == transcriptPath));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,transcriptPath);
}

@override
String toString() {
    return 'HarnessHandoff.failed(transcriptPath: $transcriptPath)';
}


}




// dart format on
