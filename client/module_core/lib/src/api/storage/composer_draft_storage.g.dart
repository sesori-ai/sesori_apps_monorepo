// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'composer_draft_storage.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_StoredComposerDrafts _$StoredComposerDraftsFromJson(Map json) =>
    _StoredComposerDrafts(
      drafts: (json['drafts'] as Map).map(
        (k, e) => MapEntry(
          k as String,
          StoredComposerDraft.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      ),
      inbox:
          (json['inbox'] as Map?)?.map(
            (k, e) => MapEntry(
              k as String,
              StoredInboxDraft.fromJson(Map<String, dynamic>.from(e as Map)),
            ),
          ) ??
          const <String, StoredInboxDraft>{},
    );

Map<String, dynamic> _$StoredComposerDraftsToJson(
  _StoredComposerDrafts instance,
) => <String, dynamic>{
  'drafts': instance.drafts.map((k, e) => MapEntry(k, e.toJson())),
  'inbox': instance.inbox.map((k, e) => MapEntry(k, e.toJson())),
};

_StoredComposerDraft _$StoredComposerDraftFromJson(Map json) =>
    _StoredComposerDraft(
      text: json['text'] as String,
      voiceSpans: (json['voiceSpans'] as List<dynamic>)
          .map(
            (e) =>
                StoredVoiceSpan.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
    );

Map<String, dynamic> _$StoredComposerDraftToJson(
  _StoredComposerDraft instance,
) => <String, dynamic>{
  'text': instance.text,
  'voiceSpans': instance.voiceSpans.map((e) => e.toJson()).toList(),
};

StoredPageDraft _$StoredPageDraftFromJson(Map json) => StoredPageDraft(
  questions: Map<String, String>.from(json['questions'] as Map),
  answers: (json['answers'] as List<dynamic>)
      .map((e) => PageAnswer.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList(),
  note: json['note'] as String?,
  refineNote: json['refineNote'] as String?,
  rejectNote: json['rejectNote'] as String?,
  savedAt: (json['savedAt'] as num).toInt(),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$StoredPageDraftToJson(StoredPageDraft instance) =>
    <String, dynamic>{
      'questions': instance.questions,
      'answers': instance.answers.map((e) => e.toJson()).toList(),
      'note': ?instance.note,
      'refineNote': ?instance.refineNote,
      'rejectNote': ?instance.rejectNote,
      'savedAt': instance.savedAt,
      'type': instance.$type,
    };

StoredTodoDraft _$StoredTodoDraftFromJson(Map json) => StoredTodoDraft(
  note: json['note'] as String,
  savedAt: (json['savedAt'] as num).toInt(),
  $type: json['type'] as String?,
);

Map<String, dynamic> _$StoredTodoDraftToJson(StoredTodoDraft instance) =>
    <String, dynamic>{
      'note': instance.note,
      'savedAt': instance.savedAt,
      'type': instance.$type,
    };

_StoredVoiceSpan _$StoredVoiceSpanFromJson(Map json) => _StoredVoiceSpan(
  start: (json['start'] as num).toInt(),
  end: (json['end'] as num).toInt(),
);

Map<String, dynamic> _$StoredVoiceSpanToJson(_StoredVoiceSpan instance) =>
    <String, dynamic>{'start': instance.start, 'end': instance.end};
