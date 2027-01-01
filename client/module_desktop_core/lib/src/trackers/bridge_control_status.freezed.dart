// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bridge_control_status.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BridgeControlStatus {

/// Whether a helper is currently connected to the GUI's control channel.
 bool get helperOnline; ControlStartupState get startup; ControlRelayConnectionState get relay; List<ControlUnhealthyPlugin> get unhealthyPlugins; int get activeSessionCount;/// Readable copy of the helper's bridge id (from the `registered` event).
/// Retained across helper disconnects — the offline-unregister fallback
/// needs it exactly when the helper is gone.
 String? get bridgeId;/// What the helper offers clients about Desktop's ready update, so a
/// restart that waits shows here too.
 DesktopUpdateOffer get updateOffer;
/// Create a copy of BridgeControlStatus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BridgeControlStatusCopyWith<BridgeControlStatus> get copyWith => _$BridgeControlStatusCopyWithImpl<BridgeControlStatus>(this as BridgeControlStatus, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BridgeControlStatus;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BridgeControlStatus&&(identical(other.helperOnline, _this.helperOnline) || other.helperOnline == _this.helperOnline)&&(identical(other.startup, _this.startup) || other.startup == _this.startup)&&(identical(other.relay, _this.relay) || other.relay == _this.relay)&&const DeepCollectionEquality().equals(other.unhealthyPlugins, _this.unhealthyPlugins)&&(identical(other.activeSessionCount, _this.activeSessionCount) || other.activeSessionCount == _this.activeSessionCount)&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.updateOffer, _this.updateOffer) || other.updateOffer == _this.updateOffer));
}


@override
int get hashCode {
  final _this = this as BridgeControlStatus;
  return Object.hash(runtimeType,_this.helperOnline,_this.startup,_this.relay,const DeepCollectionEquality().hash(_this.unhealthyPlugins),_this.activeSessionCount,_this.bridgeId,_this.updateOffer);
}

@override
String toString() {
  final _this = this as BridgeControlStatus;
  return 'BridgeControlStatus(helperOnline: ${_this.helperOnline}, startup: ${_this.startup}, relay: ${_this.relay}, unhealthyPlugins: ${_this.unhealthyPlugins}, activeSessionCount: ${_this.activeSessionCount}, bridgeId: ${_this.bridgeId}, updateOffer: ${_this.updateOffer})';
}


}

/// @nodoc
abstract mixin class $BridgeControlStatusCopyWith<$Res>  {
  factory $BridgeControlStatusCopyWith(BridgeControlStatus value, $Res Function(BridgeControlStatus) _then) = _$BridgeControlStatusCopyWithImpl;
@useResult
$Res call({
 bool helperOnline, ControlStartupState startup, ControlRelayConnectionState relay, List<ControlUnhealthyPlugin> unhealthyPlugins, int activeSessionCount, String? bridgeId, DesktopUpdateOffer updateOffer
});


$DesktopUpdateOfferCopyWith<$Res> get updateOffer;

}
/// @nodoc
class _$BridgeControlStatusCopyWithImpl<$Res>
    implements $BridgeControlStatusCopyWith<$Res> {
  _$BridgeControlStatusCopyWithImpl(this._self, this._then);

  final BridgeControlStatus _self;
  final $Res Function(BridgeControlStatus) _then;

/// Create a copy of BridgeControlStatus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? helperOnline = null,Object? startup = null,Object? relay = null,Object? unhealthyPlugins = null,Object? activeSessionCount = null,Object? bridgeId = freezed,Object? updateOffer = null,}) {
  return _then(BridgeControlStatus(
helperOnline: null == helperOnline ? _self.helperOnline : helperOnline // ignore: cast_nullable_to_non_nullable
as bool,startup: null == startup ? _self.startup : startup // ignore: cast_nullable_to_non_nullable
as ControlStartupState,relay: null == relay ? _self.relay : relay // ignore: cast_nullable_to_non_nullable
as ControlRelayConnectionState,unhealthyPlugins: null == unhealthyPlugins ? _self.unhealthyPlugins : unhealthyPlugins // ignore: cast_nullable_to_non_nullable
as List<ControlUnhealthyPlugin>,activeSessionCount: null == activeSessionCount ? _self.activeSessionCount : activeSessionCount // ignore: cast_nullable_to_non_nullable
as int,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,updateOffer: null == updateOffer ? _self.updateOffer : updateOffer // ignore: cast_nullable_to_non_nullable
as DesktopUpdateOffer,
  ));
}
/// Create a copy of BridgeControlStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateOfferCopyWith<$Res> get updateOffer {
  
  return $DesktopUpdateOfferCopyWith<$Res>(_self.updateOffer, (value) {
    return _then(_self.copyWith(updateOffer: value));
  });
}
}



/// @nodoc


class _BridgeControlStatus implements BridgeControlStatus {
  const _BridgeControlStatus({required this.helperOnline, required this.startup, required this.relay, required  List<ControlUnhealthyPlugin> unhealthyPlugins, required this.activeSessionCount, required this.bridgeId, required this.updateOffer}): _unhealthyPlugins = unhealthyPlugins;
  

/// Whether a helper is currently connected to the GUI's control channel.
@override final  bool helperOnline;
@override final  ControlStartupState startup;
@override final  ControlRelayConnectionState relay;
 final  List<ControlUnhealthyPlugin> _unhealthyPlugins;
@override List<ControlUnhealthyPlugin> get unhealthyPlugins {
  if (_unhealthyPlugins is EqualUnmodifiableListView) return _unhealthyPlugins;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_unhealthyPlugins);
}

@override final  int activeSessionCount;
/// Readable copy of the helper's bridge id (from the `registered` event).
/// Retained across helper disconnects — the offline-unregister fallback
/// needs it exactly when the helper is gone.
@override final  String? bridgeId;
/// What the helper offers clients about Desktop's ready update, so a
/// restart that waits shows here too.
@override final  DesktopUpdateOffer updateOffer;

/// Create a copy of BridgeControlStatus
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BridgeControlStatusCopyWith<_BridgeControlStatus> get copyWith => __$BridgeControlStatusCopyWithImpl<_BridgeControlStatus>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BridgeControlStatus&&(identical(other.helperOnline, helperOnline) || other.helperOnline == helperOnline)&&(identical(other.startup, startup) || other.startup == startup)&&(identical(other.relay, relay) || other.relay == relay)&&const DeepCollectionEquality().equals(other.unhealthyPlugins, _unhealthyPlugins)&&(identical(other.activeSessionCount, activeSessionCount) || other.activeSessionCount == activeSessionCount)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.updateOffer, updateOffer) || other.updateOffer == updateOffer));
}


@override
int get hashCode {
    return Object.hash(runtimeType,helperOnline,startup,relay,const DeepCollectionEquality().hash(_unhealthyPlugins),activeSessionCount,bridgeId,updateOffer);
}

@override
String toString() {
    return 'BridgeControlStatus(helperOnline: $helperOnline, startup: $startup, relay: $relay, unhealthyPlugins: $unhealthyPlugins, activeSessionCount: $activeSessionCount, bridgeId: $bridgeId, updateOffer: $updateOffer)';
}


}

/// @nodoc
abstract mixin class _$BridgeControlStatusCopyWith<$Res> implements $BridgeControlStatusCopyWith<$Res> {
  factory _$BridgeControlStatusCopyWith(_BridgeControlStatus value, $Res Function(_BridgeControlStatus) _then) = __$BridgeControlStatusCopyWithImpl;
@override @useResult
$Res call({
 bool helperOnline, ControlStartupState startup, ControlRelayConnectionState relay, List<ControlUnhealthyPlugin> unhealthyPlugins, int activeSessionCount, String? bridgeId, DesktopUpdateOffer updateOffer
});


@override $DesktopUpdateOfferCopyWith<$Res> get updateOffer;

}
/// @nodoc
class __$BridgeControlStatusCopyWithImpl<$Res>
    implements _$BridgeControlStatusCopyWith<$Res> {
  __$BridgeControlStatusCopyWithImpl(this._self, this._then);

  final _BridgeControlStatus _self;
  final $Res Function(_BridgeControlStatus) _then;

/// Create a copy of BridgeControlStatus
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? helperOnline = null,Object? startup = null,Object? relay = null,Object? unhealthyPlugins = null,Object? activeSessionCount = null,Object? bridgeId = freezed,Object? updateOffer = null,}) {
  return _then(_BridgeControlStatus(
helperOnline: null == helperOnline ? _self.helperOnline : helperOnline // ignore: cast_nullable_to_non_nullable
as bool,startup: null == startup ? _self.startup : startup // ignore: cast_nullable_to_non_nullable
as ControlStartupState,relay: null == relay ? _self.relay : relay // ignore: cast_nullable_to_non_nullable
as ControlRelayConnectionState,unhealthyPlugins: null == unhealthyPlugins ? _self._unhealthyPlugins : unhealthyPlugins // ignore: cast_nullable_to_non_nullable
as List<ControlUnhealthyPlugin>,activeSessionCount: null == activeSessionCount ? _self.activeSessionCount : activeSessionCount // ignore: cast_nullable_to_non_nullable
as int,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,updateOffer: null == updateOffer ? _self.updateOffer : updateOffer // ignore: cast_nullable_to_non_nullable
as DesktopUpdateOffer,
  ));
}

/// Create a copy of BridgeControlStatus
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DesktopUpdateOfferCopyWith<$Res> get updateOffer {
  
  return $DesktopUpdateOfferCopyWith<$Res>(_self.updateOffer, (value) {
    return _then(_self.copyWith(updateOffer: value));
  });
}
}

// dart format on
