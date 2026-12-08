// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bridge_settings_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BridgeSettingsResponse {

 PullRequestRefreshSettingsResponse? get pullRequestRefresh; YoloSettingsResponse get yolo; bool? get warmUpPluginsOnSessionOpen;/// The master switch for Sesori's tools: while it is off, sessions get
/// none of [toolGroups], whatever their own switches say.
 bool? get agentToolsEnabled;/// The bridge's Sesori tool groups, in the order it serves them. A new
/// session or resume picks up a change.
 List<BridgeToolGroupSetting> get toolGroups;/// The release channel the bridge's auto-updater follows, or null for a
/// bridge that does not update itself (one run by the desktop app, an npm
/// payload, a development build, or updates turned off), which leaves the
/// setting out.
@JsonKey(unknownEnumValue: BridgeReleaseTrack.unknown) BridgeReleaseTrack? get releaseTrack;/// Whether the bridge keeps its computer from going to sleep while it runs,
/// and whether its wake lock actually holds.
@JsonKey(unknownEnumValue: SleepPreventionStatus.unknown) SleepPreventionStatus? get preventSleep;/// How often Sesori checks in by itself, and the limits on its check-ins
/// and its agents' wake-ups, for the whole computer.
 CheckInSettings? get checkIns;
/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BridgeSettingsResponseCopyWith<BridgeSettingsResponse> get copyWith => _$BridgeSettingsResponseCopyWithImpl<BridgeSettingsResponse>(this as BridgeSettingsResponse, _$identity);

  /// Serializes this BridgeSettingsResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BridgeSettingsResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BridgeSettingsResponse&&(identical(other.pullRequestRefresh, _this.pullRequestRefresh) || other.pullRequestRefresh == _this.pullRequestRefresh)&&(identical(other.yolo, _this.yolo) || other.yolo == _this.yolo)&&(identical(other.warmUpPluginsOnSessionOpen, _this.warmUpPluginsOnSessionOpen) || other.warmUpPluginsOnSessionOpen == _this.warmUpPluginsOnSessionOpen)&&(identical(other.agentToolsEnabled, _this.agentToolsEnabled) || other.agentToolsEnabled == _this.agentToolsEnabled)&&const DeepCollectionEquality().equals(other.toolGroups, _this.toolGroups)&&(identical(other.releaseTrack, _this.releaseTrack) || other.releaseTrack == _this.releaseTrack)&&(identical(other.preventSleep, _this.preventSleep) || other.preventSleep == _this.preventSleep)&&(identical(other.checkIns, _this.checkIns) || other.checkIns == _this.checkIns));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BridgeSettingsResponse;
  return Object.hash(runtimeType,_this.pullRequestRefresh,_this.yolo,_this.warmUpPluginsOnSessionOpen,_this.agentToolsEnabled,const DeepCollectionEquality().hash(_this.toolGroups),_this.releaseTrack,_this.preventSleep,_this.checkIns);
}

@override
String toString() {
  final _this = this as BridgeSettingsResponse;
  return 'BridgeSettingsResponse(pullRequestRefresh: ${_this.pullRequestRefresh}, yolo: ${_this.yolo}, warmUpPluginsOnSessionOpen: ${_this.warmUpPluginsOnSessionOpen}, agentToolsEnabled: ${_this.agentToolsEnabled}, toolGroups: ${_this.toolGroups}, releaseTrack: ${_this.releaseTrack}, preventSleep: ${_this.preventSleep}, checkIns: ${_this.checkIns})';
}


}

/// @nodoc
abstract mixin class $BridgeSettingsResponseCopyWith<$Res>  {
  factory $BridgeSettingsResponseCopyWith(BridgeSettingsResponse value, $Res Function(BridgeSettingsResponse) _then) = _$BridgeSettingsResponseCopyWithImpl;
@useResult
$Res call({
 PullRequestRefreshSettingsResponse? pullRequestRefresh, YoloSettingsResponse yolo, bool? warmUpPluginsOnSessionOpen, bool? agentToolsEnabled, List<BridgeToolGroupSetting> toolGroups,@JsonKey(unknownEnumValue: BridgeReleaseTrack.unknown) BridgeReleaseTrack? releaseTrack,@JsonKey(unknownEnumValue: SleepPreventionStatus.unknown) SleepPreventionStatus? preventSleep, CheckInSettings? checkIns
});


$PullRequestRefreshSettingsResponseCopyWith<$Res>? get pullRequestRefresh;$YoloSettingsResponseCopyWith<$Res> get yolo;$CheckInSettingsCopyWith<$Res>? get checkIns;

}
/// @nodoc
class _$BridgeSettingsResponseCopyWithImpl<$Res>
    implements $BridgeSettingsResponseCopyWith<$Res> {
  _$BridgeSettingsResponseCopyWithImpl(this._self, this._then);

  final BridgeSettingsResponse _self;
  final $Res Function(BridgeSettingsResponse) _then;

/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pullRequestRefresh = freezed,Object? yolo = null,Object? warmUpPluginsOnSessionOpen = freezed,Object? agentToolsEnabled = freezed,Object? toolGroups = null,Object? releaseTrack = freezed,Object? preventSleep = freezed,Object? checkIns = freezed,}) {
  return _then(BridgeSettingsResponse(
pullRequestRefresh: freezed == pullRequestRefresh ? _self.pullRequestRefresh : pullRequestRefresh // ignore: cast_nullable_to_non_nullable
as PullRequestRefreshSettingsResponse?,yolo: null == yolo ? _self.yolo : yolo // ignore: cast_nullable_to_non_nullable
as YoloSettingsResponse,warmUpPluginsOnSessionOpen: freezed == warmUpPluginsOnSessionOpen ? _self.warmUpPluginsOnSessionOpen : warmUpPluginsOnSessionOpen // ignore: cast_nullable_to_non_nullable
as bool?,agentToolsEnabled: freezed == agentToolsEnabled ? _self.agentToolsEnabled : agentToolsEnabled // ignore: cast_nullable_to_non_nullable
as bool?,toolGroups: null == toolGroups ? _self.toolGroups : toolGroups // ignore: cast_nullable_to_non_nullable
as List<BridgeToolGroupSetting>,releaseTrack: freezed == releaseTrack ? _self.releaseTrack : releaseTrack // ignore: cast_nullable_to_non_nullable
as BridgeReleaseTrack?,preventSleep: freezed == preventSleep ? _self.preventSleep : preventSleep // ignore: cast_nullable_to_non_nullable
as SleepPreventionStatus?,checkIns: freezed == checkIns ? _self.checkIns : checkIns // ignore: cast_nullable_to_non_nullable
as CheckInSettings?,
  ));
}
/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestRefreshSettingsResponseCopyWith<$Res>? get pullRequestRefresh {
    if (_self.pullRequestRefresh == null) {
    return null;
  }

  return $PullRequestRefreshSettingsResponseCopyWith<$Res>(_self.pullRequestRefresh!, (value) {
    return _then(_self.copyWith(pullRequestRefresh: value));
  });
}/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$YoloSettingsResponseCopyWith<$Res> get yolo {
  
  return $YoloSettingsResponseCopyWith<$Res>(_self.yolo, (value) {
    return _then(_self.copyWith(yolo: value));
  });
}/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CheckInSettingsCopyWith<$Res>? get checkIns {
    if (_self.checkIns == null) {
    return null;
  }

  return $CheckInSettingsCopyWith<$Res>(_self.checkIns!, (value) {
    return _then(_self.copyWith(checkIns: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _BridgeSettingsResponse implements BridgeSettingsResponse {
  const _BridgeSettingsResponse({required this.pullRequestRefresh, required this.yolo, required this.warmUpPluginsOnSessionOpen, required this.agentToolsEnabled,  List<BridgeToolGroupSetting> toolGroups = const <BridgeToolGroupSetting>[], @JsonKey(unknownEnumValue: BridgeReleaseTrack.unknown) required this.releaseTrack, @JsonKey(unknownEnumValue: SleepPreventionStatus.unknown) required this.preventSleep, required this.checkIns}): _toolGroups = toolGroups;
  factory _BridgeSettingsResponse.fromJson(Map<String, dynamic> json) => _$BridgeSettingsResponseFromJson(json);

@override final  PullRequestRefreshSettingsResponse? pullRequestRefresh;
@override final  YoloSettingsResponse yolo;
@override final  bool? warmUpPluginsOnSessionOpen;
/// The master switch for Sesori's tools: while it is off, sessions get
/// none of [toolGroups], whatever their own switches say.
@override final  bool? agentToolsEnabled;
/// The bridge's Sesori tool groups, in the order it serves them. A new
/// session or resume picks up a change.
 final  List<BridgeToolGroupSetting> _toolGroups;
/// The bridge's Sesori tool groups, in the order it serves them. A new
/// session or resume picks up a change.
@override@JsonKey() List<BridgeToolGroupSetting> get toolGroups {
  if (_toolGroups is EqualUnmodifiableListView) return _toolGroups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_toolGroups);
}

/// The release channel the bridge's auto-updater follows, or null for a
/// bridge that does not update itself (one run by the desktop app, an npm
/// payload, a development build, or updates turned off), which leaves the
/// setting out.
@override@JsonKey(unknownEnumValue: BridgeReleaseTrack.unknown) final  BridgeReleaseTrack? releaseTrack;
/// Whether the bridge keeps its computer from going to sleep while it runs,
/// and whether its wake lock actually holds.
@override@JsonKey(unknownEnumValue: SleepPreventionStatus.unknown) final  SleepPreventionStatus? preventSleep;
/// How often Sesori checks in by itself, and the limits on its check-ins
/// and its agents' wake-ups, for the whole computer.
@override final  CheckInSettings? checkIns;

/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BridgeSettingsResponseCopyWith<_BridgeSettingsResponse> get copyWith => __$BridgeSettingsResponseCopyWithImpl<_BridgeSettingsResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BridgeSettingsResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BridgeSettingsResponse&&(identical(other.pullRequestRefresh, pullRequestRefresh) || other.pullRequestRefresh == pullRequestRefresh)&&(identical(other.yolo, yolo) || other.yolo == yolo)&&(identical(other.warmUpPluginsOnSessionOpen, warmUpPluginsOnSessionOpen) || other.warmUpPluginsOnSessionOpen == warmUpPluginsOnSessionOpen)&&(identical(other.agentToolsEnabled, agentToolsEnabled) || other.agentToolsEnabled == agentToolsEnabled)&&const DeepCollectionEquality().equals(other.toolGroups, _toolGroups)&&(identical(other.releaseTrack, releaseTrack) || other.releaseTrack == releaseTrack)&&(identical(other.preventSleep, preventSleep) || other.preventSleep == preventSleep)&&(identical(other.checkIns, checkIns) || other.checkIns == checkIns));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pullRequestRefresh,yolo,warmUpPluginsOnSessionOpen,agentToolsEnabled,const DeepCollectionEquality().hash(_toolGroups),releaseTrack,preventSleep,checkIns);
}

@override
String toString() {
    return 'BridgeSettingsResponse(pullRequestRefresh: $pullRequestRefresh, yolo: $yolo, warmUpPluginsOnSessionOpen: $warmUpPluginsOnSessionOpen, agentToolsEnabled: $agentToolsEnabled, toolGroups: $toolGroups, releaseTrack: $releaseTrack, preventSleep: $preventSleep, checkIns: $checkIns)';
}


}

/// @nodoc
abstract mixin class _$BridgeSettingsResponseCopyWith<$Res> implements $BridgeSettingsResponseCopyWith<$Res> {
  factory _$BridgeSettingsResponseCopyWith(_BridgeSettingsResponse value, $Res Function(_BridgeSettingsResponse) _then) = __$BridgeSettingsResponseCopyWithImpl;
@override @useResult
$Res call({
 PullRequestRefreshSettingsResponse? pullRequestRefresh, YoloSettingsResponse yolo, bool? warmUpPluginsOnSessionOpen, bool? agentToolsEnabled, List<BridgeToolGroupSetting> toolGroups,@JsonKey(unknownEnumValue: BridgeReleaseTrack.unknown) BridgeReleaseTrack? releaseTrack,@JsonKey(unknownEnumValue: SleepPreventionStatus.unknown) SleepPreventionStatus? preventSleep, CheckInSettings? checkIns
});


@override $PullRequestRefreshSettingsResponseCopyWith<$Res>? get pullRequestRefresh;@override $YoloSettingsResponseCopyWith<$Res> get yolo;@override $CheckInSettingsCopyWith<$Res>? get checkIns;

}
/// @nodoc
class __$BridgeSettingsResponseCopyWithImpl<$Res>
    implements _$BridgeSettingsResponseCopyWith<$Res> {
  __$BridgeSettingsResponseCopyWithImpl(this._self, this._then);

  final _BridgeSettingsResponse _self;
  final $Res Function(_BridgeSettingsResponse) _then;

/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pullRequestRefresh = freezed,Object? yolo = null,Object? warmUpPluginsOnSessionOpen = freezed,Object? agentToolsEnabled = freezed,Object? toolGroups = null,Object? releaseTrack = freezed,Object? preventSleep = freezed,Object? checkIns = freezed,}) {
  return _then(_BridgeSettingsResponse(
pullRequestRefresh: freezed == pullRequestRefresh ? _self.pullRequestRefresh : pullRequestRefresh // ignore: cast_nullable_to_non_nullable
as PullRequestRefreshSettingsResponse?,yolo: null == yolo ? _self.yolo : yolo // ignore: cast_nullable_to_non_nullable
as YoloSettingsResponse,warmUpPluginsOnSessionOpen: freezed == warmUpPluginsOnSessionOpen ? _self.warmUpPluginsOnSessionOpen : warmUpPluginsOnSessionOpen // ignore: cast_nullable_to_non_nullable
as bool?,agentToolsEnabled: freezed == agentToolsEnabled ? _self.agentToolsEnabled : agentToolsEnabled // ignore: cast_nullable_to_non_nullable
as bool?,toolGroups: null == toolGroups ? _self._toolGroups : toolGroups // ignore: cast_nullable_to_non_nullable
as List<BridgeToolGroupSetting>,releaseTrack: freezed == releaseTrack ? _self.releaseTrack : releaseTrack // ignore: cast_nullable_to_non_nullable
as BridgeReleaseTrack?,preventSleep: freezed == preventSleep ? _self.preventSleep : preventSleep // ignore: cast_nullable_to_non_nullable
as SleepPreventionStatus?,checkIns: freezed == checkIns ? _self.checkIns : checkIns // ignore: cast_nullable_to_non_nullable
as CheckInSettings?,
  ));
}

/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PullRequestRefreshSettingsResponseCopyWith<$Res>? get pullRequestRefresh {
    if (_self.pullRequestRefresh == null) {
    return null;
  }

  return $PullRequestRefreshSettingsResponseCopyWith<$Res>(_self.pullRequestRefresh!, (value) {
    return _then(_self.copyWith(pullRequestRefresh: value));
  });
}/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$YoloSettingsResponseCopyWith<$Res> get yolo {
  
  return $YoloSettingsResponseCopyWith<$Res>(_self.yolo, (value) {
    return _then(_self.copyWith(yolo: value));
  });
}/// Create a copy of BridgeSettingsResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CheckInSettingsCopyWith<$Res>? get checkIns {
    if (_self.checkIns == null) {
    return null;
  }

  return $CheckInSettingsCopyWith<$Res>(_self.checkIns!, (value) {
    return _then(_self.copyWith(checkIns: value));
  });
}
}

// dart format on
