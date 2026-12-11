// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'question_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

QuestionPageMoveAgent _$QuestionPageMoveAgentFromJson(Map json) =>
    QuestionPageMoveAgent(
      agentId: json['agentId'] as String,
      toProfileId: json['toProfileId'] as String,
    );

Map<String, dynamic> _$QuestionPageMoveAgentToJson(
  QuestionPageMoveAgent instance,
) => <String, dynamic>{
  'agentId': instance.agentId,
  'toProfileId': instance.toProfileId,
};

_QuestionPageAnswers _$QuestionPageAnswersFromJson(Map json) =>
    _QuestionPageAnswers(
      answers: (json['answers'] as List<dynamic>)
          .map((e) => PageAnswer.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      note: json['note'] as String?,
    );

Map<String, dynamic> _$QuestionPageAnswersToJson(
  _QuestionPageAnswers instance,
) => <String, dynamic>{
  'answers': instance.answers.map((e) => e.toJson()).toList(),
  'note': ?instance.note,
};

_QuestionPageWithdrawal _$QuestionPageWithdrawalFromJson(Map json) =>
    _QuestionPageWithdrawal(reason: json['reason'] as String);

Map<String, dynamic> _$QuestionPageWithdrawalToJson(
  _QuestionPageWithdrawal instance,
) => <String, dynamic>{'reason': instance.reason};

_QuestionPageRejection _$QuestionPageRejectionFromJson(Map json) =>
    _QuestionPageRejection(note: json['note'] as String?);

Map<String, dynamic> _$QuestionPageRejectionToJson(
  _QuestionPageRejection instance,
) => <String, dynamic>{'note': ?instance.note};
