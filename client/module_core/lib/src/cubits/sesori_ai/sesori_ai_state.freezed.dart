// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_ai_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriAiCatalog {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAiCatalog);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAiCatalog()';
}


}

/// @nodoc
class $SesoriAiCatalogCopyWith<$Res>  {
$SesoriAiCatalogCopyWith(SesoriAiCatalog _, $Res Function(SesoriAiCatalog) __);
}



/// @nodoc


class SesoriAiCatalogLoading implements SesoriAiCatalog {
  const SesoriAiCatalogLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAiCatalogLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAiCatalog.loading()';
}


}




/// @nodoc


class SesoriAiCatalogFailed implements SesoriAiCatalog {
  const SesoriAiCatalogFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAiCatalogFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAiCatalog.failed()';
}


}




/// @nodoc


class SesoriAiCatalogLoaded implements SesoriAiCatalog {
  const SesoriAiCatalogLoaded({required  List<ProviderInfo> providers, required  List<ModelPickerSection> sections}): _providers = providers,_sections = sections;
  

 final  List<ProviderInfo> _providers;
 List<ProviderInfo> get providers {
  if (_providers is EqualUnmodifiableListView) return _providers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_providers);
}

/// Built once per harness, so the list keeps its rows across rebuilds.
 final  List<ModelPickerSection> _sections;
/// Built once per harness, so the list keeps its rows across rebuilds.
 List<ModelPickerSection> get sections {
  if (_sections is EqualUnmodifiableListView) return _sections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sections);
}


/// Create a copy of SesoriAiCatalog
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAiCatalogLoadedCopyWith<SesoriAiCatalogLoaded> get copyWith => _$SesoriAiCatalogLoadedCopyWithImpl<SesoriAiCatalogLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAiCatalogLoaded&&const DeepCollectionEquality().equals(other.providers, _providers)&&const DeepCollectionEquality().equals(other.sections, _sections));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_providers),const DeepCollectionEquality().hash(_sections));
}

@override
String toString() {
    return 'SesoriAiCatalog.loaded(providers: $providers, sections: $sections)';
}


}

/// @nodoc
abstract mixin class $SesoriAiCatalogLoadedCopyWith<$Res> implements $SesoriAiCatalogCopyWith<$Res> {
  factory $SesoriAiCatalogLoadedCopyWith(SesoriAiCatalogLoaded value, $Res Function(SesoriAiCatalogLoaded) _then) = _$SesoriAiCatalogLoadedCopyWithImpl;
@useResult
$Res call({
 List<ProviderInfo> providers, List<ModelPickerSection> sections
});




}
/// @nodoc
class _$SesoriAiCatalogLoadedCopyWithImpl<$Res>
    implements $SesoriAiCatalogLoadedCopyWith<$Res> {
  _$SesoriAiCatalogLoadedCopyWithImpl(this._self, this._then);

  final SesoriAiCatalogLoaded _self;
  final $Res Function(SesoriAiCatalogLoaded) _then;

/// Create a copy of SesoriAiCatalog
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? providers = null,Object? sections = null,}) {
  return _then(SesoriAiCatalogLoaded(
providers: null == providers ? _self._providers : providers // ignore: cast_nullable_to_non_nullable
as List<ProviderInfo>,sections: null == sections ? _self._sections : sections // ignore: cast_nullable_to_non_nullable
as List<ModelPickerSection>,
  ));
}


}

/// @nodoc
mixin _$SesoriAiState {

 String get currentPluginId;/// The harness the sheet shows.
 String get pluginId; Map<String, SesoriAiCatalog> get catalogs;/// The model on the current harness as last picked; a failed save puts
/// back the last saved one.
 AgentModel? get model;/// The account on the current harness as last picked; null for the
/// computer's login. A failed save puts back the account it runs on.
 String? get accountId;/// [accountId] is picked but not yet saved.
 bool get accountPending;/// The picks on another harness, applied only by a switch.
 AgentModel? get targetModel; String? get targetAccountId;/// A switch to another harness awaits the computer.
 bool get switching;
/// Create a copy of SesoriAiState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAiStateCopyWith<SesoriAiState> get copyWith => _$SesoriAiStateCopyWithImpl<SesoriAiState>(this as SesoriAiState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriAiState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAiState&&(identical(other.currentPluginId, _this.currentPluginId) || other.currentPluginId == _this.currentPluginId)&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&const DeepCollectionEquality().equals(other.catalogs, _this.catalogs)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.accountPending, _this.accountPending) || other.accountPending == _this.accountPending)&&(identical(other.targetModel, _this.targetModel) || other.targetModel == _this.targetModel)&&(identical(other.targetAccountId, _this.targetAccountId) || other.targetAccountId == _this.targetAccountId)&&(identical(other.switching, _this.switching) || other.switching == _this.switching));
}


@override
int get hashCode {
  final _this = this as SesoriAiState;
  return Object.hash(runtimeType,_this.currentPluginId,_this.pluginId,const DeepCollectionEquality().hash(_this.catalogs),_this.model,_this.accountId,_this.accountPending,_this.targetModel,_this.targetAccountId,_this.switching);
}

@override
String toString() {
  final _this = this as SesoriAiState;
  return 'SesoriAiState(currentPluginId: ${_this.currentPluginId}, pluginId: ${_this.pluginId}, catalogs: ${_this.catalogs}, model: ${_this.model}, accountId: ${_this.accountId}, accountPending: ${_this.accountPending}, targetModel: ${_this.targetModel}, targetAccountId: ${_this.targetAccountId}, switching: ${_this.switching})';
}


}

/// @nodoc
abstract mixin class $SesoriAiStateCopyWith<$Res>  {
  factory $SesoriAiStateCopyWith(SesoriAiState value, $Res Function(SesoriAiState) _then) = _$SesoriAiStateCopyWithImpl;
@useResult
$Res call({
 String currentPluginId, String pluginId, Map<String, SesoriAiCatalog> catalogs, AgentModel? model, String? accountId, bool accountPending, AgentModel? targetModel, String? targetAccountId, bool switching
});


$AgentModelCopyWith<$Res>? get model;$AgentModelCopyWith<$Res>? get targetModel;

}
/// @nodoc
class _$SesoriAiStateCopyWithImpl<$Res>
    implements $SesoriAiStateCopyWith<$Res> {
  _$SesoriAiStateCopyWithImpl(this._self, this._then);

  final SesoriAiState _self;
  final $Res Function(SesoriAiState) _then;

/// Create a copy of SesoriAiState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? currentPluginId = null,Object? pluginId = null,Object? catalogs = null,Object? model = freezed,Object? accountId = freezed,Object? accountPending = null,Object? targetModel = freezed,Object? targetAccountId = freezed,Object? switching = null,}) {
  return _then(SesoriAiState(
currentPluginId: null == currentPluginId ? _self.currentPluginId : currentPluginId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,catalogs: null == catalogs ? _self.catalogs : catalogs // ignore: cast_nullable_to_non_nullable
as Map<String, SesoriAiCatalog>,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,accountPending: null == accountPending ? _self.accountPending : accountPending // ignore: cast_nullable_to_non_nullable
as bool,targetModel: freezed == targetModel ? _self.targetModel : targetModel // ignore: cast_nullable_to_non_nullable
as AgentModel?,targetAccountId: freezed == targetAccountId ? _self.targetAccountId : targetAccountId // ignore: cast_nullable_to_non_nullable
as String?,switching: null == switching ? _self.switching : switching // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of SesoriAiState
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
}/// Create a copy of SesoriAiState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get targetModel {
    if (_self.targetModel == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.targetModel!, (value) {
    return _then(_self.copyWith(targetModel: value));
  });
}
}



/// @nodoc


class _SesoriAiState extends SesoriAiState {
  const _SesoriAiState({required this.currentPluginId, required this.pluginId, required  Map<String, SesoriAiCatalog> catalogs, required this.model, required this.accountId, required this.accountPending, required this.targetModel, required this.targetAccountId, required this.switching}): _catalogs = catalogs,super._();
  

@override final  String currentPluginId;
/// The harness the sheet shows.
@override final  String pluginId;
 final  Map<String, SesoriAiCatalog> _catalogs;
@override Map<String, SesoriAiCatalog> get catalogs {
  if (_catalogs is EqualUnmodifiableMapView) return _catalogs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_catalogs);
}

/// The model on the current harness as last picked; a failed save puts
/// back the last saved one.
@override final  AgentModel? model;
/// The account on the current harness as last picked; null for the
/// computer's login. A failed save puts back the account it runs on.
@override final  String? accountId;
/// [accountId] is picked but not yet saved.
@override final  bool accountPending;
/// The picks on another harness, applied only by a switch.
@override final  AgentModel? targetModel;
@override final  String? targetAccountId;
/// A switch to another harness awaits the computer.
@override final  bool switching;

/// Create a copy of SesoriAiState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAiStateCopyWith<_SesoriAiState> get copyWith => __$SesoriAiStateCopyWithImpl<_SesoriAiState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAiState&&(identical(other.currentPluginId, currentPluginId) || other.currentPluginId == currentPluginId)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&const DeepCollectionEquality().equals(other.catalogs, _catalogs)&&(identical(other.model, model) || other.model == model)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.accountPending, accountPending) || other.accountPending == accountPending)&&(identical(other.targetModel, targetModel) || other.targetModel == targetModel)&&(identical(other.targetAccountId, targetAccountId) || other.targetAccountId == targetAccountId)&&(identical(other.switching, switching) || other.switching == switching));
}


@override
int get hashCode {
    return Object.hash(runtimeType,currentPluginId,pluginId,const DeepCollectionEquality().hash(_catalogs),model,accountId,accountPending,targetModel,targetAccountId,switching);
}

@override
String toString() {
    return 'SesoriAiState(currentPluginId: $currentPluginId, pluginId: $pluginId, catalogs: $catalogs, model: $model, accountId: $accountId, accountPending: $accountPending, targetModel: $targetModel, targetAccountId: $targetAccountId, switching: $switching)';
}


}

/// @nodoc
abstract mixin class _$SesoriAiStateCopyWith<$Res> implements $SesoriAiStateCopyWith<$Res> {
  factory _$SesoriAiStateCopyWith(_SesoriAiState value, $Res Function(_SesoriAiState) _then) = __$SesoriAiStateCopyWithImpl;
@override @useResult
$Res call({
 String currentPluginId, String pluginId, Map<String, SesoriAiCatalog> catalogs, AgentModel? model, String? accountId, bool accountPending, AgentModel? targetModel, String? targetAccountId, bool switching
});


@override $AgentModelCopyWith<$Res>? get model;@override $AgentModelCopyWith<$Res>? get targetModel;

}
/// @nodoc
class __$SesoriAiStateCopyWithImpl<$Res>
    implements _$SesoriAiStateCopyWith<$Res> {
  __$SesoriAiStateCopyWithImpl(this._self, this._then);

  final _SesoriAiState _self;
  final $Res Function(_SesoriAiState) _then;

/// Create a copy of SesoriAiState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? currentPluginId = null,Object? pluginId = null,Object? catalogs = null,Object? model = freezed,Object? accountId = freezed,Object? accountPending = null,Object? targetModel = freezed,Object? targetAccountId = freezed,Object? switching = null,}) {
  return _then(_SesoriAiState(
currentPluginId: null == currentPluginId ? _self.currentPluginId : currentPluginId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,catalogs: null == catalogs ? _self._catalogs : catalogs // ignore: cast_nullable_to_non_nullable
as Map<String, SesoriAiCatalog>,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,accountPending: null == accountPending ? _self.accountPending : accountPending // ignore: cast_nullable_to_non_nullable
as bool,targetModel: freezed == targetModel ? _self.targetModel : targetModel // ignore: cast_nullable_to_non_nullable
as AgentModel?,targetAccountId: freezed == targetAccountId ? _self.targetAccountId : targetAccountId // ignore: cast_nullable_to_non_nullable
as String?,switching: null == switching ? _self.switching : switching // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of SesoriAiState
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
}/// Create a copy of SesoriAiState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get targetModel {
    if (_self.targetModel == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.targetModel!, (value) {
    return _then(_self.copyWith(targetModel: value));
  });
}
}

// dart format on
