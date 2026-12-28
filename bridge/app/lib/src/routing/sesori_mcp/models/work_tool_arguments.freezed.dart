// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'work_tool_arguments.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ListWorkArguments {

@JsonKey(name: "agent_id") String? get agentId;@JsonKey(name: "include_completed") bool get includeCompleted;





@override
String toString() {
  final _this = this as ListWorkArguments;
  return 'ListWorkArguments(agentId: ${_this.agentId}, includeCompleted: ${_this.includeCompleted})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _ListWorkArguments implements ListWorkArguments {
  const _ListWorkArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "include_completed") this.includeCompleted = false});
  factory _ListWorkArguments.fromJson(Map<String, dynamic> json) => _$ListWorkArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override@JsonKey(name: "include_completed") final  bool includeCompleted;






@override
String toString() {
    return 'ListWorkArguments(agentId: $agentId, includeCompleted: $includeCompleted)';
}


}





/// @nodoc
mixin _$WorkItemArguments {

@JsonKey(name: "agent_id") String? get agentId;@JsonKey(name: "item_id") String get itemId;





@override
String toString() {
  final _this = this as WorkItemArguments;
  return 'WorkItemArguments(agentId: ${_this.agentId}, itemId: ${_this.itemId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _WorkItemArguments implements WorkItemArguments {
  const _WorkItemArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "item_id") required this.itemId});
  factory _WorkItemArguments.fromJson(Map<String, dynamic> json) => _$WorkItemArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override@JsonKey(name: "item_id") final  String itemId;






@override
String toString() {
    return 'WorkItemArguments(agentId: $agentId, itemId: $itemId)';
}


}





/// @nodoc
mixin _$AddWorkItemArguments {

@JsonKey(name: "agent_id") String? get agentId; String get name; String? get summary; String? get details; List<String>? get subtasks;





@override
String toString() {
  final _this = this as AddWorkItemArguments;
  return 'AddWorkItemArguments(agentId: ${_this.agentId}, name: ${_this.name}, summary: ${_this.summary}, details: ${_this.details}, subtasks: ${_this.subtasks})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _AddWorkItemArguments implements AddWorkItemArguments {
  const _AddWorkItemArguments({@JsonKey(name: "agent_id") required this.agentId, required this.name, required this.summary, required this.details, required  List<String>? subtasks}): _subtasks = subtasks;
  factory _AddWorkItemArguments.fromJson(Map<String, dynamic> json) => _$AddWorkItemArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override final  String name;
@override final  String? summary;
@override final  String? details;
 final  List<String>? _subtasks;
@override List<String>? get subtasks {
  final value = _subtasks;
  if (value == null) return null;
  if (_subtasks is EqualUnmodifiableListView) return _subtasks;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}







@override
String toString() {
    return 'AddWorkItemArguments(agentId: $agentId, name: $name, summary: $summary, details: $details, subtasks: $subtasks)';
}


}





/// @nodoc
mixin _$UpdateWorkItemArguments {

@JsonKey(name: "agent_id") String? get agentId;@JsonKey(name: "item_id") String get itemId; String? get name; String? get summary; String? get details;





@override
String toString() {
  final _this = this as UpdateWorkItemArguments;
  return 'UpdateWorkItemArguments(agentId: ${_this.agentId}, itemId: ${_this.itemId}, name: ${_this.name}, summary: ${_this.summary}, details: ${_this.details})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UpdateWorkItemArguments implements UpdateWorkItemArguments {
  const _UpdateWorkItemArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "item_id") required this.itemId, required this.name, required this.summary, required this.details});
  factory _UpdateWorkItemArguments.fromJson(Map<String, dynamic> json) => _$UpdateWorkItemArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override@JsonKey(name: "item_id") final  String itemId;
@override final  String? name;
@override final  String? summary;
@override final  String? details;






@override
String toString() {
    return 'UpdateWorkItemArguments(agentId: $agentId, itemId: $itemId, name: $name, summary: $summary, details: $details)';
}


}





/// @nodoc
mixin _$CompleteWorkItemArguments {

@JsonKey(name: "agent_id") String? get agentId;@JsonKey(name: "item_id") String? get itemId;@JsonKey(name: "item_ids") List<String>? get itemIds; String? get note;





@override
String toString() {
  final _this = this as CompleteWorkItemArguments;
  return 'CompleteWorkItemArguments(agentId: ${_this.agentId}, itemId: ${_this.itemId}, itemIds: ${_this.itemIds}, note: ${_this.note})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _CompleteWorkItemArguments implements CompleteWorkItemArguments {
  const _CompleteWorkItemArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "item_id") required this.itemId, @JsonKey(name: "item_ids") required  List<String>? itemIds, required this.note}): _itemIds = itemIds;
  factory _CompleteWorkItemArguments.fromJson(Map<String, dynamic> json) => _$CompleteWorkItemArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override@JsonKey(name: "item_id") final  String? itemId;
 final  List<String>? _itemIds;
@override@JsonKey(name: "item_ids") List<String>? get itemIds {
  final value = _itemIds;
  if (value == null) return null;
  if (_itemIds is EqualUnmodifiableListView) return _itemIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? note;






@override
String toString() {
    return 'CompleteWorkItemArguments(agentId: $agentId, itemId: $itemId, itemIds: $itemIds, note: $note)';
}


}





/// @nodoc
mixin _$AddSubtaskArguments {

@JsonKey(name: "agent_id") String? get agentId;@JsonKey(name: "item_id") String get itemId; String get text;





@override
String toString() {
  final _this = this as AddSubtaskArguments;
  return 'AddSubtaskArguments(agentId: ${_this.agentId}, itemId: ${_this.itemId}, text: ${_this.text})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _AddSubtaskArguments implements AddSubtaskArguments {
  const _AddSubtaskArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "item_id") required this.itemId, required this.text});
  factory _AddSubtaskArguments.fromJson(Map<String, dynamic> json) => _$AddSubtaskArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override@JsonKey(name: "item_id") final  String itemId;
@override final  String text;






@override
String toString() {
    return 'AddSubtaskArguments(agentId: $agentId, itemId: $itemId, text: $text)';
}


}





/// @nodoc
mixin _$SubtaskArguments {

@JsonKey(name: "agent_id") String? get agentId;@JsonKey(name: "item_id") String get itemId;@JsonKey(name: "subtask_id") String get subtaskId;





@override
String toString() {
  final _this = this as SubtaskArguments;
  return 'SubtaskArguments(agentId: ${_this.agentId}, itemId: ${_this.itemId}, subtaskId: ${_this.subtaskId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _SubtaskArguments implements SubtaskArguments {
  const _SubtaskArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "item_id") required this.itemId, @JsonKey(name: "subtask_id") required this.subtaskId});
  factory _SubtaskArguments.fromJson(Map<String, dynamic> json) => _$SubtaskArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override@JsonKey(name: "item_id") final  String itemId;
@override@JsonKey(name: "subtask_id") final  String subtaskId;






@override
String toString() {
    return 'SubtaskArguments(agentId: $agentId, itemId: $itemId, subtaskId: $subtaskId)';
}


}





/// @nodoc
mixin _$UpdateSubtaskArguments {

@JsonKey(name: "agent_id") String? get agentId;@JsonKey(name: "item_id") String get itemId;@JsonKey(name: "subtask_id") String get subtaskId; String get text;





@override
String toString() {
  final _this = this as UpdateSubtaskArguments;
  return 'UpdateSubtaskArguments(agentId: ${_this.agentId}, itemId: ${_this.itemId}, subtaskId: ${_this.subtaskId}, text: ${_this.text})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UpdateSubtaskArguments implements UpdateSubtaskArguments {
  const _UpdateSubtaskArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "item_id") required this.itemId, @JsonKey(name: "subtask_id") required this.subtaskId, required this.text});
  factory _UpdateSubtaskArguments.fromJson(Map<String, dynamic> json) => _$UpdateSubtaskArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override@JsonKey(name: "item_id") final  String itemId;
@override@JsonKey(name: "subtask_id") final  String subtaskId;
@override final  String text;






@override
String toString() {
    return 'UpdateSubtaskArguments(agentId: $agentId, itemId: $itemId, subtaskId: $subtaskId, text: $text)';
}


}





/// @nodoc
mixin _$BlockWorkItemArguments {

@JsonKey(name: "agent_id") String? get agentId;@JsonKey(name: "item_id") String get itemId; String get reason;/// Null or empty when Sesori decides.
@JsonKey(name: "waiting_on") List<WorkLinkArgument>? get waitingOn;





@override
String toString() {
  final _this = this as BlockWorkItemArguments;
  return 'BlockWorkItemArguments(agentId: ${_this.agentId}, itemId: ${_this.itemId}, reason: ${_this.reason}, waitingOn: ${_this.waitingOn})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _BlockWorkItemArguments implements BlockWorkItemArguments {
  const _BlockWorkItemArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "item_id") required this.itemId, required this.reason, @JsonKey(name: "waiting_on") required  List<WorkLinkArgument>? waitingOn}): _waitingOn = waitingOn;
  factory _BlockWorkItemArguments.fromJson(Map<String, dynamic> json) => _$BlockWorkItemArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override@JsonKey(name: "item_id") final  String itemId;
@override final  String reason;
/// Null or empty when Sesori decides.
 final  List<WorkLinkArgument>? _waitingOn;
/// Null or empty when Sesori decides.
@override@JsonKey(name: "waiting_on") List<WorkLinkArgument>? get waitingOn {
  final value = _waitingOn;
  if (value == null) return null;
  if (_waitingOn is EqualUnmodifiableListView) return _waitingOn;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}







@override
String toString() {
    return 'BlockWorkItemArguments(agentId: $agentId, itemId: $itemId, reason: $reason, waitingOn: $waitingOn)';
}


}




WorkLinkArgument _$WorkLinkArgumentFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'work_item':
          return WorkItemLinkArgument.fromJson(
            json
          );
                case 'todo':
          return TodoLinkArgument.fromJson(
            json
          );
                case 'question_page':
          return QuestionPageLinkArgument.fromJson(
            json
          );
                case 'time':
          return TimeLinkArgument.fromJson(
            json
          );
                case 'pull_request':
          return PullRequestLinkArgument.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'WorkLinkArgument',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$WorkLinkArgument {







@override
String toString() {
    return 'WorkLinkArgument()';
}


}





/// @nodoc
@JsonSerializable(createToJson: false)

class WorkItemLinkArgument implements WorkLinkArgument {
  const WorkItemLinkArgument({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "item_id") required this.itemId,  String? $type}): $type = $type ?? 'work_item';
  factory WorkItemLinkArgument.fromJson(Map<String, dynamic> json) => _$WorkItemLinkArgumentFromJson(json);

@JsonKey(name: "agent_id") final  String? agentId;
@JsonKey(name: "item_id") final  String itemId;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WorkLinkArgument.workItem(agentId: $agentId, itemId: $itemId)';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class TodoLinkArgument implements WorkLinkArgument {
  const TodoLinkArgument({@JsonKey(name: "todo_id") required this.todoId,  String? $type}): $type = $type ?? 'todo';
  factory TodoLinkArgument.fromJson(Map<String, dynamic> json) => _$TodoLinkArgumentFromJson(json);

@JsonKey(name: "todo_id") final  String todoId;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WorkLinkArgument.todo(todoId: $todoId)';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class QuestionPageLinkArgument implements WorkLinkArgument {
  const QuestionPageLinkArgument({@JsonKey(name: "page_id") required this.pageId,  String? $type}): $type = $type ?? 'question_page';
  factory QuestionPageLinkArgument.fromJson(Map<String, dynamic> json) => _$QuestionPageLinkArgumentFromJson(json);

@JsonKey(name: "page_id") final  String pageId;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WorkLinkArgument.questionPage(pageId: $pageId)';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class TimeLinkArgument implements WorkLinkArgument {
  const TimeLinkArgument({required this.at,  String? $type}): $type = $type ?? 'time';
  factory TimeLinkArgument.fromJson(Map<String, dynamic> json) => _$TimeLinkArgumentFromJson(json);

 final  String at;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WorkLinkArgument.time(at: $at)';
}


}




/// @nodoc
@JsonSerializable(createToJson: false)

class PullRequestLinkArgument implements WorkLinkArgument {
  const PullRequestLinkArgument({required this.pr,  String? $type}): $type = $type ?? 'pull_request';
  factory PullRequestLinkArgument.fromJson(Map<String, dynamic> json) => _$PullRequestLinkArgumentFromJson(json);

 final  String pr;

@JsonKey(name: 'kind')
final String $type;







@override
String toString() {
    return 'WorkLinkArgument.pullRequest(pr: $pr)';
}


}





/// @nodoc
mixin _$UnblockWorkItemArguments {

@JsonKey(name: "agent_id") String? get agentId;@JsonKey(name: "item_id") String get itemId; String? get note;





@override
String toString() {
  final _this = this as UnblockWorkItemArguments;
  return 'UnblockWorkItemArguments(agentId: ${_this.agentId}, itemId: ${_this.itemId}, note: ${_this.note})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UnblockWorkItemArguments implements UnblockWorkItemArguments {
  const _UnblockWorkItemArguments({@JsonKey(name: "agent_id") required this.agentId, @JsonKey(name: "item_id") required this.itemId, required this.note});
  factory _UnblockWorkItemArguments.fromJson(Map<String, dynamic> json) => _$UnblockWorkItemArgumentsFromJson(json);

@override@JsonKey(name: "agent_id") final  String? agentId;
@override@JsonKey(name: "item_id") final  String itemId;
@override final  String? note;






@override
String toString() {
    return 'UnblockWorkItemArguments(agentId: $agentId, itemId: $itemId, note: $note)';
}


}




// dart format on
