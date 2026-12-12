// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pull_request_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PullRequestSnapshot {

 String get title; String get url; PullRequestState get state; PullRequestMergeable get mergeable; String get headSha;/// The branch the PR merges into; a retarget withdraws the ready label.
 String get baseBranch;/// The repository's default branch. A PR whose [baseBranch] differs is
/// stacked on another PR's branch and is never marked ready.
 String get defaultBranch;/// Empty when the head commit has no CI at all.
 List<PullRequestCheck> get checks;/// The latest submitted review per reviewer.
 List<PullRequestReview> get reviews;/// Reviews with a non-blank body, plus changes-requested reviews that have
/// no inline comments.
 List<PullRequestComment> get reviewSummaries;/// Requested reviewers (user and bot logins, team slugs) who have not
/// reviewed yet.
 List<String> get pendingReviewers;/// Required reviewers, as configured, whose latest review is not an
/// approval of [headSha]; readiness waits for them.
 List<String> get awaitingApprovalFrom;/// [headSha] has an approval, and none of [awaitingApprovalFrom].
 bool get headApproved; List<PullRequestReviewThread> get reviewThreads;/// GitHub's issue-comment count minus the agent replies in the fetched
/// window, never below zero.
 int get issueCommentsTotal;/// The latest 100 issue comments, agent replies included.
 List<PullRequestComment> get issueComments; List<String> get labels;/// Codex's review of the PR; null when Codex is not active on it.
 PullRequestCodexReview? get codexReview;/// When the monitor read the PR. Time-based holds, such as Codex's, are
/// judged at this moment, so each poll can lift one.
 DateTime get polledAt;
/// Create a copy of PullRequestSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullRequestSnapshotCopyWith<PullRequestSnapshot> get copyWith => _$PullRequestSnapshotCopyWithImpl<PullRequestSnapshot>(this as PullRequestSnapshot, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PullRequestSnapshot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestSnapshot&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.mergeable, _this.mergeable) || other.mergeable == _this.mergeable)&&(identical(other.headSha, _this.headSha) || other.headSha == _this.headSha)&&(identical(other.baseBranch, _this.baseBranch) || other.baseBranch == _this.baseBranch)&&(identical(other.defaultBranch, _this.defaultBranch) || other.defaultBranch == _this.defaultBranch)&&const DeepCollectionEquality().equals(other.checks, _this.checks)&&const DeepCollectionEquality().equals(other.reviews, _this.reviews)&&const DeepCollectionEquality().equals(other.reviewSummaries, _this.reviewSummaries)&&const DeepCollectionEquality().equals(other.pendingReviewers, _this.pendingReviewers)&&const DeepCollectionEquality().equals(other.awaitingApprovalFrom, _this.awaitingApprovalFrom)&&(identical(other.headApproved, _this.headApproved) || other.headApproved == _this.headApproved)&&const DeepCollectionEquality().equals(other.reviewThreads, _this.reviewThreads)&&(identical(other.issueCommentsTotal, _this.issueCommentsTotal) || other.issueCommentsTotal == _this.issueCommentsTotal)&&const DeepCollectionEquality().equals(other.issueComments, _this.issueComments)&&const DeepCollectionEquality().equals(other.labels, _this.labels)&&(identical(other.codexReview, _this.codexReview) || other.codexReview == _this.codexReview)&&(identical(other.polledAt, _this.polledAt) || other.polledAt == _this.polledAt));
}


@override
int get hashCode {
  final _this = this as PullRequestSnapshot;
  return Object.hashAll([runtimeType,_this.title,_this.url,_this.state,_this.mergeable,_this.headSha,_this.baseBranch,_this.defaultBranch,const DeepCollectionEquality().hash(_this.checks),const DeepCollectionEquality().hash(_this.reviews),const DeepCollectionEquality().hash(_this.reviewSummaries),const DeepCollectionEquality().hash(_this.pendingReviewers),const DeepCollectionEquality().hash(_this.awaitingApprovalFrom),_this.headApproved,const DeepCollectionEquality().hash(_this.reviewThreads),_this.issueCommentsTotal,const DeepCollectionEquality().hash(_this.issueComments),const DeepCollectionEquality().hash(_this.labels),_this.codexReview,_this.polledAt]);
}

@override
String toString() {
  final _this = this as PullRequestSnapshot;
  return 'PullRequestSnapshot(title: ${_this.title}, url: ${_this.url}, state: ${_this.state}, mergeable: ${_this.mergeable}, headSha: ${_this.headSha}, baseBranch: ${_this.baseBranch}, defaultBranch: ${_this.defaultBranch}, checks: ${_this.checks}, reviews: ${_this.reviews}, reviewSummaries: ${_this.reviewSummaries}, pendingReviewers: ${_this.pendingReviewers}, awaitingApprovalFrom: ${_this.awaitingApprovalFrom}, headApproved: ${_this.headApproved}, reviewThreads: ${_this.reviewThreads}, issueCommentsTotal: ${_this.issueCommentsTotal}, issueComments: ${_this.issueComments}, labels: ${_this.labels}, codexReview: ${_this.codexReview}, polledAt: ${_this.polledAt})';
}


}

/// @nodoc
abstract mixin class $PullRequestSnapshotCopyWith<$Res>  {
  factory $PullRequestSnapshotCopyWith(PullRequestSnapshot value, $Res Function(PullRequestSnapshot) _then) = _$PullRequestSnapshotCopyWithImpl;
@useResult
$Res call({
 String title, String url, PullRequestState state, PullRequestMergeable mergeable, String headSha, String baseBranch, String defaultBranch, List<PullRequestCheck> checks, List<PullRequestReview> reviews, List<PullRequestComment> reviewSummaries, List<String> pendingReviewers, List<String> awaitingApprovalFrom, bool headApproved, List<PullRequestReviewThread> reviewThreads, int issueCommentsTotal, List<PullRequestComment> issueComments, List<String> labels, PullRequestCodexReview? codexReview, DateTime polledAt
});


$PullRequestCodexReviewCopyWith<$Res>? get codexReview;

}
/// @nodoc
class _$PullRequestSnapshotCopyWithImpl<$Res>
    implements $PullRequestSnapshotCopyWith<$Res> {
  _$PullRequestSnapshotCopyWithImpl(this._self, this._then);

  final PullRequestSnapshot _self;
  final $Res Function(PullRequestSnapshot) _then;

/// Create a copy of PullRequestSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = null,Object? url = null,Object? state = null,Object? mergeable = null,Object? headSha = null,Object? baseBranch = null,Object? defaultBranch = null,Object? checks = null,Object? reviews = null,Object? reviewSummaries = null,Object? pendingReviewers = null,Object? awaitingApprovalFrom = null,Object? headApproved = null,Object? reviewThreads = null,Object? issueCommentsTotal = null,Object? issueComments = null,Object? labels = null,Object? codexReview = freezed,Object? polledAt = null,}) {
  return _then(PullRequestSnapshot(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as PullRequestState,mergeable: null == mergeable ? _self.mergeable : mergeable // ignore: cast_nullable_to_non_nullable
as PullRequestMergeable,headSha: null == headSha ? _self.headSha : headSha // ignore: cast_nullable_to_non_nullable
as String,baseBranch: null == baseBranch ? _self.baseBranch : baseBranch // ignore: cast_nullable_to_non_nullable
as String,defaultBranch: null == defaultBranch ? _self.defaultBranch : defaultBranch // ignore: cast_nullable_to_non_nullable
as String,checks: null == checks ? _self.checks : checks // ignore: cast_nullable_to_non_nullable
as List<PullRequestCheck>,reviews: null == reviews ? _self.reviews : reviews // ignore: cast_nullable_to_non_nullable
as List<PullRequestReview>,reviewSummaries: null == reviewSummaries ? _self.reviewSummaries : reviewSummaries // ignore: cast_nullable_to_non_nullable
as List<PullRequestComment>,pendingReviewers: null == pendingReviewers ? _self.pendingReviewers : pendingReviewers // ignore: cast_nullable_to_non_nullable
as List<String>,awaitingApprovalFrom: null == awaitingApprovalFrom ? _self.awaitingApprovalFrom : awaitingApprovalFrom // ignore: cast_nullable_to_non_nullable
as List<String>,headApproved: null == headApproved ? _self.headApproved : headApproved // ignore: cast_nullable_to_non_nullable
as bool,reviewThreads: null == reviewThreads ? _self.reviewThreads : reviewThreads // ignore: cast_nullable_to_non_nullable
as List<PullRequestReviewThread>,issueCommentsTotal: null == issueCommentsTotal ? _self.issueCommentsTotal : issueCommentsTotal // ignore: cast_nullable_to_non_nullable
as int,issueComments: null == issueComments ? _self.issueComments : issueComments // ignore: cast_nullable_to_non_nullable
as List<PullRequestComment>,labels: null == labels ? _self.labels : labels // ignore: cast_nullable_to_non_nullable
as List<String>,codexReview: freezed == codexReview ? _self.codexReview : codexReview // ignore: cast_nullable_to_non_nullable
as PullRequestCodexReview?,polledAt: null == polledAt ? _self.polledAt : polledAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}
/// Create a copy of PullRequestSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestCodexReviewCopyWith<$Res>? get codexReview {
    if (_self.codexReview == null) {
    return null;
  }

  return $PullRequestCodexReviewCopyWith<$Res>(_self.codexReview!, (value) {
    return _then(_self.copyWith(codexReview: value));
  });
}
}



/// @nodoc


class _PullRequestSnapshot implements PullRequestSnapshot {
  const _PullRequestSnapshot({required this.title, required this.url, required this.state, required this.mergeable, required this.headSha, required this.baseBranch, required this.defaultBranch, required  List<PullRequestCheck> checks, required  List<PullRequestReview> reviews, required  List<PullRequestComment> reviewSummaries, required  List<String> pendingReviewers, required  List<String> awaitingApprovalFrom, required this.headApproved, required  List<PullRequestReviewThread> reviewThreads, required this.issueCommentsTotal, required  List<PullRequestComment> issueComments, required  List<String> labels, required this.codexReview, required this.polledAt}): _checks = checks,_reviews = reviews,_reviewSummaries = reviewSummaries,_pendingReviewers = pendingReviewers,_awaitingApprovalFrom = awaitingApprovalFrom,_reviewThreads = reviewThreads,_issueComments = issueComments,_labels = labels;
  

@override final  String title;
@override final  String url;
@override final  PullRequestState state;
@override final  PullRequestMergeable mergeable;
@override final  String headSha;
/// The branch the PR merges into; a retarget withdraws the ready label.
@override final  String baseBranch;
/// The repository's default branch. A PR whose [baseBranch] differs is
/// stacked on another PR's branch and is never marked ready.
@override final  String defaultBranch;
/// Empty when the head commit has no CI at all.
 final  List<PullRequestCheck> _checks;
/// Empty when the head commit has no CI at all.
@override List<PullRequestCheck> get checks {
  if (_checks is EqualUnmodifiableListView) return _checks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_checks);
}

/// The latest submitted review per reviewer.
 final  List<PullRequestReview> _reviews;
/// The latest submitted review per reviewer.
@override List<PullRequestReview> get reviews {
  if (_reviews is EqualUnmodifiableListView) return _reviews;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reviews);
}

/// Reviews with a non-blank body, plus changes-requested reviews that have
/// no inline comments.
 final  List<PullRequestComment> _reviewSummaries;
/// Reviews with a non-blank body, plus changes-requested reviews that have
/// no inline comments.
@override List<PullRequestComment> get reviewSummaries {
  if (_reviewSummaries is EqualUnmodifiableListView) return _reviewSummaries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reviewSummaries);
}

/// Requested reviewers (user and bot logins, team slugs) who have not
/// reviewed yet.
 final  List<String> _pendingReviewers;
/// Requested reviewers (user and bot logins, team slugs) who have not
/// reviewed yet.
@override List<String> get pendingReviewers {
  if (_pendingReviewers is EqualUnmodifiableListView) return _pendingReviewers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingReviewers);
}

/// Required reviewers, as configured, whose latest review is not an
/// approval of [headSha]; readiness waits for them.
 final  List<String> _awaitingApprovalFrom;
/// Required reviewers, as configured, whose latest review is not an
/// approval of [headSha]; readiness waits for them.
@override List<String> get awaitingApprovalFrom {
  if (_awaitingApprovalFrom is EqualUnmodifiableListView) return _awaitingApprovalFrom;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_awaitingApprovalFrom);
}

/// [headSha] has an approval, and none of [awaitingApprovalFrom].
@override final  bool headApproved;
 final  List<PullRequestReviewThread> _reviewThreads;
@override List<PullRequestReviewThread> get reviewThreads {
  if (_reviewThreads is EqualUnmodifiableListView) return _reviewThreads;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reviewThreads);
}

/// GitHub's issue-comment count minus the agent replies in the fetched
/// window, never below zero.
@override final  int issueCommentsTotal;
/// The latest 100 issue comments, agent replies included.
 final  List<PullRequestComment> _issueComments;
/// The latest 100 issue comments, agent replies included.
@override List<PullRequestComment> get issueComments {
  if (_issueComments is EqualUnmodifiableListView) return _issueComments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_issueComments);
}

 final  List<String> _labels;
@override List<String> get labels {
  if (_labels is EqualUnmodifiableListView) return _labels;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_labels);
}

/// Codex's review of the PR; null when Codex is not active on it.
@override final  PullRequestCodexReview? codexReview;
/// When the monitor read the PR. Time-based holds, such as Codex's, are
/// judged at this moment, so each poll can lift one.
@override final  DateTime polledAt;

/// Create a copy of PullRequestSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PullRequestSnapshotCopyWith<_PullRequestSnapshot> get copyWith => __$PullRequestSnapshotCopyWithImpl<_PullRequestSnapshot>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PullRequestSnapshot&&(identical(other.title, title) || other.title == title)&&(identical(other.url, url) || other.url == url)&&(identical(other.state, state) || other.state == state)&&(identical(other.mergeable, mergeable) || other.mergeable == mergeable)&&(identical(other.headSha, headSha) || other.headSha == headSha)&&(identical(other.baseBranch, baseBranch) || other.baseBranch == baseBranch)&&(identical(other.defaultBranch, defaultBranch) || other.defaultBranch == defaultBranch)&&const DeepCollectionEquality().equals(other.checks, _checks)&&const DeepCollectionEquality().equals(other.reviews, _reviews)&&const DeepCollectionEquality().equals(other.reviewSummaries, _reviewSummaries)&&const DeepCollectionEquality().equals(other.pendingReviewers, _pendingReviewers)&&const DeepCollectionEquality().equals(other.awaitingApprovalFrom, _awaitingApprovalFrom)&&(identical(other.headApproved, headApproved) || other.headApproved == headApproved)&&const DeepCollectionEquality().equals(other.reviewThreads, _reviewThreads)&&(identical(other.issueCommentsTotal, issueCommentsTotal) || other.issueCommentsTotal == issueCommentsTotal)&&const DeepCollectionEquality().equals(other.issueComments, _issueComments)&&const DeepCollectionEquality().equals(other.labels, _labels)&&(identical(other.codexReview, codexReview) || other.codexReview == codexReview)&&(identical(other.polledAt, polledAt) || other.polledAt == polledAt));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,title,url,state,mergeable,headSha,baseBranch,defaultBranch,const DeepCollectionEquality().hash(_checks),const DeepCollectionEquality().hash(_reviews),const DeepCollectionEquality().hash(_reviewSummaries),const DeepCollectionEquality().hash(_pendingReviewers),const DeepCollectionEquality().hash(_awaitingApprovalFrom),headApproved,const DeepCollectionEquality().hash(_reviewThreads),issueCommentsTotal,const DeepCollectionEquality().hash(_issueComments),const DeepCollectionEquality().hash(_labels),codexReview,polledAt]);
}

@override
String toString() {
    return 'PullRequestSnapshot(title: $title, url: $url, state: $state, mergeable: $mergeable, headSha: $headSha, baseBranch: $baseBranch, defaultBranch: $defaultBranch, checks: $checks, reviews: $reviews, reviewSummaries: $reviewSummaries, pendingReviewers: $pendingReviewers, awaitingApprovalFrom: $awaitingApprovalFrom, headApproved: $headApproved, reviewThreads: $reviewThreads, issueCommentsTotal: $issueCommentsTotal, issueComments: $issueComments, labels: $labels, codexReview: $codexReview, polledAt: $polledAt)';
}


}

/// @nodoc
abstract mixin class _$PullRequestSnapshotCopyWith<$Res> implements $PullRequestSnapshotCopyWith<$Res> {
  factory _$PullRequestSnapshotCopyWith(_PullRequestSnapshot value, $Res Function(_PullRequestSnapshot) _then) = __$PullRequestSnapshotCopyWithImpl;
@override @useResult
$Res call({
 String title, String url, PullRequestState state, PullRequestMergeable mergeable, String headSha, String baseBranch, String defaultBranch, List<PullRequestCheck> checks, List<PullRequestReview> reviews, List<PullRequestComment> reviewSummaries, List<String> pendingReviewers, List<String> awaitingApprovalFrom, bool headApproved, List<PullRequestReviewThread> reviewThreads, int issueCommentsTotal, List<PullRequestComment> issueComments, List<String> labels, PullRequestCodexReview? codexReview, DateTime polledAt
});


@override $PullRequestCodexReviewCopyWith<$Res>? get codexReview;

}
/// @nodoc
class __$PullRequestSnapshotCopyWithImpl<$Res>
    implements _$PullRequestSnapshotCopyWith<$Res> {
  __$PullRequestSnapshotCopyWithImpl(this._self, this._then);

  final _PullRequestSnapshot _self;
  final $Res Function(_PullRequestSnapshot) _then;

/// Create a copy of PullRequestSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = null,Object? url = null,Object? state = null,Object? mergeable = null,Object? headSha = null,Object? baseBranch = null,Object? defaultBranch = null,Object? checks = null,Object? reviews = null,Object? reviewSummaries = null,Object? pendingReviewers = null,Object? awaitingApprovalFrom = null,Object? headApproved = null,Object? reviewThreads = null,Object? issueCommentsTotal = null,Object? issueComments = null,Object? labels = null,Object? codexReview = freezed,Object? polledAt = null,}) {
  return _then(_PullRequestSnapshot(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as PullRequestState,mergeable: null == mergeable ? _self.mergeable : mergeable // ignore: cast_nullable_to_non_nullable
as PullRequestMergeable,headSha: null == headSha ? _self.headSha : headSha // ignore: cast_nullable_to_non_nullable
as String,baseBranch: null == baseBranch ? _self.baseBranch : baseBranch // ignore: cast_nullable_to_non_nullable
as String,defaultBranch: null == defaultBranch ? _self.defaultBranch : defaultBranch // ignore: cast_nullable_to_non_nullable
as String,checks: null == checks ? _self._checks : checks // ignore: cast_nullable_to_non_nullable
as List<PullRequestCheck>,reviews: null == reviews ? _self._reviews : reviews // ignore: cast_nullable_to_non_nullable
as List<PullRequestReview>,reviewSummaries: null == reviewSummaries ? _self._reviewSummaries : reviewSummaries // ignore: cast_nullable_to_non_nullable
as List<PullRequestComment>,pendingReviewers: null == pendingReviewers ? _self._pendingReviewers : pendingReviewers // ignore: cast_nullable_to_non_nullable
as List<String>,awaitingApprovalFrom: null == awaitingApprovalFrom ? _self._awaitingApprovalFrom : awaitingApprovalFrom // ignore: cast_nullable_to_non_nullable
as List<String>,headApproved: null == headApproved ? _self.headApproved : headApproved // ignore: cast_nullable_to_non_nullable
as bool,reviewThreads: null == reviewThreads ? _self._reviewThreads : reviewThreads // ignore: cast_nullable_to_non_nullable
as List<PullRequestReviewThread>,issueCommentsTotal: null == issueCommentsTotal ? _self.issueCommentsTotal : issueCommentsTotal // ignore: cast_nullable_to_non_nullable
as int,issueComments: null == issueComments ? _self._issueComments : issueComments // ignore: cast_nullable_to_non_nullable
as List<PullRequestComment>,labels: null == labels ? _self._labels : labels // ignore: cast_nullable_to_non_nullable
as List<String>,codexReview: freezed == codexReview ? _self.codexReview : codexReview // ignore: cast_nullable_to_non_nullable
as PullRequestCodexReview?,polledAt: null == polledAt ? _self.polledAt : polledAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

/// Create a copy of PullRequestSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestCodexReviewCopyWith<$Res>? get codexReview {
    if (_self.codexReview == null) {
    return null;
  }

  return $PullRequestCodexReviewCopyWith<$Res>(_self.codexReview!, (value) {
    return _then(_self.copyWith(codexReview: value));
  });
}
}

/// @nodoc
mixin _$PullRequestCodexReview {

/// The commit Codex's latest finished review covers; null while a
/// review runs or after one ended any other way.
 String? get completedSha;/// The commit Codex's latest review failed on, such as on hitting its
/// usage limits; null unless that review failed. No review will follow.
 String? get failedSha;/// Codex's latest activity on the PR: the summary comment's last edit, or
/// its latest review or inline comment.
 DateTime get lastActivityAt;/// When the head commit was made, which starts the head's review window.
 DateTime get headCommittedAt;
/// Create a copy of PullRequestCodexReview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullRequestCodexReviewCopyWith<PullRequestCodexReview> get copyWith => _$PullRequestCodexReviewCopyWithImpl<PullRequestCodexReview>(this as PullRequestCodexReview, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PullRequestCodexReview;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestCodexReview&&(identical(other.completedSha, _this.completedSha) || other.completedSha == _this.completedSha)&&(identical(other.failedSha, _this.failedSha) || other.failedSha == _this.failedSha)&&(identical(other.lastActivityAt, _this.lastActivityAt) || other.lastActivityAt == _this.lastActivityAt)&&(identical(other.headCommittedAt, _this.headCommittedAt) || other.headCommittedAt == _this.headCommittedAt));
}


@override
int get hashCode {
  final _this = this as PullRequestCodexReview;
  return Object.hash(runtimeType,_this.completedSha,_this.failedSha,_this.lastActivityAt,_this.headCommittedAt);
}

@override
String toString() {
  final _this = this as PullRequestCodexReview;
  return 'PullRequestCodexReview(completedSha: ${_this.completedSha}, failedSha: ${_this.failedSha}, lastActivityAt: ${_this.lastActivityAt}, headCommittedAt: ${_this.headCommittedAt})';
}


}

/// @nodoc
abstract mixin class $PullRequestCodexReviewCopyWith<$Res>  {
  factory $PullRequestCodexReviewCopyWith(PullRequestCodexReview value, $Res Function(PullRequestCodexReview) _then) = _$PullRequestCodexReviewCopyWithImpl;
@useResult
$Res call({
 String? completedSha, String? failedSha, DateTime lastActivityAt, DateTime headCommittedAt
});




}
/// @nodoc
class _$PullRequestCodexReviewCopyWithImpl<$Res>
    implements $PullRequestCodexReviewCopyWith<$Res> {
  _$PullRequestCodexReviewCopyWithImpl(this._self, this._then);

  final PullRequestCodexReview _self;
  final $Res Function(PullRequestCodexReview) _then;

/// Create a copy of PullRequestCodexReview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? completedSha = freezed,Object? failedSha = freezed,Object? lastActivityAt = null,Object? headCommittedAt = null,}) {
  return _then(PullRequestCodexReview(
completedSha: freezed == completedSha ? _self.completedSha : completedSha // ignore: cast_nullable_to_non_nullable
as String?,failedSha: freezed == failedSha ? _self.failedSha : failedSha // ignore: cast_nullable_to_non_nullable
as String?,lastActivityAt: null == lastActivityAt ? _self.lastActivityAt : lastActivityAt // ignore: cast_nullable_to_non_nullable
as DateTime,headCommittedAt: null == headCommittedAt ? _self.headCommittedAt : headCommittedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}



/// @nodoc


class _PullRequestCodexReview implements PullRequestCodexReview {
  const _PullRequestCodexReview({required this.completedSha, required this.failedSha, required this.lastActivityAt, required this.headCommittedAt});
  

/// The commit Codex's latest finished review covers; null while a
/// review runs or after one ended any other way.
@override final  String? completedSha;
/// The commit Codex's latest review failed on, such as on hitting its
/// usage limits; null unless that review failed. No review will follow.
@override final  String? failedSha;
/// Codex's latest activity on the PR: the summary comment's last edit, or
/// its latest review or inline comment.
@override final  DateTime lastActivityAt;
/// When the head commit was made, which starts the head's review window.
@override final  DateTime headCommittedAt;

/// Create a copy of PullRequestCodexReview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PullRequestCodexReviewCopyWith<_PullRequestCodexReview> get copyWith => __$PullRequestCodexReviewCopyWithImpl<_PullRequestCodexReview>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PullRequestCodexReview&&(identical(other.completedSha, completedSha) || other.completedSha == completedSha)&&(identical(other.failedSha, failedSha) || other.failedSha == failedSha)&&(identical(other.lastActivityAt, lastActivityAt) || other.lastActivityAt == lastActivityAt)&&(identical(other.headCommittedAt, headCommittedAt) || other.headCommittedAt == headCommittedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,completedSha,failedSha,lastActivityAt,headCommittedAt);
}

@override
String toString() {
    return 'PullRequestCodexReview(completedSha: $completedSha, failedSha: $failedSha, lastActivityAt: $lastActivityAt, headCommittedAt: $headCommittedAt)';
}


}

/// @nodoc
abstract mixin class _$PullRequestCodexReviewCopyWith<$Res> implements $PullRequestCodexReviewCopyWith<$Res> {
  factory _$PullRequestCodexReviewCopyWith(_PullRequestCodexReview value, $Res Function(_PullRequestCodexReview) _then) = __$PullRequestCodexReviewCopyWithImpl;
@override @useResult
$Res call({
 String? completedSha, String? failedSha, DateTime lastActivityAt, DateTime headCommittedAt
});




}
/// @nodoc
class __$PullRequestCodexReviewCopyWithImpl<$Res>
    implements _$PullRequestCodexReviewCopyWith<$Res> {
  __$PullRequestCodexReviewCopyWithImpl(this._self, this._then);

  final _PullRequestCodexReview _self;
  final $Res Function(_PullRequestCodexReview) _then;

/// Create a copy of PullRequestCodexReview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? completedSha = freezed,Object? failedSha = freezed,Object? lastActivityAt = null,Object? headCommittedAt = null,}) {
  return _then(_PullRequestCodexReview(
completedSha: freezed == completedSha ? _self.completedSha : completedSha // ignore: cast_nullable_to_non_nullable
as String?,failedSha: freezed == failedSha ? _self.failedSha : failedSha // ignore: cast_nullable_to_non_nullable
as String?,lastActivityAt: null == lastActivityAt ? _self.lastActivityAt : lastActivityAt // ignore: cast_nullable_to_non_nullable
as DateTime,headCommittedAt: null == headCommittedAt ? _self.headCommittedAt : headCommittedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

/// @nodoc
mixin _$PullRequestCheck {

 String get id; String get name; PullRequestCheckOutcome get outcome;
/// Create a copy of PullRequestCheck
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullRequestCheckCopyWith<PullRequestCheck> get copyWith => _$PullRequestCheckCopyWithImpl<PullRequestCheck>(this as PullRequestCheck, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PullRequestCheck;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestCheck&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome));
}


@override
int get hashCode {
  final _this = this as PullRequestCheck;
  return Object.hash(runtimeType,_this.id,_this.name,_this.outcome);
}

@override
String toString() {
  final _this = this as PullRequestCheck;
  return 'PullRequestCheck(id: ${_this.id}, name: ${_this.name}, outcome: ${_this.outcome})';
}


}

/// @nodoc
abstract mixin class $PullRequestCheckCopyWith<$Res>  {
  factory $PullRequestCheckCopyWith(PullRequestCheck value, $Res Function(PullRequestCheck) _then) = _$PullRequestCheckCopyWithImpl;
@useResult
$Res call({
 String id, String name, PullRequestCheckOutcome outcome
});




}
/// @nodoc
class _$PullRequestCheckCopyWithImpl<$Res>
    implements $PullRequestCheckCopyWith<$Res> {
  _$PullRequestCheckCopyWithImpl(this._self, this._then);

  final PullRequestCheck _self;
  final $Res Function(PullRequestCheck) _then;

/// Create a copy of PullRequestCheck
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? outcome = null,}) {
  return _then(PullRequestCheck(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as PullRequestCheckOutcome,
  ));
}

}



/// @nodoc


class _PullRequestCheck implements PullRequestCheck {
  const _PullRequestCheck({required this.id, required this.name, required this.outcome});
  

@override final  String id;
@override final  String name;
@override final  PullRequestCheckOutcome outcome;

/// Create a copy of PullRequestCheck
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PullRequestCheckCopyWith<_PullRequestCheck> get copyWith => __$PullRequestCheckCopyWithImpl<_PullRequestCheck>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PullRequestCheck&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.outcome, outcome) || other.outcome == outcome));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,outcome);
}

@override
String toString() {
    return 'PullRequestCheck(id: $id, name: $name, outcome: $outcome)';
}


}

/// @nodoc
abstract mixin class _$PullRequestCheckCopyWith<$Res> implements $PullRequestCheckCopyWith<$Res> {
  factory _$PullRequestCheckCopyWith(_PullRequestCheck value, $Res Function(_PullRequestCheck) _then) = __$PullRequestCheckCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, PullRequestCheckOutcome outcome
});




}
/// @nodoc
class __$PullRequestCheckCopyWithImpl<$Res>
    implements _$PullRequestCheckCopyWith<$Res> {
  __$PullRequestCheckCopyWithImpl(this._self, this._then);

  final _PullRequestCheck _self;
  final $Res Function(_PullRequestCheck) _then;

/// Create a copy of PullRequestCheck
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? outcome = null,}) {
  return _then(_PullRequestCheck(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as PullRequestCheckOutcome,
  ));
}


}

/// @nodoc
mixin _$PullRequestReview {

 String get login; PullRequestReviewState get state; DateTime get submittedAt;
/// Create a copy of PullRequestReview
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullRequestReviewCopyWith<PullRequestReview> get copyWith => _$PullRequestReviewCopyWithImpl<PullRequestReview>(this as PullRequestReview, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PullRequestReview;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestReview&&(identical(other.login, _this.login) || other.login == _this.login)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.submittedAt, _this.submittedAt) || other.submittedAt == _this.submittedAt));
}


@override
int get hashCode {
  final _this = this as PullRequestReview;
  return Object.hash(runtimeType,_this.login,_this.state,_this.submittedAt);
}

@override
String toString() {
  final _this = this as PullRequestReview;
  return 'PullRequestReview(login: ${_this.login}, state: ${_this.state}, submittedAt: ${_this.submittedAt})';
}


}

/// @nodoc
abstract mixin class $PullRequestReviewCopyWith<$Res>  {
  factory $PullRequestReviewCopyWith(PullRequestReview value, $Res Function(PullRequestReview) _then) = _$PullRequestReviewCopyWithImpl;
@useResult
$Res call({
 String login, PullRequestReviewState state, DateTime submittedAt
});




}
/// @nodoc
class _$PullRequestReviewCopyWithImpl<$Res>
    implements $PullRequestReviewCopyWith<$Res> {
  _$PullRequestReviewCopyWithImpl(this._self, this._then);

  final PullRequestReview _self;
  final $Res Function(PullRequestReview) _then;

/// Create a copy of PullRequestReview
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? login = null,Object? state = null,Object? submittedAt = null,}) {
  return _then(PullRequestReview(
login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as PullRequestReviewState,submittedAt: null == submittedAt ? _self.submittedAt : submittedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}



/// @nodoc


class _PullRequestReview implements PullRequestReview {
  const _PullRequestReview({required this.login, required this.state, required this.submittedAt});
  

@override final  String login;
@override final  PullRequestReviewState state;
@override final  DateTime submittedAt;

/// Create a copy of PullRequestReview
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PullRequestReviewCopyWith<_PullRequestReview> get copyWith => __$PullRequestReviewCopyWithImpl<_PullRequestReview>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PullRequestReview&&(identical(other.login, login) || other.login == login)&&(identical(other.state, state) || other.state == state)&&(identical(other.submittedAt, submittedAt) || other.submittedAt == submittedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,login,state,submittedAt);
}

@override
String toString() {
    return 'PullRequestReview(login: $login, state: $state, submittedAt: $submittedAt)';
}


}

/// @nodoc
abstract mixin class _$PullRequestReviewCopyWith<$Res> implements $PullRequestReviewCopyWith<$Res> {
  factory _$PullRequestReviewCopyWith(_PullRequestReview value, $Res Function(_PullRequestReview) _then) = __$PullRequestReviewCopyWithImpl;
@override @useResult
$Res call({
 String login, PullRequestReviewState state, DateTime submittedAt
});




}
/// @nodoc
class __$PullRequestReviewCopyWithImpl<$Res>
    implements _$PullRequestReviewCopyWith<$Res> {
  __$PullRequestReviewCopyWithImpl(this._self, this._then);

  final _PullRequestReview _self;
  final $Res Function(_PullRequestReview) _then;

/// Create a copy of PullRequestReview
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? login = null,Object? state = null,Object? submittedAt = null,}) {
  return _then(_PullRequestReview(
login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as PullRequestReviewState,submittedAt: null == submittedAt ? _self.submittedAt : submittedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

/// @nodoc
mixin _$PullRequestComment {

 String get id;/// `ghost` when GitHub reports no author (a deleted account).
 String get author; bool get isBot; DateTime get createdAt;/// The raw Markdown text. Only on-demand feedback shows it; reports and
/// stored baselines never carry it.
 String get body; PullRequestCommentOrigin get origin;/// The state of the review a thread comment belongs to; null for issue
/// comments and review summaries.
 PullRequestReviewState? get reviewState;
/// Create a copy of PullRequestComment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullRequestCommentCopyWith<PullRequestComment> get copyWith => _$PullRequestCommentCopyWithImpl<PullRequestComment>(this as PullRequestComment, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PullRequestComment;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestComment&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.author, _this.author) || other.author == _this.author)&&(identical(other.isBot, _this.isBot) || other.isBot == _this.isBot)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.origin, _this.origin) || other.origin == _this.origin)&&(identical(other.reviewState, _this.reviewState) || other.reviewState == _this.reviewState));
}


@override
int get hashCode {
  final _this = this as PullRequestComment;
  return Object.hash(runtimeType,_this.id,_this.author,_this.isBot,_this.createdAt,_this.body,_this.origin,_this.reviewState);
}

@override
String toString() {
  final _this = this as PullRequestComment;
  return 'PullRequestComment(id: ${_this.id}, author: ${_this.author}, isBot: ${_this.isBot}, createdAt: ${_this.createdAt}, body: ${_this.body}, origin: ${_this.origin}, reviewState: ${_this.reviewState})';
}


}

/// @nodoc
abstract mixin class $PullRequestCommentCopyWith<$Res>  {
  factory $PullRequestCommentCopyWith(PullRequestComment value, $Res Function(PullRequestComment) _then) = _$PullRequestCommentCopyWithImpl;
@useResult
$Res call({
 String id, String author, bool isBot, DateTime createdAt, String body, PullRequestCommentOrigin origin, PullRequestReviewState? reviewState
});




}
/// @nodoc
class _$PullRequestCommentCopyWithImpl<$Res>
    implements $PullRequestCommentCopyWith<$Res> {
  _$PullRequestCommentCopyWithImpl(this._self, this._then);

  final PullRequestComment _self;
  final $Res Function(PullRequestComment) _then;

/// Create a copy of PullRequestComment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? author = null,Object? isBot = null,Object? createdAt = null,Object? body = null,Object? origin = null,Object? reviewState = freezed,}) {
  return _then(PullRequestComment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,author: null == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as String,isBot: null == isBot ? _self.isBot : isBot // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as PullRequestCommentOrigin,reviewState: freezed == reviewState ? _self.reviewState : reviewState // ignore: cast_nullable_to_non_nullable
as PullRequestReviewState?,
  ));
}

}



/// @nodoc


class _PullRequestComment implements PullRequestComment {
  const _PullRequestComment({required this.id, required this.author, required this.isBot, required this.createdAt, required this.body, required this.origin, required this.reviewState});
  

@override final  String id;
/// `ghost` when GitHub reports no author (a deleted account).
@override final  String author;
@override final  bool isBot;
@override final  DateTime createdAt;
/// The raw Markdown text. Only on-demand feedback shows it; reports and
/// stored baselines never carry it.
@override final  String body;
@override final  PullRequestCommentOrigin origin;
/// The state of the review a thread comment belongs to; null for issue
/// comments and review summaries.
@override final  PullRequestReviewState? reviewState;

/// Create a copy of PullRequestComment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PullRequestCommentCopyWith<_PullRequestComment> get copyWith => __$PullRequestCommentCopyWithImpl<_PullRequestComment>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PullRequestComment&&(identical(other.id, id) || other.id == id)&&(identical(other.author, author) || other.author == author)&&(identical(other.isBot, isBot) || other.isBot == isBot)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.body, body) || other.body == body)&&(identical(other.origin, origin) || other.origin == origin)&&(identical(other.reviewState, reviewState) || other.reviewState == reviewState));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,author,isBot,createdAt,body,origin,reviewState);
}

@override
String toString() {
    return 'PullRequestComment(id: $id, author: $author, isBot: $isBot, createdAt: $createdAt, body: $body, origin: $origin, reviewState: $reviewState)';
}


}

/// @nodoc
abstract mixin class _$PullRequestCommentCopyWith<$Res> implements $PullRequestCommentCopyWith<$Res> {
  factory _$PullRequestCommentCopyWith(_PullRequestComment value, $Res Function(_PullRequestComment) _then) = __$PullRequestCommentCopyWithImpl;
@override @useResult
$Res call({
 String id, String author, bool isBot, DateTime createdAt, String body, PullRequestCommentOrigin origin, PullRequestReviewState? reviewState
});




}
/// @nodoc
class __$PullRequestCommentCopyWithImpl<$Res>
    implements _$PullRequestCommentCopyWith<$Res> {
  __$PullRequestCommentCopyWithImpl(this._self, this._then);

  final _PullRequestComment _self;
  final $Res Function(_PullRequestComment) _then;

/// Create a copy of PullRequestComment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? author = null,Object? isBot = null,Object? createdAt = null,Object? body = null,Object? origin = null,Object? reviewState = freezed,}) {
  return _then(_PullRequestComment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,author: null == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as String,isBot: null == isBot ? _self.isBot : isBot // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,origin: null == origin ? _self.origin : origin // ignore: cast_nullable_to_non_nullable
as PullRequestCommentOrigin,reviewState: freezed == reviewState ? _self.reviewState : reviewState // ignore: cast_nullable_to_non_nullable
as PullRequestReviewState?,
  ));
}


}

/// @nodoc
mixin _$PullRequestReviewThread {

 String get id; bool get isResolved; String? get path;/// The current line, or the original line once the code moved away.
 int? get line;/// The latest 100 comments, agent replies included.
 List<PullRequestComment> get comments;
/// Create a copy of PullRequestReviewThread
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PullRequestReviewThreadCopyWith<PullRequestReviewThread> get copyWith => _$PullRequestReviewThreadCopyWithImpl<PullRequestReviewThread>(this as PullRequestReviewThread, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PullRequestReviewThread;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PullRequestReviewThread&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.isResolved, _this.isResolved) || other.isResolved == _this.isResolved)&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.line, _this.line) || other.line == _this.line)&&const DeepCollectionEquality().equals(other.comments, _this.comments));
}


@override
int get hashCode {
  final _this = this as PullRequestReviewThread;
  return Object.hash(runtimeType,_this.id,_this.isResolved,_this.path,_this.line,const DeepCollectionEquality().hash(_this.comments));
}

@override
String toString() {
  final _this = this as PullRequestReviewThread;
  return 'PullRequestReviewThread(id: ${_this.id}, isResolved: ${_this.isResolved}, path: ${_this.path}, line: ${_this.line}, comments: ${_this.comments})';
}


}

/// @nodoc
abstract mixin class $PullRequestReviewThreadCopyWith<$Res>  {
  factory $PullRequestReviewThreadCopyWith(PullRequestReviewThread value, $Res Function(PullRequestReviewThread) _then) = _$PullRequestReviewThreadCopyWithImpl;
@useResult
$Res call({
 String id, bool isResolved, String? path, int? line, List<PullRequestComment> comments
});




}
/// @nodoc
class _$PullRequestReviewThreadCopyWithImpl<$Res>
    implements $PullRequestReviewThreadCopyWith<$Res> {
  _$PullRequestReviewThreadCopyWithImpl(this._self, this._then);

  final PullRequestReviewThread _self;
  final $Res Function(PullRequestReviewThread) _then;

/// Create a copy of PullRequestReviewThread
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? isResolved = null,Object? path = freezed,Object? line = freezed,Object? comments = null,}) {
  return _then(PullRequestReviewThread(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,isResolved: null == isResolved ? _self.isResolved : isResolved // ignore: cast_nullable_to_non_nullable
as bool,path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,line: freezed == line ? _self.line : line // ignore: cast_nullable_to_non_nullable
as int?,comments: null == comments ? _self.comments : comments // ignore: cast_nullable_to_non_nullable
as List<PullRequestComment>,
  ));
}

}



/// @nodoc


class _PullRequestReviewThread implements PullRequestReviewThread {
  const _PullRequestReviewThread({required this.id, required this.isResolved, required this.path, required this.line, required  List<PullRequestComment> comments}): _comments = comments;
  

@override final  String id;
@override final  bool isResolved;
@override final  String? path;
/// The current line, or the original line once the code moved away.
@override final  int? line;
/// The latest 100 comments, agent replies included.
 final  List<PullRequestComment> _comments;
/// The latest 100 comments, agent replies included.
@override List<PullRequestComment> get comments {
  if (_comments is EqualUnmodifiableListView) return _comments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_comments);
}


/// Create a copy of PullRequestReviewThread
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PullRequestReviewThreadCopyWith<_PullRequestReviewThread> get copyWith => __$PullRequestReviewThreadCopyWithImpl<_PullRequestReviewThread>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PullRequestReviewThread&&(identical(other.id, id) || other.id == id)&&(identical(other.isResolved, isResolved) || other.isResolved == isResolved)&&(identical(other.path, path) || other.path == path)&&(identical(other.line, line) || other.line == line)&&const DeepCollectionEquality().equals(other.comments, _comments));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,isResolved,path,line,const DeepCollectionEquality().hash(_comments));
}

@override
String toString() {
    return 'PullRequestReviewThread(id: $id, isResolved: $isResolved, path: $path, line: $line, comments: $comments)';
}


}

/// @nodoc
abstract mixin class _$PullRequestReviewThreadCopyWith<$Res> implements $PullRequestReviewThreadCopyWith<$Res> {
  factory _$PullRequestReviewThreadCopyWith(_PullRequestReviewThread value, $Res Function(_PullRequestReviewThread) _then) = __$PullRequestReviewThreadCopyWithImpl;
@override @useResult
$Res call({
 String id, bool isResolved, String? path, int? line, List<PullRequestComment> comments
});




}
/// @nodoc
class __$PullRequestReviewThreadCopyWithImpl<$Res>
    implements _$PullRequestReviewThreadCopyWith<$Res> {
  __$PullRequestReviewThreadCopyWithImpl(this._self, this._then);

  final _PullRequestReviewThread _self;
  final $Res Function(_PullRequestReviewThread) _then;

/// Create a copy of PullRequestReviewThread
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? isResolved = null,Object? path = freezed,Object? line = freezed,Object? comments = null,}) {
  return _then(_PullRequestReviewThread(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,isResolved: null == isResolved ? _self.isResolved : isResolved // ignore: cast_nullable_to_non_nullable
as bool,path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,line: freezed == line ? _self.line : line // ignore: cast_nullable_to_non_nullable
as int?,comments: null == comments ? _self._comments : comments // ignore: cast_nullable_to_non_nullable
as List<PullRequestComment>,
  ));
}


}

// dart format on
