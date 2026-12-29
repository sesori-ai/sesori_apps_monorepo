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
 bool get afterTurn; String get summary; String get guidance; SesoriNotice? get detail; KeptNoticeReference? get reference;/// The secret whose removal also takes this notice.
 String? get secretId;

  /// Serializes this KeptNotice to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as KeptNotice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is KeptNotice&&(identical(other.afterTurn, _this.afterTurn) || other.afterTurn == _this.afterTurn)&&(identical(other.summary, _this.summary) || other.summary == _this.summary)&&(identical(other.guidance, _this.guidance) || other.guidance == _this.guidance)&&(identical(other.detail, _this.detail) || other.detail == _this.detail)&&(identical(other.reference, _this.reference) || other.reference == _this.reference)&&(identical(other.secretId, _this.secretId) || other.secretId == _this.secretId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as KeptNotice;
  return Object.hash(runtimeType,_this.afterTurn,_this.summary,_this.guidance,_this.detail,_this.reference,_this.secretId);
}



}





/// @nodoc
@JsonSerializable()

class _KeptNotice implements KeptNotice {
  const _KeptNotice({required this.afterTurn, required this.summary, required this.guidance, required this.detail, required this.reference, required this.secretId});
  factory _KeptNotice.fromJson(Map<String, dynamic> json) => _$KeptNoticeFromJson(json);

/// Whether it starts a turn of its own instead of joining a running one.
@override final  bool afterTurn;
@override final  String summary;
@override final  String guidance;
@override final  SesoriNotice? detail;
@override final  KeptNoticeReference? reference;
/// The secret whose removal also takes this notice.
@override final  String? secretId;


@override
Map<String, dynamic> toJson() {
  return _$KeptNoticeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _KeptNotice&&(identical(other.afterTurn, afterTurn) || other.afterTurn == afterTurn)&&(identical(other.summary, summary) || other.summary == summary)&&(identical(other.guidance, guidance) || other.guidance == guidance)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.reference, reference) || other.reference == reference)&&(identical(other.secretId, secretId) || other.secretId == secretId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,afterTurn,summary,guidance,detail,reference,secretId);
}



}




KeptNoticeReference _$KeptNoticeReferenceFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'page':
          return KeptNoticePage.fromJson(
            json
          );
                case 'sideChatMerge':
          return KeptNoticeSideChatMerge.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'kind',
  'KeptNoticeReference',
  'Invalid union type "${json['kind']}"!'
);
        }
      
}

/// @nodoc
mixin _$KeptNoticeReference {



  /// Serializes this KeptNoticeReference to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is KeptNoticeReference);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'KeptNoticeReference()';
}


}





/// @nodoc
@JsonSerializable()

class KeptNoticePage implements KeptNoticeReference {
  const KeptNoticePage({required this.requestId,  String? $type}): $type = $type ?? 'page';
  factory KeptNoticePage.fromJson(Map<String, dynamic> json) => _$KeptNoticePageFromJson(json);

 final  String requestId;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$KeptNoticePageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is KeptNoticePage&&(identical(other.requestId, requestId) || other.requestId == requestId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,requestId);
}

@override
String toString() {
    return 'KeptNoticeReference.page(requestId: $requestId)';
}


}




/// @nodoc
@JsonSerializable()

class KeptNoticeSideChatMerge implements KeptNoticeReference {
  const KeptNoticeSideChatMerge({required this.exchangeCount,  String? $type}): $type = $type ?? 'sideChatMerge';
  factory KeptNoticeSideChatMerge.fromJson(Map<String, dynamic> json) => _$KeptNoticeSideChatMergeFromJson(json);

 final  int exchangeCount;

@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$KeptNoticeSideChatMergeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is KeptNoticeSideChatMerge&&(identical(other.exchangeCount, exchangeCount) || other.exchangeCount == exchangeCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,exchangeCount);
}

@override
String toString() {
    return 'KeptNoticeReference.sideChatMerge(exchangeCount: $exchangeCount)';
}


}




// dart format on
