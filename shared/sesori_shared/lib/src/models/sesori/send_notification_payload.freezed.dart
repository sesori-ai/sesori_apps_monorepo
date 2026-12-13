// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'send_notification_payload.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SendNotificationPayload {

 NotificationCategory get category; String get title; String get body; String? get collapseKey; NotificationData? get data; SesoriInboxPriority? get priority;
/// Create a copy of SendNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SendNotificationPayloadCopyWith<SendNotificationPayload> get copyWith => _$SendNotificationPayloadCopyWithImpl<SendNotificationPayload>(this as SendNotificationPayload, _$identity);

  /// Serializes this SendNotificationPayload to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SendNotificationPayload;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SendNotificationPayload&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.collapseKey, _this.collapseKey) || other.collapseKey == _this.collapseKey)&&(identical(other.data, _this.data) || other.data == _this.data)&&(identical(other.priority, _this.priority) || other.priority == _this.priority));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SendNotificationPayload;
  return Object.hash(runtimeType,_this.category,_this.title,_this.body,_this.collapseKey,_this.data,_this.priority);
}

@override
String toString() {
  final _this = this as SendNotificationPayload;
  return 'SendNotificationPayload(category: ${_this.category}, title: ${_this.title}, body: ${_this.body}, collapseKey: ${_this.collapseKey}, data: ${_this.data}, priority: ${_this.priority})';
}


}

/// @nodoc
abstract mixin class $SendNotificationPayloadCopyWith<$Res>  {
  factory $SendNotificationPayloadCopyWith(SendNotificationPayload value, $Res Function(SendNotificationPayload) _then) = _$SendNotificationPayloadCopyWithImpl;
@useResult
$Res call({
 NotificationCategory category, String title, String body, String? collapseKey, NotificationData? data, SesoriInboxPriority? priority
});


$NotificationDataCopyWith<$Res>? get data;

}
/// @nodoc
class _$SendNotificationPayloadCopyWithImpl<$Res>
    implements $SendNotificationPayloadCopyWith<$Res> {
  _$SendNotificationPayloadCopyWithImpl(this._self, this._then);

  final SendNotificationPayload _self;
  final $Res Function(SendNotificationPayload) _then;

/// Create a copy of SendNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? category = null,Object? title = null,Object? body = null,Object? collapseKey = freezed,Object? data = freezed,Object? priority = freezed,}) {
  return _then(SendNotificationPayload(
category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as NotificationCategory,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,collapseKey: freezed == collapseKey ? _self.collapseKey : collapseKey // ignore: cast_nullable_to_non_nullable
as String?,data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as NotificationData?,priority: freezed == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as SesoriInboxPriority?,
  ));
}
/// Create a copy of SendNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NotificationDataCopyWith<$Res>? get data {
    if (_self.data == null) {
    return null;
  }

  return $NotificationDataCopyWith<$Res>(_self.data!, (value) {
    return _then(_self.copyWith(data: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SendNotificationPayload implements SendNotificationPayload {
  const _SendNotificationPayload({required this.category, required this.title, required this.body, required this.collapseKey, required this.data, required this.priority});
  factory _SendNotificationPayload.fromJson(Map<String, dynamic> json) => _$SendNotificationPayloadFromJson(json);

@override final  NotificationCategory category;
@override final  String title;
@override final  String body;
@override final  String? collapseKey;
@override final  NotificationData? data;
@override final  SesoriInboxPriority? priority;

/// Create a copy of SendNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SendNotificationPayloadCopyWith<_SendNotificationPayload> get copyWith => __$SendNotificationPayloadCopyWithImpl<_SendNotificationPayload>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SendNotificationPayloadToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SendNotificationPayload&&(identical(other.category, category) || other.category == category)&&(identical(other.title, title) || other.title == title)&&(identical(other.body, body) || other.body == body)&&(identical(other.collapseKey, collapseKey) || other.collapseKey == collapseKey)&&(identical(other.data, data) || other.data == data)&&(identical(other.priority, priority) || other.priority == priority));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,category,title,body,collapseKey,data,priority);
}

@override
String toString() {
    return 'SendNotificationPayload(category: $category, title: $title, body: $body, collapseKey: $collapseKey, data: $data, priority: $priority)';
}


}

/// @nodoc
abstract mixin class _$SendNotificationPayloadCopyWith<$Res> implements $SendNotificationPayloadCopyWith<$Res> {
  factory _$SendNotificationPayloadCopyWith(_SendNotificationPayload value, $Res Function(_SendNotificationPayload) _then) = __$SendNotificationPayloadCopyWithImpl;
@override @useResult
$Res call({
 NotificationCategory category, String title, String body, String? collapseKey, NotificationData? data, SesoriInboxPriority? priority
});


@override $NotificationDataCopyWith<$Res>? get data;

}
/// @nodoc
class __$SendNotificationPayloadCopyWithImpl<$Res>
    implements _$SendNotificationPayloadCopyWith<$Res> {
  __$SendNotificationPayloadCopyWithImpl(this._self, this._then);

  final _SendNotificationPayload _self;
  final $Res Function(_SendNotificationPayload) _then;

/// Create a copy of SendNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? category = null,Object? title = null,Object? body = null,Object? collapseKey = freezed,Object? data = freezed,Object? priority = freezed,}) {
  return _then(_SendNotificationPayload(
category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as NotificationCategory,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,collapseKey: freezed == collapseKey ? _self.collapseKey : collapseKey // ignore: cast_nullable_to_non_nullable
as String?,data: freezed == data ? _self.data : data // ignore: cast_nullable_to_non_nullable
as NotificationData?,priority: freezed == priority ? _self.priority : priority // ignore: cast_nullable_to_non_nullable
as SesoriInboxPriority?,
  ));
}

/// Create a copy of SendNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NotificationDataCopyWith<$Res>? get data {
    if (_self.data == null) {
    return null;
  }

  return $NotificationDataCopyWith<$Res>(_self.data!, (value) {
    return _then(_self.copyWith(data: value));
  });
}
}

// dart format on
