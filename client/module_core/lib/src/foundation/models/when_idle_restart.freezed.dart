// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'when_idle_restart.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WhenIdleRestart {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WhenIdleRestart);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'WhenIdleRestart()';
}


}

/// @nodoc
class $WhenIdleRestartCopyWith<$Res>  {
$WhenIdleRestartCopyWith(WhenIdleRestart _, $Res Function(WhenIdleRestart) __);
}



/// @nodoc


class WhenIdleRestartNotOffered implements WhenIdleRestart {
  const WhenIdleRestartNotOffered();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WhenIdleRestartNotOffered);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'WhenIdleRestart.notOffered()';
}


}




/// @nodoc


class WhenIdleRestartAfterQuietWindow implements WhenIdleRestart {
  const WhenIdleRestartAfterQuietWindow();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WhenIdleRestartAfterQuietWindow);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'WhenIdleRestart.afterQuietWindow()';
}


}




/// @nodoc


class WhenIdleRestartUntilNothingIsLost implements WhenIdleRestart {
  const WhenIdleRestartUntilNothingIsLost({required  List<String> quietPluginIds}): _quietPluginIds = quietPluginIds;
  

 final  List<String> _quietPluginIds;
 List<String> get quietPluginIds {
  if (_quietPluginIds is EqualUnmodifiableListView) return _quietPluginIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_quietPluginIds);
}


/// Create a copy of WhenIdleRestart
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WhenIdleRestartUntilNothingIsLostCopyWith<WhenIdleRestartUntilNothingIsLost> get copyWith => _$WhenIdleRestartUntilNothingIsLostCopyWithImpl<WhenIdleRestartUntilNothingIsLost>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is WhenIdleRestartUntilNothingIsLost&&const DeepCollectionEquality().equals(other.quietPluginIds, _quietPluginIds));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_quietPluginIds));
}

@override
String toString() {
    return 'WhenIdleRestart.untilNothingIsLost(quietPluginIds: $quietPluginIds)';
}


}

/// @nodoc
abstract mixin class $WhenIdleRestartUntilNothingIsLostCopyWith<$Res> implements $WhenIdleRestartCopyWith<$Res> {
  factory $WhenIdleRestartUntilNothingIsLostCopyWith(WhenIdleRestartUntilNothingIsLost value, $Res Function(WhenIdleRestartUntilNothingIsLost) _then) = _$WhenIdleRestartUntilNothingIsLostCopyWithImpl;
@useResult
$Res call({
 List<String> quietPluginIds
});




}
/// @nodoc
class _$WhenIdleRestartUntilNothingIsLostCopyWithImpl<$Res>
    implements $WhenIdleRestartUntilNothingIsLostCopyWith<$Res> {
  _$WhenIdleRestartUntilNothingIsLostCopyWithImpl(this._self, this._then);

  final WhenIdleRestartUntilNothingIsLost _self;
  final $Res Function(WhenIdleRestartUntilNothingIsLost) _then;

/// Create a copy of WhenIdleRestart
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? quietPluginIds = null,}) {
  return _then(WhenIdleRestartUntilNothingIsLost(
quietPluginIds: null == quietPluginIds ? _self._quietPluginIds : quietPluginIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
