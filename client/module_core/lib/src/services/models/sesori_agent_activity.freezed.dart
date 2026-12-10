// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_agent_activity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriAgentActivity {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentActivity);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentActivity()';
}


}

/// @nodoc
class $SesoriAgentActivityCopyWith<$Res>  {
$SesoriAgentActivityCopyWith(SesoriAgentActivity _, $Res Function(SesoriAgentActivity) __);
}



/// @nodoc


class SesoriAgentIdle implements SesoriAgentActivity {
  const SesoriAgentIdle();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentIdle);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentActivity.idle()';
}


}




/// @nodoc


class SesoriAgentWorking implements SesoriAgentActivity {
  const SesoriAgentWorking({required this.backgroundTasks});
  

 final  int backgroundTasks;

/// Create a copy of SesoriAgentActivity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentWorkingCopyWith<SesoriAgentWorking> get copyWith => _$SesoriAgentWorkingCopyWithImpl<SesoriAgentWorking>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentWorking&&(identical(other.backgroundTasks, backgroundTasks) || other.backgroundTasks == backgroundTasks));
}


@override
int get hashCode {
    return Object.hash(runtimeType,backgroundTasks);
}

@override
String toString() {
    return 'SesoriAgentActivity.working(backgroundTasks: $backgroundTasks)';
}


}

/// @nodoc
abstract mixin class $SesoriAgentWorkingCopyWith<$Res> implements $SesoriAgentActivityCopyWith<$Res> {
  factory $SesoriAgentWorkingCopyWith(SesoriAgentWorking value, $Res Function(SesoriAgentWorking) _then) = _$SesoriAgentWorkingCopyWithImpl;
@useResult
$Res call({
 int backgroundTasks
});




}
/// @nodoc
class _$SesoriAgentWorkingCopyWithImpl<$Res>
    implements $SesoriAgentWorkingCopyWith<$Res> {
  _$SesoriAgentWorkingCopyWithImpl(this._self, this._then);

  final SesoriAgentWorking _self;
  final $Res Function(SesoriAgentWorking) _then;

/// Create a copy of SesoriAgentActivity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? backgroundTasks = null,}) {
  return _then(SesoriAgentWorking(
backgroundTasks: null == backgroundTasks ? _self.backgroundTasks : backgroundTasks // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class SesoriAgentAwaitingInput implements SesoriAgentActivity {
  const SesoriAgentAwaitingInput();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentAwaitingInput);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentActivity.awaitingInput()';
}


}




// dart format on
