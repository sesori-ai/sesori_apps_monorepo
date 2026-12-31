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
  const InboxLoaded({required  List<SesoriInboxPage> waitingPages, required  List<SesoriInboxPage> answeredPages, required this.olderPages, required  List<SesoriInboxTodo> openTodos, required  List<SesoriInboxTodo> settledTodos, required this.olderTodos, required this.filter, required this.itemFilter, required  Map<String, InboxSend> todoOutcomes, required this.tracksRead, required this.handsOver, required  List<SesoriInboxPage> handedOverPages, required  List<SesoriInboxTodo> handedOverTodos}): _waitingPages = waitingPages,_answeredPages = answeredPages,_openTodos = openTodos,_settledTodos = settledTodos,_todoOutcomes = todoOutcomes,_handedOverPages = handedOverPages,_handedOverTodos = handedOverTodos;
  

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
/// [handedOverPages]; Done shows the others.
 final  List<SesoriInboxPage> _answeredPages;
/// The settled pages loaded so far, newest first: answered, rejected by
/// the user, or withdrawn by Sesori. Some may still be in
/// [handedOverPages]; Done shows the others.
 List<SesoriInboxPage> get answeredPages {
  if (_answeredPages is EqualUnmodifiableListView) return _answeredPages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_answeredPages);
}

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
/// [handedOverTodos]; Done shows the others.
 final  List<SesoriInboxTodo> _settledTodos;
/// The settled To-dos loaded so far, newest first. Some may still be in
/// [handedOverTodos]; Done shows the others.
 List<SesoriInboxTodo> get settledTodos {
  if (_settledTodos is EqualUnmodifiableListView) return _settledTodos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_settledTodos);
}

/// Whether settled To-dos older than [settledTodos] are left to load.
 final  InboxOlder olderTodos;
/// Which items the Inbox lists. Only the user changes it, here or with a
/// card in the chat; a reload keeps it, and it is stored nowhere.
 final  InboxFilter filter;
/// Which of [filter]'s items show. Every list and count here follows it;
/// the Inbox badge does not. Kept and changed as [filter] is.
 final  InboxItemFilter itemFilter;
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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxLoaded&&const DeepCollectionEquality().equals(other.waitingPages, _waitingPages)&&const DeepCollectionEquality().equals(other.answeredPages, _answeredPages)&&(identical(other.olderPages, olderPages) || other.olderPages == olderPages)&&const DeepCollectionEquality().equals(other.openTodos, _openTodos)&&const DeepCollectionEquality().equals(other.settledTodos, _settledTodos)&&(identical(other.olderTodos, olderTodos) || other.olderTodos == olderTodos)&&(identical(other.filter, filter) || other.filter == filter)&&(identical(other.itemFilter, itemFilter) || other.itemFilter == itemFilter)&&const DeepCollectionEquality().equals(other.todoOutcomes, _todoOutcomes)&&(identical(other.tracksRead, tracksRead) || other.tracksRead == tracksRead)&&(identical(other.handsOver, handsOver) || other.handsOver == handsOver)&&const DeepCollectionEquality().equals(other.handedOverPages, _handedOverPages)&&const DeepCollectionEquality().equals(other.handedOverTodos, _handedOverTodos));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_waitingPages),const DeepCollectionEquality().hash(_answeredPages),olderPages,const DeepCollectionEquality().hash(_openTodos),const DeepCollectionEquality().hash(_settledTodos),olderTodos,filter,itemFilter,const DeepCollectionEquality().hash(_todoOutcomes),tracksRead,handsOver,const DeepCollectionEquality().hash(_handedOverPages),const DeepCollectionEquality().hash(_handedOverTodos));
}

@override
String toString() {
    return 'InboxState.loaded(waitingPages: $waitingPages, answeredPages: $answeredPages, olderPages: $olderPages, openTodos: $openTodos, settledTodos: $settledTodos, olderTodos: $olderTodos, filter: $filter, itemFilter: $itemFilter, todoOutcomes: $todoOutcomes, tracksRead: $tracksRead, handsOver: $handsOver, handedOverPages: $handedOverPages, handedOverTodos: $handedOverTodos)';
}


}

/// @nodoc
abstract mixin class $InboxLoadedCopyWith<$Res> implements $InboxStateCopyWith<$Res> {
  factory $InboxLoadedCopyWith(InboxLoaded value, $Res Function(InboxLoaded) _then) = _$InboxLoadedCopyWithImpl;
@useResult
$Res call({
 List<SesoriInboxPage> waitingPages, List<SesoriInboxPage> answeredPages, InboxOlder olderPages, List<SesoriInboxTodo> openTodos, List<SesoriInboxTodo> settledTodos, InboxOlder olderTodos, InboxFilter filter, InboxItemFilter itemFilter, Map<String, InboxSend> todoOutcomes, bool tracksRead, bool handsOver, List<SesoriInboxPage> handedOverPages, List<SesoriInboxTodo> handedOverTodos
});


$InboxOlderCopyWith<$Res> get olderPages;$InboxOlderCopyWith<$Res> get olderTodos;$InboxItemFilterCopyWith<$Res> get itemFilter;

}
/// @nodoc
class _$InboxLoadedCopyWithImpl<$Res>
    implements $InboxLoadedCopyWith<$Res> {
  _$InboxLoadedCopyWithImpl(this._self, this._then);

  final InboxLoaded _self;
  final $Res Function(InboxLoaded) _then;

/// Create a copy of InboxState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? waitingPages = null,Object? answeredPages = null,Object? olderPages = null,Object? openTodos = null,Object? settledTodos = null,Object? olderTodos = null,Object? filter = null,Object? itemFilter = null,Object? todoOutcomes = null,Object? tracksRead = null,Object? handsOver = null,Object? handedOverPages = null,Object? handedOverTodos = null,}) {
  return _then(InboxLoaded(
waitingPages: null == waitingPages ? _self._waitingPages : waitingPages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>,answeredPages: null == answeredPages ? _self._answeredPages : answeredPages // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxPage>,olderPages: null == olderPages ? _self.olderPages : olderPages // ignore: cast_nullable_to_non_nullable
as InboxOlder,openTodos: null == openTodos ? _self._openTodos : openTodos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>,settledTodos: null == settledTodos ? _self._settledTodos : settledTodos // ignore: cast_nullable_to_non_nullable
as List<SesoriInboxTodo>,olderTodos: null == olderTodos ? _self.olderTodos : olderTodos // ignore: cast_nullable_to_non_nullable
as InboxOlder,filter: null == filter ? _self.filter : filter // ignore: cast_nullable_to_non_nullable
as InboxFilter,itemFilter: null == itemFilter ? _self.itemFilter : itemFilter // ignore: cast_nullable_to_non_nullable
as InboxItemFilter,todoOutcomes: null == todoOutcomes ? _self._todoOutcomes : todoOutcomes // ignore: cast_nullable_to_non_nullable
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
}/// Create a copy of InboxState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InboxItemFilterCopyWith<$Res> get itemFilter {
  
  return $InboxItemFilterCopyWith<$Res>(_self.itemFilter, (value) {
    return _then(_self.copyWith(itemFilter: value));
  });
}
}

/// @nodoc
mixin _$InboxItemFilter {

/// The one type to show, or null for all.
 InboxItemType? get type; InboxAgentFilter get agent;/// The one priority to show, or null for all.
 SesoriInboxPriority? get priority;
/// Create a copy of InboxItemFilter
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxItemFilterCopyWith<InboxItemFilter> get copyWith => _$InboxItemFilterCopyWithImpl<InboxItemFilter>(this as InboxItemFilter, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as InboxItemFilter;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxItemFilter&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.agent, _this.agent) || other.agent == _this.agent)&&(identical(other.priority, _this.priority) || other.priority == _this.priority));
}


@override
int get hashCode {
  final _this = this as InboxItemFilter;
  return Object.hash(runtimeType,_this.type,_this.agent,_this.priority);
}

@override
String toString() {
  final _this = this as InboxItemFilter;
  return 'InboxItemFilter(type: ${_this.type}, agent: ${_this.agent}, priority: ${_this.priority})';
}


}

/// @nodoc
abstract mixin class $InboxItemFilterCopyWith<$Res>  {
  factory $InboxItemFilterCopyWith(InboxItemFilter value, $Res Function(InboxItemFilter) _then) = _$InboxItemFilterCopyWithImpl;
@useResult
$Res call({
 InboxItemType? type, InboxAgentFilter agent, SesoriInboxPriority? priority
});


$InboxAgentFilterCopyWith<$Res> get agent;

}
/// @nodoc
class _$InboxItemFilterCopyWithImpl<$Res>
    implements $InboxItemFilterCopyWith<$Res> {
  _$InboxItemFilterCopyWithImpl(this._self, this._then);

  final InboxItemFilter _self;
  final $Res Function(InboxItemFilter) _then;

/// Create a copy of InboxItemFilter
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = freezed,Object? agent = null,Object? priority = freezed,}) {
  return _then(InboxItemFilter(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as InboxItemType?,agent: null == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as InboxAgentFilter,priority: freezed == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as SesoriInboxPriority?,
  ));
}
/// Create a copy of InboxItemFilter
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InboxAgentFilterCopyWith<$Res> get agent {
  
  return $InboxAgentFilterCopyWith<$Res>(_self.agent, (value) {
    return _then(_self.copyWith(agent: value));
  });
}
}



/// @nodoc


class _InboxItemFilter extends InboxItemFilter {
  const _InboxItemFilter({required this.type, required this.agent, required this.priority}): super._();
  

/// The one type to show, or null for all.
@override final  InboxItemType? type;
@override final  InboxAgentFilter agent;
/// The one priority to show, or null for all.
@override final  SesoriInboxPriority? priority;

/// Create a copy of InboxItemFilter
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InboxItemFilterCopyWith<_InboxItemFilter> get copyWith => __$InboxItemFilterCopyWithImpl<_InboxItemFilter>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _InboxItemFilter&&(identical(other.type, type) || other.type == type)&&(identical(other.agent, agent) || other.agent == agent)&&(identical(other.priority, priority) || other.priority == priority));
}


@override
int get hashCode {
    return Object.hash(runtimeType,type,agent,priority);
}

@override
String toString() {
    return 'InboxItemFilter(type: $type, agent: $agent, priority: $priority)';
}


}

/// @nodoc
abstract mixin class _$InboxItemFilterCopyWith<$Res> implements $InboxItemFilterCopyWith<$Res> {
  factory _$InboxItemFilterCopyWith(_InboxItemFilter value, $Res Function(_InboxItemFilter) _then) = __$InboxItemFilterCopyWithImpl;
@override @useResult
$Res call({
 InboxItemType? type, InboxAgentFilter agent, SesoriInboxPriority? priority
});


@override $InboxAgentFilterCopyWith<$Res> get agent;

}
/// @nodoc
class __$InboxItemFilterCopyWithImpl<$Res>
    implements _$InboxItemFilterCopyWith<$Res> {
  __$InboxItemFilterCopyWithImpl(this._self, this._then);

  final _InboxItemFilter _self;
  final $Res Function(_InboxItemFilter) _then;

/// Create a copy of InboxItemFilter
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = freezed,Object? agent = null,Object? priority = freezed,}) {
  return _then(_InboxItemFilter(
type: freezed == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as InboxItemType?,agent: null == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as InboxAgentFilter,priority: freezed == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as SesoriInboxPriority?,
  ));
}

/// Create a copy of InboxItemFilter
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InboxAgentFilterCopyWith<$Res> get agent {
  
  return $InboxAgentFilterCopyWith<$Res>(_self.agent, (value) {
    return _then(_self.copyWith(agent: value));
  });
}
}

/// @nodoc
mixin _$InboxAgentFilter {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxAgentFilter);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'InboxAgentFilter()';
}


}

/// @nodoc
class $InboxAgentFilterCopyWith<$Res>  {
$InboxAgentFilterCopyWith(InboxAgentFilter _, $Res Function(InboxAgentFilter) __);
}



/// @nodoc


class InboxAgentFilterEveryone implements InboxAgentFilter {
  const InboxAgentFilterEveryone();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxAgentFilterEveryone);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'InboxAgentFilter.everyone()';
}


}




/// @nodoc


class InboxAgentFilterSesori implements InboxAgentFilter {
  const InboxAgentFilterSesori();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxAgentFilterSesori);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'InboxAgentFilter.sesori()';
}


}




/// @nodoc


class InboxAgentFilterAgent implements InboxAgentFilter {
  const InboxAgentFilterAgent({required this.agent});
  

 final  SesoriInboxAgentTag agent;

/// Create a copy of InboxAgentFilter
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InboxAgentFilterAgentCopyWith<InboxAgentFilterAgent> get copyWith => _$InboxAgentFilterAgentCopyWithImpl<InboxAgentFilterAgent>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is InboxAgentFilterAgent&&(identical(other.agent, agent) || other.agent == agent));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agent);
}

@override
String toString() {
    return 'InboxAgentFilter.agent(agent: $agent)';
}


}

/// @nodoc
abstract mixin class $InboxAgentFilterAgentCopyWith<$Res> implements $InboxAgentFilterCopyWith<$Res> {
  factory $InboxAgentFilterAgentCopyWith(InboxAgentFilterAgent value, $Res Function(InboxAgentFilterAgent) _then) = _$InboxAgentFilterAgentCopyWithImpl;
@useResult
$Res call({
 SesoriInboxAgentTag agent
});


$SesoriInboxAgentTagCopyWith<$Res> get agent;

}
/// @nodoc
class _$InboxAgentFilterAgentCopyWithImpl<$Res>
    implements $InboxAgentFilterAgentCopyWith<$Res> {
  _$InboxAgentFilterAgentCopyWithImpl(this._self, this._then);

  final InboxAgentFilterAgent _self;
  final $Res Function(InboxAgentFilterAgent) _then;

/// Create a copy of InboxAgentFilter
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agent = null,}) {
  return _then(InboxAgentFilterAgent(
agent: null == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as SesoriInboxAgentTag,
  ));
}

/// Create a copy of InboxAgentFilter
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriInboxAgentTagCopyWith<$Res> get agent {
  
  return $SesoriInboxAgentTagCopyWith<$Res>(_self.agent, (value) {
    return _then(_self.copyWith(agent: value));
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
