// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'stored_pull_request_watch.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StoredPullRequestWatch {

 String get owner; String get repo; int get number;/// The PR's title at the last report, for lists.
 String get title; bool get autoMerge;/// Where [autoMerge] came from.
@JsonKey(defaultValue: PullRequestAutoMergeSource.unrecorded) PullRequestAutoMergeSource get autoMergeSource;/// This watch's own required reviewers, set with `watch_pr`; null follows
/// the settings' default, as watches saved before the field do.
 List<String>? get requiredReviewers;/// What the last report to this session covered.
 PullRequestBaseline get baseline; DateTime get lastReportAt;/// What the app shows for the watch, as of the PR's last poll. A merged
/// watch stops polling once its last report is sent, and stays as long
/// as its session.
 PullRequestWatchStatus get status;/// The PR's readiness grant as of its last poll; every watch of the PR
/// holds the same one.
 PullRequestReadinessGrant? get readinessGrant;/// The head at which `unmark_pr_ready` holds the PR's readiness off, as
/// of its last poll; every watch of the PR holds the same one. Watches
/// saved before the field have no hold.
 String? get readinessHeldAtHead;/// An unmark holds readiness off at whatever head the next poll sees,
/// because reading the head at unmark failed; [readinessHeldAtHead] is
/// null meanwhile.
@JsonKey(defaultValue: false) bool get readinessHoldUnbound;
/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredPullRequestWatchCopyWith<StoredPullRequestWatch> get copyWith => _$StoredPullRequestWatchCopyWithImpl<StoredPullRequestWatch>(this as StoredPullRequestWatch, _$identity);

  /// Serializes this StoredPullRequestWatch to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StoredPullRequestWatch;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredPullRequestWatch&&(identical(other.owner, _this.owner) || other.owner == _this.owner)&&(identical(other.repo, _this.repo) || other.repo == _this.repo)&&(identical(other.number, _this.number) || other.number == _this.number)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.autoMerge, _this.autoMerge) || other.autoMerge == _this.autoMerge)&&(identical(other.autoMergeSource, _this.autoMergeSource) || other.autoMergeSource == _this.autoMergeSource)&&const DeepCollectionEquality().equals(other.requiredReviewers, _this.requiredReviewers)&&(identical(other.baseline, _this.baseline) || other.baseline == _this.baseline)&&(identical(other.lastReportAt, _this.lastReportAt) || other.lastReportAt == _this.lastReportAt)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.readinessGrant, _this.readinessGrant) || other.readinessGrant == _this.readinessGrant)&&(identical(other.readinessHeldAtHead, _this.readinessHeldAtHead) || other.readinessHeldAtHead == _this.readinessHeldAtHead)&&(identical(other.readinessHoldUnbound, _this.readinessHoldUnbound) || other.readinessHoldUnbound == _this.readinessHoldUnbound));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StoredPullRequestWatch;
  return Object.hash(runtimeType,_this.owner,_this.repo,_this.number,_this.title,_this.autoMerge,_this.autoMergeSource,const DeepCollectionEquality().hash(_this.requiredReviewers),_this.baseline,_this.lastReportAt,_this.status,_this.readinessGrant,_this.readinessHeldAtHead,_this.readinessHoldUnbound);
}

@override
String toString() {
  final _this = this as StoredPullRequestWatch;
  return 'StoredPullRequestWatch(owner: ${_this.owner}, repo: ${_this.repo}, number: ${_this.number}, title: ${_this.title}, autoMerge: ${_this.autoMerge}, autoMergeSource: ${_this.autoMergeSource}, requiredReviewers: ${_this.requiredReviewers}, baseline: ${_this.baseline}, lastReportAt: ${_this.lastReportAt}, status: ${_this.status}, readinessGrant: ${_this.readinessGrant}, readinessHeldAtHead: ${_this.readinessHeldAtHead}, readinessHoldUnbound: ${_this.readinessHoldUnbound})';
}


}

/// @nodoc
abstract mixin class $StoredPullRequestWatchCopyWith<$Res>  {
  factory $StoredPullRequestWatchCopyWith(StoredPullRequestWatch value, $Res Function(StoredPullRequestWatch) _then) = _$StoredPullRequestWatchCopyWithImpl;
@useResult
$Res call({
 String owner, String repo, int number, String title, bool autoMerge,@JsonKey(defaultValue: PullRequestAutoMergeSource.unrecorded) PullRequestAutoMergeSource autoMergeSource, List<String>? requiredReviewers, PullRequestBaseline baseline, DateTime lastReportAt, PullRequestWatchStatus status, PullRequestReadinessGrant? readinessGrant, String? readinessHeldAtHead,@JsonKey(defaultValue: false) bool readinessHoldUnbound
});


$PullRequestBaselineCopyWith<$Res> get baseline;$PullRequestWatchStatusCopyWith<$Res> get status;$PullRequestReadinessGrantCopyWith<$Res>? get readinessGrant;

}
/// @nodoc
class _$StoredPullRequestWatchCopyWithImpl<$Res>
    implements $StoredPullRequestWatchCopyWith<$Res> {
  _$StoredPullRequestWatchCopyWithImpl(this._self, this._then);

  final StoredPullRequestWatch _self;
  final $Res Function(StoredPullRequestWatch) _then;

/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? owner = null,Object? repo = null,Object? number = null,Object? title = null,Object? autoMerge = null,Object? autoMergeSource = null,Object? requiredReviewers = freezed,Object? baseline = null,Object? lastReportAt = null,Object? status = null,Object? readinessGrant = freezed,Object? readinessHeldAtHead = freezed,Object? readinessHoldUnbound = null,}) {
  return _then(StoredPullRequestWatch(
owner: null == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as String,repo: null == repo ? _self.repo : repo // ignore: cast_nullable_to_non_nullable
as String,number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,autoMerge: null == autoMerge ? _self.autoMerge : autoMerge // ignore: cast_nullable_to_non_nullable
as bool,autoMergeSource: null == autoMergeSource ? _self.autoMergeSource : autoMergeSource // ignore: cast_nullable_to_non_nullable
as PullRequestAutoMergeSource,requiredReviewers: freezed == requiredReviewers ? _self.requiredReviewers : requiredReviewers // ignore: cast_nullable_to_non_nullable
as List<String>?,baseline: null == baseline ? _self.baseline : baseline // ignore: cast_nullable_to_non_nullable
as PullRequestBaseline,lastReportAt: null == lastReportAt ? _self.lastReportAt : lastReportAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PullRequestWatchStatus,readinessGrant: freezed == readinessGrant ? _self.readinessGrant : readinessGrant // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessGrant?,readinessHeldAtHead: freezed == readinessHeldAtHead ? _self.readinessHeldAtHead : readinessHeldAtHead // ignore: cast_nullable_to_non_nullable
as String?,readinessHoldUnbound: null == readinessHoldUnbound ? _self.readinessHoldUnbound : readinessHoldUnbound // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestBaselineCopyWith<$Res> get baseline {
  
  return $PullRequestBaselineCopyWith<$Res>(_self.baseline, (value) {
    return _then(_self.copyWith(baseline: value));
  });
}/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestWatchStatusCopyWith<$Res> get status {
  
  return $PullRequestWatchStatusCopyWith<$Res>(_self.status, (value) {
    return _then(_self.copyWith(status: value));
  });
}/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestReadinessGrantCopyWith<$Res>? get readinessGrant {
    if (_self.readinessGrant == null) {
    return null;
  }

  return $PullRequestReadinessGrantCopyWith<$Res>(_self.readinessGrant!, (value) {
    return _then(_self.copyWith(readinessGrant: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _StoredPullRequestWatch implements StoredPullRequestWatch {
  const _StoredPullRequestWatch({required this.owner, required this.repo, required this.number, required this.title, required this.autoMerge, @JsonKey(defaultValue: PullRequestAutoMergeSource.unrecorded) required this.autoMergeSource, required  List<String>? requiredReviewers, required this.baseline, required this.lastReportAt, required this.status, required this.readinessGrant, required this.readinessHeldAtHead, @JsonKey(defaultValue: false) required this.readinessHoldUnbound}): _requiredReviewers = requiredReviewers;
  factory _StoredPullRequestWatch.fromJson(Map<String, dynamic> json) => _$StoredPullRequestWatchFromJson(json);

@override final  String owner;
@override final  String repo;
@override final  int number;
/// The PR's title at the last report, for lists.
@override final  String title;
@override final  bool autoMerge;
/// Where [autoMerge] came from.
@override@JsonKey(defaultValue: PullRequestAutoMergeSource.unrecorded) final  PullRequestAutoMergeSource autoMergeSource;
/// This watch's own required reviewers, set with `watch_pr`; null follows
/// the settings' default, as watches saved before the field do.
 final  List<String>? _requiredReviewers;
/// This watch's own required reviewers, set with `watch_pr`; null follows
/// the settings' default, as watches saved before the field do.
@override List<String>? get requiredReviewers {
  final value = _requiredReviewers;
  if (value == null) return null;
  if (_requiredReviewers is EqualUnmodifiableListView) return _requiredReviewers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// What the last report to this session covered.
@override final  PullRequestBaseline baseline;
@override final  DateTime lastReportAt;
/// What the app shows for the watch, as of the PR's last poll. A merged
/// watch stops polling once its last report is sent, and stays as long
/// as its session.
@override final  PullRequestWatchStatus status;
/// The PR's readiness grant as of its last poll; every watch of the PR
/// holds the same one.
@override final  PullRequestReadinessGrant? readinessGrant;
/// The head at which `unmark_pr_ready` holds the PR's readiness off, as
/// of its last poll; every watch of the PR holds the same one. Watches
/// saved before the field have no hold.
@override final  String? readinessHeldAtHead;
/// An unmark holds readiness off at whatever head the next poll sees,
/// because reading the head at unmark failed; [readinessHeldAtHead] is
/// null meanwhile.
@override@JsonKey(defaultValue: false) final  bool readinessHoldUnbound;

/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoredPullRequestWatchCopyWith<_StoredPullRequestWatch> get copyWith => __$StoredPullRequestWatchCopyWithImpl<_StoredPullRequestWatch>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StoredPullRequestWatchToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoredPullRequestWatch&&(identical(other.owner, owner) || other.owner == owner)&&(identical(other.repo, repo) || other.repo == repo)&&(identical(other.number, number) || other.number == number)&&(identical(other.title, title) || other.title == title)&&(identical(other.autoMerge, autoMerge) || other.autoMerge == autoMerge)&&(identical(other.autoMergeSource, autoMergeSource) || other.autoMergeSource == autoMergeSource)&&const DeepCollectionEquality().equals(other.requiredReviewers, _requiredReviewers)&&(identical(other.baseline, baseline) || other.baseline == baseline)&&(identical(other.lastReportAt, lastReportAt) || other.lastReportAt == lastReportAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.readinessGrant, readinessGrant) || other.readinessGrant == readinessGrant)&&(identical(other.readinessHeldAtHead, readinessHeldAtHead) || other.readinessHeldAtHead == readinessHeldAtHead)&&(identical(other.readinessHoldUnbound, readinessHoldUnbound) || other.readinessHoldUnbound == readinessHoldUnbound));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,owner,repo,number,title,autoMerge,autoMergeSource,const DeepCollectionEquality().hash(_requiredReviewers),baseline,lastReportAt,status,readinessGrant,readinessHeldAtHead,readinessHoldUnbound);
}

@override
String toString() {
    return 'StoredPullRequestWatch(owner: $owner, repo: $repo, number: $number, title: $title, autoMerge: $autoMerge, autoMergeSource: $autoMergeSource, requiredReviewers: $requiredReviewers, baseline: $baseline, lastReportAt: $lastReportAt, status: $status, readinessGrant: $readinessGrant, readinessHeldAtHead: $readinessHeldAtHead, readinessHoldUnbound: $readinessHoldUnbound)';
}


}

/// @nodoc
abstract mixin class _$StoredPullRequestWatchCopyWith<$Res> implements $StoredPullRequestWatchCopyWith<$Res> {
  factory _$StoredPullRequestWatchCopyWith(_StoredPullRequestWatch value, $Res Function(_StoredPullRequestWatch) _then) = __$StoredPullRequestWatchCopyWithImpl;
@override @useResult
$Res call({
 String owner, String repo, int number, String title, bool autoMerge,@JsonKey(defaultValue: PullRequestAutoMergeSource.unrecorded) PullRequestAutoMergeSource autoMergeSource, List<String>? requiredReviewers, PullRequestBaseline baseline, DateTime lastReportAt, PullRequestWatchStatus status, PullRequestReadinessGrant? readinessGrant, String? readinessHeldAtHead,@JsonKey(defaultValue: false) bool readinessHoldUnbound
});


@override $PullRequestBaselineCopyWith<$Res> get baseline;@override $PullRequestWatchStatusCopyWith<$Res> get status;@override $PullRequestReadinessGrantCopyWith<$Res>? get readinessGrant;

}
/// @nodoc
class __$StoredPullRequestWatchCopyWithImpl<$Res>
    implements _$StoredPullRequestWatchCopyWith<$Res> {
  __$StoredPullRequestWatchCopyWithImpl(this._self, this._then);

  final _StoredPullRequestWatch _self;
  final $Res Function(_StoredPullRequestWatch) _then;

/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? owner = null,Object? repo = null,Object? number = null,Object? title = null,Object? autoMerge = null,Object? autoMergeSource = null,Object? requiredReviewers = freezed,Object? baseline = null,Object? lastReportAt = null,Object? status = null,Object? readinessGrant = freezed,Object? readinessHeldAtHead = freezed,Object? readinessHoldUnbound = null,}) {
  return _then(_StoredPullRequestWatch(
owner: null == owner ? _self.owner : owner // ignore: cast_nullable_to_non_nullable
as String,repo: null == repo ? _self.repo : repo // ignore: cast_nullable_to_non_nullable
as String,number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,autoMerge: null == autoMerge ? _self.autoMerge : autoMerge // ignore: cast_nullable_to_non_nullable
as bool,autoMergeSource: null == autoMergeSource ? _self.autoMergeSource : autoMergeSource // ignore: cast_nullable_to_non_nullable
as PullRequestAutoMergeSource,requiredReviewers: freezed == requiredReviewers ? _self._requiredReviewers : requiredReviewers // ignore: cast_nullable_to_non_nullable
as List<String>?,baseline: null == baseline ? _self.baseline : baseline // ignore: cast_nullable_to_non_nullable
as PullRequestBaseline,lastReportAt: null == lastReportAt ? _self.lastReportAt : lastReportAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PullRequestWatchStatus,readinessGrant: freezed == readinessGrant ? _self.readinessGrant : readinessGrant // ignore: cast_nullable_to_non_nullable
as PullRequestReadinessGrant?,readinessHeldAtHead: freezed == readinessHeldAtHead ? _self.readinessHeldAtHead : readinessHeldAtHead // ignore: cast_nullable_to_non_nullable
as String?,readinessHoldUnbound: null == readinessHoldUnbound ? _self.readinessHoldUnbound : readinessHoldUnbound // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestBaselineCopyWith<$Res> get baseline {
  
  return $PullRequestBaselineCopyWith<$Res>(_self.baseline, (value) {
    return _then(_self.copyWith(baseline: value));
  });
}/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestWatchStatusCopyWith<$Res> get status {
  
  return $PullRequestWatchStatusCopyWith<$Res>(_self.status, (value) {
    return _then(_self.copyWith(status: value));
  });
}/// Create a copy of StoredPullRequestWatch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestReadinessGrantCopyWith<$Res>? get readinessGrant {
    if (_self.readinessGrant == null) {
    return null;
  }

  return $PullRequestReadinessGrantCopyWith<$Res>(_self.readinessGrant!, (value) {
    return _then(_self.copyWith(readinessGrant: value));
  });
}
}

// dart format on
