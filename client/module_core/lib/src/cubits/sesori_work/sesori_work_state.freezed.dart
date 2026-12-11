// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_work_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriWorkState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkState()';
}


}

/// @nodoc
class $SesoriWorkStateCopyWith<$Res>  {
$SesoriWorkStateCopyWith(SesoriWorkState _, $Res Function(SesoriWorkState) __);
}



/// @nodoc


class SesoriWorkLoading implements SesoriWorkState {
  const SesoriWorkLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkState.loading()';
}


}




/// @nodoc


class SesoriWorkLoadFailed implements SesoriWorkState {
  const SesoriWorkLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkState.loadFailed()';
}


}




/// @nodoc


class SesoriWorkRestarting implements SesoriWorkState {
  const SesoriWorkRestarting();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkRestarting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriWorkState.restarting()';
}


}




/// @nodoc


class SesoriWorkLoaded implements SesoriWorkState {
  const SesoriWorkLoaded({required  List<SesoriWorkItem> openItems, required  List<SesoriWorkItem> blockedItems, required  List<SesoriWorkItem> doneItems}): _openItems = openItems,_blockedItems = blockedItems,_doneItems = doneItems;
  

/// Its open items, oldest first.
 final  List<SesoriWorkItem> _openItems;
/// Its open items, oldest first.
 List<SesoriWorkItem> get openItems {
  if (_openItems is EqualUnmodifiableListView) return _openItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_openItems);
}

/// Its items that wait on something, oldest first.
 final  List<SesoriWorkItem> _blockedItems;
/// Its items that wait on something, oldest first.
 List<SesoriWorkItem> get blockedItems {
  if (_blockedItems is EqualUnmodifiableListView) return _blockedItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_blockedItems);
}

/// Its recently completed items, newest first.
 final  List<SesoriWorkItem> _doneItems;
/// Its recently completed items, newest first.
 List<SesoriWorkItem> get doneItems {
  if (_doneItems is EqualUnmodifiableListView) return _doneItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_doneItems);
}


/// Create a copy of SesoriWorkState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriWorkLoadedCopyWith<SesoriWorkLoaded> get copyWith => _$SesoriWorkLoadedCopyWithImpl<SesoriWorkLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriWorkLoaded&&const DeepCollectionEquality().equals(other.openItems, _openItems)&&const DeepCollectionEquality().equals(other.blockedItems, _blockedItems)&&const DeepCollectionEquality().equals(other.doneItems, _doneItems));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_openItems),const DeepCollectionEquality().hash(_blockedItems),const DeepCollectionEquality().hash(_doneItems));
}

@override
String toString() {
    return 'SesoriWorkState.loaded(openItems: $openItems, blockedItems: $blockedItems, doneItems: $doneItems)';
}


}

/// @nodoc
abstract mixin class $SesoriWorkLoadedCopyWith<$Res> implements $SesoriWorkStateCopyWith<$Res> {
  factory $SesoriWorkLoadedCopyWith(SesoriWorkLoaded value, $Res Function(SesoriWorkLoaded) _then) = _$SesoriWorkLoadedCopyWithImpl;
@useResult
$Res call({
 List<SesoriWorkItem> openItems, List<SesoriWorkItem> blockedItems, List<SesoriWorkItem> doneItems
});




}
/// @nodoc
class _$SesoriWorkLoadedCopyWithImpl<$Res>
    implements $SesoriWorkLoadedCopyWith<$Res> {
  _$SesoriWorkLoadedCopyWithImpl(this._self, this._then);

  final SesoriWorkLoaded _self;
  final $Res Function(SesoriWorkLoaded) _then;

/// Create a copy of SesoriWorkState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? openItems = null,Object? blockedItems = null,Object? doneItems = null,}) {
  return _then(SesoriWorkLoaded(
openItems: null == openItems ? _self._openItems : openItems // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,blockedItems: null == blockedItems ? _self._blockedItems : blockedItems // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,doneItems: null == doneItems ? _self._doneItems : doneItems // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,
  ));
}


}

// dart format on
