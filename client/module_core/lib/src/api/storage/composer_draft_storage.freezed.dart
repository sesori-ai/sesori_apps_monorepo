// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'composer_draft_storage.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$StoredComposerDrafts {

 Map<String, StoredComposerDraft> get drafts;/// What is unsent in the Inbox, by page or To-do id.
 Map<String, StoredInboxDraft> get inbox;
/// Create a copy of StoredComposerDrafts
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredComposerDraftsCopyWith<StoredComposerDrafts> get copyWith => _$StoredComposerDraftsCopyWithImpl<StoredComposerDrafts>(this as StoredComposerDrafts, _$identity);

  /// Serializes this StoredComposerDrafts to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StoredComposerDrafts;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredComposerDrafts&&const DeepCollectionEquality().equals(other.drafts, _this.drafts)&&const DeepCollectionEquality().equals(other.inbox, _this.inbox));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StoredComposerDrafts;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.drafts),const DeepCollectionEquality().hash(_this.inbox));
}

@override
String toString() {
  final _this = this as StoredComposerDrafts;
  return 'StoredComposerDrafts(drafts: ${_this.drafts}, inbox: ${_this.inbox})';
}


}

/// @nodoc
abstract mixin class $StoredComposerDraftsCopyWith<$Res>  {
  factory $StoredComposerDraftsCopyWith(StoredComposerDrafts value, $Res Function(StoredComposerDrafts) _then) = _$StoredComposerDraftsCopyWithImpl;
@useResult
$Res call({
 Map<String, StoredComposerDraft> drafts, Map<String, StoredInboxDraft> inbox
});




}
/// @nodoc
class _$StoredComposerDraftsCopyWithImpl<$Res>
    implements $StoredComposerDraftsCopyWith<$Res> {
  _$StoredComposerDraftsCopyWithImpl(this._self, this._then);

  final StoredComposerDrafts _self;
  final $Res Function(StoredComposerDrafts) _then;

/// Create a copy of StoredComposerDrafts
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? drafts = null,Object? inbox = null,}) {
  return _then(StoredComposerDrafts(
drafts: null == drafts ? _self.drafts : drafts // ignore: cast_nullable_to_non_nullable
as Map<String, StoredComposerDraft>,inbox: null == inbox ? _self.inbox : inbox // ignore: cast_nullable_to_non_nullable
as Map<String, StoredInboxDraft>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _StoredComposerDrafts implements StoredComposerDrafts {
  const _StoredComposerDrafts({required  Map<String, StoredComposerDraft> drafts,  Map<String, StoredInboxDraft> inbox = const <String, StoredInboxDraft>{}}): _drafts = drafts,_inbox = inbox;
  factory _StoredComposerDrafts.fromJson(Map<String, dynamic> json) => _$StoredComposerDraftsFromJson(json);

 final  Map<String, StoredComposerDraft> _drafts;
@override Map<String, StoredComposerDraft> get drafts {
  if (_drafts is EqualUnmodifiableMapView) return _drafts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_drafts);
}

/// What is unsent in the Inbox, by page or To-do id.
 final  Map<String, StoredInboxDraft> _inbox;
/// What is unsent in the Inbox, by page or To-do id.
@override@JsonKey() Map<String, StoredInboxDraft> get inbox {
  if (_inbox is EqualUnmodifiableMapView) return _inbox;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_inbox);
}


/// Create a copy of StoredComposerDrafts
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoredComposerDraftsCopyWith<_StoredComposerDrafts> get copyWith => __$StoredComposerDraftsCopyWithImpl<_StoredComposerDrafts>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StoredComposerDraftsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoredComposerDrafts&&const DeepCollectionEquality().equals(other.drafts, _drafts)&&const DeepCollectionEquality().equals(other.inbox, _inbox));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_drafts),const DeepCollectionEquality().hash(_inbox));
}

@override
String toString() {
    return 'StoredComposerDrafts(drafts: $drafts, inbox: $inbox)';
}


}

/// @nodoc
abstract mixin class _$StoredComposerDraftsCopyWith<$Res> implements $StoredComposerDraftsCopyWith<$Res> {
  factory _$StoredComposerDraftsCopyWith(_StoredComposerDrafts value, $Res Function(_StoredComposerDrafts) _then) = __$StoredComposerDraftsCopyWithImpl;
@override @useResult
$Res call({
 Map<String, StoredComposerDraft> drafts, Map<String, StoredInboxDraft> inbox
});




}
/// @nodoc
class __$StoredComposerDraftsCopyWithImpl<$Res>
    implements _$StoredComposerDraftsCopyWith<$Res> {
  __$StoredComposerDraftsCopyWithImpl(this._self, this._then);

  final _StoredComposerDrafts _self;
  final $Res Function(_StoredComposerDrafts) _then;

/// Create a copy of StoredComposerDrafts
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? drafts = null,Object? inbox = null,}) {
  return _then(_StoredComposerDrafts(
drafts: null == drafts ? _self._drafts : drafts // ignore: cast_nullable_to_non_nullable
as Map<String, StoredComposerDraft>,inbox: null == inbox ? _self._inbox : inbox // ignore: cast_nullable_to_non_nullable
as Map<String, StoredInboxDraft>,
  ));
}


}


/// @nodoc
mixin _$StoredComposerDraft {

 String get text; List<StoredVoiceSpan> get voiceSpans;
/// Create a copy of StoredComposerDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredComposerDraftCopyWith<StoredComposerDraft> get copyWith => _$StoredComposerDraftCopyWithImpl<StoredComposerDraft>(this as StoredComposerDraft, _$identity);

  /// Serializes this StoredComposerDraft to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StoredComposerDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredComposerDraft&&(identical(other.text, _this.text) || other.text == _this.text)&&const DeepCollectionEquality().equals(other.voiceSpans, _this.voiceSpans));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StoredComposerDraft;
  return Object.hash(runtimeType,_this.text,const DeepCollectionEquality().hash(_this.voiceSpans));
}

@override
String toString() {
  final _this = this as StoredComposerDraft;
  return 'StoredComposerDraft(text: ${_this.text}, voiceSpans: ${_this.voiceSpans})';
}


}

/// @nodoc
abstract mixin class $StoredComposerDraftCopyWith<$Res>  {
  factory $StoredComposerDraftCopyWith(StoredComposerDraft value, $Res Function(StoredComposerDraft) _then) = _$StoredComposerDraftCopyWithImpl;
@useResult
$Res call({
 String text, List<StoredVoiceSpan> voiceSpans
});




}
/// @nodoc
class _$StoredComposerDraftCopyWithImpl<$Res>
    implements $StoredComposerDraftCopyWith<$Res> {
  _$StoredComposerDraftCopyWithImpl(this._self, this._then);

  final StoredComposerDraft _self;
  final $Res Function(StoredComposerDraft) _then;

/// Create a copy of StoredComposerDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,Object? voiceSpans = null,}) {
  return _then(StoredComposerDraft(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,voiceSpans: null == voiceSpans ? _self.voiceSpans : voiceSpans // ignore: cast_nullable_to_non_nullable
as List<StoredVoiceSpan>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _StoredComposerDraft implements StoredComposerDraft {
  const _StoredComposerDraft({required this.text, required  List<StoredVoiceSpan> voiceSpans}): _voiceSpans = voiceSpans;
  factory _StoredComposerDraft.fromJson(Map<String, dynamic> json) => _$StoredComposerDraftFromJson(json);

@override final  String text;
 final  List<StoredVoiceSpan> _voiceSpans;
@override List<StoredVoiceSpan> get voiceSpans {
  if (_voiceSpans is EqualUnmodifiableListView) return _voiceSpans;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_voiceSpans);
}


/// Create a copy of StoredComposerDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoredComposerDraftCopyWith<_StoredComposerDraft> get copyWith => __$StoredComposerDraftCopyWithImpl<_StoredComposerDraft>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StoredComposerDraftToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoredComposerDraft&&(identical(other.text, text) || other.text == text)&&const DeepCollectionEquality().equals(other.voiceSpans, _voiceSpans));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,text,const DeepCollectionEquality().hash(_voiceSpans));
}

@override
String toString() {
    return 'StoredComposerDraft(text: $text, voiceSpans: $voiceSpans)';
}


}

/// @nodoc
abstract mixin class _$StoredComposerDraftCopyWith<$Res> implements $StoredComposerDraftCopyWith<$Res> {
  factory _$StoredComposerDraftCopyWith(_StoredComposerDraft value, $Res Function(_StoredComposerDraft) _then) = __$StoredComposerDraftCopyWithImpl;
@override @useResult
$Res call({
 String text, List<StoredVoiceSpan> voiceSpans
});




}
/// @nodoc
class __$StoredComposerDraftCopyWithImpl<$Res>
    implements _$StoredComposerDraftCopyWith<$Res> {
  __$StoredComposerDraftCopyWithImpl(this._self, this._then);

  final _StoredComposerDraft _self;
  final $Res Function(_StoredComposerDraft) _then;

/// Create a copy of StoredComposerDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,Object? voiceSpans = null,}) {
  return _then(_StoredComposerDraft(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,voiceSpans: null == voiceSpans ? _self._voiceSpans : voiceSpans // ignore: cast_nullable_to_non_nullable
as List<StoredVoiceSpan>,
  ));
}


}

StoredInboxDraft _$StoredInboxDraftFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'page':
          return StoredPageDraft.fromJson(
            json
          );
                case 'todo':
          return StoredTodoDraft.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'type',
  'StoredInboxDraft',
  'Invalid union type "${json['type']}"!'
);
        }
      
}

/// @nodoc
mixin _$StoredInboxDraft {

 String? get note; int get savedAt;
/// Create a copy of StoredInboxDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredInboxDraftCopyWith<StoredInboxDraft> get copyWith => _$StoredInboxDraftCopyWithImpl<StoredInboxDraft>(this as StoredInboxDraft, _$identity);

  /// Serializes this StoredInboxDraft to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StoredInboxDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredInboxDraft&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.savedAt, _this.savedAt) || other.savedAt == _this.savedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StoredInboxDraft;
  return Object.hash(runtimeType,_this.note,_this.savedAt);
}



}

/// @nodoc
abstract mixin class $StoredInboxDraftCopyWith<$Res>  {
  factory $StoredInboxDraftCopyWith(StoredInboxDraft value, $Res Function(StoredInboxDraft) _then) = _$StoredInboxDraftCopyWithImpl;
@useResult
$Res call({
 String note, int savedAt
});




}
/// @nodoc
class _$StoredInboxDraftCopyWithImpl<$Res>
    implements $StoredInboxDraftCopyWith<$Res> {
  _$StoredInboxDraftCopyWithImpl(this._self, this._then);

  final StoredInboxDraft _self;
  final $Res Function(StoredInboxDraft) _then;

/// Create a copy of StoredInboxDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? note = null,Object? savedAt = null,}) {
  return _then(_self.copyWith(
note: null == note ? _self.note! : note // ignore: cast_nullable_to_non_nullable
as String,savedAt: null == savedAt ? _self.savedAt : savedAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class StoredPageDraft implements StoredInboxDraft {
  const StoredPageDraft({required  Map<String, String> questions, required  List<PageAnswer> answers, required this.note, required this.refineNote, required this.rejectNote, required this.savedAt,  String? $type}): _questions = questions,_answers = answers,$type = $type ?? 'page';
  factory StoredPageDraft.fromJson(Map<String, dynamic> json) => _$StoredPageDraftFromJson(json);

/// A fingerprint of each question the page had, by question id. It tells
/// which ones changed without keeping what they say.
 final  Map<String, String> _questions;
/// A fingerprint of each question the page had, by question id. It tells
/// which ones changed without keeping what they say.
 Map<String, String> get questions {
  if (_questions is EqualUnmodifiableMapView) return _questions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_questions);
}

/// Never holds an answer to a secret question.
 final  List<PageAnswer> _answers;
/// Never holds an answer to a secret question.
 List<PageAnswer> get answers {
  if (_answers is EqualUnmodifiableListView) return _answers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_answers);
}

@override final  String? note;
 final  String? refineNote;
 final  String? rejectNote;
@override final  int savedAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of StoredInboxDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredPageDraftCopyWith<StoredPageDraft> get copyWith => _$StoredPageDraftCopyWithImpl<StoredPageDraft>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StoredPageDraftToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredPageDraft&&const DeepCollectionEquality().equals(other.questions, _questions)&&const DeepCollectionEquality().equals(other.answers, _answers)&&(identical(other.note, note) || other.note == note)&&(identical(other.refineNote, refineNote) || other.refineNote == refineNote)&&(identical(other.rejectNote, rejectNote) || other.rejectNote == rejectNote)&&(identical(other.savedAt, savedAt) || other.savedAt == savedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_questions),const DeepCollectionEquality().hash(_answers),note,refineNote,rejectNote,savedAt);
}



}

/// @nodoc
abstract mixin class $StoredPageDraftCopyWith<$Res> implements $StoredInboxDraftCopyWith<$Res> {
  factory $StoredPageDraftCopyWith(StoredPageDraft value, $Res Function(StoredPageDraft) _then) = _$StoredPageDraftCopyWithImpl;
@override @useResult
$Res call({
 Map<String, String> questions, List<PageAnswer> answers, String? note, String? refineNote, String? rejectNote, int savedAt
});




}
/// @nodoc
class _$StoredPageDraftCopyWithImpl<$Res>
    implements $StoredPageDraftCopyWith<$Res> {
  _$StoredPageDraftCopyWithImpl(this._self, this._then);

  final StoredPageDraft _self;
  final $Res Function(StoredPageDraft) _then;

/// Create a copy of StoredInboxDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? questions = null,Object? answers = null,Object? note = freezed,Object? refineNote = freezed,Object? rejectNote = freezed,Object? savedAt = null,}) {
  return _then(StoredPageDraft(
questions: null == questions ? _self._questions : questions // ignore: cast_nullable_to_non_nullable
as Map<String, String>,answers: null == answers ? _self._answers : answers // ignore: cast_nullable_to_non_nullable
as List<PageAnswer>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,refineNote: freezed == refineNote ? _self.refineNote : refineNote // ignore: cast_nullable_to_non_nullable
as String?,rejectNote: freezed == rejectNote ? _self.rejectNote : rejectNote // ignore: cast_nullable_to_non_nullable
as String?,savedAt: null == savedAt ? _self.savedAt : savedAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class StoredTodoDraft implements StoredInboxDraft {
  const StoredTodoDraft({required this.note, required this.savedAt,  String? $type}): $type = $type ?? 'todo';
  factory StoredTodoDraft.fromJson(Map<String, dynamic> json) => _$StoredTodoDraftFromJson(json);

@override final  String note;
@override final  int savedAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of StoredInboxDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredTodoDraftCopyWith<StoredTodoDraft> get copyWith => _$StoredTodoDraftCopyWithImpl<StoredTodoDraft>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StoredTodoDraftToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredTodoDraft&&(identical(other.note, note) || other.note == note)&&(identical(other.savedAt, savedAt) || other.savedAt == savedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,note,savedAt);
}



}

/// @nodoc
abstract mixin class $StoredTodoDraftCopyWith<$Res> implements $StoredInboxDraftCopyWith<$Res> {
  factory $StoredTodoDraftCopyWith(StoredTodoDraft value, $Res Function(StoredTodoDraft) _then) = _$StoredTodoDraftCopyWithImpl;
@override @useResult
$Res call({
 String note, int savedAt
});




}
/// @nodoc
class _$StoredTodoDraftCopyWithImpl<$Res>
    implements $StoredTodoDraftCopyWith<$Res> {
  _$StoredTodoDraftCopyWithImpl(this._self, this._then);

  final StoredTodoDraft _self;
  final $Res Function(StoredTodoDraft) _then;

/// Create a copy of StoredInboxDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? note = null,Object? savedAt = null,}) {
  return _then(StoredTodoDraft(
note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,savedAt: null == savedAt ? _self.savedAt : savedAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$StoredVoiceSpan {

 int get start; int get end;
/// Create a copy of StoredVoiceSpan
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoredVoiceSpanCopyWith<StoredVoiceSpan> get copyWith => _$StoredVoiceSpanCopyWithImpl<StoredVoiceSpan>(this as StoredVoiceSpan, _$identity);

  /// Serializes this StoredVoiceSpan to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StoredVoiceSpan;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredVoiceSpan&&(identical(other.start, _this.start) || other.start == _this.start)&&(identical(other.end, _this.end) || other.end == _this.end));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StoredVoiceSpan;
  return Object.hash(runtimeType,_this.start,_this.end);
}

@override
String toString() {
  final _this = this as StoredVoiceSpan;
  return 'StoredVoiceSpan(start: ${_this.start}, end: ${_this.end})';
}


}

/// @nodoc
abstract mixin class $StoredVoiceSpanCopyWith<$Res>  {
  factory $StoredVoiceSpanCopyWith(StoredVoiceSpan value, $Res Function(StoredVoiceSpan) _then) = _$StoredVoiceSpanCopyWithImpl;
@useResult
$Res call({
 int start, int end
});




}
/// @nodoc
class _$StoredVoiceSpanCopyWithImpl<$Res>
    implements $StoredVoiceSpanCopyWith<$Res> {
  _$StoredVoiceSpanCopyWithImpl(this._self, this._then);

  final StoredVoiceSpan _self;
  final $Res Function(StoredVoiceSpan) _then;

/// Create a copy of StoredVoiceSpan
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? start = null,Object? end = null,}) {
  return _then(StoredVoiceSpan(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as int,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _StoredVoiceSpan implements StoredVoiceSpan {
  const _StoredVoiceSpan({required this.start, required this.end});
  factory _StoredVoiceSpan.fromJson(Map<String, dynamic> json) => _$StoredVoiceSpanFromJson(json);

@override final  int start;
@override final  int end;

/// Create a copy of StoredVoiceSpan
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoredVoiceSpanCopyWith<_StoredVoiceSpan> get copyWith => __$StoredVoiceSpanCopyWithImpl<_StoredVoiceSpan>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StoredVoiceSpanToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoredVoiceSpan&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,start,end);
}

@override
String toString() {
    return 'StoredVoiceSpan(start: $start, end: $end)';
}


}

/// @nodoc
abstract mixin class _$StoredVoiceSpanCopyWith<$Res> implements $StoredVoiceSpanCopyWith<$Res> {
  factory _$StoredVoiceSpanCopyWith(_StoredVoiceSpan value, $Res Function(_StoredVoiceSpan) _then) = __$StoredVoiceSpanCopyWithImpl;
@override @useResult
$Res call({
 int start, int end
});




}
/// @nodoc
class __$StoredVoiceSpanCopyWithImpl<$Res>
    implements _$StoredVoiceSpanCopyWith<$Res> {
  __$StoredVoiceSpanCopyWithImpl(this._self, this._then);

  final _StoredVoiceSpan _self;
  final $Res Function(_StoredVoiceSpan) _then;

/// Create a copy of StoredVoiceSpan
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? start = null,Object? end = null,}) {
  return _then(_StoredVoiceSpan(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as int,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
