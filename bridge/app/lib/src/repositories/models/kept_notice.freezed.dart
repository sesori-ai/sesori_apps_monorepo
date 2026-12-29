// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'kept_notice.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$KeptNotice {

/// Whether it starts a turn of its own instead of joining a running one.
 bool get afterTurn; String get summary; String get guidance; SesoriNotice? get detail;/// The page a `SessionNoticePage` names.
 String? get pageRequestId;/// How many exchanges a `SessionNoticeSideChatMerge` brought.
 int? get mergedExchangeCount;/// The secret whose removal also takes this notice.
 String? get secretId;

  /// Serializes this KeptNotice to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as KeptNotice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is KeptNotice&&(identical(other.afterTurn, _this.afterTurn) || other.afterTurn == _this.afterTurn)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.guidance, _this.guidance) || other.guidance == _this.guidance)&&(identical(other.detail, _this.detail) || other.detail == _this.detail)&&(identical(other.pageRequestId, _this.pageRequestId) || other.pageRequestId == _this.pageRequestId)&&(identical(other.mergedExchangeCount, _this.mergedExchangeCount) || other.mergedExchangeCount == _this.mergedExchangeCount)&&(identical(other.secretId, _this.secretId) || other.secretId == _this.secretId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as KeptNotice;
  return Object.hash(runtimeType,_this.afterTurn,_this.summary,_this.guidance,_this.detail,_this.pageRequestId,_this.mergedExchangeCount,_this.secretId);
}



}





/// @nodoc
@JsonSerializable()

class _KeptNotice implements KeptNotice {
  const _KeptNotice({required this.afterTurn, required this.summary, required this.guidance, required this.detail, required this.pageRequestId, required this.mergedExchangeCount, required this.secretId});
  factory _KeptNotice.fromJson(Map<String, dynamic> json) => _$KeptNoticeFromJson(json);

/// Whether it starts a turn of its own instead of joining a running one.
@override final  bool afterTurn;
@override final  String summary;
@override final  String guidance;
@override final  SesoriNotice? detail;
/// The page a `SessionNoticePage` names.
@override final  String? pageRequestId;
/// How many exchanges a `SessionNoticeSideChatMerge` brought.
@override final  int? mergedExchangeCount;
/// The secret whose removal also takes this notice.
@override final  String? secretId;


@override
Map<String, dynamic> toJson() {
  return _$KeptNoticeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _KeptNotice&&(identical(other.afterTurn, afterTurn) || other.afterTurn == afterTurn)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.guidance, guidance) || other.guidance == guidance)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.pageRequestId, pageRequestId) || other.pageRequestId == pageRequestId)&&(identical(other.mergedExchangeCount, mergedExchangeCount) || other.mergedExchangeCount == mergedExchangeCount)&&(identical(other.secretId, secretId) || other.secretId == secretId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,afterTurn,summary,guidance,detail,pageRequestId,mergedExchangeCount,secretId);
}



}




// dart format on
