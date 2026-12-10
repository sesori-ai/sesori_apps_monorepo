// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pull_request_merge_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PullRequestMergeState {

/// The label change that failed, retried on each poll.
 PullRequestReadinessRetry? get retry;/// The failure the last report showed; a different one reports at once.
 PullRequestReadinessRetry? get reportedRetry;/// The automatic merge attempt, for the next report only.
 PullRequestMergeAttempt? get mergeAttempt;/// The base branch the PR was ready for, when a retarget withdrew the
/// ready label; for the next report only.
 String? get retargetedFrom;/// The bridge's own handoff that the present ready label stands for, or
/// null when the PR carries no label the bridge vouches for.
 PullRequestReadinessGrant? get grant;/// Turning auto-merge on removed the label from an eligible PR. Until new
/// activity, readiness waits for the agent's own judgment.
 bool get resetPending;/// The ready label was just withdrawn: the report saying so goes first,
/// and only a later quiet report may add it back.
 bool get restoreAfterReport;/// Readiness is never added automatically at a head the hold covers.
 PullRequestReadinessHold? get hold;
/// Create a copy of PullRequestMergeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullRequestMergeStateCopyWith<PullRequestMergeState> get copyWith => _$PullRequestMergeStateCopyWithImpl<PullRequestMergeState>(this as PullRequestMergeState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PullRequestMergeState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestMergeState&&(identical(other.retry, _this.retry) || other.retry == _this.retry)&&(identical(other.reportedRetry, _this.reportedRetry) || other.reportedRetry == _this.reportedRetry)&&(identical(other.mergeAttempt, _this.mergeAttempt) || other.mergeAttempt == _this.mergeAttempt)&&(identical(other.retargetedFrom, _this.retargetedFrom) || other.retargetedFrom == _this.retargetedFrom)&&(identical(other.grant, _this.grant) || other.grant == _this.grant)&&(identical(other.resetPending, _this.resetPending) || other.resetPending == _this.resetPending)&&(identical(other.restoreAfterReport, _this.restoreAfterReport) || other.restoreAfterReport == _this.restoreAfterReport)&&(identical(other.hold, _this.hold) || other.hold == _this.hold));
}


@override
int get hashCode {
  final _this = this as PullRequestMergeState;
  return Object.hash(runtimeType,_this.retry,_this.reportedRetry,_this.mergeAttempt,_this.retargetedFrom,_this.grant,_this.resetPending,_this.restoreAfterReport,_this.hold);
}

@override
String toString() {
  final _this = this as PullRequestMergeState;
  return 'PullRequestMergeState(retry: ${_this.retry}, reportedRetry: ${_this.reportedRetry}, mergeAttempt: ${_this.mergeAttempt}, retargetedFrom: ${_this.retargetedFrom}, grant: ${_this.grant}, resetPending: ${_this.resetPending}, restoreAfterReport: ${_this.restoreAfterReport}, hold: ${_this.hold})';
}


}

/// @nodoc
abstract mixin class $PullRequestMergeStateCopyWith<$Res>  {
  factory $PullRequestMergeStateCopyWith(PullRequestMergeState value, $Res Function(PullRequestMergeState) _then) = _$PullRequestMergeStateCopyWithImpl;
@useResult
$Res call({
 PullRequestReadinessRetry? retry, PullRequestReadinessRetry? reportedRetry, PullRequestMergeAttempt? mergeAttempt, String? retargetedFrom, PullRequestReadinessGrant? grant, bool resetPending, bool restoreAfterReport, PullRequestReadinessHold? hold
});


$PullRequestReadinessGrantCopyWith<$Res>? get grant;$PullRequestReadinessHoldCopyWith<$Res>? get hold;

}
/// @nodoc
class _$PullRequestMergeStateCopyWithImpl<$Res>
    implements $PullRequestMergeStateCopyWith<$Res> {
  _$PullRequestMergeStateCopyWithImpl(this._self, this._then);

  final PullRequestMergeState _self;
  final $Res Function(PullRequestMergeState) _then;

/// Create a copy of PullRequestMergeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? retry = freezed,Object? reportedRetry = freezed,Object? mergeAttempt = freezed,Object? retargetedFrom = freezed,Object? grant = freezed,Object? resetPending = null,Object? restoreAfterReport = null,Object? hold = freezed,}) {
  return _then(PullRequestMergeState(
retry: freezed == retry ? _self.retry : retry // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessRetry?,reportedRetry: freezed == reportedRetry ? _self.reportedRetry : reportedRetry // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessRetry?,mergeAttempt: freezed == mergeAttempt ? _self.mergeAttempt : mergeAttempt // ignore: cast_nullable_to_non_nullable
as PullRequestMergeAttempt?,retargetedFrom: freezed == retargetedFrom ? _self.retargetedFrom : retargetedFrom // ignore: cast_nullable_to_non_nullable
as String?,grant: freezed == grant ? _self.grant : grant // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessGrant?,resetPending: null == resetPending ? _self.resetPending : resetPending // ignore: cast_nullable_to_non_nullable
as bool,restoreAfterReport: null == restoreAfterReport ? _self.restoreAfterReport : restoreAfterReport // ignore: cast_nullable_to_non_nullable
as bool,hold: freezed == hold ? _self.hold : hold // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessHold?,
  ));
}
/// Create a copy of PullRequestMergeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestReadinessGrantCopyWith<$Res>? get grant {
    if (_self.grant == null) {
    return null;
  }

  return $PullRequestReadinessGrantCopyWith<$Res>(_self.grant!, (value) {
    return _then(_self.copyWith(grant: value));
  });
}/// Create a copy of PullRequestMergeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestReadinessHoldCopyWith<$Res>? get hold {
    if (_self.hold == null) {
    return null;
  }

  return $PullRequestReadinessHoldCopyWith<$Res>(_self.hold!, (value) {
    return _then(_self.copyWith(hold: value));
  });
}
}



/// @nodoc


class _PullRequestMergeState implements PullRequestMergeState {
  const _PullRequestMergeState({required this.retry, required this.reportedRetry, required this.mergeAttempt, required this.retargetedFrom, required this.grant, required this.resetPending, required this.restoreAfterReport, required this.hold});
  

/// The label change that failed, retried on each poll.
@override final  PullRequestReadinessRetry? retry;
/// The failure the last report showed; a different one reports at once.
@override final  PullRequestReadinessRetry? reportedRetry;
/// The automatic merge attempt, for the next report only.
@override final  PullRequestMergeAttempt? mergeAttempt;
/// The base branch the PR was ready for, when a retarget withdrew the
/// ready label; for the next report only.
@override final  String? retargetedFrom;
/// The bridge's own handoff that the present ready label stands for, or
/// null when the PR carries no label the bridge vouches for.
@override final  PullRequestReadinessGrant? grant;
/// Turning auto-merge on removed the label from an eligible PR. Until new
/// activity, readiness waits for the agent's own judgment.
@override final  bool resetPending;
/// The ready label was just withdrawn: the report saying so goes first,
/// and only a later quiet report may add it back.
@override final  bool restoreAfterReport;
/// Readiness is never added automatically at a head the hold covers.
@override final  PullRequestReadinessHold? hold;

/// Create a copy of PullRequestMergeState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PullRequestMergeStateCopyWith<_PullRequestMergeState> get copyWith => __$PullRequestMergeStateCopyWithImpl<_PullRequestMergeState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PullRequestMergeState&&(identical(other.retry, retry) || other.retry == retry)&&(identical(other.reportedRetry, reportedRetry) || other.reportedRetry == reportedRetry)&&(identical(other.mergeAttempt, mergeAttempt) || other.mergeAttempt == mergeAttempt)&&(identical(other.retargetedFrom, retargetedFrom) || other.retargetedFrom == retargetedFrom)&&(identical(other.grant, grant) || other.grant == grant)&&(identical(other.resetPending, resetPending) || other.resetPending == resetPending)&&(identical(other.restoreAfterReport, restoreAfterReport) || other.restoreAfterReport == restoreAfterReport)&&(identical(other.hold, hold) || other.hold == hold));
}


@override
int get hashCode {
    return Object.hash(runtimeType,retry,reportedRetry,mergeAttempt,retargetedFrom,grant,resetPending,restoreAfterReport,hold);
}

@override
String toString() {
    return 'PullRequestMergeState(retry: $retry, reportedRetry: $reportedRetry, mergeAttempt: $mergeAttempt, retargetedFrom: $retargetedFrom, grant: $grant, resetPending: $resetPending, restoreAfterReport: $restoreAfterReport, hold: $hold)';
}


}

/// @nodoc
abstract mixin class _$PullRequestMergeStateCopyWith<$Res> implements $PullRequestMergeStateCopyWith<$Res> {
  factory _$PullRequestMergeStateCopyWith(_PullRequestMergeState value, $Res Function(_PullRequestMergeState) _then) = __$PullRequestMergeStateCopyWithImpl;
@override @useResult
$Res call({
 PullRequestReadinessRetry? retry, PullRequestReadinessRetry? reportedRetry, PullRequestMergeAttempt? mergeAttempt, String? retargetedFrom, PullRequestReadinessGrant? grant, bool resetPending, bool restoreAfterReport, PullRequestReadinessHold? hold
});


@override $PullRequestReadinessGrantCopyWith<$Res>? get grant;@override $PullRequestReadinessHoldCopyWith<$Res>? get hold;

}
/// @nodoc
class __$PullRequestMergeStateCopyWithImpl<$Res>
    implements _$PullRequestMergeStateCopyWith<$Res> {
  __$PullRequestMergeStateCopyWithImpl(this._self, this._then);

  final _PullRequestMergeState _self;
  final $Res Function(_PullRequestMergeState) _then;

/// Create a copy of PullRequestMergeState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? retry = freezed,Object? reportedRetry = freezed,Object? mergeAttempt = freezed,Object? retargetedFrom = freezed,Object? grant = freezed,Object? resetPending = null,Object? restoreAfterReport = null,Object? hold = freezed,}) {
  return _then(_PullRequestMergeState(
retry: freezed == retry ? _self.retry : retry // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessRetry?,reportedRetry: freezed == reportedRetry ? _self.reportedRetry : reportedRetry // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessRetry?,mergeAttempt: freezed == mergeAttempt ? _self.mergeAttempt : mergeAttempt // ignore: cast_nullable_to_non_nullable
as PullRequestMergeAttempt?,retargetedFrom: freezed == retargetedFrom ? _self.retargetedFrom : retargetedFrom // ignore: cast_nullable_to_non_nullable
as String?,grant: freezed == grant ? _self.grant : grant // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessGrant?,resetPending: null == resetPending ? _self.resetPending : resetPending // ignore: cast_nullable_to_non_nullable
as bool,restoreAfterReport: null == restoreAfterReport ? _self.restoreAfterReport : restoreAfterReport // ignore: cast_nullable_to_non_nullable
as bool,hold: freezed == hold ? _self.hold : hold // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessHold?,
  ));
}

/// Create a copy of PullRequestMergeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestReadinessGrantCopyWith<$Res>? get grant {
    if (_self.grant == null) {
    return null;
  }

  return $PullRequestReadinessGrantCopyWith<$Res>(_self.grant!, (value) {
    return _then(_self.copyWith(grant: value));
  });
}/// Create a copy of PullRequestMergeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestReadinessHoldCopyWith<$Res>? get hold {
    if (_self.hold == null) {
    return null;
  }

  return $PullRequestReadinessHoldCopyWith<$Res>(_self.hold!, (value) {
    return _then(_self.copyWith(hold: value));
  });
}
}

// dart format on
