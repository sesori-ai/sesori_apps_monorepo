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




// dart format on
