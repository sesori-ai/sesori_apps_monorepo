// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_notice.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
SesoriNotice _$SesoriNoticeFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'harnessSet':
          return SesoriNoticeHarnessSet.fromJson(
            json
          );
                case 'sesoriRestarted':
          return SesoriNoticeSesoriRestarted.fromJson(
            json
          );
                case 'questionGuidance':
          return SesoriNoticeQuestionGuidance.fromJson(
            json
          );
        
          default:
            return SesoriNoticeUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriNotice {



  /// Serializes this SesoriNotice to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNotice);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNotice()';
}


}

/// @nodoc
class $SesoriNoticeCopyWith<$Res>  {
$SesoriNoticeCopyWith(SesoriNotice _, $Res Function(SesoriNotice) __);
}



/// @nodoc
@JsonSerializable()

class SesoriNoticeHarnessSet implements SesoriNotice {
  const SesoriNoticeHarnessSet({required this.pluginId, required this.harnessName,  String? $type}): $type = $type ?? 'harnessSet';
  factory SesoriNoticeHarnessSet.fromJson(Map<String, dynamic> json) => _$SesoriNoticeHarnessSetFromJson(json);

 final  String pluginId;
 final  String harnessName;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeHarnessSetCopyWith<SesoriNoticeHarnessSet> get copyWith => _$SesoriNoticeHarnessSetCopyWithImpl<SesoriNoticeHarnessSet>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeHarnessSetToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeHarnessSet&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.harnessName, harnessName) || other.harnessName == harnessName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,harnessName);
}

@override
String toString() {
    return 'SesoriNotice.harnessSet(pluginId: $pluginId, harnessName: $harnessName)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeHarnessSetCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeHarnessSetCopyWith(SesoriNoticeHarnessSet value, $Res Function(SesoriNoticeHarnessSet) _then) = _$SesoriNoticeHarnessSetCopyWithImpl;
@useResult
$Res call({
 String pluginId, String harnessName
});




}
/// @nodoc
class _$SesoriNoticeHarnessSetCopyWithImpl<$Res>
    implements $SesoriNoticeHarnessSetCopyWith<$Res> {
  _$SesoriNoticeHarnessSetCopyWithImpl(this._self, this._then);

  final SesoriNoticeHarnessSet _self;
  final $Res Function(SesoriNoticeHarnessSet) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? harnessName = null,}) {
  return _then(SesoriNoticeHarnessSet(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,harnessName: null == harnessName ? _self.harnessName : harnessName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeSesoriRestarted implements SesoriNotice {
  const SesoriNoticeSesoriRestarted({required this.pluginId, required this.harnessName,  String? $type}): $type = $type ?? 'sesoriRestarted';
  factory SesoriNoticeSesoriRestarted.fromJson(Map<String, dynamic> json) => _$SesoriNoticeSesoriRestartedFromJson(json);

 final  String pluginId;
 final  String harnessName;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriNoticeSesoriRestartedCopyWith<SesoriNoticeSesoriRestarted> get copyWith => _$SesoriNoticeSesoriRestartedCopyWithImpl<SesoriNoticeSesoriRestarted>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeSesoriRestartedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeSesoriRestarted&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.harnessName, harnessName) || other.harnessName == harnessName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,harnessName);
}

@override
String toString() {
    return 'SesoriNotice.sesoriRestarted(pluginId: $pluginId, harnessName: $harnessName)';
}


}

/// @nodoc
abstract mixin class $SesoriNoticeSesoriRestartedCopyWith<$Res> implements $SesoriNoticeCopyWith<$Res> {
  factory $SesoriNoticeSesoriRestartedCopyWith(SesoriNoticeSesoriRestarted value, $Res Function(SesoriNoticeSesoriRestarted) _then) = _$SesoriNoticeSesoriRestartedCopyWithImpl;
@useResult
$Res call({
 String pluginId, String harnessName
});




}
/// @nodoc
class _$SesoriNoticeSesoriRestartedCopyWithImpl<$Res>
    implements $SesoriNoticeSesoriRestartedCopyWith<$Res> {
  _$SesoriNoticeSesoriRestartedCopyWithImpl(this._self, this._then);

  final SesoriNoticeSesoriRestarted _self;
  final $Res Function(SesoriNoticeSesoriRestarted) _then;

/// Create a copy of SesoriNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? harnessName = null,}) {
  return _then(SesoriNoticeSesoriRestarted(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,harnessName: null == harnessName ? _self.harnessName : harnessName // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriNoticeQuestionGuidance implements SesoriNotice {
  const SesoriNoticeQuestionGuidance({ String? $type}): $type = $type ?? 'questionGuidance';
  factory SesoriNoticeQuestionGuidance.fromJson(Map<String, dynamic> json) => _$SesoriNoticeQuestionGuidanceFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeQuestionGuidanceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeQuestionGuidance);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNotice.questionGuidance()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriNoticeUnknown implements SesoriNotice {
  const SesoriNoticeUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriNoticeUnknown.fromJson(Map<String, dynamic> json) => _$SesoriNoticeUnknownFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriNoticeUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriNoticeUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriNotice.unknown()';
}


}




// dart format on
