// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'delete_account_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DeleteAccountState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DeleteAccountState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DeleteAccountState()';
}


}

/// @nodoc
class $DeleteAccountStateCopyWith<$Res>  {
$DeleteAccountStateCopyWith(DeleteAccountState _, $Res Function(DeleteAccountState) __);
}



/// @nodoc


class DeleteAccountUnavailable implements DeleteAccountState {
  const DeleteAccountUnavailable();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DeleteAccountUnavailable);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DeleteAccountState.unavailable()';
}


}




/// @nodoc


class DeleteAccountConfirming implements DeleteAccountState {
  const DeleteAccountConfirming();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DeleteAccountConfirming);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DeleteAccountState.confirming()';
}


}




/// @nodoc


class DeleteAccountSigningIn implements DeleteAccountState {
  const DeleteAccountSigningIn({required this.problem, required this.waiting});
  

 final  DeleteAccountProofProblem? problem;
/// Whether a proof is under way, for example in the browser.
 final  bool waiting;

/// Create a copy of DeleteAccountState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeleteAccountSigningInCopyWith<DeleteAccountSigningIn> get copyWith => _$DeleteAccountSigningInCopyWithImpl<DeleteAccountSigningIn>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DeleteAccountSigningIn&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.waiting, waiting) || other.waiting == waiting));
}


@override
int get hashCode {
    return Object.hash(runtimeType,problem,waiting);
}

@override
String toString() {
    return 'DeleteAccountState.signingIn(problem: $problem, waiting: $waiting)';
}


}

/// @nodoc
abstract mixin class $DeleteAccountSigningInCopyWith<$Res> implements $DeleteAccountStateCopyWith<$Res> {
  factory $DeleteAccountSigningInCopyWith(DeleteAccountSigningIn value, $Res Function(DeleteAccountSigningIn) _then) = _$DeleteAccountSigningInCopyWithImpl;
@useResult
$Res call({
 DeleteAccountProofProblem? problem, bool waiting
});




}
/// @nodoc
class _$DeleteAccountSigningInCopyWithImpl<$Res>
    implements $DeleteAccountSigningInCopyWith<$Res> {
  _$DeleteAccountSigningInCopyWithImpl(this._self, this._then);

  final DeleteAccountSigningIn _self;
  final $Res Function(DeleteAccountSigningIn) _then;

/// Create a copy of DeleteAccountState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? problem = freezed,Object? waiting = null,}) {
  return _then(DeleteAccountSigningIn(
problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as DeleteAccountProofProblem?,waiting: null == waiting ? _self.waiting : waiting // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class DeleteAccountDeleting implements DeleteAccountState {
  const DeleteAccountDeleting();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DeleteAccountDeleting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DeleteAccountState.deleting()';
}


}




/// @nodoc


class DeleteAccountFailed implements DeleteAccountState {
  const DeleteAccountFailed({required this.mayBeDeleted});
  

/// Whether the account may be gone all the same, as a delete request got no
/// clear answer. When false, nothing was deleted.
 final  bool mayBeDeleted;

/// Create a copy of DeleteAccountState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeleteAccountFailedCopyWith<DeleteAccountFailed> get copyWith => _$DeleteAccountFailedCopyWithImpl<DeleteAccountFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DeleteAccountFailed&&(identical(other.mayBeDeleted, mayBeDeleted) || other.mayBeDeleted == mayBeDeleted));
}


@override
int get hashCode {
    return Object.hash(runtimeType,mayBeDeleted);
}

@override
String toString() {
    return 'DeleteAccountState.failed(mayBeDeleted: $mayBeDeleted)';
}


}

/// @nodoc
abstract mixin class $DeleteAccountFailedCopyWith<$Res> implements $DeleteAccountStateCopyWith<$Res> {
  factory $DeleteAccountFailedCopyWith(DeleteAccountFailed value, $Res Function(DeleteAccountFailed) _then) = _$DeleteAccountFailedCopyWithImpl;
@useResult
$Res call({
 bool mayBeDeleted
});




}
/// @nodoc
class _$DeleteAccountFailedCopyWithImpl<$Res>
    implements $DeleteAccountFailedCopyWith<$Res> {
  _$DeleteAccountFailedCopyWithImpl(this._self, this._then);

  final DeleteAccountFailed _self;
  final $Res Function(DeleteAccountFailed) _then;

/// Create a copy of DeleteAccountState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? mayBeDeleted = null,}) {
  return _then(DeleteAccountFailed(
mayBeDeleted: null == mayBeDeleted ? _self.mayBeDeleted : mayBeDeleted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
