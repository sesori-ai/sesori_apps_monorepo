// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_first_setup_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriFirstSetupState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriFirstSetupState()';
}


}

/// @nodoc
class $SesoriFirstSetupStateCopyWith<$Res>  {
$SesoriFirstSetupStateCopyWith(SesoriFirstSetupState _, $Res Function(SesoriFirstSetupState) __);
}



/// @nodoc


class SesoriFirstSetupClosed implements SesoriFirstSetupState {
  const SesoriFirstSetupClosed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupClosed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriFirstSetupState.closed()';
}


}




/// @nodoc


class SesoriFirstSetupChoosing implements SesoriFirstSetupState {
  const SesoriFirstSetupChoosing({required  Set<String> installable}): _installable = installable;
  

 final  Set<String> _installable;
 Set<String> get installable {
  if (_installable is EqualUnmodifiableSetView) return _installable;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_installable);
}


/// Create a copy of SesoriFirstSetupState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriFirstSetupChoosingCopyWith<SesoriFirstSetupChoosing> get copyWith => _$SesoriFirstSetupChoosingCopyWithImpl<SesoriFirstSetupChoosing>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupChoosing&&const DeepCollectionEquality().equals(other.installable, _installable));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_installable));
}

@override
String toString() {
    return 'SesoriFirstSetupState.choosing(installable: $installable)';
}


}

/// @nodoc
abstract mixin class $SesoriFirstSetupChoosingCopyWith<$Res> implements $SesoriFirstSetupStateCopyWith<$Res> {
  factory $SesoriFirstSetupChoosingCopyWith(SesoriFirstSetupChoosing value, $Res Function(SesoriFirstSetupChoosing) _then) = _$SesoriFirstSetupChoosingCopyWithImpl;
@useResult
$Res call({
 Set<String> installable
});




}
/// @nodoc
class _$SesoriFirstSetupChoosingCopyWithImpl<$Res>
    implements $SesoriFirstSetupChoosingCopyWith<$Res> {
  _$SesoriFirstSetupChoosingCopyWithImpl(this._self, this._then);

  final SesoriFirstSetupChoosing _self;
  final $Res Function(SesoriFirstSetupChoosing) _then;

/// Create a copy of SesoriFirstSetupState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? installable = null,}) {
  return _then(SesoriFirstSetupChoosing(
installable: null == installable ? _self._installable : installable // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}


}

/// @nodoc


class SesoriFirstSetupTool implements SesoriFirstSetupState {
  const SesoriFirstSetupTool({required this.pluginId, required this.step});
  

 final  String pluginId;
 final  SesoriFirstSetupStep step;

/// Create a copy of SesoriFirstSetupState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriFirstSetupToolCopyWith<SesoriFirstSetupTool> get copyWith => _$SesoriFirstSetupToolCopyWithImpl<SesoriFirstSetupTool>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupTool&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.step, step) || other.step == step));
}


@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,step);
}

@override
String toString() {
    return 'SesoriFirstSetupState.tool(pluginId: $pluginId, step: $step)';
}


}

/// @nodoc
abstract mixin class $SesoriFirstSetupToolCopyWith<$Res> implements $SesoriFirstSetupStateCopyWith<$Res> {
  factory $SesoriFirstSetupToolCopyWith(SesoriFirstSetupTool value, $Res Function(SesoriFirstSetupTool) _then) = _$SesoriFirstSetupToolCopyWithImpl;
@useResult
$Res call({
 String pluginId, SesoriFirstSetupStep step
});


$SesoriFirstSetupStepCopyWith<$Res> get step;

}
/// @nodoc
class _$SesoriFirstSetupToolCopyWithImpl<$Res>
    implements $SesoriFirstSetupToolCopyWith<$Res> {
  _$SesoriFirstSetupToolCopyWithImpl(this._self, this._then);

  final SesoriFirstSetupTool _self;
  final $Res Function(SesoriFirstSetupTool) _then;

/// Create a copy of SesoriFirstSetupState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? step = null,}) {
  return _then(SesoriFirstSetupTool(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as SesoriFirstSetupStep,
  ));
}

/// Create a copy of SesoriFirstSetupState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriFirstSetupStepCopyWith<$Res> get step {
  
  return $SesoriFirstSetupStepCopyWith<$Res>(_self.step, (value) {
    return _then(_self.copyWith(step: value));
  });
}
}

/// @nodoc
mixin _$SesoriFirstSetupStep {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupStep);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriFirstSetupStep()';
}


}

/// @nodoc
class $SesoriFirstSetupStepCopyWith<$Res>  {
$SesoriFirstSetupStepCopyWith(SesoriFirstSetupStep _, $Res Function(SesoriFirstSetupStep) __);
}



/// @nodoc


class SesoriFirstSetupChecking implements SesoriFirstSetupStep {
  const SesoriFirstSetupChecking();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupChecking);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriFirstSetupStep.checking()';
}


}




/// @nodoc


class SesoriFirstSetupInstalling implements SesoriFirstSetupStep {
  const SesoriFirstSetupInstalling();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupInstalling);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriFirstSetupStep.installing()';
}


}




/// @nodoc


class SesoriFirstSetupInstallFailed implements SesoriFirstSetupStep {
  const SesoriFirstSetupInstallFailed({required this.problem});
  

 final  SesoriInstallProblem problem;

/// Create a copy of SesoriFirstSetupStep
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriFirstSetupInstallFailedCopyWith<SesoriFirstSetupInstallFailed> get copyWith => _$SesoriFirstSetupInstallFailedCopyWithImpl<SesoriFirstSetupInstallFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupInstallFailed&&(identical(other.problem, problem) || other.problem == problem));
}


@override
int get hashCode {
    return Object.hash(runtimeType,problem);
}

@override
String toString() {
    return 'SesoriFirstSetupStep.installFailed(problem: $problem)';
}


}

/// @nodoc
abstract mixin class $SesoriFirstSetupInstallFailedCopyWith<$Res> implements $SesoriFirstSetupStepCopyWith<$Res> {
  factory $SesoriFirstSetupInstallFailedCopyWith(SesoriFirstSetupInstallFailed value, $Res Function(SesoriFirstSetupInstallFailed) _then) = _$SesoriFirstSetupInstallFailedCopyWithImpl;
@useResult
$Res call({
 SesoriInstallProblem problem
});




}
/// @nodoc
class _$SesoriFirstSetupInstallFailedCopyWithImpl<$Res>
    implements $SesoriFirstSetupInstallFailedCopyWith<$Res> {
  _$SesoriFirstSetupInstallFailedCopyWithImpl(this._self, this._then);

  final SesoriFirstSetupInstallFailed _self;
  final $Res Function(SesoriFirstSetupInstallFailed) _then;

/// Create a copy of SesoriFirstSetupStep
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? problem = null,}) {
  return _then(SesoriFirstSetupInstallFailed(
problem: null == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as SesoriInstallProblem,
  ));
}


}

/// @nodoc


class SesoriFirstSetupInstallByHand implements SesoriFirstSetupStep {
  const SesoriFirstSetupInstallByHand({required this.update});
  

 final  bool update;

/// Create a copy of SesoriFirstSetupStep
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriFirstSetupInstallByHandCopyWith<SesoriFirstSetupInstallByHand> get copyWith => _$SesoriFirstSetupInstallByHandCopyWithImpl<SesoriFirstSetupInstallByHand>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupInstallByHand&&(identical(other.update, update) || other.update == update));
}


@override
int get hashCode {
    return Object.hash(runtimeType,update);
}

@override
String toString() {
    return 'SesoriFirstSetupStep.installByHand(update: $update)';
}


}

/// @nodoc
abstract mixin class $SesoriFirstSetupInstallByHandCopyWith<$Res> implements $SesoriFirstSetupStepCopyWith<$Res> {
  factory $SesoriFirstSetupInstallByHandCopyWith(SesoriFirstSetupInstallByHand value, $Res Function(SesoriFirstSetupInstallByHand) _then) = _$SesoriFirstSetupInstallByHandCopyWithImpl;
@useResult
$Res call({
 bool update
});




}
/// @nodoc
class _$SesoriFirstSetupInstallByHandCopyWithImpl<$Res>
    implements $SesoriFirstSetupInstallByHandCopyWith<$Res> {
  _$SesoriFirstSetupInstallByHandCopyWithImpl(this._self, this._then);

  final SesoriFirstSetupInstallByHand _self;
  final $Res Function(SesoriFirstSetupInstallByHand) _then;

/// Create a copy of SesoriFirstSetupStep
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? update = null,}) {
  return _then(SesoriFirstSetupInstallByHand(
update: null == update ? _self.update : update // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class SesoriFirstSetupSignIn implements SesoriFirstSetupStep {
  const SesoriFirstSetupSignIn();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupSignIn);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriFirstSetupStep.signIn()';
}


}




/// @nodoc


class SesoriFirstSetupBlocked implements SesoriFirstSetupStep {
  const SesoriFirstSetupBlocked({required this.reason, required this.hint, required this.tried});
  

 final  SesoriHarnessUnavailableReason? reason;
 final  String? hint;
 final  bool tried;

/// Create a copy of SesoriFirstSetupStep
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriFirstSetupBlockedCopyWith<SesoriFirstSetupBlocked> get copyWith => _$SesoriFirstSetupBlockedCopyWithImpl<SesoriFirstSetupBlocked>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupBlocked&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.hint, hint) || other.hint == hint)&&(identical(other.tried, tried) || other.tried == tried));
}


@override
int get hashCode {
    return Object.hash(runtimeType,reason,hint,tried);
}

@override
String toString() {
    return 'SesoriFirstSetupStep.blocked(reason: $reason, hint: $hint, tried: $tried)';
}


}

/// @nodoc
abstract mixin class $SesoriFirstSetupBlockedCopyWith<$Res> implements $SesoriFirstSetupStepCopyWith<$Res> {
  factory $SesoriFirstSetupBlockedCopyWith(SesoriFirstSetupBlocked value, $Res Function(SesoriFirstSetupBlocked) _then) = _$SesoriFirstSetupBlockedCopyWithImpl;
@useResult
$Res call({
 SesoriHarnessUnavailableReason? reason, String? hint, bool tried
});




}
/// @nodoc
class _$SesoriFirstSetupBlockedCopyWithImpl<$Res>
    implements $SesoriFirstSetupBlockedCopyWith<$Res> {
  _$SesoriFirstSetupBlockedCopyWithImpl(this._self, this._then);

  final SesoriFirstSetupBlocked _self;
  final $Res Function(SesoriFirstSetupBlocked) _then;

/// Create a copy of SesoriFirstSetupStep
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = freezed,Object? hint = freezed,Object? tried = null,}) {
  return _then(SesoriFirstSetupBlocked(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as SesoriHarnessUnavailableReason?,hint: freezed == hint ? _self.hint : hint // ignore: cast_nullable_to_non_nullable
as String?,tried: null == tried ? _self.tried : tried // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class SesoriFirstSetupNeedsSettings implements SesoriFirstSetupStep {
  const SesoriFirstSetupNeedsSettings({required this.reason});
  

 final  SesoriHarnessUnavailableReason? reason;

/// Create a copy of SesoriFirstSetupStep
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriFirstSetupNeedsSettingsCopyWith<SesoriFirstSetupNeedsSettings> get copyWith => _$SesoriFirstSetupNeedsSettingsCopyWithImpl<SesoriFirstSetupNeedsSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupNeedsSettings&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'SesoriFirstSetupStep.needsSettings(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $SesoriFirstSetupNeedsSettingsCopyWith<$Res> implements $SesoriFirstSetupStepCopyWith<$Res> {
  factory $SesoriFirstSetupNeedsSettingsCopyWith(SesoriFirstSetupNeedsSettings value, $Res Function(SesoriFirstSetupNeedsSettings) _then) = _$SesoriFirstSetupNeedsSettingsCopyWithImpl;
@useResult
$Res call({
 SesoriHarnessUnavailableReason? reason
});




}
/// @nodoc
class _$SesoriFirstSetupNeedsSettingsCopyWithImpl<$Res>
    implements $SesoriFirstSetupNeedsSettingsCopyWith<$Res> {
  _$SesoriFirstSetupNeedsSettingsCopyWithImpl(this._self, this._then);

  final SesoriFirstSetupNeedsSettings _self;
  final $Res Function(SesoriFirstSetupNeedsSettings) _then;

/// Create a copy of SesoriFirstSetupStep
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = freezed,}) {
  return _then(SesoriFirstSetupNeedsSettings(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as SesoriHarnessUnavailableReason?,
  ));
}


}

/// @nodoc


class SesoriFirstSetupReady implements SesoriFirstSetupStep {
  const SesoriFirstSetupReady();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriFirstSetupReady);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriFirstSetupStep.ready()';
}


}




// dart format on
