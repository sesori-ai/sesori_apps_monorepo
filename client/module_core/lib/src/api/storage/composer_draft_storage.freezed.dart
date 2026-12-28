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

 Map<String, StoredComposerDraft> get drafts;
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
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoredComposerDrafts&&const DeepCollectionEquality().equals(other.drafts, _this.drafts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StoredComposerDrafts;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.drafts));
}

@override
String toString() {
  final _this = this as StoredComposerDrafts;
  return 'StoredComposerDrafts(drafts: ${_this.drafts})';
}


}

/// @nodoc
abstract mixin class $StoredComposerDraftsCopyWith<$Res>  {
  factory $StoredComposerDraftsCopyWith(StoredComposerDrafts value, $Res Function(StoredComposerDrafts) _then) = _$StoredComposerDraftsCopyWithImpl;
@useResult
$Res call({
 Map<String, StoredComposerDraft> drafts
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
@pragma('vm:prefer-inline') @override $Res call({Object? drafts = null,}) {
  return _then(StoredComposerDrafts(
drafts: null == drafts ? _self.drafts : drafts // ignore: cast_nullable_to_non_nullable
as Map<String, StoredComposerDraft>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _StoredComposerDrafts implements StoredComposerDrafts {
  const _StoredComposerDrafts({required  Map<String, StoredComposerDraft> drafts}): _drafts = drafts;
  factory _StoredComposerDrafts.fromJson(Map<String, dynamic> json) => _$StoredComposerDraftsFromJson(json);

 final  Map<String, StoredComposerDraft> _drafts;
@override Map<String, StoredComposerDraft> get drafts {
  if (_drafts is EqualUnmodifiableMapView) return _drafts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_drafts);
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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoredComposerDrafts&&const DeepCollectionEquality().equals(other.drafts, _drafts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_drafts));
}

@override
String toString() {
    return 'StoredComposerDrafts(drafts: $drafts)';
}


}

/// @nodoc
abstract mixin class _$StoredComposerDraftsCopyWith<$Res> implements $StoredComposerDraftsCopyWith<$Res> {
  factory _$StoredComposerDraftsCopyWith(_StoredComposerDrafts value, $Res Function(_StoredComposerDrafts) _then) = __$StoredComposerDraftsCopyWithImpl;
@override @useResult
$Res call({
 Map<String, StoredComposerDraft> drafts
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
@override @pragma('vm:prefer-inline') $Res call({Object? drafts = null,}) {
  return _then(_StoredComposerDrafts(
drafts: null == drafts ? _self._drafts : drafts // ignore: cast_nullable_to_non_nullable
as Map<String, StoredComposerDraft>,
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
