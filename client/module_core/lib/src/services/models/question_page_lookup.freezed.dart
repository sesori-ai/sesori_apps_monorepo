// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'question_page_lookup.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$QuestionPageLookup {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageLookup);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'QuestionPageLookup()';
}


}

/// @nodoc
class $QuestionPageLookupCopyWith<$Res>  {
$QuestionPageLookupCopyWith(QuestionPageLookup _, $Res Function(QuestionPageLookup) __);
}



/// @nodoc


class QuestionPageLookupPending implements QuestionPageLookup {
  const QuestionPageLookupPending({required this.page});
  

 final  PendingPage page;

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuestionPageLookupPendingCopyWith<QuestionPageLookupPending> get copyWith => _$QuestionPageLookupPendingCopyWithImpl<QuestionPageLookupPending>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageLookupPending&&(identical(other.page, page) || other.page == page));
}


@override
int get hashCode {
    return Object.hash(runtimeType,page);
}

@override
String toString() {
    return 'QuestionPageLookup.pending(page: $page)';
}


}

/// @nodoc
abstract mixin class $QuestionPageLookupPendingCopyWith<$Res> implements $QuestionPageLookupCopyWith<$Res> {
  factory $QuestionPageLookupPendingCopyWith(QuestionPageLookupPending value, $Res Function(QuestionPageLookupPending) _then) = _$QuestionPageLookupPendingCopyWithImpl;
@useResult
$Res call({
 PendingPage page
});




}
/// @nodoc
class _$QuestionPageLookupPendingCopyWithImpl<$Res>
    implements $QuestionPageLookupPendingCopyWith<$Res> {
  _$QuestionPageLookupPendingCopyWithImpl(this._self, this._then);

  final QuestionPageLookupPending _self;
  final $Res Function(QuestionPageLookupPending) _then;

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? page = null,}) {
  return _then(QuestionPageLookupPending(
page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as PendingPage,
  ));
}


}

/// @nodoc


class QuestionPageLookupAnswered implements QuestionPageLookup {
  const QuestionPageLookupAnswered({required this.page, required  List<PageAnswer> answers, required this.note, required this.followUp}): _answers = answers;
  

 final  PendingPage page;
 final  List<PageAnswer> _answers;
 List<PageAnswer> get answers {
  if (_answers is EqualUnmodifiableListView) return _answers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_answers);
}

 final  String? note;
 final  QuestionPageFollowUp? followUp;

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuestionPageLookupAnsweredCopyWith<QuestionPageLookupAnswered> get copyWith => _$QuestionPageLookupAnsweredCopyWithImpl<QuestionPageLookupAnswered>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageLookupAnswered&&(identical(other.page, page) || other.page == page)&&const DeepCollectionEquality().equals(other.answers, _answers)&&(identical(other.note, note) || other.note == note)&&(identical(other.followUp, followUp) || other.followUp == followUp));
}


@override
int get hashCode {
    return Object.hash(runtimeType,page,const DeepCollectionEquality().hash(_answers),note,followUp);
}

@override
String toString() {
    return 'QuestionPageLookup.answered(page: $page, answers: $answers, note: $note, followUp: $followUp)';
}


}

/// @nodoc
abstract mixin class $QuestionPageLookupAnsweredCopyWith<$Res> implements $QuestionPageLookupCopyWith<$Res> {
  factory $QuestionPageLookupAnsweredCopyWith(QuestionPageLookupAnswered value, $Res Function(QuestionPageLookupAnswered) _then) = _$QuestionPageLookupAnsweredCopyWithImpl;
@useResult
$Res call({
 PendingPage page, List<PageAnswer> answers, String? note, QuestionPageFollowUp? followUp
});


$QuestionPageFollowUpCopyWith<$Res>? get followUp;

}
/// @nodoc
class _$QuestionPageLookupAnsweredCopyWithImpl<$Res>
    implements $QuestionPageLookupAnsweredCopyWith<$Res> {
  _$QuestionPageLookupAnsweredCopyWithImpl(this._self, this._then);

  final QuestionPageLookupAnswered _self;
  final $Res Function(QuestionPageLookupAnswered) _then;

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? page = null,Object? answers = null,Object? note = freezed,Object? followUp = freezed,}) {
  return _then(QuestionPageLookupAnswered(
page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as PendingPage,answers: null == answers ? _self._answers : answers // ignore: cast_nullable_to_non_nullable
as List<PageAnswer>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,followUp: freezed == followUp ? _self.followUp : followUp // ignore: cast_nullable_to_non_nullable
as QuestionPageFollowUp?,
  ));
}

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$QuestionPageFollowUpCopyWith<$Res>? get followUp {
    if (_self.followUp == null) {
    return null;
  }

  return $QuestionPageFollowUpCopyWith<$Res>(_self.followUp!, (value) {
    return _then(_self.copyWith(followUp: value));
  });
}
}

/// @nodoc


class QuestionPageLookupRejected implements QuestionPageLookup {
  const QuestionPageLookupRejected({required this.page, required this.note, required this.followUp});
  

 final  PendingPage page;
 final  String? note;
 final  QuestionPageFollowUp? followUp;

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuestionPageLookupRejectedCopyWith<QuestionPageLookupRejected> get copyWith => _$QuestionPageLookupRejectedCopyWithImpl<QuestionPageLookupRejected>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageLookupRejected&&(identical(other.page, page) || other.page == page)&&(identical(other.note, note) || other.note == note)&&(identical(other.followUp, followUp) || other.followUp == followUp));
}


@override
int get hashCode {
    return Object.hash(runtimeType,page,note,followUp);
}

@override
String toString() {
    return 'QuestionPageLookup.rejected(page: $page, note: $note, followUp: $followUp)';
}


}

/// @nodoc
abstract mixin class $QuestionPageLookupRejectedCopyWith<$Res> implements $QuestionPageLookupCopyWith<$Res> {
  factory $QuestionPageLookupRejectedCopyWith(QuestionPageLookupRejected value, $Res Function(QuestionPageLookupRejected) _then) = _$QuestionPageLookupRejectedCopyWithImpl;
@useResult
$Res call({
 PendingPage page, String? note, QuestionPageFollowUp? followUp
});


$QuestionPageFollowUpCopyWith<$Res>? get followUp;

}
/// @nodoc
class _$QuestionPageLookupRejectedCopyWithImpl<$Res>
    implements $QuestionPageLookupRejectedCopyWith<$Res> {
  _$QuestionPageLookupRejectedCopyWithImpl(this._self, this._then);

  final QuestionPageLookupRejected _self;
  final $Res Function(QuestionPageLookupRejected) _then;

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? page = null,Object? note = freezed,Object? followUp = freezed,}) {
  return _then(QuestionPageLookupRejected(
page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as PendingPage,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,followUp: freezed == followUp ? _self.followUp : followUp // ignore: cast_nullable_to_non_nullable
as QuestionPageFollowUp?,
  ));
}

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$QuestionPageFollowUpCopyWith<$Res>? get followUp {
    if (_self.followUp == null) {
    return null;
  }

  return $QuestionPageFollowUpCopyWith<$Res>(_self.followUp!, (value) {
    return _then(_self.copyWith(followUp: value));
  });
}
}

/// @nodoc


class QuestionPageLookupWithdrawn implements QuestionPageLookup {
  const QuestionPageLookupWithdrawn({required this.page, required this.reason});
  

 final  PendingPage page;
 final  String reason;

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuestionPageLookupWithdrawnCopyWith<QuestionPageLookupWithdrawn> get copyWith => _$QuestionPageLookupWithdrawnCopyWithImpl<QuestionPageLookupWithdrawn>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageLookupWithdrawn&&(identical(other.page, page) || other.page == page)&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode {
    return Object.hash(runtimeType,page,reason);
}

@override
String toString() {
    return 'QuestionPageLookup.withdrawn(page: $page, reason: $reason)';
}


}

/// @nodoc
abstract mixin class $QuestionPageLookupWithdrawnCopyWith<$Res> implements $QuestionPageLookupCopyWith<$Res> {
  factory $QuestionPageLookupWithdrawnCopyWith(QuestionPageLookupWithdrawn value, $Res Function(QuestionPageLookupWithdrawn) _then) = _$QuestionPageLookupWithdrawnCopyWithImpl;
@useResult
$Res call({
 PendingPage page, String reason
});




}
/// @nodoc
class _$QuestionPageLookupWithdrawnCopyWithImpl<$Res>
    implements $QuestionPageLookupWithdrawnCopyWith<$Res> {
  _$QuestionPageLookupWithdrawnCopyWithImpl(this._self, this._then);

  final QuestionPageLookupWithdrawn _self;
  final $Res Function(QuestionPageLookupWithdrawn) _then;

/// Create a copy of QuestionPageLookup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? page = null,Object? reason = null,}) {
  return _then(QuestionPageLookupWithdrawn(
page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as PendingPage,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class QuestionPageLookupMissing implements QuestionPageLookup {
  const QuestionPageLookupMissing();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageLookupMissing);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'QuestionPageLookup.missing()';
}


}




/// @nodoc


class QuestionPageLookupUnknown implements QuestionPageLookup {
  const QuestionPageLookupUnknown();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageLookupUnknown);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'QuestionPageLookup.unknown()';
}


}




/// @nodoc
mixin _$QuestionPageFollowUp {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageFollowUp);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'QuestionPageFollowUp()';
}


}

/// @nodoc
class $QuestionPageFollowUpCopyWith<$Res>  {
$QuestionPageFollowUpCopyWith(QuestionPageFollowUp _, $Res Function(QuestionPageFollowUp) __);
}



/// @nodoc


class QuestionPageWithSesori implements QuestionPageFollowUp {
  const QuestionPageWithSesori();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageWithSesori);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'QuestionPageFollowUp.withSesori()';
}


}




/// @nodoc


class QuestionPageActedOn implements QuestionPageFollowUp {
  const QuestionPageActedOn({required this.result});
  

 final  String result;

/// Create a copy of QuestionPageFollowUp
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuestionPageActedOnCopyWith<QuestionPageActedOn> get copyWith => _$QuestionPageActedOnCopyWithImpl<QuestionPageActedOn>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageActedOn&&(identical(other.result, result) || other.result == result));
}


@override
int get hashCode {
    return Object.hash(runtimeType,result);
}

@override
String toString() {
    return 'QuestionPageFollowUp.actedOn(result: $result)';
}


}

/// @nodoc
abstract mixin class $QuestionPageActedOnCopyWith<$Res> implements $QuestionPageFollowUpCopyWith<$Res> {
  factory $QuestionPageActedOnCopyWith(QuestionPageActedOn value, $Res Function(QuestionPageActedOn) _then) = _$QuestionPageActedOnCopyWithImpl;
@useResult
$Res call({
 String result
});




}
/// @nodoc
class _$QuestionPageActedOnCopyWithImpl<$Res>
    implements $QuestionPageActedOnCopyWith<$Res> {
  _$QuestionPageActedOnCopyWithImpl(this._self, this._then);

  final QuestionPageActedOn _self;
  final $Res Function(QuestionPageActedOn) _then;

/// Create a copy of QuestionPageFollowUp
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? result = null,}) {
  return _then(QuestionPageActedOn(
result: null == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
