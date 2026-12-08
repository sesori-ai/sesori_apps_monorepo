// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_work_list.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriWorkList _$SesoriWorkListFromJson(Map json) => _SesoriWorkList(
  items: (json['items'] as List<dynamic>)
      .map((e) => SesoriWorkItem.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
);

Map<String, dynamic> _$SesoriWorkListToJson(_SesoriWorkList instance) =>
    <String, dynamic>{'items': instance.items.map((e) => e.toJson()).toList()};

_SesoriWorkItem _$SesoriWorkItemFromJson(Map json) => _SesoriWorkItem(
  id: json['id'] as String,
  name: json['name'] as String,
  summary: json['summary'] as String?,
  details: json['details'] as String?,
  subtasks: (json['subtasks'] as List<dynamic>)
      .map(
        (e) => SesoriWorkSubtask.fromJson(Map<String, dynamic>.from(e as Map)),
      )
      .toList(),
  createdAt: (json['createdAt'] as num).toInt(),
  updatedAt: (json['updatedAt'] as num).toInt(),
  completion: json['completion'] == null
      ? null
      : SesoriWorkCompletion.fromJson(
          Map<String, dynamic>.from(json['completion'] as Map),
        ),
);

Map<String, dynamic> _$SesoriWorkItemToJson(_SesoriWorkItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'summary': ?instance.summary,
      'details': ?instance.details,
      'subtasks': instance.subtasks.map((e) => e.toJson()).toList(),
      'createdAt': instance.createdAt,
      'updatedAt': instance.updatedAt,
      'completion': ?instance.completion?.toJson(),
    };

_SesoriWorkSubtask _$SesoriWorkSubtaskFromJson(Map json) => _SesoriWorkSubtask(
  id: json['id'] as String,
  text: json['text'] as String,
  completedAt: (json['completedAt'] as num?)?.toInt(),
);

Map<String, dynamic> _$SesoriWorkSubtaskToJson(_SesoriWorkSubtask instance) =>
    <String, dynamic>{
      'id': instance.id,
      'text': instance.text,
      'completedAt': ?instance.completedAt,
    };

_SesoriWorkCompletion _$SesoriWorkCompletionFromJson(Map json) =>
    _SesoriWorkCompletion(
      completedAt: (json['completedAt'] as num).toInt(),
      note: json['note'] as String?,
    );

Map<String, dynamic> _$SesoriWorkCompletionToJson(
  _SesoriWorkCompletion instance,
) => <String, dynamic>{
  'completedAt': instance.completedAt,
  'note': ?instance.note,
};

_SesoriWorkItemRef _$SesoriWorkItemRefFromJson(Map json) =>
    _SesoriWorkItemRef(id: json['id'] as String, name: json['name'] as String);

Map<String, dynamic> _$SesoriWorkItemRefToJson(_SesoriWorkItemRef instance) =>
    <String, dynamic>{'id': instance.id, 'name': instance.name};
