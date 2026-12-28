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
  const InboxLoaded({required  List<SesoriInboxPage> waitingPages, required  List<SesoriInboxPage> answeredPages, required this.settledPageCount, required this.olderPages, required  List<SesoriInboxTodo> openTodos, required  List<SesoriInboxTodo> settledTodos, required this.settledTodoCount, required this.olderTodos, required  Set<InboxSettledSection> expandedSections, required  Map<String, InboxSend> todoOutcomes, required this.tracksRead, required this.handsOver, required  List<SesoriInboxPage> handedOverPages, required  List<SesoriInboxTodo> handedOverTodos}): _waitingPages = waitingPages,_answeredPages = answeredPages,_openTodos = openTodos,_settledTodos = settledTodos,_expandedSections = expandedSections,_todoOutcomes = todoOutcomes,_handedOverPages = handedOverPages,_handedOverTodos = handedOverTodos;
  

/// The pages that wait for an answer, most urgent first, then oldest first.
 final  List<SesoriInboxPage> _waitingPages;
/// The pages that wait for an answer, most urgent first, then oldest first.
 List<SesoriInboxPage> get waitingPages {
  if (_waitingPages is EqualUnmodifiableListView) return _waitingPages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_waitingPages);
}

/// The settled pages loaded so far, newest first: answered, rejected by
/// the user, or withdrawn by Sesori. Some may still be in
/// [handedOverPages]; the Answered list shows the others.
 final  List<SesoriInboxPage> _answeredPages;
/// The settled pages loaded so far, newest first: answered, rejected by
/// the user, or withdrawn by Sesori. Some may still be in
/// [handedOverPages]; the Answered list shows the others.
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

/// The settled To-dos loaded so far, newest first. Some may still be in
/// [handedOverTodos]; the Closed list shows the others.
 final  List<SesoriInboxTodo> _settledTodos;
/// The settled To-dos loaded so far, newest first. Some may still be in
/// [handedOverTodos]; the Closed list shows the others.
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

/// To-do outcomes sent from the list, by To-do id, until the bridge takes
/// them.
 final  Map<String, InboxSend> _todoOutcomes;
/// To-do outcomes sent from the list, by To-do id, until the bridge takes
/// them.
 Map<String, InboxSend> get todoOutcomes {
  if (_todoOutcomes is EqualUnmodifiableMapView) return _todoOutcomes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_todoOutcomes);
}

/// Whether the bridge keeps read state. One that doesn't sends no
/// `readAt`, so nothing shows unread and nothing is marked read.
 final  bool tracksRead;
/// Whether the bridge says which settled items Sesori or an agent still
/// acts on. One that doesn't lists none in [handedOverPages] and
/// [handedOverTodos].
 final  bool handsOver;
/// The pages and To-dos Sesori or an agent still acts on, all of them:
/// settled ones, and those the user sent back without ending them.
 final  List<SesoriInboxPage> _handedOverPages;
/// The pages and To-dos Sesori or an agent still acts on, all of them:
/// settled ones, and those the user sent back without ending them.
 List<SesoriInboxPage> get handedOverPages {
  if (_handedOverPages is EqualUnmodifiableListView) return _handedOverPages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_handedOverPages);
}

 final  List<SesoriInboxTodo> _handedOverTodos;
 List<SesoriInboxTodo> get handedOverTodos {
  if (_handedOverTodos is EqualUnmodifiableListView) return _handedOverTodos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_handedOverTodos);
}


/// Create a copy of InboxState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxLoadedCopyWith<InboxLoaded> get copyWith => _$InboxLoadedCopyWithImpl<InboxLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxLoaded&&const DeepCollectionEquality().equals(other.waitingPages, _waitingPages)&&const DeepCollectionEquality().equals(other.answeredPages, _answeredPages)&&(identical(other.settledPageCount, settledPageCount) || other.settledPageCount == settledPageCount)&&(identical(other.olderPages, olderPages) || other.olderPages == olderPages)&&const DeepCollectionEquality().equals(other.openTodos, _openTodos)&&const DeepCollectionEquality().equals(other.settledTodos, _settledTodos)&&(identical(other.settledTodoCount, settledTodoCount) || other.settledTodoCount == settledTodoCount)&&(identical(other.olderTodos, olderTodos) || other.olderTodos == olderTodos)&&const DeepCollectionEquality().equals(other.expandedSections, _expandedSections)&&const DeepCollectionEquality().equals(other.todoOutcomes, _todoOutcomes)&&(identical(other.tracksRead, tracksRead) || other.tracksRead == tracksRead)&&(identical(other.handsOver, handsOver) || other.handsOver == handsOver)&&const DeepCollectionEquality().equals(other.handedOverPages, _handedOverPages)&&const DeepCollectionEquality().equals(other.handedOverTodos, _handedOverTodos));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_waitingPages),const DeepCollectionEquality().hash(_answeredPages),settledPageCount,olderPages,const DeepCollectionEquality().hash(_openTodos),const DeepCollectionEquality().hash(_settledTodos),settledTodoCount,olderTodos,const DeepCollectionEquality().hash(_expandedSections),const DeepCollectionEquality().hash(_todoOutcomes),tracksRead,handsOver,const DeepCollectionEquality().hash(_handedOverPages),const DeepCollectionEquality().hash(_handedOverTodos));
}

@override
String toString() {
    return 'InboxState.loaded(waitingPages: $waitingPages, answeredPages: $answeredPages, settledPageCount: $settledPageCount, olderPages: $olderPages, openTodos: $openTodos, settledTodos: $settledTodos, settledTodoCount: $settledTodoCount, olderTodos: $olderTodos, expandedSections: $expandedSections, todoOutcomes: $todoOutcomes, tracksRead: $tracksRead, handsOver: $handsOver, handedOverPages: $handedOverPages, handedOverTodos: $handedOverTodos)';
}


}

/// @nodoc
abstract mixin class $InboxLoadedCopyWith<$Res> implements $InboxStateCopyWith<$Res> {
  factory $InboxLoadedCopyWith(InboxLoaded value, $Res Function(InboxLoaded) _then) = _$InboxLoadedCopyWithImpl;
@useResult
$Res call({
 List<SesoriInboxPage> waitingPages, List<SesoriInboxPage> answeredPages, int settledPageCount, InboxOlder olderPages, List<SesoriInboxTodo> openTodos, List<SesoriInboxTodo> settledTodos, int settledTodoCount, InboxOlder olderTodos, Set<InboxSettledSection> expandedSections, Map<String, InboxSend> todoOutcomes, bool tracksRead, bool handsOver, List<SesoriInboxPage> handedOverPages, List<SesoriInboxTodo> handedOverTodos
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
@pragma('vm:prefer-inline') $Res call({Object? waitingPages = null,Object? answeredPages = null,Object? settledPageCount = null,Object? olderPages = null,Object? openTodos = null,Object? settledTodos = null,Object? settledTodoCount = null,Object? olderTodos = null,Object? expandedSections = null,Object? todoOutcomes = null,Object? tracksRead = null,Object? handsOver = null,Object? handedOverPages = null,Object? handedOverTodos = null,}) {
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
as Set<InboxSettledSection>,todoOutcomes: null == todoOutcomes ? _self._todoOutcomes : todoOutcomes // ignore: cast_nullable_to_non_nullable
as Map<String, InboxSend>,tracksRead: null == tracksRead ? _self.tracksRead : tracksRead // ignore: cast_nullable_to_non_nullable
as bool,handsOver: null == handsOver ? _self.handsOver : handsOver // ignore: cast_nullable_to_non_nullable
as bool,handedOverPages: null == handedOverPages ? _self._handedOverPages : handedOverPages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>,handedOverTodos: null == handedOverTodos ? _self._handedOverTodos : handedOverTodos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>,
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
mixin _$InboxSend {

 TodoOutcomeKind get choice;
/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxSendCopyWith<InboxSend> get copyWith => _$InboxSendCopyWithImpl<InboxSend>(this as InboxSend, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as InboxSend;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxSend&&(identical(other.choice, _this.choice) || other.choice == _this.choice));
}


@override
int get hashCode {
  final _this = this as InboxSend;
  return Object.hash(runtimeType,_this.choice);
}

@override
String toString() {
  final _this = this as InboxSend;
  return 'InboxSend(choice: ${_this.choice})';
}


}

/// @nodoc
abstract mixin class $InboxSendCopyWith<$Res>  {
  factory $InboxSendCopyWith(InboxSend value, $Res Function(InboxSend) _then) = _$InboxSendCopyWithImpl;
@useResult
$Res call({
 TodoOutcomeKind choice
});




}
/// @nodoc
class _$InboxSendCopyWithImpl<$Res>
    implements $InboxSendCopyWith<$Res> {
  _$InboxSendCopyWithImpl(this._self, this._then);

  final InboxSend _self;
  final $Res Function(InboxSend) _then;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? choice = null,}) {
  return _then(_self.copyWith(
choice: null == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as TodoOutcomeKind,
  ));
}

}



/// @nodoc


class InboxSending implements InboxSend {
  const InboxSending({required this.choice});
  

@override final  TodoOutcomeKind choice;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxSendingCopyWith<InboxSending> get copyWith => _$InboxSendingCopyWithImpl<InboxSending>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxSending&&(identical(other.choice, choice) || other.choice == choice));
}


@override
int get hashCode {
    return Object.hash(runtimeType,choice);
}

@override
String toString() {
    return 'InboxSend.sending(choice: $choice)';
}


}

/// @nodoc
abstract mixin class $InboxSendingCopyWith<$Res> implements $InboxSendCopyWith<$Res> {
  factory $InboxSendingCopyWith(InboxSending value, $Res Function(InboxSending) _then) = _$InboxSendingCopyWithImpl;
@override @useResult
$Res call({
 TodoOutcomeKind choice
});




}
/// @nodoc
class _$InboxSendingCopyWithImpl<$Res>
    implements $InboxSendingCopyWith<$Res> {
  _$InboxSendingCopyWithImpl(this._self, this._then);

  final InboxSending _self;
  final $Res Function(InboxSending) _then;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? choice = null,}) {
  return _then(InboxSending(
choice: null == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as TodoOutcomeKind,
  ));
}


}

/// @nodoc


class InboxSendFailed implements InboxSend {
  const InboxSendFailed({required this.choice});
  

@override final  TodoOutcomeKind choice;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxSendFailedCopyWith<InboxSendFailed> get copyWith => _$InboxSendFailedCopyWithImpl<InboxSendFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxSendFailed&&(identical(other.choice, choice) || other.choice == choice));
}


@override
int get hashCode {
    return Object.hash(runtimeType,choice);
}

@override
String toString() {
    return 'InboxSend.failed(choice: $choice)';
}


}

/// @nodoc
abstract mixin class $InboxSendFailedCopyWith<$Res> implements $InboxSendCopyWith<$Res> {
  factory $InboxSendFailedCopyWith(InboxSendFailed value, $Res Function(InboxSendFailed) _then) = _$InboxSendFailedCopyWithImpl;
@override @useResult
$Res call({
 TodoOutcomeKind choice
});




}
/// @nodoc
class _$InboxSendFailedCopyWithImpl<$Res>
    implements $InboxSendFailedCopyWith<$Res> {
  _$InboxSendFailedCopyWithImpl(this._self, this._then);

  final InboxSendFailed _self;
  final $Res Function(InboxSendFailed) _then;

/// Create a copy of InboxSend
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? choice = null,}) {
  return _then(InboxSendFailed(
choice: null == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as TodoOutcomeKind,
  ));
}


}

// dart format on
