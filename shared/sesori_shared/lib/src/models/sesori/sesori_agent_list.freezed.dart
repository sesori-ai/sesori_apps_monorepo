// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_agent_list.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriAgentList {

/// Oldest first.
 List<SesoriAgentSummary> get agents;/// Whether the bridge has `POST /agents/:id/model`, which sets the model
/// and effort an agent runs on.
 bool get supportsSetModel;/// The harnesses an agent can move to with `POST /agents/:id/harness`,
/// the ones `GET /sesori` lists.
 List<SesoriEligibleHarness> get harnesses;/// Whether the bridge has `POST /agents/:id/account`, which puts an agent
/// or the orchestrator on another account of its harness.
 bool get supportsSetAccount;/// Why the profile's orchestrator can't work right now; null when nothing
/// is known to keep it from working.
 SesoriAgentOutage? get orchestratorOutage;
/// Create a copy of SesoriAgentList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentListCopyWith<SesoriAgentList> get copyWith => _$SesoriAgentListCopyWithImpl<SesoriAgentList>(this as SesoriAgentList, _$identity);

  /// Serializes this SesoriAgentList to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentList&&const DeepCollectionEquality().equals(other.agents, _this.agents)&&(identical(other.supportsSetModel, _this.supportsSetModel) || other.supportsSetModel == _this.supportsSetModel)&&const DeepCollectionEquality().equals(other.harnesses, _this.harnesses)&&(identical(other.supportsSetAccount, _this.supportsSetAccount) || other.supportsSetAccount == _this.supportsSetAccount)&&(identical(other.orchestratorOutage, _this.orchestratorOutage) || other.orchestratorOutage == _this.orchestratorOutage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriAgentList;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.agents),_this.supportsSetModel,const DeepCollectionEquality().hash(_this.harnesses),_this.supportsSetAccount,_this.orchestratorOutage);
}

@override
String toString() {
  final _this = this as SesoriAgentList;
  return 'SesoriAgentList(agents: ${_this.agents}, supportsSetModel: ${_this.supportsSetModel}, harnesses: ${_this.harnesses}, supportsSetAccount: ${_this.supportsSetAccount}, orchestratorOutage: ${_this.orchestratorOutage})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentListCopyWith<$Res>  {
  factory $SesoriAgentListCopyWith(SesoriAgentList value, $Res Function(SesoriAgentList) _then) = _$SesoriAgentListCopyWithImpl;
@useResult
$Res call({
 List<SesoriAgentSummary> agents, bool supportsSetModel, List<SesoriEligibleHarness> harnesses, bool supportsSetAccount, SesoriAgentOutage? orchestratorOutage
});


$SesoriAgentOutageCopyWith<$Res>? get orchestratorOutage;

}
/// @nodoc
class _$SesoriAgentListCopyWithImpl<$Res>
    implements $SesoriAgentListCopyWith<$Res> {
  _$SesoriAgentListCopyWithImpl(this._self, this._then);

  final SesoriAgentList _self;
  final $Res Function(SesoriAgentList) _then;

/// Create a copy of SesoriAgentList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? agents = null,Object? supportsSetModel = null,Object? harnesses = null,Object? supportsSetAccount = null,Object? orchestratorOutage = freezed,}) {
  return _then(SesoriAgentList(
agents: null == agents ? _self.agents : agents // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,supportsSetModel: null == supportsSetModel ? _self.supportsSetModel : supportsSetModel // ignore: cast_nullable_to_non_nullable
as bool,harnesses: null == harnesses ? _self.harnesses : harnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,supportsSetAccount: null == supportsSetAccount ? _self.supportsSetAccount : supportsSetAccount // ignore: cast_nullable_to_non_nullable
as bool,orchestratorOutage: freezed == orchestratorOutage ? _self.orchestratorOutage : orchestratorOutage // ignore: cast_nullable_to_non_nullable
as SesoriAgentOutage?,
  ));
}
/// Create a copy of SesoriAgentList
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentOutageCopyWith<$Res>? get orchestratorOutage {
    if (_self.orchestratorOutage == null) {
    return null;
  }

  return $SesoriAgentOutageCopyWith<$Res>(_self.orchestratorOutage!, (value) {
    return _then(_self.copyWith(orchestratorOutage: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SesoriAgentList implements SesoriAgentList {
  const _SesoriAgentList({required  List<SesoriAgentSummary> agents, this.supportsSetModel = false,  List<SesoriEligibleHarness> harnesses = const <SesoriEligibleHarness>[], this.supportsSetAccount = false, required this.orchestratorOutage}): _agents = agents,_harnesses = harnesses;
  factory _SesoriAgentList.fromJson(Map<String, dynamic> json) => _$SesoriAgentListFromJson(json);

/// Oldest first.
 final  List<SesoriAgentSummary> _agents;
/// Oldest first.
@override List<SesoriAgentSummary> get agents {
  if (_agents is EqualUnmodifiableListView) return _agents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agents);
}

/// Whether the bridge has `POST /agents/:id/model`, which sets the model
/// and effort an agent runs on.
@override@JsonKey() final  bool supportsSetModel;
/// The harnesses an agent can move to with `POST /agents/:id/harness`,
/// the ones `GET /sesori` lists.
 final  List<SesoriEligibleHarness> _harnesses;
/// The harnesses an agent can move to with `POST /agents/:id/harness`,
/// the ones `GET /sesori` lists.
@override@JsonKey() List<SesoriEligibleHarness> get harnesses {
  if (_harnesses is EqualUnmodifiableListView) return _harnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_harnesses);
}

/// Whether the bridge has `POST /agents/:id/account`, which puts an agent
/// or the orchestrator on another account of its harness.
@override@JsonKey() final  bool supportsSetAccount;
/// Why the profile's orchestrator can't work right now; null when nothing
/// is known to keep it from working.
@override final  SesoriAgentOutage? orchestratorOutage;

/// Create a copy of SesoriAgentList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentListCopyWith<_SesoriAgentList> get copyWith => __$SesoriAgentListCopyWithImpl<_SesoriAgentList>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentListToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentList&&const DeepCollectionEquality().equals(other.agents, _agents)&&(identical(other.supportsSetModel, supportsSetModel) || other.supportsSetModel == supportsSetModel)&&const DeepCollectionEquality().equals(other.harnesses, _harnesses)&&(identical(other.supportsSetAccount, supportsSetAccount) || other.supportsSetAccount == supportsSetAccount)&&(identical(other.orchestratorOutage, orchestratorOutage) || other.orchestratorOutage == orchestratorOutage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_agents),supportsSetModel,const DeepCollectionEquality().hash(_harnesses),supportsSetAccount,orchestratorOutage);
}

@override
String toString() {
    return 'SesoriAgentList(agents: $agents, supportsSetModel: $supportsSetModel, harnesses: $harnesses, supportsSetAccount: $supportsSetAccount, orchestratorOutage: $orchestratorOutage)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentListCopyWith<$Res> implements $SesoriAgentListCopyWith<$Res> {
  factory _$SesoriAgentListCopyWith(_SesoriAgentList value, $Res Function(_SesoriAgentList) _then) = __$SesoriAgentListCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriAgentSummary> agents, bool supportsSetModel, List<SesoriEligibleHarness> harnesses, bool supportsSetAccount, SesoriAgentOutage? orchestratorOutage
});


@override $SesoriAgentOutageCopyWith<$Res>? get orchestratorOutage;

}
/// @nodoc
class __$SesoriAgentListCopyWithImpl<$Res>
    implements _$SesoriAgentListCopyWith<$Res> {
  __$SesoriAgentListCopyWithImpl(this._self, this._then);

  final _SesoriAgentList _self;
  final $Res Function(_SesoriAgentList) _then;

/// Create a copy of SesoriAgentList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agents = null,Object? supportsSetModel = null,Object? harnesses = null,Object? supportsSetAccount = null,Object? orchestratorOutage = freezed,}) {
  return _then(_SesoriAgentList(
agents: null == agents ? _self._agents : agents // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,supportsSetModel: null == supportsSetModel ? _self.supportsSetModel : supportsSetModel // ignore: cast_nullable_to_non_nullable
as bool,harnesses: null == harnesses ? _self._harnesses : harnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,supportsSetAccount: null == supportsSetAccount ? _self.supportsSetAccount : supportsSetAccount // ignore: cast_nullable_to_non_nullable
as bool,orchestratorOutage: freezed == orchestratorOutage ? _self.orchestratorOutage : orchestratorOutage // ignore: cast_nullable_to_non_nullable
as SesoriAgentOutage?,
  ));
}

/// Create a copy of SesoriAgentList
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentOutageCopyWith<$Res>? get orchestratorOutage {
    if (_self.orchestratorOutage == null) {
    return null;
  }

  return $SesoriAgentOutageCopyWith<$Res>(_self.orchestratorOutage!, (value) {
    return _then(_self.copyWith(orchestratorOutage: value));
  });
}
}


/// @nodoc
mixin _$SesoriAgentSummary {

 String get id; String get name;/// A short tag the orchestrator gave the agent, if any.
 String? get label;/// The harness its session runs on.
 String get pluginId; String get sessionId;/// Which of the agent's sessions [sessionId] is: one more on each move,
/// so of two reports the higher number names the newer session.
 int get sessionNumber;/// Null while it runs.
 SesoriAgentPauseSummary? get pause;/// When Sesori retired it, in UTC milliseconds; null while it is on the
/// roster. A retired agent takes no more work; its history stays readable.
 int? get retiredAt;/// Why it can't work right now; null when nothing is known to keep it
/// from working.
 SesoriAgentOutage? get outage;
/// Create a copy of SesoriAgentSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentSummaryCopyWith<SesoriAgentSummary> get copyWith => _$SesoriAgentSummaryCopyWithImpl<SesoriAgentSummary>(this as SesoriAgentSummary, _$identity);

  /// Serializes this SesoriAgentSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.sessionNumber, _this.sessionNumber) || other.sessionNumber == _this.sessionNumber)&&(identical(other.pause, _this.pause) || other.pause == _this.pause)&&(identical(other.retiredAt, _this.retiredAt) || other.retiredAt == _this.retiredAt)&&(identical(other.outage, _this.outage) || other.outage == _this.outage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriAgentSummary;
  return Object.hash(runtimeType,_this.id,_this.name,_this.label,_this.pluginId,_this.sessionId,_this.sessionNumber,_this.pause,_this.retiredAt,_this.outage);
}

@override
String toString() {
  final _this = this as SesoriAgentSummary;
  return 'SesoriAgentSummary(id: ${_this.id}, name: ${_this.name}, label: ${_this.label}, pluginId: ${_this.pluginId}, sessionId: ${_this.sessionId}, sessionNumber: ${_this.sessionNumber}, pause: ${_this.pause}, retiredAt: ${_this.retiredAt}, outage: ${_this.outage})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentSummaryCopyWith<$Res>  {
  factory $SesoriAgentSummaryCopyWith(SesoriAgentSummary value, $Res Function(SesoriAgentSummary) _then) = _$SesoriAgentSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? label, String pluginId, String sessionId, int sessionNumber, SesoriAgentPauseSummary? pause, int? retiredAt, SesoriAgentOutage? outage
});


$SesoriAgentPauseSummaryCopyWith<$Res>? get pause;$SesoriAgentOutageCopyWith<$Res>? get outage;

}
/// @nodoc
class _$SesoriAgentSummaryCopyWithImpl<$Res>
    implements $SesoriAgentSummaryCopyWith<$Res> {
  _$SesoriAgentSummaryCopyWithImpl(this._self, this._then);

  final SesoriAgentSummary _self;
  final $Res Function(SesoriAgentSummary) _then;

/// Create a copy of SesoriAgentSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? label = freezed,Object? pluginId = null,Object? sessionId = null,Object? sessionNumber = null,Object? pause = freezed,Object? retiredAt = freezed,Object? outage = freezed,}) {
  return _then(SesoriAgentSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sessionNumber: null == sessionNumber ? _self.sessionNumber : sessionNumber // ignore: cast_nullable_to_non_nullable
as int,pause: freezed == pause ? _self.pause : pause // ignore: cast_nullable_to_non_nullable
as SesoriAgentPauseSummary?,retiredAt: freezed == retiredAt ? _self.retiredAt : retiredAt // ignore: cast_nullable_to_non_nullable
as int?,outage: freezed == outage ? _self.outage : outage // ignore: cast_nullable_to_non_nullable
as SesoriAgentOutage?,
  ));
}
/// Create a copy of SesoriAgentSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentPauseSummaryCopyWith<$Res>? get pause {
    if (_self.pause == null) {
    return null;
  }

  return $SesoriAgentPauseSummaryCopyWith<$Res>(_self.pause!, (value) {
    return _then(_self.copyWith(pause: value));
  });
}/// Create a copy of SesoriAgentSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentOutageCopyWith<$Res>? get outage {
    if (_self.outage == null) {
    return null;
  }

  return $SesoriAgentOutageCopyWith<$Res>(_self.outage!, (value) {
    return _then(_self.copyWith(outage: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SesoriAgentSummary implements SesoriAgentSummary {
  const _SesoriAgentSummary({required this.id, required this.name, required this.label, required this.pluginId, required this.sessionId, required this.sessionNumber, required this.pause, required this.retiredAt, required this.outage});
  factory _SesoriAgentSummary.fromJson(Map<String, dynamic> json) => _$SesoriAgentSummaryFromJson(json);

@override final  String id;
@override final  String name;
/// A short tag the orchestrator gave the agent, if any.
@override final  String? label;
/// The harness its session runs on.
@override final  String pluginId;
@override final  String sessionId;
/// Which of the agent's sessions [sessionId] is: one more on each move,
/// so of two reports the higher number names the newer session.
@override final  int sessionNumber;
/// Null while it runs.
@override final  SesoriAgentPauseSummary? pause;
/// When Sesori retired it, in UTC milliseconds; null while it is on the
/// roster. A retired agent takes no more work; its history stays readable.
@override final  int? retiredAt;
/// Why it can't work right now; null when nothing is known to keep it
/// from working.
@override final  SesoriAgentOutage? outage;

/// Create a copy of SesoriAgentSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentSummaryCopyWith<_SesoriAgentSummary> get copyWith => __$SesoriAgentSummaryCopyWithImpl<_SesoriAgentSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.label, label) || other.label == label)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.sessionNumber, sessionNumber) || other.sessionNumber == sessionNumber)&&(identical(other.pause, pause) || other.pause == pause)&&(identical(other.retiredAt, retiredAt) || other.retiredAt == retiredAt)&&(identical(other.outage, outage) || other.outage == outage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,label,pluginId,sessionId,sessionNumber,pause,retiredAt,outage);
}

@override
String toString() {
    return 'SesoriAgentSummary(id: $id, name: $name, label: $label, pluginId: $pluginId, sessionId: $sessionId, sessionNumber: $sessionNumber, pause: $pause, retiredAt: $retiredAt, outage: $outage)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentSummaryCopyWith<$Res> implements $SesoriAgentSummaryCopyWith<$Res> {
  factory _$SesoriAgentSummaryCopyWith(_SesoriAgentSummary value, $Res Function(_SesoriAgentSummary) _then) = __$SesoriAgentSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? label, String pluginId, String sessionId, int sessionNumber, SesoriAgentPauseSummary? pause, int? retiredAt, SesoriAgentOutage? outage
});


@override $SesoriAgentPauseSummaryCopyWith<$Res>? get pause;@override $SesoriAgentOutageCopyWith<$Res>? get outage;

}
/// @nodoc
class __$SesoriAgentSummaryCopyWithImpl<$Res>
    implements _$SesoriAgentSummaryCopyWith<$Res> {
  __$SesoriAgentSummaryCopyWithImpl(this._self, this._then);

  final _SesoriAgentSummary _self;
  final $Res Function(_SesoriAgentSummary) _then;

/// Create a copy of SesoriAgentSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? label = freezed,Object? pluginId = null,Object? sessionId = null,Object? sessionNumber = null,Object? pause = freezed,Object? retiredAt = freezed,Object? outage = freezed,}) {
  return _then(_SesoriAgentSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sessionNumber: null == sessionNumber ? _self.sessionNumber : sessionNumber // ignore: cast_nullable_to_non_nullable
as int,pause: freezed == pause ? _self.pause : pause // ignore: cast_nullable_to_non_nullable
as SesoriAgentPauseSummary?,retiredAt: freezed == retiredAt ? _self.retiredAt : retiredAt // ignore: cast_nullable_to_non_nullable
as int?,outage: freezed == outage ? _self.outage : outage // ignore: cast_nullable_to_non_nullable
as SesoriAgentOutage?,
  ));
}

/// Create a copy of SesoriAgentSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentPauseSummaryCopyWith<$Res>? get pause {
    if (_self.pause == null) {
    return null;
  }

  return $SesoriAgentPauseSummaryCopyWith<$Res>(_self.pause!, (value) {
    return _then(_self.copyWith(pause: value));
  });
}/// Create a copy of SesoriAgentSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentOutageCopyWith<$Res>? get outage {
    if (_self.outage == null) {
    return null;
  }

  return $SesoriAgentOutageCopyWith<$Res>(_self.outage!, (value) {
    return _then(_self.copyWith(outage: value));
  });
}
}

SesoriAgentOutage _$SesoriAgentOutageFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'usedUp':
          return SesoriAgentOutageUsedUp.fromJson(
            json
          );
                case 'failed':
          return SesoriAgentOutageFailed.fromJson(
            json
          );
        
          default:
            return SesoriAgentOutageUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriAgentOutage {



  /// Serializes this SesoriAgentOutage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentOutage);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentOutage()';
}


}

/// @nodoc
class $SesoriAgentOutageCopyWith<$Res>  {
$SesoriAgentOutageCopyWith(SesoriAgentOutage _, $Res Function(SesoriAgentOutage) __);
}



/// @nodoc
@JsonSerializable()

class SesoriAgentOutageUsedUp implements SesoriAgentOutage {
  const SesoriAgentOutageUsedUp({required this.resetAt, required this.limitedModel,  String? $type}): $type = $type ?? 'usedUp';
  factory SesoriAgentOutageUsedUp.fromJson(Map<String, dynamic> json) => _$SesoriAgentOutageUsedUpFromJson(json);

/// When it comes back, in UTC milliseconds; null when the harness did not
/// say.
 final  int? resetAt;
/// The one model it is used up for, as the harness names it; null when it
/// is used up for all of them.
 final  String? limitedModel;

@JsonKey(name: 'type')
final String $type;


/// Create a copy of SesoriAgentOutage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentOutageUsedUpCopyWith<SesoriAgentOutageUsedUp> get copyWith => _$SesoriAgentOutageUsedUpCopyWithImpl<SesoriAgentOutageUsedUp>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentOutageUsedUpToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentOutageUsedUp&&(identical(other.resetAt, resetAt) || other.resetAt == resetAt)&&(identical(other.limitedModel, limitedModel) || other.limitedModel == limitedModel));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,resetAt,limitedModel);
}

@override
String toString() {
    return 'SesoriAgentOutage.usedUp(resetAt: $resetAt, limitedModel: $limitedModel)';
}


}

/// @nodoc
abstract mixin class $SesoriAgentOutageUsedUpCopyWith<$Res> implements $SesoriAgentOutageCopyWith<$Res> {
  factory $SesoriAgentOutageUsedUpCopyWith(SesoriAgentOutageUsedUp value, $Res Function(SesoriAgentOutageUsedUp) _then) = _$SesoriAgentOutageUsedUpCopyWithImpl;
@useResult
$Res call({
 int? resetAt, String? limitedModel
});




}
/// @nodoc
class _$SesoriAgentOutageUsedUpCopyWithImpl<$Res>
    implements $SesoriAgentOutageUsedUpCopyWith<$Res> {
  _$SesoriAgentOutageUsedUpCopyWithImpl(this._self, this._then);

  final SesoriAgentOutageUsedUp _self;
  final $Res Function(SesoriAgentOutageUsedUp) _then;

/// Create a copy of SesoriAgentOutage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? resetAt = freezed,Object? limitedModel = freezed,}) {
  return _then(SesoriAgentOutageUsedUp(
resetAt: freezed == resetAt ? _self.resetAt : resetAt // ignore: cast_nullable_to_non_nullable
as int?,limitedModel: freezed == limitedModel ? _self.limitedModel : limitedModel // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriAgentOutageFailed implements SesoriAgentOutage {
  const SesoriAgentOutageFailed({ String? $type}): $type = $type ?? 'failed';
  factory SesoriAgentOutageFailed.fromJson(Map<String, dynamic> json) => _$SesoriAgentOutageFailedFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentOutageFailedToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentOutageFailed);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentOutage.failed()';
}


}




/// @nodoc
@JsonSerializable()

class SesoriAgentOutageUnknown implements SesoriAgentOutage {
  const SesoriAgentOutageUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriAgentOutageUnknown.fromJson(Map<String, dynamic> json) => _$SesoriAgentOutageUnknownFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentOutageUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentOutageUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentOutage.unknown()';
}


}





/// @nodoc
mixin _$SesoriAgentPauseSummary {

/// UTC milliseconds.
 int get pausedAt; String get reason;/// Who paused it.
@JsonKey(unknownEnumValue: SesoriAgentPausedBy.unknown) SesoriAgentPausedBy get pausedBy;
/// Create a copy of SesoriAgentPauseSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentPauseSummaryCopyWith<SesoriAgentPauseSummary> get copyWith => _$SesoriAgentPauseSummaryCopyWithImpl<SesoriAgentPauseSummary>(this as SesoriAgentPauseSummary, _$identity);

  /// Serializes this SesoriAgentPauseSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentPauseSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentPauseSummary&&(identical(other.pausedAt, _this.pausedAt) || other.pausedAt == _this.pausedAt)&&(identical(other.reason, _this.reason) || other.reason == _this.reason)&&(identical(other.pausedBy, _this.pausedBy) || other.pausedBy == _this.pausedBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriAgentPauseSummary;
  return Object.hash(runtimeType,_this.pausedAt,_this.reason,_this.pausedBy);
}

@override
String toString() {
  final _this = this as SesoriAgentPauseSummary;
  return 'SesoriAgentPauseSummary(pausedAt: ${_this.pausedAt}, reason: ${_this.reason}, pausedBy: ${_this.pausedBy})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentPauseSummaryCopyWith<$Res>  {
  factory $SesoriAgentPauseSummaryCopyWith(SesoriAgentPauseSummary value, $Res Function(SesoriAgentPauseSummary) _then) = _$SesoriAgentPauseSummaryCopyWithImpl;
@useResult
$Res call({
 int pausedAt, String reason,@JsonKey(unknownEnumValue: SesoriAgentPausedBy.unknown) SesoriAgentPausedBy pausedBy
});




}
/// @nodoc
class _$SesoriAgentPauseSummaryCopyWithImpl<$Res>
    implements $SesoriAgentPauseSummaryCopyWith<$Res> {
  _$SesoriAgentPauseSummaryCopyWithImpl(this._self, this._then);

  final SesoriAgentPauseSummary _self;
  final $Res Function(SesoriAgentPauseSummary) _then;

/// Create a copy of SesoriAgentPauseSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pausedAt = null,Object? reason = null,Object? pausedBy = null,}) {
  return _then(SesoriAgentPauseSummary(
pausedAt: null == pausedAt ? _self.pausedAt : pausedAt // ignore: cast_nullable_to_non_nullable
as int,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,pausedBy: null == pausedBy ? _self.pausedBy : pausedBy // ignore: cast_nullable_to_non_nullable
as SesoriAgentPausedBy,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriAgentPauseSummary implements SesoriAgentPauseSummary {
  const _SesoriAgentPauseSummary({required this.pausedAt, required this.reason, @JsonKey(unknownEnumValue: SesoriAgentPausedBy.unknown) this.pausedBy = SesoriAgentPausedBy.self});
  factory _SesoriAgentPauseSummary.fromJson(Map<String, dynamic> json) => _$SesoriAgentPauseSummaryFromJson(json);

/// UTC milliseconds.
@override final  int pausedAt;
@override final  String reason;
/// Who paused it.
@override@JsonKey(unknownEnumValue: SesoriAgentPausedBy.unknown) final  SesoriAgentPausedBy pausedBy;

/// Create a copy of SesoriAgentPauseSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentPauseSummaryCopyWith<_SesoriAgentPauseSummary> get copyWith => __$SesoriAgentPauseSummaryCopyWithImpl<_SesoriAgentPauseSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentPauseSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentPauseSummary&&(identical(other.pausedAt, pausedAt) || other.pausedAt == pausedAt)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.pausedBy, pausedBy) || other.pausedBy == pausedBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pausedAt,reason,pausedBy);
}

@override
String toString() {
    return 'SesoriAgentPauseSummary(pausedAt: $pausedAt, reason: $reason, pausedBy: $pausedBy)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentPauseSummaryCopyWith<$Res> implements $SesoriAgentPauseSummaryCopyWith<$Res> {
  factory _$SesoriAgentPauseSummaryCopyWith(_SesoriAgentPauseSummary value, $Res Function(_SesoriAgentPauseSummary) _then) = __$SesoriAgentPauseSummaryCopyWithImpl;
@override @useResult
$Res call({
 int pausedAt, String reason,@JsonKey(unknownEnumValue: SesoriAgentPausedBy.unknown) SesoriAgentPausedBy pausedBy
});




}
/// @nodoc
class __$SesoriAgentPauseSummaryCopyWithImpl<$Res>
    implements _$SesoriAgentPauseSummaryCopyWith<$Res> {
  __$SesoriAgentPauseSummaryCopyWithImpl(this._self, this._then);

  final _SesoriAgentPauseSummary _self;
  final $Res Function(_SesoriAgentPauseSummary) _then;

/// Create a copy of SesoriAgentPauseSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pausedAt = null,Object? reason = null,Object? pausedBy = null,}) {
  return _then(_SesoriAgentPauseSummary(
pausedAt: null == pausedAt ? _self.pausedAt : pausedAt // ignore: cast_nullable_to_non_nullable
as int,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,pausedBy: null == pausedBy ? _self.pausedBy : pausedBy // ignore: cast_nullable_to_non_nullable
as SesoriAgentPausedBy,
  ));
}


}


/// @nodoc
mixin _$SetAgentModelRequest {

 AgentModel get model;
/// Create a copy of SetAgentModelRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetAgentModelRequestCopyWith<SetAgentModelRequest> get copyWith => _$SetAgentModelRequestCopyWithImpl<SetAgentModelRequest>(this as SetAgentModelRequest, _$identity);

  /// Serializes this SetAgentModelRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SetAgentModelRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetAgentModelRequest&&(identical(other.model, _this.model) || other.model == _this.model));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SetAgentModelRequest;
  return Object.hash(runtimeType,_this.model);
}

@override
String toString() {
  final _this = this as SetAgentModelRequest;
  return 'SetAgentModelRequest(model: ${_this.model})';
}


}

/// @nodoc
abstract mixin class $SetAgentModelRequestCopyWith<$Res>  {
  factory $SetAgentModelRequestCopyWith(SetAgentModelRequest value, $Res Function(SetAgentModelRequest) _then) = _$SetAgentModelRequestCopyWithImpl;
@useResult
$Res call({
 AgentModel model
});


$AgentModelCopyWith<$Res> get model;

}
/// @nodoc
class _$SetAgentModelRequestCopyWithImpl<$Res>
    implements $SetAgentModelRequestCopyWith<$Res> {
  _$SetAgentModelRequestCopyWithImpl(this._self, this._then);

  final SetAgentModelRequest _self;
  final $Res Function(SetAgentModelRequest) _then;

/// Create a copy of SetAgentModelRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? model = null,}) {
  return _then(SetAgentModelRequest(
model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel,
  ));
}
/// Create a copy of SetAgentModelRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res> get model {
  
  return $AgentModelCopyWith<$Res>(_self.model, (value) {
    return _then(_self.copyWith(model: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SetAgentModelRequest implements SetAgentModelRequest {
  const _SetAgentModelRequest({required this.model});
  factory _SetAgentModelRequest.fromJson(Map<String, dynamic> json) => _$SetAgentModelRequestFromJson(json);

@override final  AgentModel model;

/// Create a copy of SetAgentModelRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SetAgentModelRequestCopyWith<_SetAgentModelRequest> get copyWith => __$SetAgentModelRequestCopyWithImpl<_SetAgentModelRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SetAgentModelRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SetAgentModelRequest&&(identical(other.model, model) || other.model == model));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,model);
}

@override
String toString() {
    return 'SetAgentModelRequest(model: $model)';
}


}

/// @nodoc
abstract mixin class _$SetAgentModelRequestCopyWith<$Res> implements $SetAgentModelRequestCopyWith<$Res> {
  factory _$SetAgentModelRequestCopyWith(_SetAgentModelRequest value, $Res Function(_SetAgentModelRequest) _then) = __$SetAgentModelRequestCopyWithImpl;
@override @useResult
$Res call({
 AgentModel model
});


@override $AgentModelCopyWith<$Res> get model;

}
/// @nodoc
class __$SetAgentModelRequestCopyWithImpl<$Res>
    implements _$SetAgentModelRequestCopyWith<$Res> {
  __$SetAgentModelRequestCopyWithImpl(this._self, this._then);

  final _SetAgentModelRequest _self;
  final $Res Function(_SetAgentModelRequest) _then;

/// Create a copy of SetAgentModelRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? model = null,}) {
  return _then(_SetAgentModelRequest(
model: null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel,
  ));
}

/// Create a copy of SetAgentModelRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res> get model {
  
  return $AgentModelCopyWith<$Res>(_self.model, (value) {
    return _then(_self.copyWith(model: value));
  });
}
}


/// @nodoc
mixin _$SetAgentHarnessRequest {

 String get pluginId; AgentModel? get model;/// Older apps leave it out, which keeps their move on the computer's own
/// login, as before.
 String? get accountId;
/// Create a copy of SetAgentHarnessRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetAgentHarnessRequestCopyWith<SetAgentHarnessRequest> get copyWith => _$SetAgentHarnessRequestCopyWithImpl<SetAgentHarnessRequest>(this as SetAgentHarnessRequest, _$identity);

  /// Serializes this SetAgentHarnessRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SetAgentHarnessRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetAgentHarnessRequest&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SetAgentHarnessRequest;
  return Object.hash(runtimeType,_this.pluginId,_this.model,_this.accountId);
}

@override
String toString() {
  final _this = this as SetAgentHarnessRequest;
  return 'SetAgentHarnessRequest(pluginId: ${_this.pluginId}, model: ${_this.model}, accountId: ${_this.accountId})';
}


}

/// @nodoc
abstract mixin class $SetAgentHarnessRequestCopyWith<$Res>  {
  factory $SetAgentHarnessRequestCopyWith(SetAgentHarnessRequest value, $Res Function(SetAgentHarnessRequest) _then) = _$SetAgentHarnessRequestCopyWithImpl;
@useResult
$Res call({
 String pluginId, AgentModel? model, String? accountId
});


$AgentModelCopyWith<$Res>? get model;

}
/// @nodoc
class _$SetAgentHarnessRequestCopyWithImpl<$Res>
    implements $SetAgentHarnessRequestCopyWith<$Res> {
  _$SetAgentHarnessRequestCopyWithImpl(this._self, this._then);

  final SetAgentHarnessRequest _self;
  final $Res Function(SetAgentHarnessRequest) _then;

/// Create a copy of SetAgentHarnessRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pluginId = null,Object? model = freezed,Object? accountId = freezed,}) {
  return _then(SetAgentHarnessRequest(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of SetAgentHarnessRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get model {
    if (_self.model == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.model!, (value) {
    return _then(_self.copyWith(model: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SetAgentHarnessRequest implements SetAgentHarnessRequest {
  const _SetAgentHarnessRequest({required this.pluginId, required this.model, required this.accountId});
  factory _SetAgentHarnessRequest.fromJson(Map<String, dynamic> json) => _$SetAgentHarnessRequestFromJson(json);

@override final  String pluginId;
@override final  AgentModel? model;
/// Older apps leave it out, which keeps their move on the computer's own
/// login, as before.
@override final  String? accountId;

/// Create a copy of SetAgentHarnessRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SetAgentHarnessRequestCopyWith<_SetAgentHarnessRequest> get copyWith => __$SetAgentHarnessRequestCopyWithImpl<_SetAgentHarnessRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SetAgentHarnessRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SetAgentHarnessRequest&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.model, model) || other.model == model)&&(identical(other.accountId, accountId) || other.accountId == accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,model,accountId);
}

@override
String toString() {
    return 'SetAgentHarnessRequest(pluginId: $pluginId, model: $model, accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class _$SetAgentHarnessRequestCopyWith<$Res> implements $SetAgentHarnessRequestCopyWith<$Res> {
  factory _$SetAgentHarnessRequestCopyWith(_SetAgentHarnessRequest value, $Res Function(_SetAgentHarnessRequest) _then) = __$SetAgentHarnessRequestCopyWithImpl;
@override @useResult
$Res call({
 String pluginId, AgentModel? model, String? accountId
});


@override $AgentModelCopyWith<$Res>? get model;

}
/// @nodoc
class __$SetAgentHarnessRequestCopyWithImpl<$Res>
    implements _$SetAgentHarnessRequestCopyWith<$Res> {
  __$SetAgentHarnessRequestCopyWithImpl(this._self, this._then);

  final _SetAgentHarnessRequest _self;
  final $Res Function(_SetAgentHarnessRequest) _then;

/// Create a copy of SetAgentHarnessRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? model = freezed,Object? accountId = freezed,}) {
  return _then(_SetAgentHarnessRequest(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of SetAgentHarnessRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get model {
    if (_self.model == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.model!, (value) {
    return _then(_self.copyWith(model: value));
  });
}
}


/// @nodoc
mixin _$SetAgentAccountRequest {

 String? get accountId;
/// Create a copy of SetAgentAccountRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetAgentAccountRequestCopyWith<SetAgentAccountRequest> get copyWith => _$SetAgentAccountRequestCopyWithImpl<SetAgentAccountRequest>(this as SetAgentAccountRequest, _$identity);

  /// Serializes this SetAgentAccountRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SetAgentAccountRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetAgentAccountRequest&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SetAgentAccountRequest;
  return Object.hash(runtimeType,_this.accountId);
}

@override
String toString() {
  final _this = this as SetAgentAccountRequest;
  return 'SetAgentAccountRequest(accountId: ${_this.accountId})';
}


}

/// @nodoc
abstract mixin class $SetAgentAccountRequestCopyWith<$Res>  {
  factory $SetAgentAccountRequestCopyWith(SetAgentAccountRequest value, $Res Function(SetAgentAccountRequest) _then) = _$SetAgentAccountRequestCopyWithImpl;
@useResult
$Res call({
 String? accountId
});




}
/// @nodoc
class _$SetAgentAccountRequestCopyWithImpl<$Res>
    implements $SetAgentAccountRequestCopyWith<$Res> {
  _$SetAgentAccountRequestCopyWithImpl(this._self, this._then);

  final SetAgentAccountRequest _self;
  final $Res Function(SetAgentAccountRequest) _then;

/// Create a copy of SetAgentAccountRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? accountId = freezed,}) {
  return _then(SetAgentAccountRequest(
accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SetAgentAccountRequest implements SetAgentAccountRequest {
  const _SetAgentAccountRequest({required this.accountId});
  factory _SetAgentAccountRequest.fromJson(Map<String, dynamic> json) => _$SetAgentAccountRequestFromJson(json);

@override final  String? accountId;

/// Create a copy of SetAgentAccountRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SetAgentAccountRequestCopyWith<_SetAgentAccountRequest> get copyWith => __$SetAgentAccountRequestCopyWithImpl<_SetAgentAccountRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SetAgentAccountRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SetAgentAccountRequest&&(identical(other.accountId, accountId) || other.accountId == accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,accountId);
}

@override
String toString() {
    return 'SetAgentAccountRequest(accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class _$SetAgentAccountRequestCopyWith<$Res> implements $SetAgentAccountRequestCopyWith<$Res> {
  factory _$SetAgentAccountRequestCopyWith(_SetAgentAccountRequest value, $Res Function(_SetAgentAccountRequest) _then) = __$SetAgentAccountRequestCopyWithImpl;
@override @useResult
$Res call({
 String? accountId
});




}
/// @nodoc
class __$SetAgentAccountRequestCopyWithImpl<$Res>
    implements _$SetAgentAccountRequestCopyWith<$Res> {
  __$SetAgentAccountRequestCopyWithImpl(this._self, this._then);

  final _SetAgentAccountRequest _self;
  final $Res Function(_SetAgentAccountRequest) _then;

/// Create a copy of SetAgentAccountRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? accountId = freezed,}) {
  return _then(_SetAgentAccountRequest(
accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SetAgentAccountRefusalResponse {

@JsonKey(unknownEnumValue: SetAgentAccountRefusalReason.unknown) SetAgentAccountRefusalReason get reason;
/// Create a copy of SetAgentAccountRefusalResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetAgentAccountRefusalResponseCopyWith<SetAgentAccountRefusalResponse> get copyWith => _$SetAgentAccountRefusalResponseCopyWithImpl<SetAgentAccountRefusalResponse>(this as SetAgentAccountRefusalResponse, _$identity);

  /// Serializes this SetAgentAccountRefusalResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SetAgentAccountRefusalResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetAgentAccountRefusalResponse&&(identical(other.reason, _this.reason) || other.reason == _this.reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SetAgentAccountRefusalResponse;
  return Object.hash(runtimeType,_this.reason);
}

@override
String toString() {
  final _this = this as SetAgentAccountRefusalResponse;
  return 'SetAgentAccountRefusalResponse(reason: ${_this.reason})';
}


}

/// @nodoc
abstract mixin class $SetAgentAccountRefusalResponseCopyWith<$Res>  {
  factory $SetAgentAccountRefusalResponseCopyWith(SetAgentAccountRefusalResponse value, $Res Function(SetAgentAccountRefusalResponse) _then) = _$SetAgentAccountRefusalResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: SetAgentAccountRefusalReason.unknown) SetAgentAccountRefusalReason reason
});




}
/// @nodoc
class _$SetAgentAccountRefusalResponseCopyWithImpl<$Res>
    implements $SetAgentAccountRefusalResponseCopyWith<$Res> {
  _$SetAgentAccountRefusalResponseCopyWithImpl(this._self, this._then);

  final SetAgentAccountRefusalResponse _self;
  final $Res Function(SetAgentAccountRefusalResponse) _then;

/// Create a copy of SetAgentAccountRefusalResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? reason = null,}) {
  return _then(SetAgentAccountRefusalResponse(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as SetAgentAccountRefusalReason,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SetAgentAccountRefusalResponse implements SetAgentAccountRefusalResponse {
  const _SetAgentAccountRefusalResponse({@JsonKey(unknownEnumValue: SetAgentAccountRefusalReason.unknown) required this.reason});
  factory _SetAgentAccountRefusalResponse.fromJson(Map<String, dynamic> json) => _$SetAgentAccountRefusalResponseFromJson(json);

@override@JsonKey(unknownEnumValue: SetAgentAccountRefusalReason.unknown) final  SetAgentAccountRefusalReason reason;

/// Create a copy of SetAgentAccountRefusalResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SetAgentAccountRefusalResponseCopyWith<_SetAgentAccountRefusalResponse> get copyWith => __$SetAgentAccountRefusalResponseCopyWithImpl<_SetAgentAccountRefusalResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SetAgentAccountRefusalResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SetAgentAccountRefusalResponse&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'SetAgentAccountRefusalResponse(reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$SetAgentAccountRefusalResponseCopyWith<$Res> implements $SetAgentAccountRefusalResponseCopyWith<$Res> {
  factory _$SetAgentAccountRefusalResponseCopyWith(_SetAgentAccountRefusalResponse value, $Res Function(_SetAgentAccountRefusalResponse) _then) = __$SetAgentAccountRefusalResponseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: SetAgentAccountRefusalReason.unknown) SetAgentAccountRefusalReason reason
});




}
/// @nodoc
class __$SetAgentAccountRefusalResponseCopyWithImpl<$Res>
    implements _$SetAgentAccountRefusalResponseCopyWith<$Res> {
  __$SetAgentAccountRefusalResponseCopyWithImpl(this._self, this._then);

  final _SetAgentAccountRefusalResponse _self;
  final $Res Function(_SetAgentAccountRefusalResponse) _then;

/// Create a copy of SetAgentAccountRefusalResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(_SetAgentAccountRefusalResponse(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as SetAgentAccountRefusalReason,
  ));
}


}

// dart format on
