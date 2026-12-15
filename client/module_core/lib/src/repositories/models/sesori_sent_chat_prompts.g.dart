// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_sent_chat_prompts.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SesoriSentChatPrompts _$SesoriSentChatPromptsFromJson(Map json) =>
    _SesoriSentChatPrompts(
      promptIdsByProfile: (json['promptIdsByProfile'] as Map).map(
        (k, e) => MapEntry(
          k as String,
          (e as List<dynamic>).map((e) => e as String).toList(),
        ),
      ),
    );

Map<String, dynamic> _$SesoriSentChatPromptsToJson(
  _SesoriSentChatPrompts instance,
) => <String, dynamic>{'promptIdsByProfile': instance.promptIdsByProfile};
