// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'question_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
QuestionPageAction _$QuestionPageActionFromJson(
  Map<String, dynamic> json
) {
    return QuestionPageMoveAgent.fromJson(
      json
    );
}

/// @nodoc
mixin _$QuestionPageAction {

 String get agentId; String get toProfileId;

  /// Serializes this QuestionPageAction to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as QuestionPageAction;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageAction&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.toProfileId, _this.toProfileId) || other.toProfileId == _this.toProfileId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as QuestionPageAction;
  return Object.hash(runtimeType,_this.agentId,_this.toProfileId);
}

@override
String toString() {
  final _this = this as QuestionPageAction;
  return 'QuestionPageAction(agentId: ${_this.agentId}, toProfileId: ${_this.toProfileId})';
}


}





/// @nodoc
@JsonSerializable()

class QuestionPageMoveAgent implements QuestionPageAction {
  const QuestionPageMoveAgent({required this.agentId, required this.toProfileId});
  factory QuestionPageMoveAgent.fromJson(Map<String, dynamic> json) => _$QuestionPageMoveAgentFromJson(json);

@override final  String agentId;
@override final  String toProfileId;


@override
Map<String, dynamic> toJson() {
  return _$QuestionPageMoveAgentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageMoveAgent&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.toProfileId, toProfileId) || other.toProfileId == toProfileId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentId,toProfileId);
}

@override
String toString() {
    return 'QuestionPageAction.moveAgent(agentId: $agentId, toProfileId: $toProfileId)';
}


}





/// @nodoc
mixin _$QuestionPageAnswers {

 List<PageAnswer> get answers; String? get note;

  /// Serializes this QuestionPageAnswers to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as QuestionPageAnswers;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageAnswers&&const DeepCollectionEquality().equals(other.answers, _this.answers)&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as QuestionPageAnswers;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.answers),_this.note);
}

@override
String toString() {
  final _this = this as QuestionPageAnswers;
  return 'QuestionPageAnswers(answers: ${_this.answers}, note: ${_this.note})';
}


}





/// @nodoc
@JsonSerializable()

class _QuestionPageAnswers implements QuestionPageAnswers {
  const _QuestionPageAnswers({required  List<PageAnswer> answers, required this.note}): _answers = answers;
  factory _QuestionPageAnswers.fromJson(Map<String, dynamic> json) => _$QuestionPageAnswersFromJson(json);

 final  List<PageAnswer> _answers;
@override List<PageAnswer> get answers {
  if (_answers is EqualUnmodifiableListView) return _answers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_answers);
}

@override final  String? note;


@override
Map<String, dynamic> toJson() {
  return _$QuestionPageAnswersToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuestionPageAnswers&&const DeepCollectionEquality().equals(other.answers, _answers)&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_answers),note);
}

@override
String toString() {
    return 'QuestionPageAnswers(answers: $answers, note: $note)';
}


}





/// @nodoc
mixin _$QuestionPageWithdrawal {

 String get reason;

  /// Serializes this QuestionPageWithdrawal to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as QuestionPageWithdrawal;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageWithdrawal&&(identical(other.reason, _this.reason) || other.reason == _this.reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as QuestionPageWithdrawal;
  return Object.hash(runtimeType,_this.reason);
}

@override
String toString() {
  final _this = this as QuestionPageWithdrawal;
  return 'QuestionPageWithdrawal(reason: ${_this.reason})';
}


}





/// @nodoc
@JsonSerializable()

class _QuestionPageWithdrawal implements QuestionPageWithdrawal {
  const _QuestionPageWithdrawal({required this.reason});
  factory _QuestionPageWithdrawal.fromJson(Map<String, dynamic> json) => _$QuestionPageWithdrawalFromJson(json);

@override final  String reason;


@override
Map<String, dynamic> toJson() {
  return _$QuestionPageWithdrawalToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuestionPageWithdrawal&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'QuestionPageWithdrawal(reason: $reason)';
}


}





/// @nodoc
mixin _$QuestionPageRejection {

 String? get note;

  /// Serializes this QuestionPageRejection to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as QuestionPageRejection;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionPageRejection&&(identical(other.note, _this.note) || other.note == _this.note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as QuestionPageRejection;
  return Object.hash(runtimeType,_this.note);
}

@override
String toString() {
  final _this = this as QuestionPageRejection;
  return 'QuestionPageRejection(note: ${_this.note})';
}


}





/// @nodoc
@JsonSerializable()

class _QuestionPageRejection implements QuestionPageRejection {
  const _QuestionPageRejection({required this.note});
  factory _QuestionPageRejection.fromJson(Map<String, dynamic> json) => _$QuestionPageRejectionFromJson(json);

@override final  String? note;


@override
Map<String, dynamic> toJson() {
  return _$QuestionPageRejectionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuestionPageRejection&&(identical(other.note, note) || other.note == note));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,note);
}

@override
String toString() {
    return 'QuestionPageRejection(note: $note)';
}


}




// dart format on
