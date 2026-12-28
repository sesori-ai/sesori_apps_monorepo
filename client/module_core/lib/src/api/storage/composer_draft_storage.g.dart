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
    );

Map<String, dynamic> _$StoredComposerDraftsToJson(
  _StoredComposerDrafts instance,
) => <String, dynamic>{
  'drafts': instance.drafts.map((k, e) => MapEntry(k, e.toJson())),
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

_StoredVoiceSpan _$StoredVoiceSpanFromJson(Map json) => _StoredVoiceSpan(
  start: (json['start'] as num).toInt(),
  end: (json['end'] as num).toInt(),
);

Map<String, dynamic> _$StoredVoiceSpanToJson(_StoredVoiceSpan instance) =>
    <String, dynamic>{'start': instance.start, 'end': instance.end};
