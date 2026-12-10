// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pull_request_readiness_hold.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
PullRequestReadinessHold _$PullRequestReadinessHoldFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'unbound':
          return PullRequestReadinessHoldUnbound.fromJson(
            json
          );
                case 'atHead':
          return PullRequestReadinessHoldAtHead.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'PullRequestReadinessHold',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$PullRequestReadinessHold {



  /// Serializes this PullRequestReadinessHold to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestReadinessHold);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PullRequestReadinessHold()';
}


}

/// @nodoc
class $PullRequestReadinessHoldCopyWith<$Res>  {
$PullRequestReadinessHoldCopyWith(PullRequestReadinessHold _, $Res Function(PullRequestReadinessHold) __);
}



/// @nodoc
@JsonSerializable()

class PullRequestReadinessHoldUnbound implements PullRequestReadinessHold {
  const PullRequestReadinessHoldUnbound({ String? $type}): $type = $type ?? 'unbound';
  factory PullRequestReadinessHoldUnbound.fromJson(Map<String, dynamic> json) => _$PullRequestReadinessHoldUnboundFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PullRequestReadinessHoldUnboundToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestReadinessHoldUnbound);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PullRequestReadinessHold.unbound()';
}


}




/// @nodoc
@JsonSerializable()

class PullRequestReadinessHoldAtHead implements PullRequestReadinessHold {
  const PullRequestReadinessHoldAtHead({required this.sha,  String? $type}): $type = $type ?? 'atHead';
  factory PullRequestReadinessHoldAtHead.fromJson(Map<String, dynamic> json) => _$PullRequestReadinessHoldAtHeadFromJson(json);

 final  String sha;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of PullRequestReadinessHold
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullRequestReadinessHoldAtHeadCopyWith<PullRequestReadinessHoldAtHead> get copyWith => _$PullRequestReadinessHoldAtHeadCopyWithImpl<PullRequestReadinessHoldAtHead>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PullRequestReadinessHoldAtHeadToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestReadinessHoldAtHead&&(identical(other.sha, sha) || other.sha == sha));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sha);
}

@override
String toString() {
    return 'PullRequestReadinessHold.atHead(sha: $sha)';
}


}

/// @nodoc
abstract mixin class $PullRequestReadinessHoldAtHeadCopyWith<$Res> implements $PullRequestReadinessHoldCopyWith<$Res> {
  factory $PullRequestReadinessHoldAtHeadCopyWith(PullRequestReadinessHoldAtHead value, $Res Function(PullRequestReadinessHoldAtHead) _then) = _$PullRequestReadinessHoldAtHeadCopyWithImpl;
@useResult
$Res call({
 String sha
});




}
/// @nodoc
class _$PullRequestReadinessHoldAtHeadCopyWithImpl<$Res>
    implements $PullRequestReadinessHoldAtHeadCopyWith<$Res> {
  _$PullRequestReadinessHoldAtHeadCopyWithImpl(this._self, this._then);

  final PullRequestReadinessHoldAtHead _self;
  final $Res Function(PullRequestReadinessHoldAtHead) _then;

/// Create a copy of PullRequestReadinessHold
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? sha = null,}) {
  return _then(PullRequestReadinessHoldAtHead(
sha: null == sha ? _self.sha : sha // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
