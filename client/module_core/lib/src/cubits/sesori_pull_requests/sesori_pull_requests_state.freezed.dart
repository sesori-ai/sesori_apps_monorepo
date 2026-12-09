// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_pull_requests_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriPullRequestsState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriPullRequestsState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriPullRequestsState()';
}


}

/// @nodoc
class $SesoriPullRequestsStateCopyWith<$Res>  {
$SesoriPullRequestsStateCopyWith(SesoriPullRequestsState _, $Res Function(SesoriPullRequestsState) __);
}



/// @nodoc


class SesoriPullRequestsLoading implements SesoriPullRequestsState {
  const SesoriPullRequestsLoading({required this.showedTab});
  

 final  bool showedTab;

/// Create a copy of SesoriPullRequestsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriPullRequestsLoadingCopyWith<SesoriPullRequestsLoading> get copyWith => _$SesoriPullRequestsLoadingCopyWithImpl<SesoriPullRequestsLoading>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriPullRequestsLoading&&(identical(other.showedTab, showedTab) || other.showedTab == showedTab));
}


@override
int get hashCode {
    return Object.hash(runtimeType,showedTab);
}

@override
String toString() {
    return 'SesoriPullRequestsState.loading(showedTab: $showedTab)';
}


}

/// @nodoc
abstract mixin class $SesoriPullRequestsLoadingCopyWith<$Res> implements $SesoriPullRequestsStateCopyWith<$Res> {
  factory $SesoriPullRequestsLoadingCopyWith(SesoriPullRequestsLoading value, $Res Function(SesoriPullRequestsLoading) _then) = _$SesoriPullRequestsLoadingCopyWithImpl;
@useResult
$Res call({
 bool showedTab
});




}
/// @nodoc
class _$SesoriPullRequestsLoadingCopyWithImpl<$Res>
    implements $SesoriPullRequestsLoadingCopyWith<$Res> {
  _$SesoriPullRequestsLoadingCopyWithImpl(this._self, this._then);

  final SesoriPullRequestsLoading _self;
  final $Res Function(SesoriPullRequestsLoading) _then;

/// Create a copy of SesoriPullRequestsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? showedTab = null,}) {
  return _then(SesoriPullRequestsLoading(
showedTab: null == showedTab ? _self.showedTab : showedTab // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class SesoriPullRequestsLoadFailed implements SesoriPullRequestsState {
  const SesoriPullRequestsLoadFailed({required this.showedTab});
  

 final  bool showedTab;

/// Create a copy of SesoriPullRequestsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriPullRequestsLoadFailedCopyWith<SesoriPullRequestsLoadFailed> get copyWith => _$SesoriPullRequestsLoadFailedCopyWithImpl<SesoriPullRequestsLoadFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriPullRequestsLoadFailed&&(identical(other.showedTab, showedTab) || other.showedTab == showedTab));
}


@override
int get hashCode {
    return Object.hash(runtimeType,showedTab);
}

@override
String toString() {
    return 'SesoriPullRequestsState.loadFailed(showedTab: $showedTab)';
}


}

/// @nodoc
abstract mixin class $SesoriPullRequestsLoadFailedCopyWith<$Res> implements $SesoriPullRequestsStateCopyWith<$Res> {
  factory $SesoriPullRequestsLoadFailedCopyWith(SesoriPullRequestsLoadFailed value, $Res Function(SesoriPullRequestsLoadFailed) _then) = _$SesoriPullRequestsLoadFailedCopyWithImpl;
@useResult
$Res call({
 bool showedTab
});




}
/// @nodoc
class _$SesoriPullRequestsLoadFailedCopyWithImpl<$Res>
    implements $SesoriPullRequestsLoadFailedCopyWith<$Res> {
  _$SesoriPullRequestsLoadFailedCopyWithImpl(this._self, this._then);

  final SesoriPullRequestsLoadFailed _self;
  final $Res Function(SesoriPullRequestsLoadFailed) _then;

/// Create a copy of SesoriPullRequestsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? showedTab = null,}) {
  return _then(SesoriPullRequestsLoadFailed(
showedTab: null == showedTab ? _self.showedTab : showedTab // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class SesoriPullRequestsLoaded implements SesoriPullRequestsState {
  const SesoriPullRequestsLoaded({required  List<SesoriPullRequest> pullRequests}): _pullRequests = pullRequests;
  

 final  List<SesoriPullRequest> _pullRequests;
 List<SesoriPullRequest> get pullRequests {
  if (_pullRequests is EqualUnmodifiableListView) return _pullRequests;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pullRequests);
}


/// Create a copy of SesoriPullRequestsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriPullRequestsLoadedCopyWith<SesoriPullRequestsLoaded> get copyWith => _$SesoriPullRequestsLoadedCopyWithImpl<SesoriPullRequestsLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriPullRequestsLoaded&&const DeepCollectionEquality().equals(other.pullRequests, _pullRequests));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_pullRequests));
}

@override
String toString() {
    return 'SesoriPullRequestsState.loaded(pullRequests: $pullRequests)';
}


}

/// @nodoc
abstract mixin class $SesoriPullRequestsLoadedCopyWith<$Res> implements $SesoriPullRequestsStateCopyWith<$Res> {
  factory $SesoriPullRequestsLoadedCopyWith(SesoriPullRequestsLoaded value, $Res Function(SesoriPullRequestsLoaded) _then) = _$SesoriPullRequestsLoadedCopyWithImpl;
@useResult
$Res call({
 List<SesoriPullRequest> pullRequests
});




}
/// @nodoc
class _$SesoriPullRequestsLoadedCopyWithImpl<$Res>
    implements $SesoriPullRequestsLoadedCopyWith<$Res> {
  _$SesoriPullRequestsLoadedCopyWithImpl(this._self, this._then);

  final SesoriPullRequestsLoaded _self;
  final $Res Function(SesoriPullRequestsLoaded) _then;

/// Create a copy of SesoriPullRequestsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pullRequests = null,}) {
  return _then(SesoriPullRequestsLoaded(
pullRequests: null == pullRequests ? _self._pullRequests : pullRequests // ignore: cast_nullable_to_non_nullable
as List<SesoriPullRequest>,
  ));
}


}

// dart format on
