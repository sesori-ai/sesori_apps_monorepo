// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'inbox_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InboxState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'InboxState()';
}


}

/// @nodoc
class $InboxStateCopyWith<$Res>  {
$InboxStateCopyWith(InboxState _, $Res Function(InboxState) __);
}



/// @nodoc


class InboxLoading implements InboxState {
  const InboxLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'InboxState.loading()';
}


}




/// @nodoc


class InboxLoadFailed implements InboxState {
  const InboxLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'InboxState.loadFailed()';
}


}




/// @nodoc


class InboxLoaded implements InboxState {
  const InboxLoaded({required  List<SesoriInboxPage> waitingPages, required  List<SesoriInboxPage> answeredPages, required this.settledPageCount, required this.olderPages, required  List<SesoriInboxTodo> openTodos, required  List<SesoriInboxTodo> settledTodos, required this.settledTodoCount, required this.olderTodos, required  Set<InboxSettledSection> expandedSections, required  Map<String, InboxSend<String>> quickAnswers, required  Map<String, InboxSend<TodoOutcomeKind>> todoOutcomes}): _waitingPages = waitingPages,_answeredPages = answeredPages,_openTodos = openTodos,_settledTodos = settledTodos,_expandedSections = expandedSections,_quickAnswers = quickAnswers,_todoOutcomes = todoOutcomes;
  

/// The pages that wait for an answer, most urgent first, then oldest first.
 final  List<SesoriInboxPage> _waitingPages;
/// The pages that wait for an answer, most urgent first, then oldest first.
 List<SesoriInboxPage> get waitingPages {
  if (_waitingPages is EqualUnmodifiableListView) return _waitingPages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_waitingPages);
}

/// The settled pages loaded so far, newest first: answered, rejected by
/// the user, or withdrawn by Sesori.
 final  List<SesoriInboxPage> _answeredPages;
/// The settled pages loaded so far, newest first: answered, rejected by
/// the user, or withdrawn by Sesori.
 List<SesoriInboxPage> get answeredPages {
  if (_answeredPages is EqualUnmodifiableListView) return _answeredPages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_answeredPages);
}

/// How many settled pages the profile has in all, loaded or not.
 final  int settledPageCount;
/// Whether settled pages older than [answeredPages] are left to load.
 final  InboxOlder olderPages;
/// The To-dos that wait, most urgent first, then oldest first.
 final  List<SesoriInboxTodo> _openTodos;
/// The To-dos that wait, most urgent first, then oldest first.
 List<SesoriInboxTodo> get openTodos {
  if (_openTodos is EqualUnmodifiableListView) return _openTodos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_openTodos);
}

/// The settled To-dos loaded so far, newest first.
 final  List<SesoriInboxTodo> _settledTodos;
/// The settled To-dos loaded so far, newest first.
 List<SesoriInboxTodo> get settledTodos {
  if (_settledTodos is EqualUnmodifiableListView) return _settledTodos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_settledTodos);
}

/// How many settled To-dos the profile has in all, loaded or not.
 final  int settledTodoCount;
/// Whether settled To-dos older than [settledTodos] are left to load.
 final  InboxOlder olderTodos;
/// The settled lists the user unfolded; the others show only their
/// heading.
 final  Set<InboxSettledSection> _expandedSections;
/// The settled lists the user unfolded; the others show only their
/// heading.
 Set<InboxSettledSection> get expandedSections {
  if (_expandedSections is EqualUnmodifiableSetView) return _expandedSections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_expandedSections);
}

/// One-tap answers sent from the list, by page id, until the bridge takes
/// them.
 final  Map<String, InboxSend<String>> _quickAnswers;
/// One-tap answers sent from the list, by page id, until the bridge takes
/// them.
 Map<String, InboxSend<String>> get quickAnswers {
  if (_quickAnswers is EqualUnmodifiableMapView) return _quickAnswers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_quickAnswers);
}

/// To-do outcomes sent from the list, by To-do id, until the bridge takes
/// them.
 final  Map<String, InboxSend<TodoOutcomeKind>> _todoOutcomes;
/// To-do outcomes sent from the list, by To-do id, until the bridge takes
/// them.
 Map<String, InboxSend<TodoOutcomeKind>> get todoOutcomes {
  if (_todoOutcomes is EqualUnmodifiableMapView) return _todoOutcomes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_todoOutcomes);
}


/// Create a copy of InboxState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxLoadedCopyWith<InboxLoaded> get copyWith => _$InboxLoadedCopyWithImpl<InboxLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxLoaded&&const DeepCollectionEquality().equals(other.waitingPages, _waitingPages)&&const DeepCollectionEquality().equals(other.answeredPages, _answeredPages)&&(identical(other.settledPageCount, settledPageCount) || other.settledPageCount == settledPageCount)&&(identical(other.olderPages, olderPages) || other.olderPages == olderPages)&&const DeepCollectionEquality().equals(other.openTodos, _openTodos)&&const DeepCollectionEquality().equals(other.settledTodos, _settledTodos)&&(identical(other.settledTodoCount, settledTodoCount) || other.settledTodoCount == settledTodoCount)&&(identical(other.olderTodos, olderTodos) || other.olderTodos == olderTodos)&&const DeepCollectionEquality().equals(other.expandedSections, _expandedSections)&&const DeepCollectionEquality().equals(other.quickAnswers, _quickAnswers)&&const DeepCollectionEquality().equals(other.todoOutcomes, _todoOutcomes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_waitingPages),const DeepCollectionEquality().hash(_answeredPages),settledPageCount,olderPages,const DeepCollectionEquality().hash(_openTodos),const DeepCollectionEquality().hash(_settledTodos),settledTodoCount,olderTodos,const DeepCollectionEquality().hash(_expandedSections),const DeepCollectionEquality().hash(_quickAnswers),const DeepCollectionEquality().hash(_todoOutcomes));
}

@override
String toString() {
    return 'InboxState.loaded(waitingPages: $waitingPages, answeredPages: $answeredPages, settledPageCount: $settledPageCount, olderPages: $olderPages, openTodos: $openTodos, settledTodos: $settledTodos, settledTodoCount: $settledTodoCount, olderTodos: $olderTodos, expandedSections: $expandedSections, quickAnswers: $quickAnswers, todoOutcomes: $todoOutcomes)';
}


}

/// @nodoc
abstract mixin class $InboxLoadedCopyWith<$Res> implements $InboxStateCopyWith<$Res> {
  factory $InboxLoadedCopyWith(InboxLoaded value, $Res Function(InboxLoaded) _then) = _$InboxLoadedCopyWithImpl;
@useResult
$Res call({
 List<SesoriInboxPage> waitingPages, List<SesoriInboxPage> answeredPages, int settledPageCount, InboxOlder olderPages, List<SesoriInboxTodo> openTodos, List<SesoriInboxTodo> settledTodos, int settledTodoCount, InboxOlder olderTodos, Set<InboxSettledSection> expandedSections, Map<String, InboxSend<String>> quickAnswers, Map<String, InboxSend<TodoOutcomeKind>> todoOutcomes
});


$InboxOlderCopyWith<$Res> get olderPages;$InboxOlderCopyWith<$Res> get olderTodos;

}
/// @nodoc
class _$InboxLoadedCopyWithImpl<$Res>
    implements $InboxLoadedCopyWith<$Res> {
  _$InboxLoadedCopyWithImpl(this._self, this._then);

  final InboxLoaded _self;
  final $Res Function(InboxLoaded) _then;

/// Create a copy of InboxState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? waitingPages = null,Object? answeredPages = null,Object? settledPageCount = null,Object? olderPages = null,Object? openTodos = null,Object? settledTodos = null,Object? settledTodoCount = null,Object? olderTodos = null,Object? expandedSections = null,Object? quickAnswers = null,Object? todoOutcomes = null,}) {
  return _then(InboxLoaded(
waitingPages: null == waitingPages ? _self._waitingPages : waitingPages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>,answeredPages: null == answeredPages ? _self._answeredPages : answeredPages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>,settledPageCount: null == settledPageCount ? _self.settledPageCount : settledPageCount // ignore: cast_nullable_to_non_nullable
as int,olderPages: null == olderPages ? _self.olderPages : olderPages // ignore: cast_nullable_to_non_nullable
as InboxOlder,openTodos: null == openTodos ? _self._openTodos : openTodos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>,settledTodos: null == settledTodos ? _self._settledTodos : settledTodos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>,settledTodoCount: null == settledTodoCount ? _self.settledTodoCount : settledTodoCount // ignore: cast_nullable_to_non_nullable
as int,olderTodos: null == olderTodos ? _self.olderTodos : olderTodos // ignore: cast_nullable_to_non_nullable
as InboxOlder,expandedSections: null == expandedSections ? _self._expandedSections : expandedSections // ignore: cast_nullable_to_non_nullable
as Set<InboxSettledSection>,quickAnswers: null == quickAnswers ? _self._quickAnswers : quickAnswers // ignore: cast_nullable_to_non_nullable
as Map<String, InboxSend<String>>,todoOutcomes: null == todoOutcomes ? _self._todoOutcomes : todoOutcomes // ignore: cast_nullable_to_non_nullable
as Map<String, InboxSend<TodoOutcomeKind>>,
  ));
}

/// Create a copy of InboxState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InboxOlderCopyWith<$Res> get olderPages {
  
  return $InboxOlderCopyWith<$Res>(_self.olderPages, (value) {
    return _then(_self.copyWith(olderPages: value));
  });
}/// Create a copy of InboxState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InboxOlderCopyWith<$Res> get olderTodos {
  
  return $InboxOlderCopyWith<$Res>(_self.olderTodos, (value) {
    return _then(_self.copyWith(olderTodos: value));
  });
}
}

/// @nodoc
mixin _$InboxOlder {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxOlder);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'InboxOlder()';
}


}

/// @nodoc
class $InboxOlderCopyWith<$Res>  {
$InboxOlderCopyWith(InboxOlder _, $Res Function(InboxOlder) __);
}



/// @nodoc


class InboxOlderNone implements InboxOlder {
  const InboxOlderNone();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxOlderNone);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'InboxOlder.none()';
}


}




/// @nodoc


class InboxOlderAvailable implements InboxOlder {
  const InboxOlderAvailable({required this.cursor});
  

 final  String cursor;

/// Create a copy of InboxOlder
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxOlderAvailableCopyWith<InboxOlderAvailable> get copyWith => _$InboxOlderAvailableCopyWithImpl<InboxOlderAvailable>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxOlderAvailable&&(identical(other.cursor, cursor) || other.cursor == cursor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,cursor);
}

@override
String toString() {
    return 'InboxOlder.available(cursor: $cursor)';
}


}

/// @nodoc
abstract mixin class $InboxOlderAvailableCopyWith<$Res> implements $InboxOlderCopyWith<$Res> {
  factory $InboxOlderAvailableCopyWith(InboxOlderAvailable value, $Res Function(InboxOlderAvailable) _then) = _$InboxOlderAvailableCopyWithImpl;
@useResult
$Res call({
 String cursor
});




}
/// @nodoc
class _$InboxOlderAvailableCopyWithImpl<$Res>
    implements $InboxOlderAvailableCopyWith<$Res> {
  _$InboxOlderAvailableCopyWithImpl(this._self, this._then);

  final InboxOlderAvailable _self;
  final $Res Function(InboxOlderAvailable) _then;

/// Create a copy of InboxOlder
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? cursor = null,}) {
  return _then(InboxOlderAvailable(
cursor: null == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class InboxOlderLoading implements InboxOlder {
  const InboxOlderLoading({required this.cursor});
  

 final  String cursor;

/// Create a copy of InboxOlder
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxOlderLoadingCopyWith<InboxOlderLoading> get copyWith => _$InboxOlderLoadingCopyWithImpl<InboxOlderLoading>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxOlderLoading&&(identical(other.cursor, cursor) || other.cursor == cursor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,cursor);
}

@override
String toString() {
    return 'InboxOlder.loading(cursor: $cursor)';
}


}

/// @nodoc
abstract mixin class $InboxOlderLoadingCopyWith<$Res> implements $InboxOlderCopyWith<$Res> {
  factory $InboxOlderLoadingCopyWith(InboxOlderLoading value, $Res Function(InboxOlderLoading) _then) = _$InboxOlderLoadingCopyWithImpl;
@useResult
$Res call({
 String cursor
});




}
/// @nodoc
class _$InboxOlderLoadingCopyWithImpl<$Res>
    implements $InboxOlderLoadingCopyWith<$Res> {
  _$InboxOlderLoadingCopyWithImpl(this._self, this._then);

  final InboxOlderLoading _self;
  final $Res Function(InboxOlderLoading) _then;

/// Create a copy of InboxOlder
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? cursor = null,}) {
  return _then(InboxOlderLoading(
cursor: null == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class InboxOlderFailed implements InboxOlder {
  const InboxOlderFailed({required this.cursor});
  

 final  String cursor;

/// Create a copy of InboxOlder
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxOlderFailedCopyWith<InboxOlderFailed> get copyWith => _$InboxOlderFailedCopyWithImpl<InboxOlderFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxOlderFailed&&(identical(other.cursor, cursor) || other.cursor == cursor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,cursor);
}

@override
String toString() {
    return 'InboxOlder.failed(cursor: $cursor)';
}


}

/// @nodoc
abstract mixin class $InboxOlderFailedCopyWith<$Res> implements $InboxOlderCopyWith<$Res> {
  factory $InboxOlderFailedCopyWith(InboxOlderFailed value, $Res Function(InboxOlderFailed) _then) = _$InboxOlderFailedCopyWithImpl;
@useResult
$Res call({
 String cursor
});




}
/// @nodoc
class _$InboxOlderFailedCopyWithImpl<$Res>
    implements $InboxOlderFailedCopyWith<$Res> {
  _$InboxOlderFailedCopyWithImpl(this._self, this._then);

  final InboxOlderFailed _self;
  final $Res Function(InboxOlderFailed) _then;

/// Create a copy of InboxOlder
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? cursor = null,}) {
  return _then(InboxOlderFailed(
cursor: null == cursor ? _self.cursor : cursor // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$InboxSend<T> {

 T get choice;
/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxSendCopyWith<T, InboxSend<T>> get copyWith => _$InboxSendCopyWithImpl<T, InboxSend<T>>(this as InboxSend<T>, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as InboxSend<T>;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxSend<T>&&const DeepCollectionEquality().equals(other.choice, _this.choice));
}


@override
int get hashCode {
  final _this = this as InboxSend<T>;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.choice));
}

@override
String toString() {
  final _this = this as InboxSend<T>;
  return 'InboxSend<$T>(choice: ${_this.choice})';
}


}

/// @nodoc
abstract mixin class $InboxSendCopyWith<T,$Res>  {
  factory $InboxSendCopyWith(InboxSend<T> value, $Res Function(InboxSend<T>) _then) = _$InboxSendCopyWithImpl;
@useResult
$Res call({
 T choice
});




}
/// @nodoc
class _$InboxSendCopyWithImpl<T,$Res>
    implements $InboxSendCopyWith<T, $Res> {
  _$InboxSendCopyWithImpl(this._self, this._then);

  final InboxSend<T> _self;
  final $Res Function(InboxSend<T>) _then;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? choice = freezed,}) {
  return _then(_self.copyWith(
choice: freezed == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as T,
  ));
}

}



/// @nodoc


class InboxSending<T> implements InboxSend<T> {
  const InboxSending({required this.choice});
  

@override final  T choice;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxSendingCopyWith<T, InboxSending<T>> get copyWith => _$InboxSendingCopyWithImpl<T, InboxSending<T>>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxSending<T>&&const DeepCollectionEquality().equals(other.choice, choice));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(choice));
}

@override
String toString() {
    return 'InboxSend<$T>.sending(choice: $choice)';
}


}

/// @nodoc
abstract mixin class $InboxSendingCopyWith<T,$Res> implements $InboxSendCopyWith<T, $Res> {
  factory $InboxSendingCopyWith(InboxSending<T> value, $Res Function(InboxSending<T>) _then) = _$InboxSendingCopyWithImpl;
@override @useResult
$Res call({
 T choice
});




}
/// @nodoc
class _$InboxSendingCopyWithImpl<T,$Res>
    implements $InboxSendingCopyWith<T, $Res> {
  _$InboxSendingCopyWithImpl(this._self, this._then);

  final InboxSending<T> _self;
  final $Res Function(InboxSending<T>) _then;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? choice = freezed,}) {
  return _then(InboxSending<T>(
choice: freezed == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as T,
  ));
}


}

/// @nodoc


class InboxSendFailed<T> implements InboxSend<T> {
  const InboxSendFailed({required this.choice});
  

@override final  T choice;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxSendFailedCopyWith<T, InboxSendFailed<T>> get copyWith => _$InboxSendFailedCopyWithImpl<T, InboxSendFailed<T>>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxSendFailed<T>&&const DeepCollectionEquality().equals(other.choice, choice));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(choice));
}

@override
String toString() {
    return 'InboxSend<$T>.failed(choice: $choice)';
}


}

/// @nodoc
abstract mixin class $InboxSendFailedCopyWith<T,$Res> implements $InboxSendCopyWith<T, $Res> {
  factory $InboxSendFailedCopyWith(InboxSendFailed<T> value, $Res Function(InboxSendFailed<T>) _then) = _$InboxSendFailedCopyWithImpl;
@override @useResult
$Res call({
 T choice
});




}
/// @nodoc
class _$InboxSendFailedCopyWithImpl<T,$Res>
    implements $InboxSendFailedCopyWith<T, $Res> {
  _$InboxSendFailedCopyWithImpl(this._self, this._then);

  final InboxSendFailed<T> _self;
  final $Res Function(InboxSendFailed<T>) _then;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? choice = freezed,}) {
  return _then(InboxSendFailed<T>(
choice: freezed == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as T,
  ));
}


}

/// @nodoc


class InboxSendChanged<T> implements InboxSend<T> {
  const InboxSendChanged({required this.choice});
  

@override final  T choice;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxSendChangedCopyWith<T, InboxSendChanged<T>> get copyWith => _$InboxSendChangedCopyWithImpl<T, InboxSendChanged<T>>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxSendChanged<T>&&const DeepCollectionEquality().equals(other.choice, choice));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(choice));
}

@override
String toString() {
    return 'InboxSend<$T>.changed(choice: $choice)';
}


}

/// @nodoc
abstract mixin class $InboxSendChangedCopyWith<T,$Res> implements $InboxSendCopyWith<T, $Res> {
  factory $InboxSendChangedCopyWith(InboxSendChanged<T> value, $Res Function(InboxSendChanged<T>) _then) = _$InboxSendChangedCopyWithImpl;
@override @useResult
$Res call({
 T choice
});




}
/// @nodoc
class _$InboxSendChangedCopyWithImpl<T,$Res>
    implements $InboxSendChangedCopyWith<T, $Res> {
  _$InboxSendChangedCopyWithImpl(this._self, this._then);

  final InboxSendChanged<T> _self;
  final $Res Function(InboxSendChanged<T>) _then;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? choice = freezed,}) {
  return _then(InboxSendChanged<T>(
choice: freezed == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as T,
  ));
}


}

// dart format on
