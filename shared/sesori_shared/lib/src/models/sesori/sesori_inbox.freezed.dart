// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_inbox.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriInbox {

 List<SesoriInboxPage> get pages; List<SesoriInboxTodo> get todos;/// How many settled pages and To-dos the profile has in all, for the
/// "Answered" header.
 int get settledPageCount; int get settledTodoCount;/// Opaque cursors for `GET /inbox/pages/settled` and
/// `GET /inbox/todos/settled`: where the older settled items continue.
/// Null when the lists already hold every settled item of that kind.
 String? get olderPages; String? get olderTodos;/// How many waiting pages and To-dos are unread and not snoozed, as
/// `sesori.inbox.counts` counts them.
 int? get unread;/// Every page and To-do still handed over to its owner, however old. One
/// the user settled also counts as settled, and is in [pages] or [todos]
/// while recent enough; one sent back to refine or answered in part is
/// among their waiting items too, for apps that predate these lists.
 List<SesoriInboxPage>? get handedOverPages; List<SesoriInboxTodo>? get handedOverTodos;
/// Create a copy of SesoriInbox
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxCopyWith<SesoriInbox> get copyWith => _$SesoriInboxCopyWithImpl<SesoriInbox>(this as SesoriInbox, _$identity);

  /// Serializes this SesoriInbox to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriInbox;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInbox&&const DeepCollectionEquality().equals(other.pages, _this.pages)&&const DeepCollectionEquality().equals(other.todos, _this.todos)&&(identical(other.settledPageCount, _this.settledPageCount) || other.settledPageCount == _this.settledPageCount)&&(identical(other.settledTodoCount, _this.settledTodoCount) || other.settledTodoCount == _this.settledTodoCount)&&(identical(other.olderPages, _this.olderPages) || other.olderPages == _this.olderPages)&&(identical(other.olderTodos, _this.olderTodos) || other.olderTodos == _this.olderTodos)&&(identical(other.unread, _this.unread) || other.unread == _this.unread)&&const DeepCollectionEquality().equals(other.handedOverPages, _this.handedOverPages)&&const DeepCollectionEquality().equals(other.handedOverTodos, _this.handedOverTodos));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInbox;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.pages),const DeepCollectionEquality().hash(_this.todos),_this.settledPageCount,_this.settledTodoCount,_this.olderPages,_this.olderTodos,_this.unread,const DeepCollectionEquality().hash(_this.handedOverPages),const DeepCollectionEquality().hash(_this.handedOverTodos));
}

@override
String toString() {
  final _this = this as SesoriInbox;
  return 'SesoriInbox(pages: ${_this.pages}, todos: ${_this.todos}, settledPageCount: ${_this.settledPageCount}, settledTodoCount: ${_this.settledTodoCount}, olderPages: ${_this.olderPages}, olderTodos: ${_this.olderTodos}, unread: ${_this.unread}, handedOverPages: ${_this.handedOverPages}, handedOverTodos: ${_this.handedOverTodos})';
}


}

/// @nodoc
abstract mixin class $SesoriInboxCopyWith<$Res>  {
  factory $SesoriInboxCopyWith(SesoriInbox value, $Res Function(SesoriInbox) _then) = _$SesoriInboxCopyWithImpl;
@useResult
$Res call({
 List<SesoriInboxPage> pages, List<SesoriInboxTodo> todos, int settledPageCount, int settledTodoCount, String? olderPages, String? olderTodos, int? unread, List<SesoriInboxPage>? handedOverPages, List<SesoriInboxTodo>? handedOverTodos
});




}
/// @nodoc
class _$SesoriInboxCopyWithImpl<$Res>
    implements $SesoriInboxCopyWith<$Res> {
  _$SesoriInboxCopyWithImpl(this._self, this._then);

  final SesoriInbox _self;
  final $Res Function(SesoriInbox) _then;

/// Create a copy of SesoriInbox
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pages = null,Object? todos = null,Object? settledPageCount = null,Object? settledTodoCount = null,Object? olderPages = freezed,Object? olderTodos = freezed,Object? unread = freezed,Object? handedOverPages = freezed,Object? handedOverTodos = freezed,}) {
  return _then(SesoriInbox(
pages: null == pages ? _self.pages : pages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>,todos: null == todos ? _self.todos : todos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>,settledPageCount: null == settledPageCount ? _self.settledPageCount : settledPageCount // ignore: cast_nullable_to_non_nullable
as int,settledTodoCount: null == settledTodoCount ? _self.settledTodoCount : settledTodoCount // ignore: cast_nullable_to_non_nullable
as int,olderPages: freezed == olderPages ? _self.olderPages : olderPages // ignore: cast_nullable_to_non_nullable
as String?,olderTodos: freezed == olderTodos ? _self.olderTodos : olderTodos // ignore: cast_nullable_to_non_nullable
as String?,unread: freezed == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as int?,handedOverPages: freezed == handedOverPages ? _self.handedOverPages : handedOverPages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>?,handedOverTodos: freezed == handedOverTodos ? _self.handedOverTodos : handedOverTodos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriInbox implements SesoriInbox {
  const _SesoriInbox({required  List<SesoriInboxPage> pages, required  List<SesoriInboxTodo> todos, required this.settledPageCount, required this.settledTodoCount, required this.olderPages, required this.olderTodos, required this.unread, required  List<SesoriInboxPage>? handedOverPages, required  List<SesoriInboxTodo>? handedOverTodos}): _pages = pages,_todos = todos,_handedOverPages = handedOverPages,_handedOverTodos = handedOverTodos;
  factory _SesoriInbox.fromJson(Map<String, dynamic> json) => _$SesoriInboxFromJson(json);

 final  List<SesoriInboxPage> _pages;
@override List<SesoriInboxPage> get pages {
  if (_pages is EqualUnmodifiableListView) return _pages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pages);
}

 final  List<SesoriInboxTodo> _todos;
@override List<SesoriInboxTodo> get todos {
  if (_todos is EqualUnmodifiableListView) return _todos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_todos);
}

/// How many settled pages and To-dos the profile has in all, for the
/// "Answered" header.
@override final  int settledPageCount;
@override final  int settledTodoCount;
/// Opaque cursors for `GET /inbox/pages/settled` and
/// `GET /inbox/todos/settled`: where the older settled items continue.
/// Null when the lists already hold every settled item of that kind.
@override final  String? olderPages;
@override final  String? olderTodos;
/// How many waiting pages and To-dos are unread and not snoozed, as
/// `sesori.inbox.counts` counts them.
@override final  int? unread;
/// Every page and To-do still handed over to its owner, however old. One
/// the user settled also counts as settled, and is in [pages] or [todos]
/// while recent enough; one sent back to refine or answered in part is
/// among their waiting items too, for apps that predate these lists.
 final  List<SesoriInboxPage>? _handedOverPages;
/// Every page and To-do still handed over to its owner, however old. One
/// the user settled also counts as settled, and is in [pages] or [todos]
/// while recent enough; one sent back to refine or answered in part is
/// among their waiting items too, for apps that predate these lists.
@override List<SesoriInboxPage>? get handedOverPages {
  final value = _handedOverPages;
  if (value == null) return null;
  if (_handedOverPages is EqualUnmodifiableListView) return _handedOverPages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

 final  List<SesoriInboxTodo>? _handedOverTodos;
@override List<SesoriInboxTodo>? get handedOverTodos {
  final value = _handedOverTodos;
  if (value == null) return null;
  if (_handedOverTodos is EqualUnmodifiableListView) return _handedOverTodos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of SesoriInbox
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriInboxCopyWith<_SesoriInbox> get copyWith => __$SesoriInboxCopyWithImpl<_SesoriInbox>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInbox&&const DeepCollectionEquality().equals(other.pages, _pages)&&const DeepCollectionEquality().equals(other.todos, _todos)&&(identical(other.settledPageCount, settledPageCount) || other.settledPageCount == settledPageCount)&&(identical(other.settledTodoCount, settledTodoCount) || other.settledTodoCount == settledTodoCount)&&(identical(other.olderPages, olderPages) || other.olderPages == olderPages)&&(identical(other.olderTodos, olderTodos) || other.olderTodos == olderTodos)&&(identical(other.unread, unread) || other.unread == unread)&&const DeepCollectionEquality().equals(other.handedOverPages, _handedOverPages)&&const DeepCollectionEquality().equals(other.handedOverTodos, _handedOverTodos));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_pages),const DeepCollectionEquality().hash(_todos),settledPageCount,settledTodoCount,olderPages,olderTodos,unread,const DeepCollectionEquality().hash(_handedOverPages),const DeepCollectionEquality().hash(_handedOverTodos));
}

@override
String toString() {
    return 'SesoriInbox(pages: $pages, todos: $todos, settledPageCount: $settledPageCount, settledTodoCount: $settledTodoCount, olderPages: $olderPages, olderTodos: $olderTodos, unread: $unread, handedOverPages: $handedOverPages, handedOverTodos: $handedOverTodos)';
}


}

/// @nodoc
abstract mixin class _$SesoriInboxCopyWith<$Res> implements $SesoriInboxCopyWith<$Res> {
  factory _$SesoriInboxCopyWith(_SesoriInbox value, $Res Function(_SesoriInbox) _then) = __$SesoriInboxCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriInboxPage> pages, List<SesoriInboxTodo> todos, int settledPageCount, int settledTodoCount, String? olderPages, String? olderTodos, int? unread, List<SesoriInboxPage>? handedOverPages, List<SesoriInboxTodo>? handedOverTodos
});




}
/// @nodoc
class __$SesoriInboxCopyWithImpl<$Res>
    implements _$SesoriInboxCopyWith<$Res> {
  __$SesoriInboxCopyWithImpl(this._self, this._then);

  final _SesoriInbox _self;
  final $Res Function(_SesoriInbox) _then;

/// Create a copy of SesoriInbox
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pages = null,Object? todos = null,Object? settledPageCount = null,Object? settledTodoCount = null,Object? olderPages = freezed,Object? olderTodos = freezed,Object? unread = freezed,Object? handedOverPages = freezed,Object? handedOverTodos = freezed,}) {
  return _then(_SesoriInbox(
pages: null == pages ? _self._pages : pages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>,todos: null == todos ? _self._todos : todos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>,settledPageCount: null == settledPageCount ? _self.settledPageCount : settledPageCount // ignore: cast_nullable_to_non_nullable
as int,settledTodoCount: null == settledTodoCount ? _self.settledTodoCount : settledTodoCount // ignore: cast_nullable_to_non_nullable
as int,olderPages: freezed == olderPages ? _self.olderPages : olderPages // ignore: cast_nullable_to_non_nullable
as String?,olderTodos: freezed == olderTodos ? _self.olderTodos : olderTodos // ignore: cast_nullable_to_non_nullable
as String?,unread: freezed == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as int?,handedOverPages: freezed == handedOverPages ? _self._handedOverPages : handedOverPages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>?,handedOverTodos: freezed == handedOverTodos ? _self._handedOverTodos : handedOverTodos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>?,
  ));
}


}


/// @nodoc
mixin _$SesoriInboxSettledPages {

 List<SesoriInboxPage> get pages;/// Where the next older settled pages start, or null after the oldest.
 String? get older;
/// Create a copy of SesoriInboxSettledPages
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxSettledPagesCopyWith<SesoriInboxSettledPages> get copyWith => _$SesoriInboxSettledPagesCopyWithImpl<SesoriInboxSettledPages>(this as SesoriInboxSettledPages, _$identity);

  /// Serializes this SesoriInboxSettledPages to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriInboxSettledPages;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxSettledPages&&const DeepCollectionEquality().equals(other.pages, _this.pages)&&(identical(other.older, _this.older) || other.older == _this.older));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInboxSettledPages;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.pages),_this.older);
}

@override
String toString() {
  final _this = this as SesoriInboxSettledPages;
  return 'SesoriInboxSettledPages(pages: ${_this.pages}, older: ${_this.older})';
}


}

/// @nodoc
abstract mixin class $SesoriInboxSettledPagesCopyWith<$Res>  {
  factory $SesoriInboxSettledPagesCopyWith(SesoriInboxSettledPages value, $Res Function(SesoriInboxSettledPages) _then) = _$SesoriInboxSettledPagesCopyWithImpl;
@useResult
$Res call({
 List<SesoriInboxPage> pages, String? older
});




}
/// @nodoc
class _$SesoriInboxSettledPagesCopyWithImpl<$Res>
    implements $SesoriInboxSettledPagesCopyWith<$Res> {
  _$SesoriInboxSettledPagesCopyWithImpl(this._self, this._then);

  final SesoriInboxSettledPages _self;
  final $Res Function(SesoriInboxSettledPages) _then;

/// Create a copy of SesoriInboxSettledPages
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pages = null,Object? older = freezed,}) {
  return _then(SesoriInboxSettledPages(
pages: null == pages ? _self.pages : pages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>,older: freezed == older ? _self.older : older // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriInboxSettledPages implements SesoriInboxSettledPages {
  const _SesoriInboxSettledPages({required  List<SesoriInboxPage> pages, required this.older}): _pages = pages;
  factory _SesoriInboxSettledPages.fromJson(Map<String, dynamic> json) => _$SesoriInboxSettledPagesFromJson(json);

 final  List<SesoriInboxPage> _pages;
@override List<SesoriInboxPage> get pages {
  if (_pages is EqualUnmodifiableListView) return _pages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pages);
}

/// Where the next older settled pages start, or null after the oldest.
@override final  String? older;

/// Create a copy of SesoriInboxSettledPages
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriInboxSettledPagesCopyWith<_SesoriInboxSettledPages> get copyWith => __$SesoriInboxSettledPagesCopyWithImpl<_SesoriInboxSettledPages>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxSettledPagesToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInboxSettledPages&&const DeepCollectionEquality().equals(other.pages, _pages)&&(identical(other.older, older) || other.older == older));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_pages),older);
}

@override
String toString() {
    return 'SesoriInboxSettledPages(pages: $pages, older: $older)';
}


}

/// @nodoc
abstract mixin class _$SesoriInboxSettledPagesCopyWith<$Res> implements $SesoriInboxSettledPagesCopyWith<$Res> {
  factory _$SesoriInboxSettledPagesCopyWith(_SesoriInboxSettledPages value, $Res Function(_SesoriInboxSettledPages) _then) = __$SesoriInboxSettledPagesCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriInboxPage> pages, String? older
});




}
/// @nodoc
class __$SesoriInboxSettledPagesCopyWithImpl<$Res>
    implements _$SesoriInboxSettledPagesCopyWith<$Res> {
  __$SesoriInboxSettledPagesCopyWithImpl(this._self, this._then);

  final _SesoriInboxSettledPages _self;
  final $Res Function(_SesoriInboxSettledPages) _then;

/// Create a copy of SesoriInboxSettledPages
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pages = null,Object? older = freezed,}) {
  return _then(_SesoriInboxSettledPages(
pages: null == pages ? _self._pages : pages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>,older: freezed == older ? _self.older : older // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SesoriInboxSettledTodos {

 List<SesoriInboxTodo> get todos;/// Where the next older settled To-dos start, or null after the oldest.
 String? get older;
/// Create a copy of SesoriInboxSettledTodos
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxSettledTodosCopyWith<SesoriInboxSettledTodos> get copyWith => _$SesoriInboxSettledTodosCopyWithImpl<SesoriInboxSettledTodos>(this as SesoriInboxSettledTodos, _$identity);

  /// Serializes this SesoriInboxSettledTodos to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriInboxSettledTodos;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxSettledTodos&&const DeepCollectionEquality().equals(other.todos, _this.todos)&&(identical(other.older, _this.older) || other.older == _this.older));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInboxSettledTodos;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.todos),_this.older);
}

@override
String toString() {
  final _this = this as SesoriInboxSettledTodos;
  return 'SesoriInboxSettledTodos(todos: ${_this.todos}, older: ${_this.older})';
}


}

/// @nodoc
abstract mixin class $SesoriInboxSettledTodosCopyWith<$Res>  {
  factory $SesoriInboxSettledTodosCopyWith(SesoriInboxSettledTodos value, $Res Function(SesoriInboxSettledTodos) _then) = _$SesoriInboxSettledTodosCopyWithImpl;
@useResult
$Res call({
 List<SesoriInboxTodo> todos, String? older
});




}
/// @nodoc
class _$SesoriInboxSettledTodosCopyWithImpl<$Res>
    implements $SesoriInboxSettledTodosCopyWith<$Res> {
  _$SesoriInboxSettledTodosCopyWithImpl(this._self, this._then);

  final SesoriInboxSettledTodos _self;
  final $Res Function(SesoriInboxSettledTodos) _then;

/// Create a copy of SesoriInboxSettledTodos
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? todos = null,Object? older = freezed,}) {
  return _then(SesoriInboxSettledTodos(
todos: null == todos ? _self.todos : todos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>,older: freezed == older ? _self.older : older // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriInboxSettledTodos implements SesoriInboxSettledTodos {
  const _SesoriInboxSettledTodos({required  List<SesoriInboxTodo> todos, required this.older}): _todos = todos;
  factory _SesoriInboxSettledTodos.fromJson(Map<String, dynamic> json) => _$SesoriInboxSettledTodosFromJson(json);

 final  List<SesoriInboxTodo> _todos;
@override List<SesoriInboxTodo> get todos {
  if (_todos is EqualUnmodifiableListView) return _todos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_todos);
}

/// Where the next older settled To-dos start, or null after the oldest.
@override final  String? older;

/// Create a copy of SesoriInboxSettledTodos
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriInboxSettledTodosCopyWith<_SesoriInboxSettledTodos> get copyWith => __$SesoriInboxSettledTodosCopyWithImpl<_SesoriInboxSettledTodos>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxSettledTodosToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInboxSettledTodos&&const DeepCollectionEquality().equals(other.todos, _todos)&&(identical(other.older, older) || other.older == older));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_todos),older);
}

@override
String toString() {
    return 'SesoriInboxSettledTodos(todos: $todos, older: $older)';
}


}

/// @nodoc
abstract mixin class _$SesoriInboxSettledTodosCopyWith<$Res> implements $SesoriInboxSettledTodosCopyWith<$Res> {
  factory _$SesoriInboxSettledTodosCopyWith(_SesoriInboxSettledTodos value, $Res Function(_SesoriInboxSettledTodos) _then) = __$SesoriInboxSettledTodosCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriInboxTodo> todos, String? older
});




}
/// @nodoc
class __$SesoriInboxSettledTodosCopyWithImpl<$Res>
    implements _$SesoriInboxSettledTodosCopyWith<$Res> {
  __$SesoriInboxSettledTodosCopyWithImpl(this._self, this._then);

  final _SesoriInboxSettledTodos _self;
  final $Res Function(_SesoriInboxSettledTodos) _then;

/// Create a copy of SesoriInboxSettledTodos
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? todos = null,Object? older = freezed,}) {
  return _then(_SesoriInboxSettledTodos(
todos: null == todos ? _self._todos : todos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>,older: freezed == older ? _self.older : older // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SesoriInboxSentPart {

 PageQuestion get question; PageAnswer get answer;

  /// Serializes this SesoriInboxSentPart to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriInboxSentPart;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxSentPart&&(identical(other.question, _this.question) || other.question == _this.question)&&(identical(other.answer, _this.answer) || other.answer == _this.answer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInboxSentPart;
  return Object.hash(runtimeType,_this.question,_this.answer);
}



}





/// @nodoc
@JsonSerializable()

class _SesoriInboxSentPart implements SesoriInboxSentPart {
  const _SesoriInboxSentPart({required this.question, required this.answer});
  factory _SesoriInboxSentPart.fromJson(Map<String, dynamic> json) => _$SesoriInboxSentPartFromJson(json);

@override final  PageQuestion question;
@override final  PageAnswer answer;


@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxSentPartToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInboxSentPart&&(identical(other.question, question) || other.question == question)&&(identical(other.answer, answer) || other.answer == answer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,question,answer);
}



}





/// @nodoc
mixin _$SesoriInboxAgentTag {

 String get id; String get name;
/// Create a copy of SesoriInboxAgentTag
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxAgentTagCopyWith<SesoriInboxAgentTag> get copyWith => _$SesoriInboxAgentTagCopyWithImpl<SesoriInboxAgentTag>(this as SesoriInboxAgentTag, _$identity);

  /// Serializes this SesoriInboxAgentTag to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriInboxAgentTag;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxAgentTag&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInboxAgentTag;
  return Object.hash(runtimeType,_this.id,_this.name);
}

@override
String toString() {
  final _this = this as SesoriInboxAgentTag;
  return 'SesoriInboxAgentTag(id: ${_this.id}, name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $SesoriInboxAgentTagCopyWith<$Res>  {
  factory $SesoriInboxAgentTagCopyWith(SesoriInboxAgentTag value, $Res Function(SesoriInboxAgentTag) _then) = _$SesoriInboxAgentTagCopyWithImpl;
@useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class _$SesoriInboxAgentTagCopyWithImpl<$Res>
    implements $SesoriInboxAgentTagCopyWith<$Res> {
  _$SesoriInboxAgentTagCopyWithImpl(this._self, this._then);

  final SesoriInboxAgentTag _self;
  final $Res Function(SesoriInboxAgentTag) _then;

/// Create a copy of SesoriInboxAgentTag
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,}) {
  return _then(SesoriInboxAgentTag(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriInboxAgentTag implements SesoriInboxAgentTag {
  const _SesoriInboxAgentTag({required this.id, required this.name});
  factory _SesoriInboxAgentTag.fromJson(Map<String, dynamic> json) => _$SesoriInboxAgentTagFromJson(json);

@override final  String id;
@override final  String name;

/// Create a copy of SesoriInboxAgentTag
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriInboxAgentTagCopyWith<_SesoriInboxAgentTag> get copyWith => __$SesoriInboxAgentTagCopyWithImpl<_SesoriInboxAgentTag>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxAgentTagToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInboxAgentTag&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name);
}

@override
String toString() {
    return 'SesoriInboxAgentTag(id: $id, name: $name)';
}


}

/// @nodoc
abstract mixin class _$SesoriInboxAgentTagCopyWith<$Res> implements $SesoriInboxAgentTagCopyWith<$Res> {
  factory _$SesoriInboxAgentTagCopyWith(_SesoriInboxAgentTag value, $Res Function(_SesoriInboxAgentTag) _then) = __$SesoriInboxAgentTagCopyWithImpl;
@override @useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class __$SesoriInboxAgentTagCopyWithImpl<$Res>
    implements _$SesoriInboxAgentTagCopyWith<$Res> {
  __$SesoriInboxAgentTagCopyWithImpl(this._self, this._then);

  final _SesoriInboxAgentTag _self;
  final $Res Function(_SesoriInboxAgentTag) _then;

/// Create a copy of SesoriInboxAgentTag
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,}) {
  return _then(_SesoriInboxAgentTag(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SesoriInboxPage {

/// The page, shown with the same screen as an agent's page. Its
/// `sessionId` is the orchestrator session that filed it.
 PendingPage get page;@JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) SesoriInboxPriority get priority;/// Null when the page is for no agent in particular, or its agent is gone.
 SesoriInboxAgentTag? get forAgent;/// UTC milliseconds.
 int get createdAt;/// When the user first opened it, in UTC milliseconds. From then on Sesori
/// can no longer add questions to it.
 int? get openedAt;/// When Sesori last replaced the page's content, in UTC milliseconds. Null
/// for a page Sesori never updated.
 int? get updatedAt;/// Counts the changes to the page's content, 0 as filed: every update and
/// every added question moves it on. A submit sends the one it shows.
 int get revision; SesoriInboxPageState get state;/// When the user last read the page, in UTC milliseconds: opening it reads
/// it. Null while unread: filed, marked unread, changed by Sesori or back
/// from a snooze since. Older bridges never send it.
 int? get readAt;/// When the user last read it, in UTC milliseconds, kept while it is
/// unread again. Null when they never did.
 int? get lastReadAt;/// When a snoozed page comes back unread, in UTC milliseconds; null when
/// it is not snoozed.
 int? get snoozedUntil;/// When the page last came back from a snooze, in UTC milliseconds; null when
/// it never did.
 int? get returnedAt;/// The [inboxNotificationId] of its last announcement, so an app can clear
/// that notification once the user dealt with the item.
 int? get notificationId;/// Which of Sesori's first-run questions this page is, shown as a one-tap
/// card in the chat's opening. Null for every other page; older bridges
/// never send it.
@JsonKey(unknownEnumValue: SesoriOpeningPage.unknown) SesoriOpeningPage? get opening;/// When the user's answer went to Sesori or the agent the page is for, in UTC
/// milliseconds, while they have not settled it yet; null otherwise.
 int? get handedOverAt;/// The line on what they did about the answer, once they settled it. On a
/// waiting page, the line on what changed since the user sent it back.
 String? get result;/// What the user sent before the page came back, and with a [handedOverAt]
/// pending page also what they just sent: those questions are still on
/// [page]. Oldest first, one per question.
 List<SesoriInboxSentPart>? get sentParts;/// The message the user sent the page back with, until it comes back.
 String? get refineNote;@JsonKey(unknownEnumValue: SesoriInboxPageReplyMode.unknown) SesoriInboxPageReplyMode? get replyMode;
/// Create a copy of SesoriInboxPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxPageCopyWith<SesoriInboxPage> get copyWith => _$SesoriInboxPageCopyWithImpl<SesoriInboxPage>(this as SesoriInboxPage, _$identity);

  /// Serializes this SesoriInboxPage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriInboxPage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxPage&&(identical(other.page, _this.page) || other.page == _this.page)&&(identical(other.priority, _this.priority) || other.priority == _this.priority)&&(identical(other.forAgent, _this.forAgent) || other.forAgent == _this.forAgent)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.openedAt, _this.openedAt) || other.openedAt == _this.openedAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.revision, _this.revision) || other.revision == _this.revision)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.readAt, _this.readAt) || other.readAt == _this.readAt)&&(identical(other.lastReadAt, _this.lastReadAt) || other.lastReadAt == _this.lastReadAt)&&(identical(other.snoozedUntil, _this.snoozedUntil) || other.snoozedUntil == _this.snoozedUntil)&&(identical(other.returnedAt, _this.returnedAt) || other.returnedAt == _this.returnedAt)&&(identical(other.notificationId, _this.notificationId) || other.notificationId == _this.notificationId)&&(identical(other.opening, _this.opening) || other.opening == _this.opening)&&(identical(other.handedOverAt, _this.handedOverAt) || other.handedOverAt == _this.handedOverAt)&&(identical(other.result, _this.result) || other.result == _this.result)&&const DeepCollectionEquality().equals(other.sentParts, _this.sentParts)&&(identical(other.refineNote, _this.refineNote) || other.refineNote == _this.refineNote)&&(identical(other.replyMode, _this.replyMode) || other.replyMode == _this.replyMode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInboxPage;
  return Object.hashAll([runtimeType,_this.page,_this.priority,_this.forAgent,_this.createdAt,_this.openedAt,_this.updatedAt,_this.revision,_this.state,_this.readAt,_this.lastReadAt,_this.snoozedUntil,_this.returnedAt,_this.notificationId,_this.opening,_this.handedOverAt,_this.result,const DeepCollectionEquality().hash(_this.sentParts),_this.refineNote,_this.replyMode]);
}

@override
String toString() {
  final _this = this as SesoriInboxPage;
  return 'SesoriInboxPage(page: ${_this.page}, priority: ${_this.priority}, forAgent: ${_this.forAgent}, createdAt: ${_this.createdAt}, openedAt: ${_this.openedAt}, updatedAt: ${_this.updatedAt}, revision: ${_this.revision}, state: ${_this.state}, readAt: ${_this.readAt}, lastReadAt: ${_this.lastReadAt}, snoozedUntil: ${_this.snoozedUntil}, returnedAt: ${_this.returnedAt}, notificationId: ${_this.notificationId}, opening: ${_this.opening}, handedOverAt: ${_this.handedOverAt}, result: ${_this.result}, sentParts: ${_this.sentParts}, refineNote: ${_this.refineNote}, replyMode: ${_this.replyMode})';
}


}

/// @nodoc
abstract mixin class $SesoriInboxPageCopyWith<$Res>  {
  factory $SesoriInboxPageCopyWith(SesoriInboxPage value, $Res Function(SesoriInboxPage) _then) = _$SesoriInboxPageCopyWithImpl;
@useResult
$Res call({
 PendingPage page,@JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) SesoriInboxPriority priority, SesoriInboxAgentTag? forAgent, int createdAt, int? openedAt, int? updatedAt, int revision, SesoriInboxPageState state, int? readAt, int? lastReadAt, int? snoozedUntil, int? returnedAt, int? notificationId,@JsonKey(unknownEnumValue: SesoriOpeningPage.unknown) SesoriOpeningPage? opening, int? handedOverAt, String? result, List<SesoriInboxSentPart>? sentParts, String? refineNote,@JsonKey(unknownEnumValue: SesoriInboxPageReplyMode.unknown) SesoriInboxPageReplyMode? replyMode
});


$SesoriInboxAgentTagCopyWith<$Res>? get forAgent;$SesoriInboxPageStateCopyWith<$Res> get state;

}
/// @nodoc
class _$SesoriInboxPageCopyWithImpl<$Res>
    implements $SesoriInboxPageCopyWith<$Res> {
  _$SesoriInboxPageCopyWithImpl(this._self, this._then);

  final SesoriInboxPage _self;
  final $Res Function(SesoriInboxPage) _then;

/// Create a copy of SesoriInboxPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? page = null,Object? priority = null,Object? forAgent = freezed,Object? createdAt = null,Object? openedAt = freezed,Object? updatedAt = freezed,Object? revision = null,Object? state = null,Object? readAt = freezed,Object? lastReadAt = freezed,Object? snoozedUntil = freezed,Object? returnedAt = freezed,Object? notificationId = freezed,Object? opening = freezed,Object? handedOverAt = freezed,Object? result = freezed,Object? sentParts = freezed,Object? refineNote = freezed,Object? replyMode = freezed,}) {
  return _then(SesoriInboxPage(
page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as PendingPage,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as SesoriInboxPriority,forAgent: freezed == forAgent ? _self.forAgent : forAgent // ignore: cast_nullable_to_non_nullable
as SesoriInboxAgentTag?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,openedAt: freezed == openedAt ? _self.openedAt : openedAt // ignore: cast_nullable_to_non_nullable
as int?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int?,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as SesoriInboxPageState,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as int?,lastReadAt: freezed == lastReadAt ? _self.lastReadAt : lastReadAt // ignore: cast_nullable_to_non_nullable
as int?,snoozedUntil: freezed == snoozedUntil ? _self.snoozedUntil : snoozedUntil // ignore: cast_nullable_to_non_nullable
as int?,returnedAt: freezed == returnedAt ? _self.returnedAt : returnedAt // ignore: cast_nullable_to_non_nullable
as int?,notificationId: freezed == notificationId ? _self.notificationId : notificationId // ignore: cast_nullable_to_non_nullable
as int?,opening: freezed == opening ? _self.opening : opening // ignore: cast_nullable_to_non_nullable
as SesoriOpeningPage?,handedOverAt: freezed == handedOverAt ? _self.handedOverAt : handedOverAt // ignore: cast_nullable_to_non_nullable
as int?,result: freezed == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as String?,sentParts: freezed == sentParts ? _self.sentParts : sentParts // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxSentPart>?,refineNote: freezed == refineNote ? _self.refineNote : refineNote // ignore: cast_nullable_to_non_nullable
as String?,replyMode: freezed == replyMode ? _self.replyMode : replyMode // ignore: cast_nullable_to_non_nullable
as SesoriInboxPageReplyMode?,
  ));
}
/// Create a copy of SesoriInboxPage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxAgentTagCopyWith<$Res>? get forAgent {
    if (_self.forAgent == null) {
    return null;
  }

  return $SesoriInboxAgentTagCopyWith<$Res>(_self.forAgent!, (value) {
    return _then(_self.copyWith(forAgent: value));
  });
}/// Create a copy of SesoriInboxPage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxPageStateCopyWith<$Res> get state {
  
  return $SesoriInboxPageStateCopyWith<$Res>(_self.state, (value) {
    return _then(_self.copyWith(state: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SesoriInboxPage implements SesoriInboxPage {
  const _SesoriInboxPage({required this.page, @JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) required this.priority, required this.forAgent, required this.createdAt, required this.openedAt, required this.updatedAt, required this.revision, required this.state, required this.readAt, required this.lastReadAt, required this.snoozedUntil, required this.returnedAt, required this.notificationId, @JsonKey(unknownEnumValue: SesoriOpeningPage.unknown) required this.opening, required this.handedOverAt, required this.result, required  List<SesoriInboxSentPart>? sentParts, required this.refineNote, @JsonKey(unknownEnumValue: SesoriInboxPageReplyMode.unknown) required this.replyMode}): _sentParts = sentParts;
  factory _SesoriInboxPage.fromJson(Map<String, dynamic> json) => _$SesoriInboxPageFromJson(json);

/// The page, shown with the same screen as an agent's page. Its
/// `sessionId` is the orchestrator session that filed it.
@override final  PendingPage page;
@override@JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) final  SesoriInboxPriority priority;
/// Null when the page is for no agent in particular, or its agent is gone.
@override final  SesoriInboxAgentTag? forAgent;
/// UTC milliseconds.
@override final  int createdAt;
/// When the user first opened it, in UTC milliseconds. From then on Sesori
/// can no longer add questions to it.
@override final  int? openedAt;
/// When Sesori last replaced the page's content, in UTC milliseconds. Null
/// for a page Sesori never updated.
@override final  int? updatedAt;
/// Counts the changes to the page's content, 0 as filed: every update and
/// every added question moves it on. A submit sends the one it shows.
@override final  int revision;
@override final  SesoriInboxPageState state;
/// When the user last read the page, in UTC milliseconds: opening it reads
/// it. Null while unread: filed, marked unread, changed by Sesori or back
/// from a snooze since. Older bridges never send it.
@override final  int? readAt;
/// When the user last read it, in UTC milliseconds, kept while it is
/// unread again. Null when they never did.
@override final  int? lastReadAt;
/// When a snoozed page comes back unread, in UTC milliseconds; null when
/// it is not snoozed.
@override final  int? snoozedUntil;
/// When the page last came back from a snooze, in UTC milliseconds; null when
/// it never did.
@override final  int? returnedAt;
/// The [inboxNotificationId] of its last announcement, so an app can clear
/// that notification once the user dealt with the item.
@override final  int? notificationId;
/// Which of Sesori's first-run questions this page is, shown as a one-tap
/// card in the chat's opening. Null for every other page; older bridges
/// never send it.
@override@JsonKey(unknownEnumValue: SesoriOpeningPage.unknown) final  SesoriOpeningPage? opening;
/// When the user's answer went to Sesori or the agent the page is for, in UTC
/// milliseconds, while they have not settled it yet; null otherwise.
@override final  int? handedOverAt;
/// The line on what they did about the answer, once they settled it. On a
/// waiting page, the line on what changed since the user sent it back.
@override final  String? result;
/// What the user sent before the page came back, and with a [handedOverAt]
/// pending page also what they just sent: those questions are still on
/// [page]. Oldest first, one per question.
 final  List<SesoriInboxSentPart>? _sentParts;
/// What the user sent before the page came back, and with a [handedOverAt]
/// pending page also what they just sent: those questions are still on
/// [page]. Oldest first, one per question.
@override List<SesoriInboxSentPart>? get sentParts {
  final value = _sentParts;
  if (value == null) return null;
  if (_sentParts is EqualUnmodifiableListView) return _sentParts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// The message the user sent the page back with, until it comes back.
@override final  String? refineNote;
@override@JsonKey(unknownEnumValue: SesoriInboxPageReplyMode.unknown) final  SesoriInboxPageReplyMode? replyMode;

/// Create a copy of SesoriInboxPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriInboxPageCopyWith<_SesoriInboxPage> get copyWith => __$SesoriInboxPageCopyWithImpl<_SesoriInboxPage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxPageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInboxPage&&(identical(other.page, page) || other.page == page)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.forAgent, forAgent) || other.forAgent == forAgent)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.openedAt, openedAt) || other.openedAt == openedAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.revision, revision) || other.revision == revision)&&(identical(other.state, state) || other.state == state)&&(identical(other.readAt, readAt) || other.readAt == readAt)&&(identical(other.lastReadAt, lastReadAt) || other.lastReadAt == lastReadAt)&&(identical(other.snoozedUntil, snoozedUntil) || other.snoozedUntil == snoozedUntil)&&(identical(other.returnedAt, returnedAt) || other.returnedAt == returnedAt)&&(identical(other.notificationId, notificationId) || other.notificationId == notificationId)&&(identical(other.opening, opening) || other.opening == opening)&&(identical(other.handedOverAt, handedOverAt) || other.handedOverAt == handedOverAt)&&(identical(other.result, result) || other.result == result)&&const DeepCollectionEquality().equals(other.sentParts, _sentParts)&&(identical(other.refineNote, refineNote) || other.refineNote == refineNote)&&(identical(other.replyMode, replyMode) || other.replyMode == replyMode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,page,priority,forAgent,createdAt,openedAt,updatedAt,revision,state,readAt,lastReadAt,snoozedUntil,returnedAt,notificationId,opening,handedOverAt,result,const DeepCollectionEquality().hash(_sentParts),refineNote,replyMode]);
}

@override
String toString() {
    return 'SesoriInboxPage(page: $page, priority: $priority, forAgent: $forAgent, createdAt: $createdAt, openedAt: $openedAt, updatedAt: $updatedAt, revision: $revision, state: $state, readAt: $readAt, lastReadAt: $lastReadAt, snoozedUntil: $snoozedUntil, returnedAt: $returnedAt, notificationId: $notificationId, opening: $opening, handedOverAt: $handedOverAt, result: $result, sentParts: $sentParts, refineNote: $refineNote, replyMode: $replyMode)';
}


}

/// @nodoc
abstract mixin class _$SesoriInboxPageCopyWith<$Res> implements $SesoriInboxPageCopyWith<$Res> {
  factory _$SesoriInboxPageCopyWith(_SesoriInboxPage value, $Res Function(_SesoriInboxPage) _then) = __$SesoriInboxPageCopyWithImpl;
@override @useResult
$Res call({
 PendingPage page,@JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) SesoriInboxPriority priority, SesoriInboxAgentTag? forAgent, int createdAt, int? openedAt, int? updatedAt, int revision, SesoriInboxPageState state, int? readAt, int? lastReadAt, int? snoozedUntil, int? returnedAt, int? notificationId,@JsonKey(unknownEnumValue: SesoriOpeningPage.unknown) SesoriOpeningPage? opening, int? handedOverAt, String? result, List<SesoriInboxSentPart>? sentParts, String? refineNote,@JsonKey(unknownEnumValue: SesoriInboxPageReplyMode.unknown) SesoriInboxPageReplyMode? replyMode
});


@override $SesoriInboxAgentTagCopyWith<$Res>? get forAgent;@override $SesoriInboxPageStateCopyWith<$Res> get state;

}
/// @nodoc
class __$SesoriInboxPageCopyWithImpl<$Res>
    implements _$SesoriInboxPageCopyWith<$Res> {
  __$SesoriInboxPageCopyWithImpl(this._self, this._then);

  final _SesoriInboxPage _self;
  final $Res Function(_SesoriInboxPage) _then;

/// Create a copy of SesoriInboxPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? page = null,Object? priority = null,Object? forAgent = freezed,Object? createdAt = null,Object? openedAt = freezed,Object? updatedAt = freezed,Object? revision = null,Object? state = null,Object? readAt = freezed,Object? lastReadAt = freezed,Object? snoozedUntil = freezed,Object? returnedAt = freezed,Object? notificationId = freezed,Object? opening = freezed,Object? handedOverAt = freezed,Object? result = freezed,Object? sentParts = freezed,Object? refineNote = freezed,Object? replyMode = freezed,}) {
  return _then(_SesoriInboxPage(
page: null == page ? _self.page : page // ignore: cast_nullable_to_non_nullable
as PendingPage,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as SesoriInboxPriority,forAgent: freezed == forAgent ? _self.forAgent : forAgent // ignore: cast_nullable_to_non_nullable
as SesoriInboxAgentTag?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,openedAt: freezed == openedAt ? _self.openedAt : openedAt // ignore: cast_nullable_to_non_nullable
as int?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int?,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as SesoriInboxPageState,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as int?,lastReadAt: freezed == lastReadAt ? _self.lastReadAt : lastReadAt // ignore: cast_nullable_to_non_nullable
as int?,snoozedUntil: freezed == snoozedUntil ? _self.snoozedUntil : snoozedUntil // ignore: cast_nullable_to_non_nullable
as int?,returnedAt: freezed == returnedAt ? _self.returnedAt : returnedAt // ignore: cast_nullable_to_non_nullable
as int?,notificationId: freezed == notificationId ? _self.notificationId : notificationId // ignore: cast_nullable_to_non_nullable
as int?,opening: freezed == opening ? _self.opening : opening // ignore: cast_nullable_to_non_nullable
as SesoriOpeningPage?,handedOverAt: freezed == handedOverAt ? _self.handedOverAt : handedOverAt // ignore: cast_nullable_to_non_nullable
as int?,result: freezed == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as String?,sentParts: freezed == sentParts ? _self._sentParts : sentParts // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxSentPart>?,refineNote: freezed == refineNote ? _self.refineNote : refineNote // ignore: cast_nullable_to_non_nullable
as String?,replyMode: freezed == replyMode ? _self.replyMode : replyMode // ignore: cast_nullable_to_non_nullable
as SesoriInboxPageReplyMode?,
  ));
}

/// Create a copy of SesoriInboxPage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxAgentTagCopyWith<$Res>? get forAgent {
    if (_self.forAgent == null) {
    return null;
  }

  return $SesoriInboxAgentTagCopyWith<$Res>(_self.forAgent!, (value) {
    return _then(_self.copyWith(forAgent: value));
  });
}/// Create a copy of SesoriInboxPage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxPageStateCopyWith<$Res> get state {
  
  return $SesoriInboxPageStateCopyWith<$Res>(_self.state, (value) {
    return _then(_self.copyWith(state: value));
  });
}
}

SesoriInboxPageState _$SesoriInboxPageStateFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'pending':
          return SesoriInboxPagePending.fromJson(
            json
          );
                case 'answered':
          return SesoriInboxPageAnswered.fromJson(
            json
          );
                case 'withdrawn':
          return SesoriInboxPageWithdrawn.fromJson(
            json
          );
                case 'rejected':
          return SesoriInboxPageRejected.fromJson(
            json
          );
        
          default:
            return SesoriInboxPageUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriInboxPageState {



  /// Serializes this SesoriInboxPageState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxPageState);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxPageState()';
}


}

/// @nodoc
class $SesoriInboxPageStateCopyWith<$Res>  {
$SesoriInboxPageStateCopyWith(SesoriInboxPageState _, $Res Function(SesoriInboxPageState) __);
}



/// @nodoc
@JsonSerializable()

class SesoriInboxPageUnknown implements SesoriInboxPageState {
  const SesoriInboxPageUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriInboxPageUnknown.fromJson(Map<String, dynamic> json) => _$SesoriInboxPageUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxPageUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxPageUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxPageState.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriInboxPagePending implements SesoriInboxPageState {
  const SesoriInboxPagePending({ String? $type}): $type = $type ?? 'pending';
  factory SesoriInboxPagePending.fromJson(Map<String, dynamic> json) => _$SesoriInboxPagePendingFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxPagePendingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxPagePending);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxPageState.pending()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriInboxPageAnswered implements SesoriInboxPageState {
  const SesoriInboxPageAnswered({required  List<PageAnswer> answers, required this.note, required this.settledAt,  String? $type}): _answers = answers,$type = $type ?? 'answered';
  factory SesoriInboxPageAnswered.fromJson(Map<String, dynamic> json) => _$SesoriInboxPageAnsweredFromJson(json);

 final  List<PageAnswer> _answers;
 List<PageAnswer> get answers {
  if (_answers is EqualUnmodifiableListView) return _answers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_answers);
}

 final  String? note;
/// UTC milliseconds.
 final  int settledAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxPageState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxPageAnsweredCopyWith<SesoriInboxPageAnswered> get copyWith => _$SesoriInboxPageAnsweredCopyWithImpl<SesoriInboxPageAnswered>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxPageAnsweredToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxPageAnswered&&const DeepCollectionEquality().equals(other.answers, _answers)&&(identical(other.note, note) || other.note == note)&&(identical(other.settledAt, settledAt) || other.settledAt == settledAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_answers),note,settledAt);
}

@override
String toString() {
    return 'SesoriInboxPageState.answered(answers: $answers, note: $note, settledAt: $settledAt)';
}


}

/// @nodoc
abstract mixin class $SesoriInboxPageAnsweredCopyWith<$Res> implements $SesoriInboxPageStateCopyWith<$Res> {
  factory $SesoriInboxPageAnsweredCopyWith(SesoriInboxPageAnswered value, $Res Function(SesoriInboxPageAnswered) _then) = _$SesoriInboxPageAnsweredCopyWithImpl;
@useResult
$Res call({
 List<PageAnswer> answers, String? note, int settledAt
});




}
/// @nodoc
class _$SesoriInboxPageAnsweredCopyWithImpl<$Res>
    implements $SesoriInboxPageAnsweredCopyWith<$Res> {
  _$SesoriInboxPageAnsweredCopyWithImpl(this._self, this._then);

  final SesoriInboxPageAnswered _self;
  final $Res Function(SesoriInboxPageAnswered) _then;

/// Create a copy of SesoriInboxPageState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? answers = null,Object? note = freezed,Object? settledAt = null,}) {
  return _then(SesoriInboxPageAnswered(
answers: null == answers ? _self._answers : answers // ignore: cast_nullable_to_non_nullable
as List<PageAnswer>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,settledAt: null == settledAt ? _self.settledAt : settledAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriInboxPageWithdrawn implements SesoriInboxPageState {
  const SesoriInboxPageWithdrawn({required this.reason, required this.settledAt,  String? $type}): $type = $type ?? 'withdrawn';
  factory SesoriInboxPageWithdrawn.fromJson(Map<String, dynamic> json) => _$SesoriInboxPageWithdrawnFromJson(json);

 final  String reason;
/// UTC milliseconds.
 final  int settledAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxPageState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxPageWithdrawnCopyWith<SesoriInboxPageWithdrawn> get copyWith => _$SesoriInboxPageWithdrawnCopyWithImpl<SesoriInboxPageWithdrawn>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxPageWithdrawnToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxPageWithdrawn&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.settledAt, settledAt) || other.settledAt == settledAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,settledAt);
}

@override
String toString() {
    return 'SesoriInboxPageState.withdrawn(reason: $reason, settledAt: $settledAt)';
}


}

/// @nodoc
abstract mixin class $SesoriInboxPageWithdrawnCopyWith<$Res> implements $SesoriInboxPageStateCopyWith<$Res> {
  factory $SesoriInboxPageWithdrawnCopyWith(SesoriInboxPageWithdrawn value, $Res Function(SesoriInboxPageWithdrawn) _then) = _$SesoriInboxPageWithdrawnCopyWithImpl;
@useResult
$Res call({
 String reason, int settledAt
});




}
/// @nodoc
class _$SesoriInboxPageWithdrawnCopyWithImpl<$Res>
    implements $SesoriInboxPageWithdrawnCopyWith<$Res> {
  _$SesoriInboxPageWithdrawnCopyWithImpl(this._self, this._then);

  final SesoriInboxPageWithdrawn _self;
  final $Res Function(SesoriInboxPageWithdrawn) _then;

/// Create a copy of SesoriInboxPageState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? settledAt = null,}) {
  return _then(SesoriInboxPageWithdrawn(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,settledAt: null == settledAt ? _self.settledAt : settledAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriInboxPageRejected implements SesoriInboxPageState {
  const SesoriInboxPageRejected({required this.note, required this.settledAt,  String? $type}): $type = $type ?? 'rejected';
  factory SesoriInboxPageRejected.fromJson(Map<String, dynamic> json) => _$SesoriInboxPageRejectedFromJson(json);

 final  String? note;
/// UTC milliseconds.
 final  int settledAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxPageState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxPageRejectedCopyWith<SesoriInboxPageRejected> get copyWith => _$SesoriInboxPageRejectedCopyWithImpl<SesoriInboxPageRejected>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxPageRejectedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxPageRejected&&(identical(other.note, note) || other.note == note)&&(identical(other.settledAt, settledAt) || other.settledAt == settledAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,note,settledAt);
}

@override
String toString() {
    return 'SesoriInboxPageState.rejected(note: $note, settledAt: $settledAt)';
}


}

/// @nodoc
abstract mixin class $SesoriInboxPageRejectedCopyWith<$Res> implements $SesoriInboxPageStateCopyWith<$Res> {
  factory $SesoriInboxPageRejectedCopyWith(SesoriInboxPageRejected value, $Res Function(SesoriInboxPageRejected) _then) = _$SesoriInboxPageRejectedCopyWithImpl;
@useResult
$Res call({
 String? note, int settledAt
});




}
/// @nodoc
class _$SesoriInboxPageRejectedCopyWithImpl<$Res>
    implements $SesoriInboxPageRejectedCopyWith<$Res> {
  _$SesoriInboxPageRejectedCopyWithImpl(this._self, this._then);

  final SesoriInboxPageRejected _self;
  final $Res Function(SesoriInboxPageRejected) _then;

/// Create a copy of SesoriInboxPageState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? note = freezed,Object? settledAt = null,}) {
  return _then(SesoriInboxPageRejected(
note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,settledAt: null == settledAt ? _self.settledAt : settledAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$SesoriInboxTodo {

 String get id; String get title;/// Markdown.
 String get details;/// Sesori's one-line summary for the list row. Null when it gave none:
/// show the first line of [details] instead.
 String? get summary;@JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) SesoriInboxPriority get priority;/// Null when the To-do is for no agent in particular, or its agent is gone.
 SesoriInboxAgentTag? get forAgent;/// UTC milliseconds.
 int get createdAt;/// When Sesori last changed the To-do in place, in UTC milliseconds. Null
/// for a To-do Sesori never updated.
 int? get updatedAt;/// The user's latest question about the To-do; null if they never asked.
 SesoriInboxTodoQuestion? get question; SesoriInboxTodoState get state;/// When the user last read the To-do, in UTC milliseconds. Null while
/// unread: filed, marked unread, changed by Sesori or back from a snooze
/// since. Older bridges never send it.
 int? get readAt;/// When the user last read it, in UTC milliseconds, kept while it is
/// unread again. Null when they never did.
 int? get lastReadAt;/// When a snoozed To-do comes back unread, in UTC milliseconds; null when
/// it is not snoozed.
 int? get snoozedUntil;/// When the To-do last came back from a snooze, in UTC milliseconds; null when
/// it never did.
 int? get returnedAt;/// The [inboxNotificationId] of its last announcement, so an app can clear
/// that notification once the user dealt with the item.
 int? get notificationId;/// When the user's answer went to Sesori or the agent the To-do is for, in UTC
/// milliseconds, while they have not settled it yet; null otherwise.
 int? get handedOverAt;/// The line on what they did about the answer; null until they settled it.
 String? get result;/// What the To-do asks of the user besides Done or Can't do. On the wire an
/// ordinary To-do has none of the kind keys, an MCP sign-in has
/// `mcpSignIn`, an issue report `issueReport`, a notification
/// `notification` and an approval `approval`, so apps that only know
/// `mcpSignIn` keep reading it.
@JsonKey(readValue: _readTodoKindKeys, fromJson: _todoKindFromJson, includeToJson: false) SesoriInboxTodoKind get kind;
/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxTodoCopyWith<SesoriInboxTodo> get copyWith => _$SesoriInboxTodoCopyWithImpl<SesoriInboxTodo>(this as SesoriInboxTodo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriInboxTodo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodo&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.details, _this.details) || other.details == _this.details)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.priority, _this.priority) || other.priority == _this.priority)&&(identical(other.forAgent, _this.forAgent) || other.forAgent == _this.forAgent)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.question, _this.question) || other.question == _this.question)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.readAt, _this.readAt) || other.readAt == _this.readAt)&&(identical(other.lastReadAt, _this.lastReadAt) || other.lastReadAt == _this.lastReadAt)&&(identical(other.snoozedUntil, _this.snoozedUntil) || other.snoozedUntil == _this.snoozedUntil)&&(identical(other.returnedAt, _this.returnedAt) || other.returnedAt == _this.returnedAt)&&(identical(other.notificationId, _this.notificationId) || other.notificationId == _this.notificationId)&&(identical(other.handedOverAt, _this.handedOverAt) || other.handedOverAt == _this.handedOverAt)&&(identical(other.result, _this.result) || other.result == _this.result)&&(identical(other.kind, _this.kind) || other.kind == _this.kind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInboxTodo;
  return Object.hash(runtimeType,_this.id,_this.title,_this.details,_this.summary,_this.priority,_this.forAgent,_this.createdAt,_this.updatedAt,_this.question,_this.state,_this.readAt,_this.lastReadAt,_this.snoozedUntil,_this.returnedAt,_this.notificationId,_this.handedOverAt,_this.result,_this.kind);
}

@override
String toString() {
  final _this = this as SesoriInboxTodo;
  return 'SesoriInboxTodo(id: ${_this.id}, title: ${_this.title}, details: ${_this.details}, summary: ${_this.summary}, priority: ${_this.priority}, forAgent: ${_this.forAgent}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, question: ${_this.question}, state: ${_this.state}, readAt: ${_this.readAt}, lastReadAt: ${_this.lastReadAt}, snoozedUntil: ${_this.snoozedUntil}, returnedAt: ${_this.returnedAt}, notificationId: ${_this.notificationId}, handedOverAt: ${_this.handedOverAt}, result: ${_this.result}, kind: ${_this.kind})';
}


}

/// @nodoc
abstract mixin class $SesoriInboxTodoCopyWith<$Res>  {
  factory $SesoriInboxTodoCopyWith(SesoriInboxTodo value, $Res Function(SesoriInboxTodo) _then) = _$SesoriInboxTodoCopyWithImpl;
@useResult
$Res call({
 String id, String title, String details, String? summary,@JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) SesoriInboxPriority priority, SesoriInboxAgentTag? forAgent, int createdAt, int? updatedAt, SesoriInboxTodoQuestion? question, SesoriInboxTodoState state, int? readAt, int? lastReadAt, int? snoozedUntil, int? returnedAt, int? notificationId, int? handedOverAt, String? result,@JsonKey(readValue: _readTodoKindKeys, fromJson: _todoKindFromJson, includeToJson: false) SesoriInboxTodoKind kind
});


$SesoriInboxAgentTagCopyWith<$Res>? get forAgent;$SesoriInboxTodoQuestionCopyWith<$Res>? get question;$SesoriInboxTodoStateCopyWith<$Res> get state;

}
/// @nodoc
class _$SesoriInboxTodoCopyWithImpl<$Res>
    implements $SesoriInboxTodoCopyWith<$Res> {
  _$SesoriInboxTodoCopyWithImpl(this._self, this._then);

  final SesoriInboxTodo _self;
  final $Res Function(SesoriInboxTodo) _then;

/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? details = null,Object? summary = freezed,Object? priority = null,Object? forAgent = freezed,Object? createdAt = null,Object? updatedAt = freezed,Object? question = freezed,Object? state = null,Object? readAt = freezed,Object? lastReadAt = freezed,Object? snoozedUntil = freezed,Object? returnedAt = freezed,Object? notificationId = freezed,Object? handedOverAt = freezed,Object? result = freezed,Object? kind = null,}) {
  return _then(SesoriInboxTodo(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,details: null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as SesoriInboxPriority,forAgent: freezed == forAgent ? _self.forAgent : forAgent // ignore: cast_nullable_to_non_nullable
as SesoriInboxAgentTag?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int?,question: freezed == question ? _self.question : question // ignore: cast_nullable_to_non_nullable
as SesoriInboxTodoQuestion?,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as SesoriInboxTodoState,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as int?,lastReadAt: freezed == lastReadAt ? _self.lastReadAt : lastReadAt // ignore: cast_nullable_to_non_nullable
as int?,snoozedUntil: freezed == snoozedUntil ? _self.snoozedUntil : snoozedUntil // ignore: cast_nullable_to_non_nullable
as int?,returnedAt: freezed == returnedAt ? _self.returnedAt : returnedAt // ignore: cast_nullable_to_non_nullable
as int?,notificationId: freezed == notificationId ? _self.notificationId : notificationId // ignore: cast_nullable_to_non_nullable
as int?,handedOverAt: freezed == handedOverAt ? _self.handedOverAt : handedOverAt // ignore: cast_nullable_to_non_nullable
as int?,result: freezed == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as String?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SesoriInboxTodoKind,
  ));
}
/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxAgentTagCopyWith<$Res>? get forAgent {
    if (_self.forAgent == null) {
    return null;
  }

  return $SesoriInboxAgentTagCopyWith<$Res>(_self.forAgent!, (value) {
    return _then(_self.copyWith(forAgent: value));
  });
}/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxTodoQuestionCopyWith<$Res>? get question {
    if (_self.question == null) {
    return null;
  }

  return $SesoriInboxTodoQuestionCopyWith<$Res>(_self.question!, (value) {
    return _then(_self.copyWith(question: value));
  });
}/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxTodoStateCopyWith<$Res> get state {
  
  return $SesoriInboxTodoStateCopyWith<$Res>(_self.state, (value) {
    return _then(_self.copyWith(state: value));
  });
}
}



/// @nodoc

@JsonSerializable(createToJson: true)
class _SesoriInboxTodo extends SesoriInboxTodo {
  const _SesoriInboxTodo({required this.id, required this.title, required this.details, required this.summary, @JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) required this.priority, required this.forAgent, required this.createdAt, required this.updatedAt, required this.question, required this.state, required this.readAt, required this.lastReadAt, required this.snoozedUntil, required this.returnedAt, required this.notificationId, required this.handedOverAt, required this.result, @JsonKey(readValue: _readTodoKindKeys, fromJson: _todoKindFromJson, includeToJson: false) required this.kind}): super._();
  factory _SesoriInboxTodo.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoFromJson(json);

@override final  String id;
@override final  String title;
/// Markdown.
@override final  String details;
/// Sesori's one-line summary for the list row. Null when it gave none:
/// show the first line of [details] instead.
@override final  String? summary;
@override@JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) final  SesoriInboxPriority priority;
/// Null when the To-do is for no agent in particular, or its agent is gone.
@override final  SesoriInboxAgentTag? forAgent;
/// UTC milliseconds.
@override final  int createdAt;
/// When Sesori last changed the To-do in place, in UTC milliseconds. Null
/// for a To-do Sesori never updated.
@override final  int? updatedAt;
/// The user's latest question about the To-do; null if they never asked.
@override final  SesoriInboxTodoQuestion? question;
@override final  SesoriInboxTodoState state;
/// When the user last read the To-do, in UTC milliseconds. Null while
/// unread: filed, marked unread, changed by Sesori or back from a snooze
/// since. Older bridges never send it.
@override final  int? readAt;
/// When the user last read it, in UTC milliseconds, kept while it is
/// unread again. Null when they never did.
@override final  int? lastReadAt;
/// When a snoozed To-do comes back unread, in UTC milliseconds; null when
/// it is not snoozed.
@override final  int? snoozedUntil;
/// When the To-do last came back from a snooze, in UTC milliseconds; null when
/// it never did.
@override final  int? returnedAt;
/// The [inboxNotificationId] of its last announcement, so an app can clear
/// that notification once the user dealt with the item.
@override final  int? notificationId;
/// When the user's answer went to Sesori or the agent the To-do is for, in UTC
/// milliseconds, while they have not settled it yet; null otherwise.
@override final  int? handedOverAt;
/// The line on what they did about the answer; null until they settled it.
@override final  String? result;
/// What the To-do asks of the user besides Done or Can't do. On the wire an
/// ordinary To-do has none of the kind keys, an MCP sign-in has
/// `mcpSignIn`, an issue report `issueReport`, a notification
/// `notification` and an approval `approval`, so apps that only know
/// `mcpSignIn` keep reading it.
@override@JsonKey(readValue: _readTodoKindKeys, fromJson: _todoKindFromJson, includeToJson: false) final  SesoriInboxTodoKind kind;

/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriInboxTodoCopyWith<_SesoriInboxTodo> get copyWith => __$SesoriInboxTodoCopyWithImpl<_SesoriInboxTodo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInboxTodo&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.details, details) || other.details == details)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.priority, priority) || other.priority == priority)&&(identical(other.forAgent, forAgent) || other.forAgent == forAgent)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.question, question) || other.question == question)&&(identical(other.state, state) || other.state == state)&&(identical(other.readAt, readAt) || other.readAt == readAt)&&(identical(other.lastReadAt, lastReadAt) || other.lastReadAt == lastReadAt)&&(identical(other.snoozedUntil, snoozedUntil) || other.snoozedUntil == snoozedUntil)&&(identical(other.returnedAt, returnedAt) || other.returnedAt == returnedAt)&&(identical(other.notificationId, notificationId) || other.notificationId == notificationId)&&(identical(other.handedOverAt, handedOverAt) || other.handedOverAt == handedOverAt)&&(identical(other.result, result) || other.result == result)&&(identical(other.kind, kind) || other.kind == kind));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,details,summary,priority,forAgent,createdAt,updatedAt,question,state,readAt,lastReadAt,snoozedUntil,returnedAt,notificationId,handedOverAt,result,kind);
}

@override
String toString() {
    return 'SesoriInboxTodo(id: $id, title: $title, details: $details, summary: $summary, priority: $priority, forAgent: $forAgent, createdAt: $createdAt, updatedAt: $updatedAt, question: $question, state: $state, readAt: $readAt, lastReadAt: $lastReadAt, snoozedUntil: $snoozedUntil, returnedAt: $returnedAt, notificationId: $notificationId, handedOverAt: $handedOverAt, result: $result, kind: $kind)';
}


}

/// @nodoc
abstract mixin class _$SesoriInboxTodoCopyWith<$Res> implements $SesoriInboxTodoCopyWith<$Res> {
  factory _$SesoriInboxTodoCopyWith(_SesoriInboxTodo value, $Res Function(_SesoriInboxTodo) _then) = __$SesoriInboxTodoCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String details, String? summary,@JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) SesoriInboxPriority priority, SesoriInboxAgentTag? forAgent, int createdAt, int? updatedAt, SesoriInboxTodoQuestion? question, SesoriInboxTodoState state, int? readAt, int? lastReadAt, int? snoozedUntil, int? returnedAt, int? notificationId, int? handedOverAt, String? result,@JsonKey(readValue: _readTodoKindKeys, fromJson: _todoKindFromJson, includeToJson: false) SesoriInboxTodoKind kind
});


@override $SesoriInboxAgentTagCopyWith<$Res>? get forAgent;@override $SesoriInboxTodoQuestionCopyWith<$Res>? get question;@override $SesoriInboxTodoStateCopyWith<$Res> get state;

}
/// @nodoc
class __$SesoriInboxTodoCopyWithImpl<$Res>
    implements _$SesoriInboxTodoCopyWith<$Res> {
  __$SesoriInboxTodoCopyWithImpl(this._self, this._then);

  final _SesoriInboxTodo _self;
  final $Res Function(_SesoriInboxTodo) _then;

/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? details = null,Object? summary = freezed,Object? priority = null,Object? forAgent = freezed,Object? createdAt = null,Object? updatedAt = freezed,Object? question = freezed,Object? state = null,Object? readAt = freezed,Object? lastReadAt = freezed,Object? snoozedUntil = freezed,Object? returnedAt = freezed,Object? notificationId = freezed,Object? handedOverAt = freezed,Object? result = freezed,Object? kind = null,}) {
  return _then(_SesoriInboxTodo(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,details: null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as String,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as String?,priority: null == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as SesoriInboxPriority,forAgent: freezed == forAgent ? _self.forAgent : forAgent // ignore: cast_nullable_to_non_nullable
as SesoriInboxAgentTag?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as int?,question: freezed == question ? _self.question : question // ignore: cast_nullable_to_non_nullable
as SesoriInboxTodoQuestion?,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as SesoriInboxTodoState,readAt: freezed == readAt ? _self.readAt : readAt // ignore: cast_nullable_to_non_nullable
as int?,lastReadAt: freezed == lastReadAt ? _self.lastReadAt : lastReadAt // ignore: cast_nullable_to_non_nullable
as int?,snoozedUntil: freezed == snoozedUntil ? _self.snoozedUntil : snoozedUntil // ignore: cast_nullable_to_non_nullable
as int?,returnedAt: freezed == returnedAt ? _self.returnedAt : returnedAt // ignore: cast_nullable_to_non_nullable
as int?,notificationId: freezed == notificationId ? _self.notificationId : notificationId // ignore: cast_nullable_to_non_nullable
as int?,handedOverAt: freezed == handedOverAt ? _self.handedOverAt : handedOverAt // ignore: cast_nullable_to_non_nullable
as int?,result: freezed == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as String?,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SesoriInboxTodoKind,
  ));
}

/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxAgentTagCopyWith<$Res>? get forAgent {
    if (_self.forAgent == null) {
    return null;
  }

  return $SesoriInboxAgentTagCopyWith<$Res>(_self.forAgent!, (value) {
    return _then(_self.copyWith(forAgent: value));
  });
}/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxTodoQuestionCopyWith<$Res>? get question {
    if (_self.question == null) {
    return null;
  }

  return $SesoriInboxTodoQuestionCopyWith<$Res>(_self.question!, (value) {
    return _then(_self.copyWith(question: value));
  });
}/// Create a copy of SesoriInboxTodo
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxTodoStateCopyWith<$Res> get state {
  
  return $SesoriInboxTodoStateCopyWith<$Res>(_self.state, (value) {
    return _then(_self.copyWith(state: value));
  });
}
}


/// @nodoc
mixin _$SesoriInboxIssueReport {

/// The error output the agent quoted; null when it quoted none.
 String? get excerpt; IssueReportVersions get versions;
/// Create a copy of SesoriInboxIssueReport
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxIssueReportCopyWith<SesoriInboxIssueReport> get copyWith => _$SesoriInboxIssueReportCopyWithImpl<SesoriInboxIssueReport>(this as SesoriInboxIssueReport, _$identity);

  /// Serializes this SesoriInboxIssueReport to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriInboxIssueReport;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxIssueReport&&(identical(other.excerpt, _this.excerpt) || other.excerpt == _this.excerpt)&&(identical(other.versions, _this.versions) || other.versions == _this.versions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInboxIssueReport;
  return Object.hash(runtimeType,_this.excerpt,_this.versions);
}

@override
String toString() {
  final _this = this as SesoriInboxIssueReport;
  return 'SesoriInboxIssueReport(excerpt: ${_this.excerpt}, versions: ${_this.versions})';
}


}

/// @nodoc
abstract mixin class $SesoriInboxIssueReportCopyWith<$Res>  {
  factory $SesoriInboxIssueReportCopyWith(SesoriInboxIssueReport value, $Res Function(SesoriInboxIssueReport) _then) = _$SesoriInboxIssueReportCopyWithImpl;
@useResult
$Res call({
 String? excerpt, IssueReportVersions versions
});


$IssueReportVersionsCopyWith<$Res> get versions;

}
/// @nodoc
class _$SesoriInboxIssueReportCopyWithImpl<$Res>
    implements $SesoriInboxIssueReportCopyWith<$Res> {
  _$SesoriInboxIssueReportCopyWithImpl(this._self, this._then);

  final SesoriInboxIssueReport _self;
  final $Res Function(SesoriInboxIssueReport) _then;

/// Create a copy of SesoriInboxIssueReport
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? excerpt = freezed,Object? versions = null,}) {
  return _then(SesoriInboxIssueReport(
excerpt: freezed == excerpt ? _self.excerpt : excerpt // ignore: cast_nullable_to_non_nullable
as String?,versions: null == versions ? _self.versions : versions // ignore: cast_nullable_to_non_nullable
as IssueReportVersions,
  ));
}
/// Create a copy of SesoriInboxIssueReport
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IssueReportVersionsCopyWith<$Res> get versions {
  
  return $IssueReportVersionsCopyWith<$Res>(_self.versions, (value) {
    return _then(_self.copyWith(versions: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SesoriInboxIssueReport implements SesoriInboxIssueReport {
  const _SesoriInboxIssueReport({required this.excerpt, required this.versions});
  factory _SesoriInboxIssueReport.fromJson(Map<String, dynamic> json) => _$SesoriInboxIssueReportFromJson(json);

/// The error output the agent quoted; null when it quoted none.
@override final  String? excerpt;
@override final  IssueReportVersions versions;

/// Create a copy of SesoriInboxIssueReport
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriInboxIssueReportCopyWith<_SesoriInboxIssueReport> get copyWith => __$SesoriInboxIssueReportCopyWithImpl<_SesoriInboxIssueReport>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxIssueReportToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInboxIssueReport&&(identical(other.excerpt, excerpt) || other.excerpt == excerpt)&&(identical(other.versions, versions) || other.versions == versions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,excerpt,versions);
}

@override
String toString() {
    return 'SesoriInboxIssueReport(excerpt: $excerpt, versions: $versions)';
}


}

/// @nodoc
abstract mixin class _$SesoriInboxIssueReportCopyWith<$Res> implements $SesoriInboxIssueReportCopyWith<$Res> {
  factory _$SesoriInboxIssueReportCopyWith(_SesoriInboxIssueReport value, $Res Function(_SesoriInboxIssueReport) _then) = __$SesoriInboxIssueReportCopyWithImpl;
@override @useResult
$Res call({
 String? excerpt, IssueReportVersions versions
});


@override $IssueReportVersionsCopyWith<$Res> get versions;

}
/// @nodoc
class __$SesoriInboxIssueReportCopyWithImpl<$Res>
    implements _$SesoriInboxIssueReportCopyWith<$Res> {
  __$SesoriInboxIssueReportCopyWithImpl(this._self, this._then);

  final _SesoriInboxIssueReport _self;
  final $Res Function(_SesoriInboxIssueReport) _then;

/// Create a copy of SesoriInboxIssueReport
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? excerpt = freezed,Object? versions = null,}) {
  return _then(_SesoriInboxIssueReport(
excerpt: freezed == excerpt ? _self.excerpt : excerpt // ignore: cast_nullable_to_non_nullable
as String?,versions: null == versions ? _self.versions : versions // ignore: cast_nullable_to_non_nullable
as IssueReportVersions,
  ));
}

/// Create a copy of SesoriInboxIssueReport
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$IssueReportVersionsCopyWith<$Res> get versions {
  
  return $IssueReportVersionsCopyWith<$Res>(_self.versions, (value) {
    return _then(_self.copyWith(versions: value));
  });
}
}


/// @nodoc
mixin _$IssueReportVersions {

 String get bridgeVersion;/// The plugin id of the agent's harness, such as `claude`. A string, not
/// a `Harness`, so a newer bridge's harness reaches an older app intact.
 String get harness;/// Null when the harness did not report its version.
 String? get harnessVersion;/// The bridge computer's operating system and version.
 String get os;
/// Create a copy of IssueReportVersions
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IssueReportVersionsCopyWith<IssueReportVersions> get copyWith => _$IssueReportVersionsCopyWithImpl<IssueReportVersions>(this as IssueReportVersions, _$identity);

  /// Serializes this IssueReportVersions to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as IssueReportVersions;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is IssueReportVersions&&(identical(other.bridgeVersion, _this.bridgeVersion) || other.bridgeVersion == _this.bridgeVersion)&&(identical(other.harness, _this.harness) || other.harness == _this.harness)&&(identical(other.harnessVersion, _this.harnessVersion) || other.harnessVersion == _this.harnessVersion)&&(identical(other.os, _this.os) || other.os == _this.os));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as IssueReportVersions;
  return Object.hash(runtimeType,_this.bridgeVersion,_this.harness,_this.harnessVersion,_this.os);
}

@override
String toString() {
  final _this = this as IssueReportVersions;
  return 'IssueReportVersions(bridgeVersion: ${_this.bridgeVersion}, harness: ${_this.harness}, harnessVersion: ${_this.harnessVersion}, os: ${_this.os})';
}


}

/// @nodoc
abstract mixin class $IssueReportVersionsCopyWith<$Res>  {
  factory $IssueReportVersionsCopyWith(IssueReportVersions value, $Res Function(IssueReportVersions) _then) = _$IssueReportVersionsCopyWithImpl;
@useResult
$Res call({
 String bridgeVersion, String harness, String? harnessVersion, String os
});




}
/// @nodoc
class _$IssueReportVersionsCopyWithImpl<$Res>
    implements $IssueReportVersionsCopyWith<$Res> {
  _$IssueReportVersionsCopyWithImpl(this._self, this._then);

  final IssueReportVersions _self;
  final $Res Function(IssueReportVersions) _then;

/// Create a copy of IssueReportVersions
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bridgeVersion = null,Object? harness = null,Object? harnessVersion = freezed,Object? os = null,}) {
  return _then(IssueReportVersions(
bridgeVersion: null == bridgeVersion ? _self.bridgeVersion : bridgeVersion // ignore: cast_nullable_to_non_nullable
as String,harness: null == harness ? _self.harness : harness // ignore: cast_nullable_to_non_nullable
as String,harnessVersion: freezed == harnessVersion ? _self.harnessVersion : harnessVersion // ignore: cast_nullable_to_non_nullable
as String?,os: null == os ? _self.os : os // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _IssueReportVersions implements IssueReportVersions {
  const _IssueReportVersions({required this.bridgeVersion, required this.harness, required this.harnessVersion, required this.os});
  factory _IssueReportVersions.fromJson(Map<String, dynamic> json) => _$IssueReportVersionsFromJson(json);

@override final  String bridgeVersion;
/// The plugin id of the agent's harness, such as `claude`. A string, not
/// a `Harness`, so a newer bridge's harness reaches an older app intact.
@override final  String harness;
/// Null when the harness did not report its version.
@override final  String? harnessVersion;
/// The bridge computer's operating system and version.
@override final  String os;

/// Create a copy of IssueReportVersions
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$IssueReportVersionsCopyWith<_IssueReportVersions> get copyWith => __$IssueReportVersionsCopyWithImpl<_IssueReportVersions>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IssueReportVersionsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _IssueReportVersions&&(identical(other.bridgeVersion, bridgeVersion) || other.bridgeVersion == bridgeVersion)&&(identical(other.harness, harness) || other.harness == harness)&&(identical(other.harnessVersion, harnessVersion) || other.harnessVersion == harnessVersion)&&(identical(other.os, os) || other.os == os));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,bridgeVersion,harness,harnessVersion,os);
}

@override
String toString() {
    return 'IssueReportVersions(bridgeVersion: $bridgeVersion, harness: $harness, harnessVersion: $harnessVersion, os: $os)';
}


}

/// @nodoc
abstract mixin class _$IssueReportVersionsCopyWith<$Res> implements $IssueReportVersionsCopyWith<$Res> {
  factory _$IssueReportVersionsCopyWith(_IssueReportVersions value, $Res Function(_IssueReportVersions) _then) = __$IssueReportVersionsCopyWithImpl;
@override @useResult
$Res call({
 String bridgeVersion, String harness, String? harnessVersion, String os
});




}
/// @nodoc
class __$IssueReportVersionsCopyWithImpl<$Res>
    implements _$IssueReportVersionsCopyWith<$Res> {
  __$IssueReportVersionsCopyWithImpl(this._self, this._then);

  final _IssueReportVersions _self;
  final $Res Function(_IssueReportVersions) _then;

/// Create a copy of IssueReportVersions
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bridgeVersion = null,Object? harness = null,Object? harnessVersion = freezed,Object? os = null,}) {
  return _then(_IssueReportVersions(
bridgeVersion: null == bridgeVersion ? _self.bridgeVersion : bridgeVersion // ignore: cast_nullable_to_non_nullable
as String,harness: null == harness ? _self.harness : harness // ignore: cast_nullable_to_non_nullable
as String,harnessVersion: freezed == harnessVersion ? _self.harnessVersion : harnessVersion // ignore: cast_nullable_to_non_nullable
as String?,os: null == os ? _self.os : os // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SesoriInboxTodoNotification {

@JsonKey(unknownEnumValue: SesoriNotificationKind.unknown) SesoriNotificationKind get kind;/// Why the sender notified the user: for [SesoriNotificationKind.requested],
/// what the user asked to be told about.
 String get reason;
/// Create a copy of SesoriInboxTodoNotification
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxTodoNotificationCopyWith<SesoriInboxTodoNotification> get copyWith => _$SesoriInboxTodoNotificationCopyWithImpl<SesoriInboxTodoNotification>(this as SesoriInboxTodoNotification, _$identity);

  /// Serializes this SesoriInboxTodoNotification to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriInboxTodoNotification;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoNotification&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.reason, _this.reason) || other.reason == _this.reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInboxTodoNotification;
  return Object.hash(runtimeType,_this.kind,_this.reason);
}

@override
String toString() {
  final _this = this as SesoriInboxTodoNotification;
  return 'SesoriInboxTodoNotification(kind: ${_this.kind}, reason: ${_this.reason})';
}


}

/// @nodoc
abstract mixin class $SesoriInboxTodoNotificationCopyWith<$Res>  {
  factory $SesoriInboxTodoNotificationCopyWith(SesoriInboxTodoNotification value, $Res Function(SesoriInboxTodoNotification) _then) = _$SesoriInboxTodoNotificationCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriNotificationKind.unknown) SesoriNotificationKind kind, String reason
});




}
/// @nodoc
class _$SesoriInboxTodoNotificationCopyWithImpl<$Res>
    implements $SesoriInboxTodoNotificationCopyWith<$Res> {
  _$SesoriInboxTodoNotificationCopyWithImpl(this._self, this._then);

  final SesoriInboxTodoNotification _self;
  final $Res Function(SesoriInboxTodoNotification) _then;

/// Create a copy of SesoriInboxTodoNotification
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? reason = null,}) {
  return _then(SesoriInboxTodoNotification(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SesoriNotificationKind,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriInboxTodoNotification implements SesoriInboxTodoNotification {
  const _SesoriInboxTodoNotification({@JsonKey(unknownEnumValue: SesoriNotificationKind.unknown) required this.kind, required this.reason});
  factory _SesoriInboxTodoNotification.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoNotificationFromJson(json);

@override@JsonKey(unknownEnumValue: SesoriNotificationKind.unknown) final  SesoriNotificationKind kind;
/// Why the sender notified the user: for [SesoriNotificationKind.requested],
/// what the user asked to be told about.
@override final  String reason;

/// Create a copy of SesoriInboxTodoNotification
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriInboxTodoNotificationCopyWith<_SesoriInboxTodoNotification> get copyWith => __$SesoriInboxTodoNotificationCopyWithImpl<_SesoriInboxTodoNotification>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoNotificationToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInboxTodoNotification&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,reason);
}

@override
String toString() {
    return 'SesoriInboxTodoNotification(kind: $kind, reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$SesoriInboxTodoNotificationCopyWith<$Res> implements $SesoriInboxTodoNotificationCopyWith<$Res> {
  factory _$SesoriInboxTodoNotificationCopyWith(_SesoriInboxTodoNotification value, $Res Function(_SesoriInboxTodoNotification) _then) = __$SesoriInboxTodoNotificationCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriNotificationKind.unknown) SesoriNotificationKind kind, String reason
});




}
/// @nodoc
class __$SesoriInboxTodoNotificationCopyWithImpl<$Res>
    implements _$SesoriInboxTodoNotificationCopyWith<$Res> {
  __$SesoriInboxTodoNotificationCopyWithImpl(this._self, this._then);

  final _SesoriInboxTodoNotification _self;
  final $Res Function(_SesoriInboxTodoNotification) _then;

/// Create a copy of SesoriInboxTodoNotification
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? reason = null,}) {
  return _then(_SesoriInboxTodoNotification(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SesoriNotificationKind,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

SesoriInboxApproval _$SesoriInboxApprovalFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'secretRun':
          return SesoriApprovalSecretRun.fromJson(
            json
          );
                case 'replyTokenCommand':
          return SesoriApprovalReplyTokenCommand.fromJson(
            json
          );
                case 'secretSave':
          return SesoriApprovalSecretSave.fromJson(
            json
          );
                case 'mcpServerSetup':
          return SesoriApprovalMcpServerSetup.fromJson(
            json
          );
        
          default:
            return SesoriApprovalUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriInboxApproval {



  /// Serializes this SesoriInboxApproval to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxApproval);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxApproval()';
}


}

/// @nodoc
class $SesoriInboxApprovalCopyWith<$Res>  {
$SesoriInboxApprovalCopyWith(SesoriInboxApproval _, $Res Function(SesoriInboxApproval) __);
}



/// @nodoc
@JsonSerializable()

class SesoriApprovalUnknown implements SesoriInboxApproval {
  const SesoriApprovalUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriApprovalUnknown.fromJson(Map<String, dynamic> json) => _$SesoriApprovalUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriApprovalUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriApprovalUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxApproval.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriApprovalSecretRun implements SesoriInboxApproval {
  const SesoriApprovalSecretRun({required this.command, required this.folder, required this.secretId, required this.secretTitle, @JsonKey(unknownEnumValue: PageSecretForm.unknown) required this.form, @JsonKey(unknownEnumValue: PageSecretRetention.unknown) required this.retention, required this.sessionId, required this.sessionTitle, required this.reason, required this.timeOffer,  String? $type}): $type = $type ?? 'secretRun';
  factory SesoriApprovalSecretRun.fromJson(Map<String, dynamic> json) => _$SesoriApprovalSecretRunFromJson(json);

 final  String command;
/// The absolute folder it runs in.
 final  String folder;
 final  String secretId;
 final  String secretTitle;
@JsonKey(unknownEnumValue: PageSecretForm.unknown) final  PageSecretForm form;
@JsonKey(unknownEnumValue: PageSecretRetention.unknown) final  PageSecretRetention retention;
/// The asking session, and its title; null when it has none.
 final  String sessionId;
 final  String? sessionTitle;
/// Why the agent asks, in one short sentence of its own; null when it gave
/// none.
 final  String? reason;
/// What the user may allow for a time; null from a bridge that can't.
 final  SesoriSecretTimeOffer? timeOffer;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriApprovalSecretRunCopyWith<SesoriApprovalSecretRun> get copyWith => _$SesoriApprovalSecretRunCopyWithImpl<SesoriApprovalSecretRun>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriApprovalSecretRunToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriApprovalSecretRun&&(identical(other.command, command) || other.command == command)&&(identical(other.folder, folder) || other.folder == folder)&&(identical(other.secretId, secretId) || other.secretId == secretId)&&(identical(other.secretTitle, secretTitle) || other.secretTitle == secretTitle)&&(identical(other.form, form) || other.form == form)&&(identical(other.retention, retention) || other.retention == retention)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.sessionTitle, sessionTitle) || other.sessionTitle == sessionTitle)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.timeOffer, timeOffer) || other.timeOffer == timeOffer));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,command,folder,secretId,secretTitle,form,retention,sessionId,sessionTitle,reason,timeOffer);
}

@override
String toString() {
    return 'SesoriInboxApproval.secretRun(command: $command, folder: $folder, secretId: $secretId, secretTitle: $secretTitle, form: $form, retention: $retention, sessionId: $sessionId, sessionTitle: $sessionTitle, reason: $reason, timeOffer: $timeOffer)';
}


}

/// @nodoc
abstract mixin class $SesoriApprovalSecretRunCopyWith<$Res> implements $SesoriInboxApprovalCopyWith<$Res> {
  factory $SesoriApprovalSecretRunCopyWith(SesoriApprovalSecretRun value, $Res Function(SesoriApprovalSecretRun) _then) = _$SesoriApprovalSecretRunCopyWithImpl;
@useResult
$Res call({
 String command, String folder, String secretId, String secretTitle,@JsonKey(unknownEnumValue: PageSecretForm.unknown) PageSecretForm form,@JsonKey(unknownEnumValue: PageSecretRetention.unknown) PageSecretRetention retention, String sessionId, String? sessionTitle, String? reason, SesoriSecretTimeOffer? timeOffer
});


$SesoriSecretTimeOfferCopyWith<$Res>? get timeOffer;

}
/// @nodoc
class _$SesoriApprovalSecretRunCopyWithImpl<$Res>
    implements $SesoriApprovalSecretRunCopyWith<$Res> {
  _$SesoriApprovalSecretRunCopyWithImpl(this._self, this._then);

  final SesoriApprovalSecretRun _self;
  final $Res Function(SesoriApprovalSecretRun) _then;

/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? command = null,Object? folder = null,Object? secretId = null,Object? secretTitle = null,Object? form = null,Object? retention = null,Object? sessionId = null,Object? sessionTitle = freezed,Object? reason = freezed,Object? timeOffer = freezed,}) {
  return _then(SesoriApprovalSecretRun(
command: null == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String,folder: null == folder ? _self.folder : folder // ignore: cast_nullable_to_non_nullable
as String,secretId: null == secretId ? _self.secretId : secretId // ignore: cast_nullable_to_non_nullable
as String,secretTitle: null == secretTitle ? _self.secretTitle : secretTitle // ignore: cast_nullable_to_non_nullable
as String,form: null == form ? _self.form : form // ignore: cast_nullable_to_non_nullable
as PageSecretForm,retention: null == retention ? _self.retention : retention // ignore: cast_nullable_to_non_nullable
as PageSecretRetention,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sessionTitle: freezed == sessionTitle ? _self.sessionTitle : sessionTitle // ignore: cast_nullable_to_non_nullable
as String?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,timeOffer: freezed == timeOffer ? _self.timeOffer : timeOffer // ignore: cast_nullable_to_non_nullable
as SesoriSecretTimeOffer?,
  ));
}

/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriSecretTimeOfferCopyWith<$Res>? get timeOffer {
    if (_self.timeOffer == null) {
    return null;
  }

  return $SesoriSecretTimeOfferCopyWith<$Res>(_self.timeOffer!, (value) {
    return _then(_self.copyWith(timeOffer: value));
  });
}
}

/// @nodoc
@JsonSerializable()

class SesoriApprovalReplyTokenCommand implements SesoriInboxApproval {
  const SesoriApprovalReplyTokenCommand({required this.command, required this.sessionId, required this.sessionTitle,  String? $type}): $type = $type ?? 'replyTokenCommand';
  factory SesoriApprovalReplyTokenCommand.fromJson(Map<String, dynamic> json) => _$SesoriApprovalReplyTokenCommandFromJson(json);

/// The command as the user reads it: its arguments shell-quoted, with
/// hidden characters escaped.
 final  String command;
/// The asking session, and its title; null when it has none.
 final  String sessionId;
 final  String? sessionTitle;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriApprovalReplyTokenCommandCopyWith<SesoriApprovalReplyTokenCommand> get copyWith => _$SesoriApprovalReplyTokenCommandCopyWithImpl<SesoriApprovalReplyTokenCommand>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriApprovalReplyTokenCommandToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriApprovalReplyTokenCommand&&(identical(other.command, command) || other.command == command)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.sessionTitle, sessionTitle) || other.sessionTitle == sessionTitle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,command,sessionId,sessionTitle);
}

@override
String toString() {
    return 'SesoriInboxApproval.replyTokenCommand(command: $command, sessionId: $sessionId, sessionTitle: $sessionTitle)';
}


}

/// @nodoc
abstract mixin class $SesoriApprovalReplyTokenCommandCopyWith<$Res> implements $SesoriInboxApprovalCopyWith<$Res> {
  factory $SesoriApprovalReplyTokenCommandCopyWith(SesoriApprovalReplyTokenCommand value, $Res Function(SesoriApprovalReplyTokenCommand) _then) = _$SesoriApprovalReplyTokenCommandCopyWithImpl;
@useResult
$Res call({
 String command, String sessionId, String? sessionTitle
});




}
/// @nodoc
class _$SesoriApprovalReplyTokenCommandCopyWithImpl<$Res>
    implements $SesoriApprovalReplyTokenCommandCopyWith<$Res> {
  _$SesoriApprovalReplyTokenCommandCopyWithImpl(this._self, this._then);

  final SesoriApprovalReplyTokenCommand _self;
  final $Res Function(SesoriApprovalReplyTokenCommand) _then;

/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? command = null,Object? sessionId = null,Object? sessionTitle = freezed,}) {
  return _then(SesoriApprovalReplyTokenCommand(
command: null == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sessionTitle: freezed == sessionTitle ? _self.sessionTitle : sessionTitle // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriApprovalSecretSave implements SesoriInboxApproval {
  const SesoriApprovalSecretSave({required this.command, required this.folder, required this.secretTitle, @JsonKey(unknownEnumValue: PageSecretRetention.unknown) required this.retention, required this.sessionId, required this.sessionTitle,  String? $type}): $type = $type ?? 'secretSave';
  factory SesoriApprovalSecretSave.fromJson(Map<String, dynamic> json) => _$SesoriApprovalSecretSaveFromJson(json);

 final  String command;
/// The absolute folder it runs in.
 final  String folder;
 final  String secretTitle;
@JsonKey(unknownEnumValue: PageSecretRetention.unknown) final  PageSecretRetention retention;
/// The asking session, and its title; null when it has none.
 final  String sessionId;
 final  String? sessionTitle;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriApprovalSecretSaveCopyWith<SesoriApprovalSecretSave> get copyWith => _$SesoriApprovalSecretSaveCopyWithImpl<SesoriApprovalSecretSave>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriApprovalSecretSaveToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriApprovalSecretSave&&(identical(other.command, command) || other.command == command)&&(identical(other.folder, folder) || other.folder == folder)&&(identical(other.secretTitle, secretTitle) || other.secretTitle == secretTitle)&&(identical(other.retention, retention) || other.retention == retention)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.sessionTitle, sessionTitle) || other.sessionTitle == sessionTitle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,command,folder,secretTitle,retention,sessionId,sessionTitle);
}

@override
String toString() {
    return 'SesoriInboxApproval.secretSave(command: $command, folder: $folder, secretTitle: $secretTitle, retention: $retention, sessionId: $sessionId, sessionTitle: $sessionTitle)';
}


}

/// @nodoc
abstract mixin class $SesoriApprovalSecretSaveCopyWith<$Res> implements $SesoriInboxApprovalCopyWith<$Res> {
  factory $SesoriApprovalSecretSaveCopyWith(SesoriApprovalSecretSave value, $Res Function(SesoriApprovalSecretSave) _then) = _$SesoriApprovalSecretSaveCopyWithImpl;
@useResult
$Res call({
 String command, String folder, String secretTitle,@JsonKey(unknownEnumValue: PageSecretRetention.unknown) PageSecretRetention retention, String sessionId, String? sessionTitle
});




}
/// @nodoc
class _$SesoriApprovalSecretSaveCopyWithImpl<$Res>
    implements $SesoriApprovalSecretSaveCopyWith<$Res> {
  _$SesoriApprovalSecretSaveCopyWithImpl(this._self, this._then);

  final SesoriApprovalSecretSave _self;
  final $Res Function(SesoriApprovalSecretSave) _then;

/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? command = null,Object? folder = null,Object? secretTitle = null,Object? retention = null,Object? sessionId = null,Object? sessionTitle = freezed,}) {
  return _then(SesoriApprovalSecretSave(
command: null == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String,folder: null == folder ? _self.folder : folder // ignore: cast_nullable_to_non_nullable
as String,secretTitle: null == secretTitle ? _self.secretTitle : secretTitle // ignore: cast_nullable_to_non_nullable
as String,retention: null == retention ? _self.retention : retention // ignore: cast_nullable_to_non_nullable
as PageSecretRetention,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sessionTitle: freezed == sessionTitle ? _self.sessionTitle : sessionTitle // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriApprovalMcpServerSetup implements SesoriInboxApproval {
  const SesoriApprovalMcpServerSetup({required this.serverName, required this.connection, required this.replaces, required this.access, required this.purpose, required this.why,  String? $type}): $type = $type ?? 'mcpServerSetup';
  factory SesoriApprovalMcpServerSetup.fromJson(Map<String, dynamic> json) => _$SesoriApprovalMcpServerSetupFromJson(json);

 final  String serverName;
 final  McpServerSetupConnection connection;
/// The added server it changes; null for a new one. When both this and
/// [connection] sign in with a key, the user has to enter it again.
 final  McpServerSetupReplaced? replaces;
 final  McpServerSetupAccess access;
/// Sesori's line on what the server is for; null when it has none.
 final  String? purpose;
/// Why Sesori asks, in its own words.
 final  String why;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriApprovalMcpServerSetupCopyWith<SesoriApprovalMcpServerSetup> get copyWith => _$SesoriApprovalMcpServerSetupCopyWithImpl<SesoriApprovalMcpServerSetup>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriApprovalMcpServerSetupToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriApprovalMcpServerSetup&&(identical(other.serverName, serverName) || other.serverName == serverName)&&(identical(other.connection, connection) || other.connection == connection)&&(identical(other.replaces, replaces) || other.replaces == replaces)&&(identical(other.access, access) || other.access == access)&&(identical(other.purpose, purpose) || other.purpose == purpose)&&(identical(other.why, why) || other.why == why));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,serverName,connection,replaces,access,purpose,why);
}

@override
String toString() {
    return 'SesoriInboxApproval.mcpServerSetup(serverName: $serverName, connection: $connection, replaces: $replaces, access: $access, purpose: $purpose, why: $why)';
}


}

/// @nodoc
abstract mixin class $SesoriApprovalMcpServerSetupCopyWith<$Res> implements $SesoriInboxApprovalCopyWith<$Res> {
  factory $SesoriApprovalMcpServerSetupCopyWith(SesoriApprovalMcpServerSetup value, $Res Function(SesoriApprovalMcpServerSetup) _then) = _$SesoriApprovalMcpServerSetupCopyWithImpl;
@useResult
$Res call({
 String serverName, McpServerSetupConnection connection, McpServerSetupReplaced? replaces, McpServerSetupAccess access, String? purpose, String why
});


$McpServerSetupConnectionCopyWith<$Res> get connection;$McpServerSetupReplacedCopyWith<$Res>? get replaces;$McpServerSetupAccessCopyWith<$Res> get access;

}
/// @nodoc
class _$SesoriApprovalMcpServerSetupCopyWithImpl<$Res>
    implements $SesoriApprovalMcpServerSetupCopyWith<$Res> {
  _$SesoriApprovalMcpServerSetupCopyWithImpl(this._self, this._then);

  final SesoriApprovalMcpServerSetup _self;
  final $Res Function(SesoriApprovalMcpServerSetup) _then;

/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? serverName = null,Object? connection = null,Object? replaces = freezed,Object? access = null,Object? purpose = freezed,Object? why = null,}) {
  return _then(SesoriApprovalMcpServerSetup(
serverName: null == serverName ? _self.serverName : serverName // ignore: cast_nullable_to_non_nullable
as String,connection: null == connection ? _self.connection : connection // ignore: cast_nullable_to_non_nullable
as McpServerSetupConnection,replaces: freezed == replaces ? _self.replaces : replaces // ignore: cast_nullable_to_non_nullable
as McpServerSetupReplaced?,access: null == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as McpServerSetupAccess,purpose: freezed == purpose ? _self.purpose : purpose // ignore: cast_nullable_to_non_nullable
as String?,why: null == why ? _self.why : why // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$McpServerSetupConnectionCopyWith<$Res> get connection {
  
  return $McpServerSetupConnectionCopyWith<$Res>(_self.connection, (value) {
    return _then(_self.copyWith(connection: value));
  });
}/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$McpServerSetupReplacedCopyWith<$Res>? get replaces {
    if (_self.replaces == null) {
    return null;
  }

  return $McpServerSetupReplacedCopyWith<$Res>(_self.replaces!, (value) {
    return _then(_self.copyWith(replaces: value));
  });
}/// Create a copy of SesoriInboxApproval
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$McpServerSetupAccessCopyWith<$Res> get access {
  
  return $McpServerSetupAccessCopyWith<$Res>(_self.access, (value) {
    return _then(_self.copyWith(access: value));
  });
}
}

McpServerSetupConnection _$McpServerSetupConnectionFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'web':
          return McpServerSetupWeb.fromJson(
            json
          );
        
          default:
            return McpServerSetupConnectionUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$McpServerSetupConnection {



  /// Serializes this McpServerSetupConnection to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerSetupConnection);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'McpServerSetupConnection()';
}


}

/// @nodoc
class $McpServerSetupConnectionCopyWith<$Res>  {
$McpServerSetupConnectionCopyWith(McpServerSetupConnection _, $Res Function(McpServerSetupConnection) __);
}



/// @nodoc
@JsonSerializable()

class McpServerSetupConnectionUnknown implements McpServerSetupConnection {
  const McpServerSetupConnectionUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory McpServerSetupConnectionUnknown.fromJson(Map<String, dynamic> json) => _$McpServerSetupConnectionUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$McpServerSetupConnectionUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerSetupConnectionUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'McpServerSetupConnection.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class McpServerSetupWeb implements McpServerSetupConnection {
  const McpServerSetupWeb({required this.address, @JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) required this.signIn,  String? $type}): $type = $type ?? 'web';
  factory McpServerSetupWeb.fromJson(Map<String, dynamic> json) => _$McpServerSetupWebFromJson(json);

/// The exact address.
 final  String address;
/// The app can't answer the request for [AddedMcpServerSignIn.unknown].
@JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) final  AddedMcpServerSignIn signIn;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of McpServerSetupConnection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$McpServerSetupWebCopyWith<McpServerSetupWeb> get copyWith => _$McpServerSetupWebCopyWithImpl<McpServerSetupWeb>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$McpServerSetupWebToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerSetupWeb&&(identical(other.address, address) || other.address == address)&&(identical(other.signIn, signIn) || other.signIn == signIn));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,address,signIn);
}

@override
String toString() {
    return 'McpServerSetupConnection.web(address: $address, signIn: $signIn)';
}


}

/// @nodoc
abstract mixin class $McpServerSetupWebCopyWith<$Res> implements $McpServerSetupConnectionCopyWith<$Res> {
  factory $McpServerSetupWebCopyWith(McpServerSetupWeb value, $Res Function(McpServerSetupWeb) _then) = _$McpServerSetupWebCopyWithImpl;
@useResult
$Res call({
 String address,@JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) AddedMcpServerSignIn signIn
});




}
/// @nodoc
class _$McpServerSetupWebCopyWithImpl<$Res>
    implements $McpServerSetupWebCopyWith<$Res> {
  _$McpServerSetupWebCopyWithImpl(this._self, this._then);

  final McpServerSetupWeb _self;
  final $Res Function(McpServerSetupWeb) _then;

/// Create a copy of McpServerSetupConnection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? address = null,Object? signIn = null,}) {
  return _then(McpServerSetupWeb(
address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,signIn: null == signIn ? _self.signIn : signIn // ignore: cast_nullable_to_non_nullable
as AddedMcpServerSignIn,
  ));
}


}


/// @nodoc
mixin _$McpServerSetupReplaced {

 String get serverId; McpServerSetupConnection get connection;
/// Create a copy of McpServerSetupReplaced
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$McpServerSetupReplacedCopyWith<McpServerSetupReplaced> get copyWith => _$McpServerSetupReplacedCopyWithImpl<McpServerSetupReplaced>(this as McpServerSetupReplaced, _$identity);

  /// Serializes this McpServerSetupReplaced to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as McpServerSetupReplaced;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerSetupReplaced&&(identical(other.serverId, _this.serverId) || other.serverId == _this.serverId)&&(identical(other.connection, _this.connection) || other.connection == _this.connection));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as McpServerSetupReplaced;
  return Object.hash(runtimeType,_this.serverId,_this.connection);
}

@override
String toString() {
  final _this = this as McpServerSetupReplaced;
  return 'McpServerSetupReplaced(serverId: ${_this.serverId}, connection: ${_this.connection})';
}


}

/// @nodoc
abstract mixin class $McpServerSetupReplacedCopyWith<$Res>  {
  factory $McpServerSetupReplacedCopyWith(McpServerSetupReplaced value, $Res Function(McpServerSetupReplaced) _then) = _$McpServerSetupReplacedCopyWithImpl;
@useResult
$Res call({
 String serverId, McpServerSetupConnection connection
});


$McpServerSetupConnectionCopyWith<$Res> get connection;

}
/// @nodoc
class _$McpServerSetupReplacedCopyWithImpl<$Res>
    implements $McpServerSetupReplacedCopyWith<$Res> {
  _$McpServerSetupReplacedCopyWithImpl(this._self, this._then);

  final McpServerSetupReplaced _self;
  final $Res Function(McpServerSetupReplaced) _then;

/// Create a copy of McpServerSetupReplaced
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? serverId = null,Object? connection = null,}) {
  return _then(McpServerSetupReplaced(
serverId: null == serverId ? _self.serverId : serverId // ignore: cast_nullable_to_non_nullable
as String,connection: null == connection ? _self.connection : connection // ignore: cast_nullable_to_non_nullable
as McpServerSetupConnection,
  ));
}
/// Create a copy of McpServerSetupReplaced
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$McpServerSetupConnectionCopyWith<$Res> get connection {
  
  return $McpServerSetupConnectionCopyWith<$Res>(_self.connection, (value) {
    return _then(_self.copyWith(connection: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _McpServerSetupReplaced implements McpServerSetupReplaced {
  const _McpServerSetupReplaced({required this.serverId, required this.connection});
  factory _McpServerSetupReplaced.fromJson(Map<String, dynamic> json) => _$McpServerSetupReplacedFromJson(json);

@override final  String serverId;
@override final  McpServerSetupConnection connection;

/// Create a copy of McpServerSetupReplaced
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$McpServerSetupReplacedCopyWith<_McpServerSetupReplaced> get copyWith => __$McpServerSetupReplacedCopyWithImpl<_McpServerSetupReplaced>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$McpServerSetupReplacedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _McpServerSetupReplaced&&(identical(other.serverId, serverId) || other.serverId == serverId)&&(identical(other.connection, connection) || other.connection == connection));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,serverId,connection);
}

@override
String toString() {
    return 'McpServerSetupReplaced(serverId: $serverId, connection: $connection)';
}


}

/// @nodoc
abstract mixin class _$McpServerSetupReplacedCopyWith<$Res> implements $McpServerSetupReplacedCopyWith<$Res> {
  factory _$McpServerSetupReplacedCopyWith(_McpServerSetupReplaced value, $Res Function(_McpServerSetupReplaced) _then) = __$McpServerSetupReplacedCopyWithImpl;
@override @useResult
$Res call({
 String serverId, McpServerSetupConnection connection
});


@override $McpServerSetupConnectionCopyWith<$Res> get connection;

}
/// @nodoc
class __$McpServerSetupReplacedCopyWithImpl<$Res>
    implements _$McpServerSetupReplacedCopyWith<$Res> {
  __$McpServerSetupReplacedCopyWithImpl(this._self, this._then);

  final _McpServerSetupReplaced _self;
  final $Res Function(_McpServerSetupReplaced) _then;

/// Create a copy of McpServerSetupReplaced
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? serverId = null,Object? connection = null,}) {
  return _then(_McpServerSetupReplaced(
serverId: null == serverId ? _self.serverId : serverId // ignore: cast_nullable_to_non_nullable
as String,connection: null == connection ? _self.connection : connection // ignore: cast_nullable_to_non_nullable
as McpServerSetupConnection,
  ));
}

/// Create a copy of McpServerSetupReplaced
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$McpServerSetupConnectionCopyWith<$Res> get connection {
  
  return $McpServerSetupConnectionCopyWith<$Res>(_self.connection, (value) {
    return _then(_self.copyWith(connection: value));
  });
}
}

McpServerSetupAccess _$McpServerSetupAccessFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'allAgents':
          return McpServerSetupAllAgents.fromJson(
            json
          );
                case 'chosenAgents':
          return McpServerSetupChosenAgents.fromJson(
            json
          );
        
          default:
            return McpServerSetupAccessUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$McpServerSetupAccess {



  /// Serializes this McpServerSetupAccess to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerSetupAccess);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'McpServerSetupAccess()';
}


}

/// @nodoc
class $McpServerSetupAccessCopyWith<$Res>  {
$McpServerSetupAccessCopyWith(McpServerSetupAccess _, $Res Function(McpServerSetupAccess) __);
}



/// @nodoc
@JsonSerializable()

class McpServerSetupAccessUnknown implements McpServerSetupAccess {
  const McpServerSetupAccessUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory McpServerSetupAccessUnknown.fromJson(Map<String, dynamic> json) => _$McpServerSetupAccessUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$McpServerSetupAccessUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerSetupAccessUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'McpServerSetupAccess.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class McpServerSetupAllAgents implements McpServerSetupAccess {
  const McpServerSetupAllAgents({ String? $type}): $type = $type ?? 'allAgents';
  factory McpServerSetupAllAgents.fromJson(Map<String, dynamic> json) => _$McpServerSetupAllAgentsFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$McpServerSetupAllAgentsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerSetupAllAgents);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'McpServerSetupAccess.allAgents()';
}


}




/// @nodoc
@JsonSerializable()

class McpServerSetupChosenAgents implements McpServerSetupAccess {
  const McpServerSetupChosenAgents({required  List<McpServerSetupAgent> agents,  String? $type}): _agents = agents,$type = $type ?? 'chosenAgents';
  factory McpServerSetupChosenAgents.fromJson(Map<String, dynamic> json) => _$McpServerSetupChosenAgentsFromJson(json);

 final  List<McpServerSetupAgent> _agents;
 List<McpServerSetupAgent> get agents {
  if (_agents is EqualUnmodifiableListView) return _agents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agents);
}


@JsonKey(name: 'type')
final String $type;


/// Create a copy of McpServerSetupAccess
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$McpServerSetupChosenAgentsCopyWith<McpServerSetupChosenAgents> get copyWith => _$McpServerSetupChosenAgentsCopyWithImpl<McpServerSetupChosenAgents>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$McpServerSetupChosenAgentsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerSetupChosenAgents&&const DeepCollectionEquality().equals(other.agents, _agents));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_agents));
}

@override
String toString() {
    return 'McpServerSetupAccess.chosenAgents(agents: $agents)';
}


}

/// @nodoc
abstract mixin class $McpServerSetupChosenAgentsCopyWith<$Res> implements $McpServerSetupAccessCopyWith<$Res> {
  factory $McpServerSetupChosenAgentsCopyWith(McpServerSetupChosenAgents value, $Res Function(McpServerSetupChosenAgents) _then) = _$McpServerSetupChosenAgentsCopyWithImpl;
@useResult
$Res call({
 List<McpServerSetupAgent> agents
});




}
/// @nodoc
class _$McpServerSetupChosenAgentsCopyWithImpl<$Res>
    implements $McpServerSetupChosenAgentsCopyWith<$Res> {
  _$McpServerSetupChosenAgentsCopyWithImpl(this._self, this._then);

  final McpServerSetupChosenAgents _self;
  final $Res Function(McpServerSetupChosenAgents) _then;

/// Create a copy of McpServerSetupAccess
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agents = null,}) {
  return _then(McpServerSetupChosenAgents(
agents: null == agents ? _self._agents : agents // ignore: cast_nullable_to_non_nullable
as List<McpServerSetupAgent>,
  ));
}


}


/// @nodoc
mixin _$McpServerSetupAgent {

 String get id; String get name;
/// Create a copy of McpServerSetupAgent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$McpServerSetupAgentCopyWith<McpServerSetupAgent> get copyWith => _$McpServerSetupAgentCopyWithImpl<McpServerSetupAgent>(this as McpServerSetupAgent, _$identity);

  /// Serializes this McpServerSetupAgent to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as McpServerSetupAgent;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is McpServerSetupAgent&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as McpServerSetupAgent;
  return Object.hash(runtimeType,_this.id,_this.name);
}

@override
String toString() {
  final _this = this as McpServerSetupAgent;
  return 'McpServerSetupAgent(id: ${_this.id}, name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $McpServerSetupAgentCopyWith<$Res>  {
  factory $McpServerSetupAgentCopyWith(McpServerSetupAgent value, $Res Function(McpServerSetupAgent) _then) = _$McpServerSetupAgentCopyWithImpl;
@useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class _$McpServerSetupAgentCopyWithImpl<$Res>
    implements $McpServerSetupAgentCopyWith<$Res> {
  _$McpServerSetupAgentCopyWithImpl(this._self, this._then);

  final McpServerSetupAgent _self;
  final $Res Function(McpServerSetupAgent) _then;

/// Create a copy of McpServerSetupAgent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,}) {
  return _then(McpServerSetupAgent(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _McpServerSetupAgent implements McpServerSetupAgent {
  const _McpServerSetupAgent({required this.id, required this.name});
  factory _McpServerSetupAgent.fromJson(Map<String, dynamic> json) => _$McpServerSetupAgentFromJson(json);

@override final  String id;
@override final  String name;

/// Create a copy of McpServerSetupAgent
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$McpServerSetupAgentCopyWith<_McpServerSetupAgent> get copyWith => __$McpServerSetupAgentCopyWithImpl<_McpServerSetupAgent>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$McpServerSetupAgentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _McpServerSetupAgent&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name);
}

@override
String toString() {
    return 'McpServerSetupAgent(id: $id, name: $name)';
}


}

/// @nodoc
abstract mixin class _$McpServerSetupAgentCopyWith<$Res> implements $McpServerSetupAgentCopyWith<$Res> {
  factory _$McpServerSetupAgentCopyWith(_McpServerSetupAgent value, $Res Function(_McpServerSetupAgent) _then) = __$McpServerSetupAgentCopyWithImpl;
@override @useResult
$Res call({
 String id, String name
});




}
/// @nodoc
class __$McpServerSetupAgentCopyWithImpl<$Res>
    implements _$McpServerSetupAgentCopyWith<$Res> {
  __$McpServerSetupAgentCopyWithImpl(this._self, this._then);

  final _McpServerSetupAgent _self;
  final $Res Function(_McpServerSetupAgent) _then;

/// Create a copy of McpServerSetupAgent
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,}) {
  return _then(_McpServerSetupAgent(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SesoriSecretTimeOffer {

/// How long the agent asked for; null when it named no time.
 int? get askedMinutes;/// When the secret is deleted, which ends every time; null for one kept
/// until the user removes it.
 int? get secretExpiresAt;
/// Create a copy of SesoriSecretTimeOffer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSecretTimeOfferCopyWith<SesoriSecretTimeOffer> get copyWith => _$SesoriSecretTimeOfferCopyWithImpl<SesoriSecretTimeOffer>(this as SesoriSecretTimeOffer, _$identity);

  /// Serializes this SesoriSecretTimeOffer to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriSecretTimeOffer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSecretTimeOffer&&(identical(other.askedMinutes, _this.askedMinutes) || other.askedMinutes == _this.askedMinutes)&&(identical(other.secretExpiresAt, _this.secretExpiresAt) || other.secretExpiresAt == _this.secretExpiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriSecretTimeOffer;
  return Object.hash(runtimeType,_this.askedMinutes,_this.secretExpiresAt);
}

@override
String toString() {
  final _this = this as SesoriSecretTimeOffer;
  return 'SesoriSecretTimeOffer(askedMinutes: ${_this.askedMinutes}, secretExpiresAt: ${_this.secretExpiresAt})';
}


}

/// @nodoc
abstract mixin class $SesoriSecretTimeOfferCopyWith<$Res>  {
  factory $SesoriSecretTimeOfferCopyWith(SesoriSecretTimeOffer value, $Res Function(SesoriSecretTimeOffer) _then) = _$SesoriSecretTimeOfferCopyWithImpl;
@useResult
$Res call({
 int? askedMinutes, int? secretExpiresAt
});




}
/// @nodoc
class _$SesoriSecretTimeOfferCopyWithImpl<$Res>
    implements $SesoriSecretTimeOfferCopyWith<$Res> {
  _$SesoriSecretTimeOfferCopyWithImpl(this._self, this._then);

  final SesoriSecretTimeOffer _self;
  final $Res Function(SesoriSecretTimeOffer) _then;

/// Create a copy of SesoriSecretTimeOffer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? askedMinutes = freezed,Object? secretExpiresAt = freezed,}) {
  return _then(SesoriSecretTimeOffer(
askedMinutes: freezed == askedMinutes ? _self.askedMinutes : askedMinutes // ignore: cast_nullable_to_non_nullable
as int?,secretExpiresAt: freezed == secretExpiresAt ? _self.secretExpiresAt : secretExpiresAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriSecretTimeOffer implements SesoriSecretTimeOffer {
  const _SesoriSecretTimeOffer({required this.askedMinutes, required this.secretExpiresAt});
  factory _SesoriSecretTimeOffer.fromJson(Map<String, dynamic> json) => _$SesoriSecretTimeOfferFromJson(json);

/// How long the agent asked for; null when it named no time.
@override final  int? askedMinutes;
/// When the secret is deleted, which ends every time; null for one kept
/// until the user removes it.
@override final  int? secretExpiresAt;

/// Create a copy of SesoriSecretTimeOffer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriSecretTimeOfferCopyWith<_SesoriSecretTimeOffer> get copyWith => __$SesoriSecretTimeOfferCopyWithImpl<_SesoriSecretTimeOffer>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSecretTimeOfferToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriSecretTimeOffer&&(identical(other.askedMinutes, askedMinutes) || other.askedMinutes == askedMinutes)&&(identical(other.secretExpiresAt, secretExpiresAt) || other.secretExpiresAt == secretExpiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,askedMinutes,secretExpiresAt);
}

@override
String toString() {
    return 'SesoriSecretTimeOffer(askedMinutes: $askedMinutes, secretExpiresAt: $secretExpiresAt)';
}


}

/// @nodoc
abstract mixin class _$SesoriSecretTimeOfferCopyWith<$Res> implements $SesoriSecretTimeOfferCopyWith<$Res> {
  factory _$SesoriSecretTimeOfferCopyWith(_SesoriSecretTimeOffer value, $Res Function(_SesoriSecretTimeOffer) _then) = __$SesoriSecretTimeOfferCopyWithImpl;
@override @useResult
$Res call({
 int? askedMinutes, int? secretExpiresAt
});




}
/// @nodoc
class __$SesoriSecretTimeOfferCopyWithImpl<$Res>
    implements _$SesoriSecretTimeOfferCopyWith<$Res> {
  __$SesoriSecretTimeOfferCopyWithImpl(this._self, this._then);

  final _SesoriSecretTimeOffer _self;
  final $Res Function(_SesoriSecretTimeOffer) _then;

/// Create a copy of SesoriSecretTimeOffer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? askedMinutes = freezed,Object? secretExpiresAt = freezed,}) {
  return _then(_SesoriSecretTimeOffer(
askedMinutes: freezed == askedMinutes ? _self.askedMinutes : askedMinutes // ignore: cast_nullable_to_non_nullable
as int?,secretExpiresAt: freezed == secretExpiresAt ? _self.secretExpiresAt : secretExpiresAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$SesoriInboxTodoMcpSignIn {

 McpInventoryRequest get inventory; String get serverKey; String? get serverName;
/// Create a copy of SesoriInboxTodoMcpSignIn
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxTodoMcpSignInCopyWith<SesoriInboxTodoMcpSignIn> get copyWith => _$SesoriInboxTodoMcpSignInCopyWithImpl<SesoriInboxTodoMcpSignIn>(this as SesoriInboxTodoMcpSignIn, _$identity);

  /// Serializes this SesoriInboxTodoMcpSignIn to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriInboxTodoMcpSignIn;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoMcpSignIn&&(identical(other.inventory, _this.inventory) || other.inventory == _this.inventory)&&(identical(other.serverKey, _this.serverKey) || other.serverKey == _this.serverKey)&&(identical(other.serverName, _this.serverName) || other.serverName == _this.serverName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriInboxTodoMcpSignIn;
  return Object.hash(runtimeType,_this.inventory,_this.serverKey,_this.serverName);
}

@override
String toString() {
  final _this = this as SesoriInboxTodoMcpSignIn;
  return 'SesoriInboxTodoMcpSignIn(inventory: ${_this.inventory}, serverKey: ${_this.serverKey}, serverName: ${_this.serverName})';
}


}

/// @nodoc
abstract mixin class $SesoriInboxTodoMcpSignInCopyWith<$Res>  {
  factory $SesoriInboxTodoMcpSignInCopyWith(SesoriInboxTodoMcpSignIn value, $Res Function(SesoriInboxTodoMcpSignIn) _then) = _$SesoriInboxTodoMcpSignInCopyWithImpl;
@useResult
$Res call({
 McpInventoryRequest inventory, String serverKey, String? serverName
});




}
/// @nodoc
class _$SesoriInboxTodoMcpSignInCopyWithImpl<$Res>
    implements $SesoriInboxTodoMcpSignInCopyWith<$Res> {
  _$SesoriInboxTodoMcpSignInCopyWithImpl(this._self, this._then);

  final SesoriInboxTodoMcpSignIn _self;
  final $Res Function(SesoriInboxTodoMcpSignIn) _then;

/// Create a copy of SesoriInboxTodoMcpSignIn
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? inventory = null,Object? serverKey = null,Object? serverName = freezed,}) {
  return _then(SesoriInboxTodoMcpSignIn(
inventory: null == inventory ? _self.inventory : inventory // ignore: cast_nullable_to_non_nullable
as McpInventoryRequest,serverKey: null == serverKey ? _self.serverKey : serverKey // ignore: cast_nullable_to_non_nullable
as String,serverName: freezed == serverName ? _self.serverName : serverName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriInboxTodoMcpSignIn implements SesoriInboxTodoMcpSignIn {
  const _SesoriInboxTodoMcpSignIn({required this.inventory, required this.serverKey, required this.serverName});
  factory _SesoriInboxTodoMcpSignIn.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoMcpSignInFromJson(json);

@override final  McpInventoryRequest inventory;
@override final  String serverKey;
@override final  String? serverName;

/// Create a copy of SesoriInboxTodoMcpSignIn
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriInboxTodoMcpSignInCopyWith<_SesoriInboxTodoMcpSignIn> get copyWith => __$SesoriInboxTodoMcpSignInCopyWithImpl<_SesoriInboxTodoMcpSignIn>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoMcpSignInToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriInboxTodoMcpSignIn&&(identical(other.inventory, inventory) || other.inventory == inventory)&&(identical(other.serverKey, serverKey) || other.serverKey == serverKey)&&(identical(other.serverName, serverName) || other.serverName == serverName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,inventory,serverKey,serverName);
}

@override
String toString() {
    return 'SesoriInboxTodoMcpSignIn(inventory: $inventory, serverKey: $serverKey, serverName: $serverName)';
}


}

/// @nodoc
abstract mixin class _$SesoriInboxTodoMcpSignInCopyWith<$Res> implements $SesoriInboxTodoMcpSignInCopyWith<$Res> {
  factory _$SesoriInboxTodoMcpSignInCopyWith(_SesoriInboxTodoMcpSignIn value, $Res Function(_SesoriInboxTodoMcpSignIn) _then) = __$SesoriInboxTodoMcpSignInCopyWithImpl;
@override @useResult
$Res call({
 McpInventoryRequest inventory, String serverKey, String? serverName
});




}
/// @nodoc
class __$SesoriInboxTodoMcpSignInCopyWithImpl<$Res>
    implements _$SesoriInboxTodoMcpSignInCopyWith<$Res> {
  __$SesoriInboxTodoMcpSignInCopyWithImpl(this._self, this._then);

  final _SesoriInboxTodoMcpSignIn _self;
  final $Res Function(_SesoriInboxTodoMcpSignIn) _then;

/// Create a copy of SesoriInboxTodoMcpSignIn
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? inventory = null,Object? serverKey = null,Object? serverName = freezed,}) {
  return _then(_SesoriInboxTodoMcpSignIn(
inventory: null == inventory ? _self.inventory : inventory // ignore: cast_nullable_to_non_nullable
as McpInventoryRequest,serverKey: null == serverKey ? _self.serverKey : serverKey // ignore: cast_nullable_to_non_nullable
as String,serverName: freezed == serverName ? _self.serverName : serverName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

SesoriInboxTodoState _$SesoriInboxTodoStateFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'open':
          return SesoriInboxTodoOpen.fromJson(
            json
          );
                case 'done':
          return SesoriInboxTodoDone.fromJson(
            json
          );
                case 'cantDo':
          return SesoriInboxTodoCantDo.fromJson(
            json
          );
                case 'withdrawn':
          return SesoriInboxTodoWithdrawn.fromJson(
            json
          );
        
          default:
            return SesoriInboxTodoUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriInboxTodoState {



  /// Serializes this SesoriInboxTodoState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoState);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxTodoState()';
}


}

/// @nodoc
class $SesoriInboxTodoStateCopyWith<$Res>  {
$SesoriInboxTodoStateCopyWith(SesoriInboxTodoState _, $Res Function(SesoriInboxTodoState) __);
}



/// @nodoc
@JsonSerializable()

class SesoriInboxTodoUnknown implements SesoriInboxTodoState {
  const SesoriInboxTodoUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriInboxTodoUnknown.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxTodoState.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriInboxTodoOpen implements SesoriInboxTodoState {
  const SesoriInboxTodoOpen({ String? $type}): $type = $type ?? 'open';
  factory SesoriInboxTodoOpen.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoOpenFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoOpenToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoOpen);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxTodoState.open()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriInboxTodoDone implements SesoriInboxTodoState {
  const SesoriInboxTodoDone({required this.note, required this.settledAt,  String? $type}): $type = $type ?? 'done';
  factory SesoriInboxTodoDone.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoDoneFromJson(json);

 final  String? note;
/// UTC milliseconds.
 final  int settledAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxTodoState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxTodoDoneCopyWith<SesoriInboxTodoDone> get copyWith => _$SesoriInboxTodoDoneCopyWithImpl<SesoriInboxTodoDone>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoDoneToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoDone&&(identical(other.note, note) || other.note == note)&&(identical(other.settledAt, settledAt) || other.settledAt == settledAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,note,settledAt);
}

@override
String toString() {
    return 'SesoriInboxTodoState.done(note: $note, settledAt: $settledAt)';
}


}

/// @nodoc
abstract mixin class $SesoriInboxTodoDoneCopyWith<$Res> implements $SesoriInboxTodoStateCopyWith<$Res> {
  factory $SesoriInboxTodoDoneCopyWith(SesoriInboxTodoDone value, $Res Function(SesoriInboxTodoDone) _then) = _$SesoriInboxTodoDoneCopyWithImpl;
@useResult
$Res call({
 String? note, int settledAt
});




}
/// @nodoc
class _$SesoriInboxTodoDoneCopyWithImpl<$Res>
    implements $SesoriInboxTodoDoneCopyWith<$Res> {
  _$SesoriInboxTodoDoneCopyWithImpl(this._self, this._then);

  final SesoriInboxTodoDone _self;
  final $Res Function(SesoriInboxTodoDone) _then;

/// Create a copy of SesoriInboxTodoState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? note = freezed,Object? settledAt = null,}) {
  return _then(SesoriInboxTodoDone(
note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,settledAt: null == settledAt ? _self.settledAt : settledAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriInboxTodoCantDo implements SesoriInboxTodoState {
  const SesoriInboxTodoCantDo({required this.note, required this.settledAt,  String? $type}): $type = $type ?? 'cantDo';
  factory SesoriInboxTodoCantDo.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoCantDoFromJson(json);

 final  String note;
/// UTC milliseconds.
 final  int settledAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxTodoState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxTodoCantDoCopyWith<SesoriInboxTodoCantDo> get copyWith => _$SesoriInboxTodoCantDoCopyWithImpl<SesoriInboxTodoCantDo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoCantDoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoCantDo&&(identical(other.note, note) || other.note == note)&&(identical(other.settledAt, settledAt) || other.settledAt == settledAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,note,settledAt);
}

@override
String toString() {
    return 'SesoriInboxTodoState.cantDo(note: $note, settledAt: $settledAt)';
}


}

/// @nodoc
abstract mixin class $SesoriInboxTodoCantDoCopyWith<$Res> implements $SesoriInboxTodoStateCopyWith<$Res> {
  factory $SesoriInboxTodoCantDoCopyWith(SesoriInboxTodoCantDo value, $Res Function(SesoriInboxTodoCantDo) _then) = _$SesoriInboxTodoCantDoCopyWithImpl;
@useResult
$Res call({
 String note, int settledAt
});




}
/// @nodoc
class _$SesoriInboxTodoCantDoCopyWithImpl<$Res>
    implements $SesoriInboxTodoCantDoCopyWith<$Res> {
  _$SesoriInboxTodoCantDoCopyWithImpl(this._self, this._then);

  final SesoriInboxTodoCantDo _self;
  final $Res Function(SesoriInboxTodoCantDo) _then;

/// Create a copy of SesoriInboxTodoState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? note = null,Object? settledAt = null,}) {
  return _then(SesoriInboxTodoCantDo(
note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,settledAt: null == settledAt ? _self.settledAt : settledAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriInboxTodoWithdrawn implements SesoriInboxTodoState {
  const SesoriInboxTodoWithdrawn({required this.reason, required this.settledAt,  String? $type}): $type = $type ?? 'withdrawn';
  factory SesoriInboxTodoWithdrawn.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoWithdrawnFromJson(json);

 final  String reason;
/// UTC milliseconds.
 final  int settledAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxTodoState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxTodoWithdrawnCopyWith<SesoriInboxTodoWithdrawn> get copyWith => _$SesoriInboxTodoWithdrawnCopyWithImpl<SesoriInboxTodoWithdrawn>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoWithdrawnToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoWithdrawn&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.settledAt, settledAt) || other.settledAt == settledAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason,settledAt);
}

@override
String toString() {
    return 'SesoriInboxTodoState.withdrawn(reason: $reason, settledAt: $settledAt)';
}


}

/// @nodoc
abstract mixin class $SesoriInboxTodoWithdrawnCopyWith<$Res> implements $SesoriInboxTodoStateCopyWith<$Res> {
  factory $SesoriInboxTodoWithdrawnCopyWith(SesoriInboxTodoWithdrawn value, $Res Function(SesoriInboxTodoWithdrawn) _then) = _$SesoriInboxTodoWithdrawnCopyWithImpl;
@useResult
$Res call({
 String reason, int settledAt
});




}
/// @nodoc
class _$SesoriInboxTodoWithdrawnCopyWithImpl<$Res>
    implements $SesoriInboxTodoWithdrawnCopyWith<$Res> {
  _$SesoriInboxTodoWithdrawnCopyWithImpl(this._self, this._then);

  final SesoriInboxTodoWithdrawn _self;
  final $Res Function(SesoriInboxTodoWithdrawn) _then;

/// Create a copy of SesoriInboxTodoState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? settledAt = null,}) {
  return _then(SesoriInboxTodoWithdrawn(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,settledAt: null == settledAt ? _self.settledAt : settledAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

SesoriInboxTodoQuestion _$SesoriInboxTodoQuestionFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'asked':
          return SesoriInboxTodoQuestionAsked.fromJson(
            json
          );
                case 'answered':
          return SesoriInboxTodoQuestionAnswered.fromJson(
            json
          );
        
          default:
            return SesoriInboxTodoQuestionUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriInboxTodoQuestion {



  /// Serializes this SesoriInboxTodoQuestion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoQuestion);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxTodoQuestion()';
}


}

/// @nodoc
class $SesoriInboxTodoQuestionCopyWith<$Res>  {
$SesoriInboxTodoQuestionCopyWith(SesoriInboxTodoQuestion _, $Res Function(SesoriInboxTodoQuestion) __);
}



/// @nodoc
@JsonSerializable()

class SesoriInboxTodoQuestionUnknown implements SesoriInboxTodoQuestion {
  const SesoriInboxTodoQuestionUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriInboxTodoQuestionUnknown.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoQuestionUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoQuestionUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoQuestionUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriInboxTodoQuestion.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriInboxTodoQuestionAsked implements SesoriInboxTodoQuestion {
  const SesoriInboxTodoQuestionAsked({required this.question, required this.askedAt,  String? $type}): $type = $type ?? 'asked';
  factory SesoriInboxTodoQuestionAsked.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoQuestionAskedFromJson(json);

 final  String question;
/// UTC milliseconds.
 final  int askedAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxTodoQuestion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxTodoQuestionAskedCopyWith<SesoriInboxTodoQuestionAsked> get copyWith => _$SesoriInboxTodoQuestionAskedCopyWithImpl<SesoriInboxTodoQuestionAsked>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoQuestionAskedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoQuestionAsked&&(identical(other.question, question) || other.question == question)&&(identical(other.askedAt, askedAt) || other.askedAt == askedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,question,askedAt);
}

@override
String toString() {
    return 'SesoriInboxTodoQuestion.asked(question: $question, askedAt: $askedAt)';
}


}

/// @nodoc
abstract mixin class $SesoriInboxTodoQuestionAskedCopyWith<$Res> implements $SesoriInboxTodoQuestionCopyWith<$Res> {
  factory $SesoriInboxTodoQuestionAskedCopyWith(SesoriInboxTodoQuestionAsked value, $Res Function(SesoriInboxTodoQuestionAsked) _then) = _$SesoriInboxTodoQuestionAskedCopyWithImpl;
@useResult
$Res call({
 String question, int askedAt
});




}
/// @nodoc
class _$SesoriInboxTodoQuestionAskedCopyWithImpl<$Res>
    implements $SesoriInboxTodoQuestionAskedCopyWith<$Res> {
  _$SesoriInboxTodoQuestionAskedCopyWithImpl(this._self, this._then);

  final SesoriInboxTodoQuestionAsked _self;
  final $Res Function(SesoriInboxTodoQuestionAsked) _then;

/// Create a copy of SesoriInboxTodoQuestion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? question = null,Object? askedAt = null,}) {
  return _then(SesoriInboxTodoQuestionAsked(
question: null == question ? _self.question : question // ignore: cast_nullable_to_non_nullable
as String,askedAt: null == askedAt ? _self.askedAt : askedAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriInboxTodoQuestionAnswered implements SesoriInboxTodoQuestion {
  const SesoriInboxTodoQuestionAnswered({required this.question, required this.askedAt, required this.reply, required this.answeredAt,  String? $type}): $type = $type ?? 'answered';
  factory SesoriInboxTodoQuestionAnswered.fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoQuestionAnsweredFromJson(json);

 final  String question;
/// UTC milliseconds.
 final  int askedAt;
 final  String? reply;
/// UTC milliseconds.
 final  int answeredAt;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriInboxTodoQuestion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriInboxTodoQuestionAnsweredCopyWith<SesoriInboxTodoQuestionAnswered> get copyWith => _$SesoriInboxTodoQuestionAnsweredCopyWithImpl<SesoriInboxTodoQuestionAnswered>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriInboxTodoQuestionAnsweredToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriInboxTodoQuestionAnswered&&(identical(other.question, question) || other.question == question)&&(identical(other.askedAt, askedAt) || other.askedAt == askedAt)&&(identical(other.reply, reply) || other.reply == reply)&&(identical(other.answeredAt, answeredAt) || other.answeredAt == answeredAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,question,askedAt,reply,answeredAt);
}

@override
String toString() {
    return 'SesoriInboxTodoQuestion.answered(question: $question, askedAt: $askedAt, reply: $reply, answeredAt: $answeredAt)';
}


}

/// @nodoc
abstract mixin class $SesoriInboxTodoQuestionAnsweredCopyWith<$Res> implements $SesoriInboxTodoQuestionCopyWith<$Res> {
  factory $SesoriInboxTodoQuestionAnsweredCopyWith(SesoriInboxTodoQuestionAnswered value, $Res Function(SesoriInboxTodoQuestionAnswered) _then) = _$SesoriInboxTodoQuestionAnsweredCopyWithImpl;
@useResult
$Res call({
 String question, int askedAt, String? reply, int answeredAt
});




}
/// @nodoc
class _$SesoriInboxTodoQuestionAnsweredCopyWithImpl<$Res>
    implements $SesoriInboxTodoQuestionAnsweredCopyWith<$Res> {
  _$SesoriInboxTodoQuestionAnsweredCopyWithImpl(this._self, this._then);

  final SesoriInboxTodoQuestionAnswered _self;
  final $Res Function(SesoriInboxTodoQuestionAnswered) _then;

/// Create a copy of SesoriInboxTodoQuestion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? question = null,Object? askedAt = null,Object? reply = freezed,Object? answeredAt = null,}) {
  return _then(SesoriInboxTodoQuestionAnswered(
question: null == question ? _self.question : question // ignore: cast_nullable_to_non_nullable
as String,askedAt: null == askedAt ? _self.askedAt : askedAt // ignore: cast_nullable_to_non_nullable
as int,reply: freezed == reply ? _self.reply : reply // ignore: cast_nullable_to_non_nullable
as String?,answeredAt: null == answeredAt ? _self.answeredAt : answeredAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$OpenInboxPageRequest {

 String get pageId;
/// Create a copy of OpenInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenInboxPageRequestCopyWith<OpenInboxPageRequest> get copyWith => _$OpenInboxPageRequestCopyWithImpl<OpenInboxPageRequest>(this as OpenInboxPageRequest, _$identity);

  /// Serializes this OpenInboxPageRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OpenInboxPageRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenInboxPageRequest&&(identical(other.pageId, _this.pageId) || other.pageId == _this.pageId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpenInboxPageRequest;
  return Object.hash(runtimeType,_this.pageId);
}

@override
String toString() {
  final _this = this as OpenInboxPageRequest;
  return 'OpenInboxPageRequest(pageId: ${_this.pageId})';
}


}

/// @nodoc
abstract mixin class $OpenInboxPageRequestCopyWith<$Res>  {
  factory $OpenInboxPageRequestCopyWith(OpenInboxPageRequest value, $Res Function(OpenInboxPageRequest) _then) = _$OpenInboxPageRequestCopyWithImpl;
@useResult
$Res call({
 String pageId
});




}
/// @nodoc
class _$OpenInboxPageRequestCopyWithImpl<$Res>
    implements $OpenInboxPageRequestCopyWith<$Res> {
  _$OpenInboxPageRequestCopyWithImpl(this._self, this._then);

  final OpenInboxPageRequest _self;
  final $Res Function(OpenInboxPageRequest) _then;

/// Create a copy of OpenInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pageId = null,}) {
  return _then(OpenInboxPageRequest(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _OpenInboxPageRequest implements OpenInboxPageRequest {
  const _OpenInboxPageRequest({required this.pageId});
  factory _OpenInboxPageRequest.fromJson(Map<String, dynamic> json) => _$OpenInboxPageRequestFromJson(json);

@override final  String pageId;

/// Create a copy of OpenInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenInboxPageRequestCopyWith<_OpenInboxPageRequest> get copyWith => __$OpenInboxPageRequestCopyWithImpl<_OpenInboxPageRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OpenInboxPageRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenInboxPageRequest&&(identical(other.pageId, pageId) || other.pageId == pageId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pageId);
}

@override
String toString() {
    return 'OpenInboxPageRequest(pageId: $pageId)';
}


}

/// @nodoc
abstract mixin class _$OpenInboxPageRequestCopyWith<$Res> implements $OpenInboxPageRequestCopyWith<$Res> {
  factory _$OpenInboxPageRequestCopyWith(_OpenInboxPageRequest value, $Res Function(_OpenInboxPageRequest) _then) = __$OpenInboxPageRequestCopyWithImpl;
@override @useResult
$Res call({
 String pageId
});




}
/// @nodoc
class __$OpenInboxPageRequestCopyWithImpl<$Res>
    implements _$OpenInboxPageRequestCopyWith<$Res> {
  __$OpenInboxPageRequestCopyWithImpl(this._self, this._then);

  final _OpenInboxPageRequest _self;
  final $Res Function(_OpenInboxPageRequest) _then;

/// Create a copy of OpenInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pageId = null,}) {
  return _then(_OpenInboxPageRequest(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SetInboxItemReadRequest {

@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) SesoriInboxItemKind get kind; String get id; bool get read;
/// Create a copy of SetInboxItemReadRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetInboxItemReadRequestCopyWith<SetInboxItemReadRequest> get copyWith => _$SetInboxItemReadRequestCopyWithImpl<SetInboxItemReadRequest>(this as SetInboxItemReadRequest, _$identity);

  /// Serializes this SetInboxItemReadRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SetInboxItemReadRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetInboxItemReadRequest&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.read, _this.read) || other.read == _this.read));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SetInboxItemReadRequest;
  return Object.hash(runtimeType,_this.kind,_this.id,_this.read);
}

@override
String toString() {
  final _this = this as SetInboxItemReadRequest;
  return 'SetInboxItemReadRequest(kind: ${_this.kind}, id: ${_this.id}, read: ${_this.read})';
}


}

/// @nodoc
abstract mixin class $SetInboxItemReadRequestCopyWith<$Res>  {
  factory $SetInboxItemReadRequestCopyWith(SetInboxItemReadRequest value, $Res Function(SetInboxItemReadRequest) _then) = _$SetInboxItemReadRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) SesoriInboxItemKind kind, String id, bool read
});




}
/// @nodoc
class _$SetInboxItemReadRequestCopyWithImpl<$Res>
    implements $SetInboxItemReadRequestCopyWith<$Res> {
  _$SetInboxItemReadRequestCopyWithImpl(this._self, this._then);

  final SetInboxItemReadRequest _self;
  final $Res Function(SetInboxItemReadRequest) _then;

/// Create a copy of SetInboxItemReadRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? id = null,Object? read = null,}) {
  return _then(SetInboxItemReadRequest(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SesoriInboxItemKind,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,read: null == read ? _self.read : read // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SetInboxItemReadRequest implements SetInboxItemReadRequest {
  const _SetInboxItemReadRequest({@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) required this.kind, required this.id, required this.read});
  factory _SetInboxItemReadRequest.fromJson(Map<String, dynamic> json) => _$SetInboxItemReadRequestFromJson(json);

@override@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) final  SesoriInboxItemKind kind;
@override final  String id;
@override final  bool read;

/// Create a copy of SetInboxItemReadRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SetInboxItemReadRequestCopyWith<_SetInboxItemReadRequest> get copyWith => __$SetInboxItemReadRequestCopyWithImpl<_SetInboxItemReadRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SetInboxItemReadRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SetInboxItemReadRequest&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.id, id) || other.id == id)&&(identical(other.read, read) || other.read == read));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,id,read);
}

@override
String toString() {
    return 'SetInboxItemReadRequest(kind: $kind, id: $id, read: $read)';
}


}

/// @nodoc
abstract mixin class _$SetInboxItemReadRequestCopyWith<$Res> implements $SetInboxItemReadRequestCopyWith<$Res> {
  factory _$SetInboxItemReadRequestCopyWith(_SetInboxItemReadRequest value, $Res Function(_SetInboxItemReadRequest) _then) = __$SetInboxItemReadRequestCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) SesoriInboxItemKind kind, String id, bool read
});




}
/// @nodoc
class __$SetInboxItemReadRequestCopyWithImpl<$Res>
    implements _$SetInboxItemReadRequestCopyWith<$Res> {
  __$SetInboxItemReadRequestCopyWithImpl(this._self, this._then);

  final _SetInboxItemReadRequest _self;
  final $Res Function(_SetInboxItemReadRequest) _then;

/// Create a copy of SetInboxItemReadRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? id = null,Object? read = null,}) {
  return _then(_SetInboxItemReadRequest(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SesoriInboxItemKind,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,read: null == read ? _self.read : read // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$SnoozeInboxItemRequest {

@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) SesoriInboxItemKind get kind; String get id; int get until;
/// Create a copy of SnoozeInboxItemRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SnoozeInboxItemRequestCopyWith<SnoozeInboxItemRequest> get copyWith => _$SnoozeInboxItemRequestCopyWithImpl<SnoozeInboxItemRequest>(this as SnoozeInboxItemRequest, _$identity);

  /// Serializes this SnoozeInboxItemRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SnoozeInboxItemRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SnoozeInboxItemRequest&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.until, _this.until) || other.until == _this.until));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SnoozeInboxItemRequest;
  return Object.hash(runtimeType,_this.kind,_this.id,_this.until);
}

@override
String toString() {
  final _this = this as SnoozeInboxItemRequest;
  return 'SnoozeInboxItemRequest(kind: ${_this.kind}, id: ${_this.id}, until: ${_this.until})';
}


}

/// @nodoc
abstract mixin class $SnoozeInboxItemRequestCopyWith<$Res>  {
  factory $SnoozeInboxItemRequestCopyWith(SnoozeInboxItemRequest value, $Res Function(SnoozeInboxItemRequest) _then) = _$SnoozeInboxItemRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) SesoriInboxItemKind kind, String id, int until
});




}
/// @nodoc
class _$SnoozeInboxItemRequestCopyWithImpl<$Res>
    implements $SnoozeInboxItemRequestCopyWith<$Res> {
  _$SnoozeInboxItemRequestCopyWithImpl(this._self, this._then);

  final SnoozeInboxItemRequest _self;
  final $Res Function(SnoozeInboxItemRequest) _then;

/// Create a copy of SnoozeInboxItemRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? id = null,Object? until = null,}) {
  return _then(SnoozeInboxItemRequest(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SesoriInboxItemKind,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SnoozeInboxItemRequest implements SnoozeInboxItemRequest {
  const _SnoozeInboxItemRequest({@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) required this.kind, required this.id, required this.until});
  factory _SnoozeInboxItemRequest.fromJson(Map<String, dynamic> json) => _$SnoozeInboxItemRequestFromJson(json);

@override@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) final  SesoriInboxItemKind kind;
@override final  String id;
@override final  int until;

/// Create a copy of SnoozeInboxItemRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SnoozeInboxItemRequestCopyWith<_SnoozeInboxItemRequest> get copyWith => __$SnoozeInboxItemRequestCopyWithImpl<_SnoozeInboxItemRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SnoozeInboxItemRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SnoozeInboxItemRequest&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.id, id) || other.id == id)&&(identical(other.until, until) || other.until == until));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,id,until);
}

@override
String toString() {
    return 'SnoozeInboxItemRequest(kind: $kind, id: $id, until: $until)';
}


}

/// @nodoc
abstract mixin class _$SnoozeInboxItemRequestCopyWith<$Res> implements $SnoozeInboxItemRequestCopyWith<$Res> {
  factory _$SnoozeInboxItemRequestCopyWith(_SnoozeInboxItemRequest value, $Res Function(_SnoozeInboxItemRequest) _then) = __$SnoozeInboxItemRequestCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) SesoriInboxItemKind kind, String id, int until
});




}
/// @nodoc
class __$SnoozeInboxItemRequestCopyWithImpl<$Res>
    implements _$SnoozeInboxItemRequestCopyWith<$Res> {
  __$SnoozeInboxItemRequestCopyWithImpl(this._self, this._then);

  final _SnoozeInboxItemRequest _self;
  final $Res Function(_SnoozeInboxItemRequest) _then;

/// Create a copy of SnoozeInboxItemRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? id = null,Object? until = null,}) {
  return _then(_SnoozeInboxItemRequest(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SesoriInboxItemKind,id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,until: null == until ? _self.until : until // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$SubmitInboxPageRequest {

 String get pageId;/// The page's [SesoriInboxPage.revision] as the user saw it. A page Sesori
/// has changed since answers [PageSubmitResult.changed], so answers apply
/// only to what the user saw.
 int get revision; List<PageAnswer> get answers; String? get note;
/// Create a copy of SubmitInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubmitInboxPageRequestCopyWith<SubmitInboxPageRequest> get copyWith => _$SubmitInboxPageRequestCopyWithImpl<SubmitInboxPageRequest>(this as SubmitInboxPageRequest, _$identity);

  /// Serializes this SubmitInboxPageRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SubmitInboxPageRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubmitInboxPageRequest&&(identical(other.pageId, _this.pageId) || other.pageId == _this.pageId)&&(identical(other.revision, _this.revision) || other.revision == _this.revision)&&const DeepCollectionEquality().equals(other.answers, _this.answers)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SubmitInboxPageRequest;
  return Object.hash(runtimeType,_this.pageId,_this.revision,const DeepCollectionEquality().hash(_this.answers),_this.note);
}

@override
String toString() {
  final _this = this as SubmitInboxPageRequest;
  return 'SubmitInboxPageRequest(pageId: ${_this.pageId}, revision: ${_this.revision}, answers: ${_this.answers}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $SubmitInboxPageRequestCopyWith<$Res>  {
  factory $SubmitInboxPageRequestCopyWith(SubmitInboxPageRequest value, $Res Function(SubmitInboxPageRequest) _then) = _$SubmitInboxPageRequestCopyWithImpl;
@useResult
$Res call({
 String pageId, int revision, List<PageAnswer> answers, String? note
});




}
/// @nodoc
class _$SubmitInboxPageRequestCopyWithImpl<$Res>
    implements $SubmitInboxPageRequestCopyWith<$Res> {
  _$SubmitInboxPageRequestCopyWithImpl(this._self, this._then);

  final SubmitInboxPageRequest _self;
  final $Res Function(SubmitInboxPageRequest) _then;

/// Create a copy of SubmitInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pageId = null,Object? revision = null,Object? answers = null,Object? note = freezed,}) {
  return _then(SubmitInboxPageRequest(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,answers: null == answers ? _self.answers : answers // ignore: cast_nullable_to_non_nullable
as List<PageAnswer>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SubmitInboxPageRequest implements SubmitInboxPageRequest {
  const _SubmitInboxPageRequest({required this.pageId, required this.revision, required  List<PageAnswer> answers, required this.note}): _answers = answers;
  factory _SubmitInboxPageRequest.fromJson(Map<String, dynamic> json) => _$SubmitInboxPageRequestFromJson(json);

@override final  String pageId;
/// The page's [SesoriInboxPage.revision] as the user saw it. A page Sesori
/// has changed since answers [PageSubmitResult.changed], so answers apply
/// only to what the user saw.
@override final  int revision;
 final  List<PageAnswer> _answers;
@override List<PageAnswer> get answers {
  if (_answers is EqualUnmodifiableListView) return _answers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_answers);
}

@override final  String? note;

/// Create a copy of SubmitInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubmitInboxPageRequestCopyWith<_SubmitInboxPageRequest> get copyWith => __$SubmitInboxPageRequestCopyWithImpl<_SubmitInboxPageRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SubmitInboxPageRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubmitInboxPageRequest&&(identical(other.pageId, pageId) || other.pageId == pageId)&&(identical(other.revision, revision) || other.revision == revision)&&const DeepCollectionEquality().equals(other.answers, _answers)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pageId,revision,const DeepCollectionEquality().hash(_answers),note);
}

@override
String toString() {
    return 'SubmitInboxPageRequest(pageId: $pageId, revision: $revision, answers: $answers, note: $note)';
}


}

/// @nodoc
abstract mixin class _$SubmitInboxPageRequestCopyWith<$Res> implements $SubmitInboxPageRequestCopyWith<$Res> {
  factory _$SubmitInboxPageRequestCopyWith(_SubmitInboxPageRequest value, $Res Function(_SubmitInboxPageRequest) _then) = __$SubmitInboxPageRequestCopyWithImpl;
@override @useResult
$Res call({
 String pageId, int revision, List<PageAnswer> answers, String? note
});




}
/// @nodoc
class __$SubmitInboxPageRequestCopyWithImpl<$Res>
    implements _$SubmitInboxPageRequestCopyWith<$Res> {
  __$SubmitInboxPageRequestCopyWithImpl(this._self, this._then);

  final _SubmitInboxPageRequest _self;
  final $Res Function(_SubmitInboxPageRequest) _then;

/// Create a copy of SubmitInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pageId = null,Object? revision = null,Object? answers = null,Object? note = freezed,}) {
  return _then(_SubmitInboxPageRequest(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,answers: null == answers ? _self._answers : answers // ignore: cast_nullable_to_non_nullable
as List<PageAnswer>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ReturnInboxPageRequest {

 String get pageId;/// As [SubmitInboxPageRequest.revision].
 int get revision; List<PageAnswer> get answers; String? get note;
/// Create a copy of ReturnInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReturnInboxPageRequestCopyWith<ReturnInboxPageRequest> get copyWith => _$ReturnInboxPageRequestCopyWithImpl<ReturnInboxPageRequest>(this as ReturnInboxPageRequest, _$identity);

  /// Serializes this ReturnInboxPageRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ReturnInboxPageRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReturnInboxPageRequest&&(identical(other.pageId, _this.pageId) || other.pageId == _this.pageId)&&(identical(other.revision, _this.revision) || other.revision == _this.revision)&&const DeepCollectionEquality().equals(other.answers, _this.answers)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ReturnInboxPageRequest;
  return Object.hash(runtimeType,_this.pageId,_this.revision,const DeepCollectionEquality().hash(_this.answers),_this.note);
}

@override
String toString() {
  final _this = this as ReturnInboxPageRequest;
  return 'ReturnInboxPageRequest(pageId: ${_this.pageId}, revision: ${_this.revision}, answers: ${_this.answers}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $ReturnInboxPageRequestCopyWith<$Res>  {
  factory $ReturnInboxPageRequestCopyWith(ReturnInboxPageRequest value, $Res Function(ReturnInboxPageRequest) _then) = _$ReturnInboxPageRequestCopyWithImpl;
@useResult
$Res call({
 String pageId, int revision, List<PageAnswer> answers, String? note
});




}
/// @nodoc
class _$ReturnInboxPageRequestCopyWithImpl<$Res>
    implements $ReturnInboxPageRequestCopyWith<$Res> {
  _$ReturnInboxPageRequestCopyWithImpl(this._self, this._then);

  final ReturnInboxPageRequest _self;
  final $Res Function(ReturnInboxPageRequest) _then;

/// Create a copy of ReturnInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pageId = null,Object? revision = null,Object? answers = null,Object? note = freezed,}) {
  return _then(ReturnInboxPageRequest(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,answers: null == answers ? _self.answers : answers // ignore: cast_nullable_to_non_nullable
as List<PageAnswer>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _ReturnInboxPageRequest implements ReturnInboxPageRequest {
  const _ReturnInboxPageRequest({required this.pageId, required this.revision, required  List<PageAnswer> answers, required this.note}): _answers = answers;
  factory _ReturnInboxPageRequest.fromJson(Map<String, dynamic> json) => _$ReturnInboxPageRequestFromJson(json);

@override final  String pageId;
/// As [SubmitInboxPageRequest.revision].
@override final  int revision;
 final  List<PageAnswer> _answers;
@override List<PageAnswer> get answers {
  if (_answers is EqualUnmodifiableListView) return _answers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_answers);
}

@override final  String? note;

/// Create a copy of ReturnInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReturnInboxPageRequestCopyWith<_ReturnInboxPageRequest> get copyWith => __$ReturnInboxPageRequestCopyWithImpl<_ReturnInboxPageRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ReturnInboxPageRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReturnInboxPageRequest&&(identical(other.pageId, pageId) || other.pageId == pageId)&&(identical(other.revision, revision) || other.revision == revision)&&const DeepCollectionEquality().equals(other.answers, _answers)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pageId,revision,const DeepCollectionEquality().hash(_answers),note);
}

@override
String toString() {
    return 'ReturnInboxPageRequest(pageId: $pageId, revision: $revision, answers: $answers, note: $note)';
}


}

/// @nodoc
abstract mixin class _$ReturnInboxPageRequestCopyWith<$Res> implements $ReturnInboxPageRequestCopyWith<$Res> {
  factory _$ReturnInboxPageRequestCopyWith(_ReturnInboxPageRequest value, $Res Function(_ReturnInboxPageRequest) _then) = __$ReturnInboxPageRequestCopyWithImpl;
@override @useResult
$Res call({
 String pageId, int revision, List<PageAnswer> answers, String? note
});




}
/// @nodoc
class __$ReturnInboxPageRequestCopyWithImpl<$Res>
    implements _$ReturnInboxPageRequestCopyWith<$Res> {
  __$ReturnInboxPageRequestCopyWithImpl(this._self, this._then);

  final _ReturnInboxPageRequest _self;
  final $Res Function(_ReturnInboxPageRequest) _then;

/// Create a copy of ReturnInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pageId = null,Object? revision = null,Object? answers = null,Object? note = freezed,}) {
  return _then(_ReturnInboxPageRequest(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,answers: null == answers ? _self._answers : answers // ignore: cast_nullable_to_non_nullable
as List<PageAnswer>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$RejectInboxPageRequest {

 String get pageId; String? get note;
/// Create a copy of RejectInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RejectInboxPageRequestCopyWith<RejectInboxPageRequest> get copyWith => _$RejectInboxPageRequestCopyWithImpl<RejectInboxPageRequest>(this as RejectInboxPageRequest, _$identity);

  /// Serializes this RejectInboxPageRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RejectInboxPageRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RejectInboxPageRequest&&(identical(other.pageId, _this.pageId) || other.pageId == _this.pageId)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RejectInboxPageRequest;
  return Object.hash(runtimeType,_this.pageId,_this.note);
}

@override
String toString() {
  final _this = this as RejectInboxPageRequest;
  return 'RejectInboxPageRequest(pageId: ${_this.pageId}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $RejectInboxPageRequestCopyWith<$Res>  {
  factory $RejectInboxPageRequestCopyWith(RejectInboxPageRequest value, $Res Function(RejectInboxPageRequest) _then) = _$RejectInboxPageRequestCopyWithImpl;
@useResult
$Res call({
 String pageId, String? note
});




}
/// @nodoc
class _$RejectInboxPageRequestCopyWithImpl<$Res>
    implements $RejectInboxPageRequestCopyWith<$Res> {
  _$RejectInboxPageRequestCopyWithImpl(this._self, this._then);

  final RejectInboxPageRequest _self;
  final $Res Function(RejectInboxPageRequest) _then;

/// Create a copy of RejectInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pageId = null,Object? note = freezed,}) {
  return _then(RejectInboxPageRequest(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _RejectInboxPageRequest implements RejectInboxPageRequest {
  const _RejectInboxPageRequest({required this.pageId, required this.note});
  factory _RejectInboxPageRequest.fromJson(Map<String, dynamic> json) => _$RejectInboxPageRequestFromJson(json);

@override final  String pageId;
@override final  String? note;

/// Create a copy of RejectInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RejectInboxPageRequestCopyWith<_RejectInboxPageRequest> get copyWith => __$RejectInboxPageRequestCopyWithImpl<_RejectInboxPageRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RejectInboxPageRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RejectInboxPageRequest&&(identical(other.pageId, pageId) || other.pageId == pageId)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pageId,note);
}

@override
String toString() {
    return 'RejectInboxPageRequest(pageId: $pageId, note: $note)';
}


}

/// @nodoc
abstract mixin class _$RejectInboxPageRequestCopyWith<$Res> implements $RejectInboxPageRequestCopyWith<$Res> {
  factory _$RejectInboxPageRequestCopyWith(_RejectInboxPageRequest value, $Res Function(_RejectInboxPageRequest) _then) = __$RejectInboxPageRequestCopyWithImpl;
@override @useResult
$Res call({
 String pageId, String? note
});




}
/// @nodoc
class __$RejectInboxPageRequestCopyWithImpl<$Res>
    implements _$RejectInboxPageRequestCopyWith<$Res> {
  __$RejectInboxPageRequestCopyWithImpl(this._self, this._then);

  final _RejectInboxPageRequest _self;
  final $Res Function(_RejectInboxPageRequest) _then;

/// Create a copy of RejectInboxPageRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pageId = null,Object? note = freezed,}) {
  return _then(_RejectInboxPageRequest(
pageId: null == pageId ? _self.pageId : pageId // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SettleTodoRequest {

 String get todoId; SesoriTodoOutcome get outcome;
/// Create a copy of SettleTodoRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SettleTodoRequestCopyWith<SettleTodoRequest> get copyWith => _$SettleTodoRequestCopyWithImpl<SettleTodoRequest>(this as SettleTodoRequest, _$identity);

  /// Serializes this SettleTodoRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SettleTodoRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SettleTodoRequest&&(identical(other.todoId, _this.todoId) || other.todoId == _this.todoId)&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SettleTodoRequest;
  return Object.hash(runtimeType,_this.todoId,_this.outcome);
}

@override
String toString() {
  final _this = this as SettleTodoRequest;
  return 'SettleTodoRequest(todoId: ${_this.todoId}, outcome: ${_this.outcome})';
}


}

/// @nodoc
abstract mixin class $SettleTodoRequestCopyWith<$Res>  {
  factory $SettleTodoRequestCopyWith(SettleTodoRequest value, $Res Function(SettleTodoRequest) _then) = _$SettleTodoRequestCopyWithImpl;
@useResult
$Res call({
 String todoId, SesoriTodoOutcome outcome
});


$SesoriTodoOutcomeCopyWith<$Res> get outcome;

}
/// @nodoc
class _$SettleTodoRequestCopyWithImpl<$Res>
    implements $SettleTodoRequestCopyWith<$Res> {
  _$SettleTodoRequestCopyWithImpl(this._self, this._then);

  final SettleTodoRequest _self;
  final $Res Function(SettleTodoRequest) _then;

/// Create a copy of SettleTodoRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? todoId = null,Object? outcome = null,}) {
  return _then(SettleTodoRequest(
todoId: null == todoId ? _self.todoId : todoId // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as SesoriTodoOutcome,
  ));
}
/// Create a copy of SettleTodoRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriTodoOutcomeCopyWith<$Res> get outcome {
  
  return $SesoriTodoOutcomeCopyWith<$Res>(_self.outcome, (value) {
    return _then(_self.copyWith(outcome: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SettleTodoRequest implements SettleTodoRequest {
  const _SettleTodoRequest({required this.todoId, required this.outcome});
  factory _SettleTodoRequest.fromJson(Map<String, dynamic> json) => _$SettleTodoRequestFromJson(json);

@override final  String todoId;
@override final  SesoriTodoOutcome outcome;

/// Create a copy of SettleTodoRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SettleTodoRequestCopyWith<_SettleTodoRequest> get copyWith => __$SettleTodoRequestCopyWithImpl<_SettleTodoRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SettleTodoRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SettleTodoRequest&&(identical(other.todoId, todoId) || other.todoId == todoId)&&(identical(other.outcome, outcome) || other.outcome == outcome));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,todoId,outcome);
}

@override
String toString() {
    return 'SettleTodoRequest(todoId: $todoId, outcome: $outcome)';
}


}

/// @nodoc
abstract mixin class _$SettleTodoRequestCopyWith<$Res> implements $SettleTodoRequestCopyWith<$Res> {
  factory _$SettleTodoRequestCopyWith(_SettleTodoRequest value, $Res Function(_SettleTodoRequest) _then) = __$SettleTodoRequestCopyWithImpl;
@override @useResult
$Res call({
 String todoId, SesoriTodoOutcome outcome
});


@override $SesoriTodoOutcomeCopyWith<$Res> get outcome;

}
/// @nodoc
class __$SettleTodoRequestCopyWithImpl<$Res>
    implements _$SettleTodoRequestCopyWith<$Res> {
  __$SettleTodoRequestCopyWithImpl(this._self, this._then);

  final _SettleTodoRequest _self;
  final $Res Function(_SettleTodoRequest) _then;

/// Create a copy of SettleTodoRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? todoId = null,Object? outcome = null,}) {
  return _then(_SettleTodoRequest(
todoId: null == todoId ? _self.todoId : todoId // ignore: cast_nullable_to_non_nullable
as String,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as SesoriTodoOutcome,
  ));
}

/// Create a copy of SettleTodoRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriTodoOutcomeCopyWith<$Res> get outcome {
  
  return $SesoriTodoOutcomeCopyWith<$Res>(_self.outcome, (value) {
    return _then(_self.copyWith(outcome: value));
  });
}
}


/// @nodoc
mixin _$AskTodoRequest {

 String get todoId; String get question;
/// Create a copy of AskTodoRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AskTodoRequestCopyWith<AskTodoRequest> get copyWith => _$AskTodoRequestCopyWithImpl<AskTodoRequest>(this as AskTodoRequest, _$identity);

  /// Serializes this AskTodoRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AskTodoRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AskTodoRequest&&(identical(other.todoId, _this.todoId) || other.todoId == _this.todoId)&&(identical(other.question, _this.question) || other.question == _this.question));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AskTodoRequest;
  return Object.hash(runtimeType,_this.todoId,_this.question);
}

@override
String toString() {
  final _this = this as AskTodoRequest;
  return 'AskTodoRequest(todoId: ${_this.todoId}, question: ${_this.question})';
}


}

/// @nodoc
abstract mixin class $AskTodoRequestCopyWith<$Res>  {
  factory $AskTodoRequestCopyWith(AskTodoRequest value, $Res Function(AskTodoRequest) _then) = _$AskTodoRequestCopyWithImpl;
@useResult
$Res call({
 String todoId, String question
});




}
/// @nodoc
class _$AskTodoRequestCopyWithImpl<$Res>
    implements $AskTodoRequestCopyWith<$Res> {
  _$AskTodoRequestCopyWithImpl(this._self, this._then);

  final AskTodoRequest _self;
  final $Res Function(AskTodoRequest) _then;

/// Create a copy of AskTodoRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? todoId = null,Object? question = null,}) {
  return _then(AskTodoRequest(
todoId: null == todoId ? _self.todoId : todoId // ignore: cast_nullable_to_non_nullable
as String,question: null == question ? _self.question : question // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _AskTodoRequest implements AskTodoRequest {
  const _AskTodoRequest({required this.todoId, required this.question});
  factory _AskTodoRequest.fromJson(Map<String, dynamic> json) => _$AskTodoRequestFromJson(json);

@override final  String todoId;
@override final  String question;

/// Create a copy of AskTodoRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AskTodoRequestCopyWith<_AskTodoRequest> get copyWith => __$AskTodoRequestCopyWithImpl<_AskTodoRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AskTodoRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AskTodoRequest&&(identical(other.todoId, todoId) || other.todoId == todoId)&&(identical(other.question, question) || other.question == question));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,todoId,question);
}

@override
String toString() {
    return 'AskTodoRequest(todoId: $todoId, question: $question)';
}


}

/// @nodoc
abstract mixin class _$AskTodoRequestCopyWith<$Res> implements $AskTodoRequestCopyWith<$Res> {
  factory _$AskTodoRequestCopyWith(_AskTodoRequest value, $Res Function(_AskTodoRequest) _then) = __$AskTodoRequestCopyWithImpl;
@override @useResult
$Res call({
 String todoId, String question
});




}
/// @nodoc
class __$AskTodoRequestCopyWithImpl<$Res>
    implements _$AskTodoRequestCopyWith<$Res> {
  __$AskTodoRequestCopyWithImpl(this._self, this._then);

  final _AskTodoRequest _self;
  final $Res Function(_AskTodoRequest) _then;

/// Create a copy of AskTodoRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? todoId = null,Object? question = null,}) {
  return _then(_AskTodoRequest(
todoId: null == todoId ? _self.todoId : todoId // ignore: cast_nullable_to_non_nullable
as String,question: null == question ? _self.question : question // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$AnswerApprovalRequest {

 String get todoId;@JsonKey(unknownEnumValue: SesoriApprovalDecision.unknown) SesoriApprovalDecision get decision;/// How long [SesoriApprovalDecision.allowForTime] allows, from now and
/// never past the secret's own end; null with every other decision.
 int? get allowForSeconds;/// The user's note to Sesori, for an MCP server setup.
 String? get note;/// The key an MCP server setup signs in with, sent to the server as
/// `Authorization: Bearer <key>`.
 String? get key;/// Made up by the app for each time an MCP server setup is allowed.
/// `POST /added-mcp-servers/add/cancel` with it stops that try alone.
 String? get attemptId;

  /// Serializes this AnswerApprovalRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AnswerApprovalRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AnswerApprovalRequest&&(identical(other.todoId, _this.todoId) || other.todoId == _this.todoId)&&(identical(other.decision, _this.decision) || other.decision == _this.decision)&&(identical(other.allowForSeconds, _this.allowForSeconds) || other.allowForSeconds == _this.allowForSeconds)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.key, _this.key) || other.key == _this.key)&&(identical(other.attemptId, _this.attemptId) || other.attemptId == _this.attemptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AnswerApprovalRequest;
  return Object.hash(runtimeType,_this.todoId,_this.decision,_this.allowForSeconds,_this.note,_this.key,_this.attemptId);
}



}





/// @nodoc
@JsonSerializable()

class _AnswerApprovalRequest implements AnswerApprovalRequest {
  const _AnswerApprovalRequest({required this.todoId, @JsonKey(unknownEnumValue: SesoriApprovalDecision.unknown) required this.decision, required this.allowForSeconds, required this.note, required this.key, required this.attemptId});
  factory _AnswerApprovalRequest.fromJson(Map<String, dynamic> json) => _$AnswerApprovalRequestFromJson(json);

@override final  String todoId;
@override@JsonKey(unknownEnumValue: SesoriApprovalDecision.unknown) final  SesoriApprovalDecision decision;
/// How long [SesoriApprovalDecision.allowForTime] allows, from now and
/// never past the secret's own end; null with every other decision.
@override final  int? allowForSeconds;
/// The user's note to Sesori, for an MCP server setup.
@override final  String? note;
/// The key an MCP server setup signs in with, sent to the server as
/// `Authorization: Bearer <key>`.
@override final  String? key;
/// Made up by the app for each time an MCP server setup is allowed.
/// `POST /added-mcp-servers/add/cancel` with it stops that try alone.
@override final  String? attemptId;


@override
Map<String, dynamic> toJson() {
  return _$AnswerApprovalRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AnswerApprovalRequest&&(identical(other.todoId, todoId) || other.todoId == todoId)&&(identical(other.decision, decision) || other.decision == decision)&&(identical(other.allowForSeconds, allowForSeconds) || other.allowForSeconds == allowForSeconds)&&(identical(other.note, note) || other.note == note)&&(identical(other.key, key) || other.key == key)&&(identical(other.attemptId, attemptId) || other.attemptId == attemptId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,todoId,decision,allowForSeconds,note,key,attemptId);
}



}




SesoriTodoOutcome _$SesoriTodoOutcomeFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'done':
          return SesoriTodoDone.fromJson(
            json
          );
                case 'cantDo':
          return SesoriTodoCantDo.fromJson(
            json
          );
        
          default:
            return SesoriTodoOutcomeUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriTodoOutcome {



  /// Serializes this SesoriTodoOutcome to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriTodoOutcome);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriTodoOutcome()';
}


}

/// @nodoc
class $SesoriTodoOutcomeCopyWith<$Res>  {
$SesoriTodoOutcomeCopyWith(SesoriTodoOutcome _, $Res Function(SesoriTodoOutcome) __);
}



/// @nodoc
@JsonSerializable()

class SesoriTodoOutcomeUnknown implements SesoriTodoOutcome {
  const SesoriTodoOutcomeUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriTodoOutcomeUnknown.fromJson(Map<String, dynamic> json) => _$SesoriTodoOutcomeUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriTodoOutcomeUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriTodoOutcomeUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriTodoOutcome.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriTodoDone implements SesoriTodoOutcome {
  const SesoriTodoDone({required this.note,  String? $type}): $type = $type ?? 'done';
  factory SesoriTodoDone.fromJson(Map<String, dynamic> json) => _$SesoriTodoDoneFromJson(json);

 final  String? note;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriTodoOutcome
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriTodoDoneCopyWith<SesoriTodoDone> get copyWith => _$SesoriTodoDoneCopyWithImpl<SesoriTodoDone>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriTodoDoneToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriTodoDone&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,note);
}

@override
String toString() {
    return 'SesoriTodoOutcome.done(note: $note)';
}


}

/// @nodoc
abstract mixin class $SesoriTodoDoneCopyWith<$Res> implements $SesoriTodoOutcomeCopyWith<$Res> {
  factory $SesoriTodoDoneCopyWith(SesoriTodoDone value, $Res Function(SesoriTodoDone) _then) = _$SesoriTodoDoneCopyWithImpl;
@useResult
$Res call({
 String? note
});




}
/// @nodoc
class _$SesoriTodoDoneCopyWithImpl<$Res>
    implements $SesoriTodoDoneCopyWith<$Res> {
  _$SesoriTodoDoneCopyWithImpl(this._self, this._then);

  final SesoriTodoDone _self;
  final $Res Function(SesoriTodoDone) _then;

/// Create a copy of SesoriTodoOutcome
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? note = freezed,}) {
  return _then(SesoriTodoDone(
note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriTodoCantDo implements SesoriTodoOutcome {
  const SesoriTodoCantDo({required this.note,  String? $type}): $type = $type ?? 'cantDo';
  factory SesoriTodoCantDo.fromJson(Map<String, dynamic> json) => _$SesoriTodoCantDoFromJson(json);

 final  String note;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriTodoOutcome
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriTodoCantDoCopyWith<SesoriTodoCantDo> get copyWith => _$SesoriTodoCantDoCopyWithImpl<SesoriTodoCantDo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriTodoCantDoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriTodoCantDo&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,note);
}

@override
String toString() {
    return 'SesoriTodoOutcome.cantDo(note: $note)';
}


}

/// @nodoc
abstract mixin class $SesoriTodoCantDoCopyWith<$Res> implements $SesoriTodoOutcomeCopyWith<$Res> {
  factory $SesoriTodoCantDoCopyWith(SesoriTodoCantDo value, $Res Function(SesoriTodoCantDo) _then) = _$SesoriTodoCantDoCopyWithImpl;
@useResult
$Res call({
 String note
});




}
/// @nodoc
class _$SesoriTodoCantDoCopyWithImpl<$Res>
    implements $SesoriTodoCantDoCopyWith<$Res> {
  _$SesoriTodoCantDoCopyWithImpl(this._self, this._then);

  final SesoriTodoCantDo _self;
  final $Res Function(SesoriTodoCantDo) _then;

/// Create a copy of SesoriTodoOutcome
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? note = null,}) {
  return _then(SesoriTodoCantDo(
note: null == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

TodoSettleResult _$TodoSettleResultFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'accepted':
          return TodoSettleAccepted.fromJson(
            json
          );
                case 'alreadySettled':
          return TodoSettleAlreadySettled.fromJson(
            json
          );
                case 'tryFailed':
          return TodoSettleTryFailed.fromJson(
            json
          );
        
          default:
            return TodoSettleUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$TodoSettleResult {



  /// Serializes this TodoSettleResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TodoSettleResult);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'TodoSettleResult()';
}


}

/// @nodoc
class $TodoSettleResultCopyWith<$Res>  {
$TodoSettleResultCopyWith(TodoSettleResult _, $Res Function(TodoSettleResult) __);
}



/// @nodoc
@JsonSerializable()

class TodoSettleUnknown implements TodoSettleResult {
  const TodoSettleUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory TodoSettleUnknown.fromJson(Map<String, dynamic> json) => _$TodoSettleUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$TodoSettleUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TodoSettleUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'TodoSettleResult.unknown()';
}


}




/// @nodoc
@JsonSerializable()

class TodoSettleAccepted implements TodoSettleResult {
  const TodoSettleAccepted({ String? $type}): $type = $type ?? 'accepted';
  factory TodoSettleAccepted.fromJson(Map<String, dynamic> json) => _$TodoSettleAcceptedFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$TodoSettleAcceptedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TodoSettleAccepted);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'TodoSettleResult.accepted()';
}


}




/// @nodoc
@JsonSerializable()

class TodoSettleAlreadySettled implements TodoSettleResult {
  const TodoSettleAlreadySettled({ String? $type}): $type = $type ?? 'alreadySettled';
  factory TodoSettleAlreadySettled.fromJson(Map<String, dynamic> json) => _$TodoSettleAlreadySettledFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$TodoSettleAlreadySettledToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TodoSettleAlreadySettled);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'TodoSettleResult.alreadySettled()';
}


}




/// @nodoc
@JsonSerializable()

class TodoSettleTryFailed implements TodoSettleResult {
  const TodoSettleTryFailed({@JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) required this.problem,  String? $type}): $type = $type ?? 'tryFailed';
  factory TodoSettleTryFailed.fromJson(Map<String, dynamic> json) => _$TodoSettleTryFailedFromJson(json);

@JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) final  AddedMcpServerProblem problem;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of TodoSettleResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TodoSettleTryFailedCopyWith<TodoSettleTryFailed> get copyWith => _$TodoSettleTryFailedCopyWithImpl<TodoSettleTryFailed>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TodoSettleTryFailedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TodoSettleTryFailed&&(identical(other.problem, problem) || other.problem == problem));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,problem);
}

@override
String toString() {
    return 'TodoSettleResult.tryFailed(problem: $problem)';
}


}

/// @nodoc
abstract mixin class $TodoSettleTryFailedCopyWith<$Res> implements $TodoSettleResultCopyWith<$Res> {
  factory $TodoSettleTryFailedCopyWith(TodoSettleTryFailed value, $Res Function(TodoSettleTryFailed) _then) = _$TodoSettleTryFailedCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) AddedMcpServerProblem problem
});




}
/// @nodoc
class _$TodoSettleTryFailedCopyWithImpl<$Res>
    implements $TodoSettleTryFailedCopyWith<$Res> {
  _$TodoSettleTryFailedCopyWithImpl(this._self, this._then);

  final TodoSettleTryFailed _self;
  final $Res Function(TodoSettleTryFailed) _then;

/// Create a copy of TodoSettleResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? problem = null,}) {
  return _then(TodoSettleTryFailed(
problem: null == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as AddedMcpServerProblem,
  ));
}


}

// dart format on
