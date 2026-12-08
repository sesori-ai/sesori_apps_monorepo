// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'work_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_WorkItem _$WorkItemFromJson(Map json) => _WorkItem(
  id: json['id'] as String,
  name: json['name'] as String,
  summary: json['summary'] as String?,
  details: json['details'] as String?,
  subtasks: (json['subtasks'] as List<dynamic>)
      .map((e) => WorkSubtask.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  completion: json['completion'] == null
      ? null
      : WorkCompletion.fromJson(
          Map<String, dynamic>.from(json['completion'] as Map),
        ),
);

Map<String, dynamic> _$WorkItemToJson(_WorkItem instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'summary': ?instance.summary,
  'details': ?instance.details,
  'subtasks': instance.subtasks.map((e) => e.toJson()).toList(),
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
  'completion': ?instance.completion?.toJson(),
};

_WorkSubtask _$WorkSubtaskFromJson(Map json) => _WorkSubtask(
  id: json['id'] as String,
  text: json['text'] as String,
  completedAt: json['completedAt'] == null
      ? null
      : DateTime.parse(json['completedAt'] as String),
);

Map<String, dynamic> _$WorkSubtaskToJson(_WorkSubtask instance) =>
    <String, dynamic>{
      'id': instance.id,
      'text': instance.text,
      'completedAt': ?instance.completedAt?.toIso8601String(),
    };

_WorkCompletion _$WorkCompletionFromJson(Map json) => _WorkCompletion(
  completedAt: DateTime.parse(json['completedAt'] as String),
  note: json['note'] as String?,
);

Map<String, dynamic> _$WorkCompletionToJson(_WorkCompletion instance) =>
    <String, dynamic>{
      'completedAt': instance.completedAt.toIso8601String(),
      'note': ?instance.note,
    };

_WorkChange _$WorkChangeFromJson(Map json) => _WorkChange(
  id: json['id'] as String,
  itemId: json['itemId'] as String,
  itemName: json['itemName'] as String,
  text: json['text'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$WorkChangeToJson(_WorkChange instance) =>
    <String, dynamic>{
      'id': instance.id,
      'itemId': instance.itemId,
      'itemName': instance.itemName,
      'text': instance.text,
      'createdAt': instance.createdAt.toIso8601String(),
    };
