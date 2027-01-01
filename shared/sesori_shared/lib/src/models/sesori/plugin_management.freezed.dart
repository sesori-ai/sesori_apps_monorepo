// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'plugin_management.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
PluginInstallProgress _$PluginInstallProgressFromJson(
  Map<String, dynamic> json
) {
        switch (json['phase']) {
                  case 'downloading':
          return PluginInstallProgressDownloading.fromJson(
            json
          );
                case 'verifying':
          return PluginInstallProgressVerifying.fromJson(
            json
          );
                case 'extracting':
          return PluginInstallProgressExtracting.fromJson(
            json
          );
                case 'finalizing':
          return PluginInstallProgressFinalizing.fromJson(
            json
          );
        
          default:
            return PluginInstallProgressUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$PluginInstallProgress {



  /// Serializes this PluginInstallProgress to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginInstallProgress);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginInstallProgress()';
}


}

/// @nodoc
class $PluginInstallProgressCopyWith<$Res>  {
$PluginInstallProgressCopyWith(PluginInstallProgress _, $Res Function(PluginInstallProgress) __);
}



/// @nodoc
@JsonSerializable()

class PluginInstallProgressDownloading implements PluginInstallProgress {
  const PluginInstallProgressDownloading({required this.percent, required this.receivedBytes, required this.totalBytes,  String? $type}): $type = $type ?? 'downloading';
  factory PluginInstallProgressDownloading.fromJson(Map<String, dynamic> json) => _$PluginInstallProgressDownloadingFromJson(json);

 final  int? percent;
 final  int? receivedBytes;
 final  int? totalBytes;

@JsonKey(name: 'phase')
final String $type;


/// Create a copy of PluginInstallProgress
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginInstallProgressDownloadingCopyWith<PluginInstallProgressDownloading> get copyWith => _$PluginInstallProgressDownloadingCopyWithImpl<PluginInstallProgressDownloading>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PluginInstallProgressDownloadingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginInstallProgressDownloading&&(identical(other.percent, percent) || other.percent == percent)&&(identical(other.receivedBytes, receivedBytes) || other.receivedBytes == receivedBytes)&&(identical(other.totalBytes, totalBytes) || other.totalBytes == totalBytes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,percent,receivedBytes,totalBytes);
}

@override
String toString() {
    return 'PluginInstallProgress.downloading(percent: $percent, receivedBytes: $receivedBytes, totalBytes: $totalBytes)';
}


}

/// @nodoc
abstract mixin class $PluginInstallProgressDownloadingCopyWith<$Res> implements $PluginInstallProgressCopyWith<$Res> {
  factory $PluginInstallProgressDownloadingCopyWith(PluginInstallProgressDownloading value, $Res Function(PluginInstallProgressDownloading) _then) = _$PluginInstallProgressDownloadingCopyWithImpl;
@useResult
$Res call({
 int? percent, int? receivedBytes, int? totalBytes
});




}
/// @nodoc
class _$PluginInstallProgressDownloadingCopyWithImpl<$Res>
    implements $PluginInstallProgressDownloadingCopyWith<$Res> {
  _$PluginInstallProgressDownloadingCopyWithImpl(this._self, this._then);

  final PluginInstallProgressDownloading _self;
  final $Res Function(PluginInstallProgressDownloading) _then;

/// Create a copy of PluginInstallProgress
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? percent = freezed,Object? receivedBytes = freezed,Object? totalBytes = freezed,}) {
  return _then(PluginInstallProgressDownloading(
percent: freezed == percent ? _self.percent : percent // ignore: cast_nullable_to_non_nullable
as int?,receivedBytes: freezed == receivedBytes ? _self.receivedBytes : receivedBytes // ignore: cast_nullable_to_non_nullable
as int?,totalBytes: freezed == totalBytes ? _self.totalBytes : totalBytes // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
@JsonSerializable()

class PluginInstallProgressVerifying implements PluginInstallProgress {
  const PluginInstallProgressVerifying({ String? $type}): $type = $type ?? 'verifying';
  factory PluginInstallProgressVerifying.fromJson(Map<String, dynamic> json) => _$PluginInstallProgressVerifyingFromJson(json);



@JsonKey(name: 'phase')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginInstallProgressVerifyingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginInstallProgressVerifying);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginInstallProgress.verifying()';
}


}




/// @nodoc
@JsonSerializable()

class PluginInstallProgressExtracting implements PluginInstallProgress {
  const PluginInstallProgressExtracting({ String? $type}): $type = $type ?? 'extracting';
  factory PluginInstallProgressExtracting.fromJson(Map<String, dynamic> json) => _$PluginInstallProgressExtractingFromJson(json);



@JsonKey(name: 'phase')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginInstallProgressExtractingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginInstallProgressExtracting);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginInstallProgress.extracting()';
}


}




/// @nodoc
@JsonSerializable()

class PluginInstallProgressFinalizing implements PluginInstallProgress {
  const PluginInstallProgressFinalizing({ String? $type}): $type = $type ?? 'finalizing';
  factory PluginInstallProgressFinalizing.fromJson(Map<String, dynamic> json) => _$PluginInstallProgressFinalizingFromJson(json);



@JsonKey(name: 'phase')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginInstallProgressFinalizingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginInstallProgressFinalizing);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginInstallProgress.finalizing()';
}


}




/// @nodoc
@JsonSerializable()

class PluginInstallProgressUnknown implements PluginInstallProgress {
  const PluginInstallProgressUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory PluginInstallProgressUnknown.fromJson(Map<String, dynamic> json) => _$PluginInstallProgressUnknownFromJson(json);



@JsonKey(name: 'phase')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginInstallProgressUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginInstallProgressUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginInstallProgress.unknown()';
}


}





/// @nodoc
mixin _$PluginManagementMetadata {

 PluginSetupMetadata get setup;@JsonKey(unknownEnumValue: PluginRuntimeState.unknown) PluginRuntimeState get runtimeState;@JsonKey(unknownEnumValue: PluginManagementWorkState.unknown) PluginManagementWorkState get workState;@JsonKey(unknownEnumValue: PluginAuthenticationState.unknown) PluginAuthenticationState get authenticationState;/// An install the bridge is running for this harness, so a client that
/// joined after its progress events still shows it as installing. A
/// background update of a harness that is already ready reports idle.
@JsonKey(unknownEnumValue: PluginInstallActivity.unknown) PluginInstallActivity? get installActivity;/// The latest progress of the install [installActivity] reports, so a
/// client that joined mid-install shows how far it got. Null while no
/// install runs, and before the running one reports its first phase.
 PluginInstallProgress? get installProgress; int get idleTimeoutMins; bool get hasIdleTimeoutOverride;@JsonKey(unknownEnumValue: PluginManagementCapability.unknown) Set<PluginManagementCapability> get managementCapabilities;/// Where this harness answers MCP inventory; empty when it has no MCP
/// support.
@JsonKey(unknownEnumValue: McpScopeKind.unknown) Set<McpScopeKind>? get mcpScopes; String? get actionHint;/// Why a failed harness could not start, in words its plugin wrote for the
/// user. Null when the harness has not failed or gave no such reason; older
/// bridges omit it, which reads the same.
 String? get failureReason;/// The accounts added for this harness beside the computer's own login,
/// oldest first. Empty when none were added or the harness has no
/// [PluginManagementCapability.accounts].
 List<HarnessAccountSummary> get accounts;/// Whether this harness offers added accounts. Null when its plugin has no
/// accounts on any platform.
@JsonKey(unknownEnumValue: HarnessAccountsSupport.unknown) HarnessAccountsSupport? get accountsSupport;/// What an unnamed added account is called. Null when the harness has no
/// accounts; older bridges omit it, which reads the same.
@JsonKey(unknownEnumValue: HarnessAccountDefaultName.unknown) HarnessAccountDefaultName? get accountDefaultName;/// What to tell the user before removing an added account. Null when the
/// harness has nothing to tell.
@JsonKey(unknownEnumValue: HarnessAccountRemovalNotice.unknown) HarnessAccountRemovalNotice? get accountRemovalNotice;/// The email of the computer's own login, when the harness keeps one on
/// this computer. Null when it keeps none, or the harness has no accounts.
 String? get computerAccountEmail;
/// Create a copy of PluginManagementMetadata
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginManagementMetadataCopyWith<PluginManagementMetadata> get copyWith => _$PluginManagementMetadataCopyWithImpl<PluginManagementMetadata>(this as PluginManagementMetadata, _$identity);

  /// Serializes this PluginManagementMetadata to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PluginManagementMetadata;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginManagementMetadata&&(identical(other.setup, _this.setup) || other.setup == _this.setup)&&(identical(other.runtimeState, _this.runtimeState) || other.runtimeState == _this.runtimeState)&&(identical(other.workState, _this.workState) || other.workState == _this.workState)&&(identical(other.authenticationState, _this.authenticationState) || other.authenticationState == _this.authenticationState)&&(identical(other.installActivity, _this.installActivity) || other.installActivity == _this.installActivity)&&(identical(other.installProgress, _this.installProgress) || other.installProgress == _this.installProgress)&&(identical(other.idleTimeoutMins, _this.idleTimeoutMins) || other.idleTimeoutMins == _this.idleTimeoutMins)&&(identical(other.hasIdleTimeoutOverride, _this.hasIdleTimeoutOverride) || other.hasIdleTimeoutOverride == _this.hasIdleTimeoutOverride)&&const DeepCollectionEquality().equals(other.managementCapabilities, _this.managementCapabilities)&&const DeepCollectionEquality().equals(other.mcpScopes, _this.mcpScopes)&&(identical(other.actionHint, _this.actionHint) || other.actionHint == _this.actionHint)&&(identical(other.failureReason, _this.failureReason) || other.failureReason == _this.failureReason)&&const DeepCollectionEquality().equals(other.accounts, _this.accounts)&&(identical(other.accountsSupport, _this.accountsSupport) || other.accountsSupport == _this.accountsSupport)&&(identical(other.accountDefaultName, _this.accountDefaultName) || other.accountDefaultName == _this.accountDefaultName)&&(identical(other.accountRemovalNotice, _this.accountRemovalNotice) || other.accountRemovalNotice == _this.accountRemovalNotice)&&(identical(other.computerAccountEmail, _this.computerAccountEmail) || other.computerAccountEmail == _this.computerAccountEmail));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PluginManagementMetadata;
  return Object.hash(runtimeType,_this.setup,_this.runtimeState,_this.workState,_this.authenticationState,_this.installActivity,_this.installProgress,_this.idleTimeoutMins,_this.hasIdleTimeoutOverride,const DeepCollectionEquality().hash(_this.managementCapabilities),const DeepCollectionEquality().hash(_this.mcpScopes),_this.actionHint,_this.failureReason,const DeepCollectionEquality().hash(_this.accounts),_this.accountsSupport,_this.accountDefaultName,_this.accountRemovalNotice,_this.computerAccountEmail);
}

@override
String toString() {
  final _this = this as PluginManagementMetadata;
  return 'PluginManagementMetadata(setup: ${_this.setup}, runtimeState: ${_this.runtimeState}, workState: ${_this.workState}, authenticationState: ${_this.authenticationState}, installActivity: ${_this.installActivity}, installProgress: ${_this.installProgress}, idleTimeoutMins: ${_this.idleTimeoutMins}, hasIdleTimeoutOverride: ${_this.hasIdleTimeoutOverride}, managementCapabilities: ${_this.managementCapabilities}, mcpScopes: ${_this.mcpScopes}, actionHint: ${_this.actionHint}, failureReason: ${_this.failureReason}, accounts: ${_this.accounts}, accountsSupport: ${_this.accountsSupport}, accountDefaultName: ${_this.accountDefaultName}, accountRemovalNotice: ${_this.accountRemovalNotice}, computerAccountEmail: ${_this.computerAccountEmail})';
}


}

/// @nodoc
abstract mixin class $PluginManagementMetadataCopyWith<$Res>  {
  factory $PluginManagementMetadataCopyWith(PluginManagementMetadata value, $Res Function(PluginManagementMetadata) _then) = _$PluginManagementMetadataCopyWithImpl;
@useResult
$Res call({
 PluginSetupMetadata setup,@JsonKey(unknownEnumValue: PluginRuntimeState.unknown) PluginRuntimeState runtimeState,@JsonKey(unknownEnumValue: PluginManagementWorkState.unknown) PluginManagementWorkState workState,@JsonKey(unknownEnumValue: PluginAuthenticationState.unknown) PluginAuthenticationState authenticationState,@JsonKey(unknownEnumValue: PluginInstallActivity.unknown) PluginInstallActivity? installActivity, PluginInstallProgress? installProgress, int idleTimeoutMins, bool hasIdleTimeoutOverride,@JsonKey(unknownEnumValue: PluginManagementCapability.unknown) Set<PluginManagementCapability> managementCapabilities,@JsonKey(unknownEnumValue: McpScopeKind.unknown) Set<McpScopeKind>? mcpScopes, String? actionHint, String? failureReason, List<HarnessAccountSummary> accounts,@JsonKey(unknownEnumValue: HarnessAccountsSupport.unknown) HarnessAccountsSupport? accountsSupport,@JsonKey(unknownEnumValue: HarnessAccountDefaultName.unknown) HarnessAccountDefaultName? accountDefaultName,@JsonKey(unknownEnumValue: HarnessAccountRemovalNotice.unknown) HarnessAccountRemovalNotice? accountRemovalNotice, String? computerAccountEmail
});


$PluginSetupMetadataCopyWith<$Res> get setup;$PluginInstallProgressCopyWith<$Res>? get installProgress;

}
/// @nodoc
class _$PluginManagementMetadataCopyWithImpl<$Res>
    implements $PluginManagementMetadataCopyWith<$Res> {
  _$PluginManagementMetadataCopyWithImpl(this._self, this._then);

  final PluginManagementMetadata _self;
  final $Res Function(PluginManagementMetadata) _then;

/// Create a copy of PluginManagementMetadata
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? setup = null,Object? runtimeState = null,Object? workState = null,Object? authenticationState = null,Object? installActivity = freezed,Object? installProgress = freezed,Object? idleTimeoutMins = null,Object? hasIdleTimeoutOverride = null,Object? managementCapabilities = null,Object? mcpScopes = freezed,Object? actionHint = freezed,Object? failureReason = freezed,Object? accounts = null,Object? accountsSupport = freezed,Object? accountDefaultName = freezed,Object? accountRemovalNotice = freezed,Object? computerAccountEmail = freezed,}) {
  return _then(PluginManagementMetadata(
setup: null == setup ? _self.setup : setup // ignore: cast_nullable_to_non_nullable
as PluginSetupMetadata,runtimeState: null == runtimeState ? _self.runtimeState : runtimeState // ignore: cast_nullable_to_non_nullable
as PluginRuntimeState,workState: null == workState ? _self.workState : workState // ignore: cast_nullable_to_non_nullable
as PluginManagementWorkState,authenticationState: null == authenticationState ? _self.authenticationState : authenticationState // ignore: cast_nullable_to_non_nullable
as PluginAuthenticationState,installActivity: freezed == installActivity ? _self.installActivity : installActivity // ignore: cast_nullable_to_non_nullable
as PluginInstallActivity?,installProgress: freezed == installProgress ? _self.installProgress : installProgress // ignore: cast_nullable_to_non_nullable
as PluginInstallProgress?,idleTimeoutMins: null == idleTimeoutMins ? _self.idleTimeoutMins : idleTimeoutMins // ignore: cast_nullable_to_non_nullable
as int,hasIdleTimeoutOverride: null == hasIdleTimeoutOverride ? _self.hasIdleTimeoutOverride : hasIdleTimeoutOverride // ignore: cast_nullable_to_non_nullable
as bool,managementCapabilities: null == managementCapabilities ? _self.managementCapabilities : managementCapabilities // ignore: cast_nullable_to_non_nullable
as Set<PluginManagementCapability>,mcpScopes: freezed == mcpScopes ? _self.mcpScopes : mcpScopes // ignore: cast_nullable_to_non_nullable
as Set<McpScopeKind>?,actionHint: freezed == actionHint ? _self.actionHint : actionHint // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,accounts: null == accounts ? _self.accounts : accounts // ignore: cast_nullable_to_non_nullable
as List<HarnessAccountSummary>,accountsSupport: freezed == accountsSupport ? _self.accountsSupport : accountsSupport // ignore: cast_nullable_to_non_nullable
as HarnessAccountsSupport?,accountDefaultName: freezed == accountDefaultName ? _self.accountDefaultName : accountDefaultName // ignore: cast_nullable_to_non_nullable
as HarnessAccountDefaultName?,accountRemovalNotice: freezed == accountRemovalNotice ? _self.accountRemovalNotice : accountRemovalNotice // ignore: cast_nullable_to_non_nullable
as HarnessAccountRemovalNotice?,computerAccountEmail: freezed == computerAccountEmail ? _self.computerAccountEmail : computerAccountEmail // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of PluginManagementMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PluginSetupMetadataCopyWith<$Res> get setup {
  
  return $PluginSetupMetadataCopyWith<$Res>(_self.setup, (value) {
    return _then(_self.copyWith(setup: value));
  });
}/// Create a copy of PluginManagementMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PluginInstallProgressCopyWith<$Res>? get installProgress {
    if (_self.installProgress == null) {
    return null;
  }

  return $PluginInstallProgressCopyWith<$Res>(_self.installProgress!, (value) {
    return _then(_self.copyWith(installProgress: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _PluginManagementMetadata implements PluginManagementMetadata {
  const _PluginManagementMetadata({required this.setup, @JsonKey(unknownEnumValue: PluginRuntimeState.unknown) required this.runtimeState, @JsonKey(unknownEnumValue: PluginManagementWorkState.unknown) required this.workState, @JsonKey(unknownEnumValue: PluginAuthenticationState.unknown) this.authenticationState = PluginAuthenticationState.idle, @JsonKey(unknownEnumValue: PluginInstallActivity.unknown) required this.installActivity, required this.installProgress, required this.idleTimeoutMins, required this.hasIdleTimeoutOverride, @JsonKey(unknownEnumValue: PluginManagementCapability.unknown) required  Set<PluginManagementCapability> managementCapabilities, @JsonKey(unknownEnumValue: McpScopeKind.unknown) required  Set<McpScopeKind>? mcpScopes, required this.actionHint, required this.failureReason,  List<HarnessAccountSummary> accounts = const <HarnessAccountSummary>[], @JsonKey(unknownEnumValue: HarnessAccountsSupport.unknown) required this.accountsSupport, @JsonKey(unknownEnumValue: HarnessAccountDefaultName.unknown) required this.accountDefaultName, @JsonKey(unknownEnumValue: HarnessAccountRemovalNotice.unknown) required this.accountRemovalNotice, required this.computerAccountEmail}): _managementCapabilities = managementCapabilities,_mcpScopes = mcpScopes,_accounts = accounts;
  factory _PluginManagementMetadata.fromJson(Map<String, dynamic> json) => _$PluginManagementMetadataFromJson(json);

@override final  PluginSetupMetadata setup;
@override@JsonKey(unknownEnumValue: PluginRuntimeState.unknown) final  PluginRuntimeState runtimeState;
@override@JsonKey(unknownEnumValue: PluginManagementWorkState.unknown) final  PluginManagementWorkState workState;
@override@JsonKey(unknownEnumValue: PluginAuthenticationState.unknown) final  PluginAuthenticationState authenticationState;
/// An install the bridge is running for this harness, so a client that
/// joined after its progress events still shows it as installing. A
/// background update of a harness that is already ready reports idle.
@override@JsonKey(unknownEnumValue: PluginInstallActivity.unknown) final  PluginInstallActivity? installActivity;
/// The latest progress of the install [installActivity] reports, so a
/// client that joined mid-install shows how far it got. Null while no
/// install runs, and before the running one reports its first phase.
@override final  PluginInstallProgress? installProgress;
@override final  int idleTimeoutMins;
@override final  bool hasIdleTimeoutOverride;
 final  Set<PluginManagementCapability> _managementCapabilities;
@override@JsonKey(unknownEnumValue: PluginManagementCapability.unknown) Set<PluginManagementCapability> get managementCapabilities {
  if (_managementCapabilities is EqualUnmodifiableSetView) return _managementCapabilities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_managementCapabilities);
}

/// Where this harness answers MCP inventory; empty when it has no MCP
/// support.
 final  Set<McpScopeKind>? _mcpScopes;
/// Where this harness answers MCP inventory; empty when it has no MCP
/// support.
@override@JsonKey(unknownEnumValue: McpScopeKind.unknown) Set<McpScopeKind>? get mcpScopes {
  final value = _mcpScopes;
  if (value == null) return null;
  if (_mcpScopes is EqualUnmodifiableSetView) return _mcpScopes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(value);
}

@override final  String? actionHint;
/// Why a failed harness could not start, in words its plugin wrote for the
/// user. Null when the harness has not failed or gave no such reason; older
/// bridges omit it, which reads the same.
@override final  String? failureReason;
/// The accounts added for this harness beside the computer's own login,
/// oldest first. Empty when none were added or the harness has no
/// [PluginManagementCapability.accounts].
 final  List<HarnessAccountSummary> _accounts;
/// The accounts added for this harness beside the computer's own login,
/// oldest first. Empty when none were added or the harness has no
/// [PluginManagementCapability.accounts].
@override@JsonKey() List<HarnessAccountSummary> get accounts {
  if (_accounts is EqualUnmodifiableListView) return _accounts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_accounts);
}

/// Whether this harness offers added accounts. Null when its plugin has no
/// accounts on any platform.
@override@JsonKey(unknownEnumValue: HarnessAccountsSupport.unknown) final  HarnessAccountsSupport? accountsSupport;
/// What an unnamed added account is called. Null when the harness has no
/// accounts; older bridges omit it, which reads the same.
@override@JsonKey(unknownEnumValue: HarnessAccountDefaultName.unknown) final  HarnessAccountDefaultName? accountDefaultName;
/// What to tell the user before removing an added account. Null when the
/// harness has nothing to tell.
@override@JsonKey(unknownEnumValue: HarnessAccountRemovalNotice.unknown) final  HarnessAccountRemovalNotice? accountRemovalNotice;
/// The email of the computer's own login, when the harness keeps one on
/// this computer. Null when it keeps none, or the harness has no accounts.
@override final  String? computerAccountEmail;

/// Create a copy of PluginManagementMetadata
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PluginManagementMetadataCopyWith<_PluginManagementMetadata> get copyWith => __$PluginManagementMetadataCopyWithImpl<_PluginManagementMetadata>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PluginManagementMetadataToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PluginManagementMetadata&&(identical(other.setup, setup) || other.setup == setup)&&(identical(other.runtimeState, runtimeState) || other.runtimeState == runtimeState)&&(identical(other.workState, workState) || other.workState == workState)&&(identical(other.authenticationState, authenticationState) || other.authenticationState == authenticationState)&&(identical(other.installActivity, installActivity) || other.installActivity == installActivity)&&(identical(other.installProgress, installProgress) || other.installProgress == installProgress)&&(identical(other.idleTimeoutMins, idleTimeoutMins) || other.idleTimeoutMins == idleTimeoutMins)&&(identical(other.hasIdleTimeoutOverride, hasIdleTimeoutOverride) || other.hasIdleTimeoutOverride == hasIdleTimeoutOverride)&&const DeepCollectionEquality().equals(other.managementCapabilities, _managementCapabilities)&&const DeepCollectionEquality().equals(other.mcpScopes, _mcpScopes)&&(identical(other.actionHint, actionHint) || other.actionHint == actionHint)&&(identical(other.failureReason, failureReason) || other.failureReason == failureReason)&&const DeepCollectionEquality().equals(other.accounts, _accounts)&&(identical(other.accountsSupport, accountsSupport) || other.accountsSupport == accountsSupport)&&(identical(other.accountDefaultName, accountDefaultName) || other.accountDefaultName == accountDefaultName)&&(identical(other.accountRemovalNotice, accountRemovalNotice) || other.accountRemovalNotice == accountRemovalNotice)&&(identical(other.computerAccountEmail, computerAccountEmail) || other.computerAccountEmail == computerAccountEmail));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,setup,runtimeState,workState,authenticationState,installActivity,installProgress,idleTimeoutMins,hasIdleTimeoutOverride,const DeepCollectionEquality().hash(_managementCapabilities),const DeepCollectionEquality().hash(_mcpScopes),actionHint,failureReason,const DeepCollectionEquality().hash(_accounts),accountsSupport,accountDefaultName,accountRemovalNotice,computerAccountEmail);
}

@override
String toString() {
    return 'PluginManagementMetadata(setup: $setup, runtimeState: $runtimeState, workState: $workState, authenticationState: $authenticationState, installActivity: $installActivity, installProgress: $installProgress, idleTimeoutMins: $idleTimeoutMins, hasIdleTimeoutOverride: $hasIdleTimeoutOverride, managementCapabilities: $managementCapabilities, mcpScopes: $mcpScopes, actionHint: $actionHint, failureReason: $failureReason, accounts: $accounts, accountsSupport: $accountsSupport, accountDefaultName: $accountDefaultName, accountRemovalNotice: $accountRemovalNotice, computerAccountEmail: $computerAccountEmail)';
}


}

/// @nodoc
abstract mixin class _$PluginManagementMetadataCopyWith<$Res> implements $PluginManagementMetadataCopyWith<$Res> {
  factory _$PluginManagementMetadataCopyWith(_PluginManagementMetadata value, $Res Function(_PluginManagementMetadata) _then) = __$PluginManagementMetadataCopyWithImpl;
@override @useResult
$Res call({
 PluginSetupMetadata setup,@JsonKey(unknownEnumValue: PluginRuntimeState.unknown) PluginRuntimeState runtimeState,@JsonKey(unknownEnumValue: PluginManagementWorkState.unknown) PluginManagementWorkState workState,@JsonKey(unknownEnumValue: PluginAuthenticationState.unknown) PluginAuthenticationState authenticationState,@JsonKey(unknownEnumValue: PluginInstallActivity.unknown) PluginInstallActivity? installActivity, PluginInstallProgress? installProgress, int idleTimeoutMins, bool hasIdleTimeoutOverride,@JsonKey(unknownEnumValue: PluginManagementCapability.unknown) Set<PluginManagementCapability> managementCapabilities,@JsonKey(unknownEnumValue: McpScopeKind.unknown) Set<McpScopeKind>? mcpScopes, String? actionHint, String? failureReason, List<HarnessAccountSummary> accounts,@JsonKey(unknownEnumValue: HarnessAccountsSupport.unknown) HarnessAccountsSupport? accountsSupport,@JsonKey(unknownEnumValue: HarnessAccountDefaultName.unknown) HarnessAccountDefaultName? accountDefaultName,@JsonKey(unknownEnumValue: HarnessAccountRemovalNotice.unknown) HarnessAccountRemovalNotice? accountRemovalNotice, String? computerAccountEmail
});


@override $PluginSetupMetadataCopyWith<$Res> get setup;@override $PluginInstallProgressCopyWith<$Res>? get installProgress;

}
/// @nodoc
class __$PluginManagementMetadataCopyWithImpl<$Res>
    implements _$PluginManagementMetadataCopyWith<$Res> {
  __$PluginManagementMetadataCopyWithImpl(this._self, this._then);

  final _PluginManagementMetadata _self;
  final $Res Function(_PluginManagementMetadata) _then;

/// Create a copy of PluginManagementMetadata
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? setup = null,Object? runtimeState = null,Object? workState = null,Object? authenticationState = null,Object? installActivity = freezed,Object? installProgress = freezed,Object? idleTimeoutMins = null,Object? hasIdleTimeoutOverride = null,Object? managementCapabilities = null,Object? mcpScopes = freezed,Object? actionHint = freezed,Object? failureReason = freezed,Object? accounts = null,Object? accountsSupport = freezed,Object? accountDefaultName = freezed,Object? accountRemovalNotice = freezed,Object? computerAccountEmail = freezed,}) {
  return _then(_PluginManagementMetadata(
setup: null == setup ? _self.setup : setup // ignore: cast_nullable_to_non_nullable
as PluginSetupMetadata,runtimeState: null == runtimeState ? _self.runtimeState : runtimeState // ignore: cast_nullable_to_non_nullable
as PluginRuntimeState,workState: null == workState ? _self.workState : workState // ignore: cast_nullable_to_non_nullable
as PluginManagementWorkState,authenticationState: null == authenticationState ? _self.authenticationState : authenticationState // ignore: cast_nullable_to_non_nullable
as PluginAuthenticationState,installActivity: freezed == installActivity ? _self.installActivity : installActivity // ignore: cast_nullable_to_non_nullable
as PluginInstallActivity?,installProgress: freezed == installProgress ? _self.installProgress : installProgress // ignore: cast_nullable_to_non_nullable
as PluginInstallProgress?,idleTimeoutMins: null == idleTimeoutMins ? _self.idleTimeoutMins : idleTimeoutMins // ignore: cast_nullable_to_non_nullable
as int,hasIdleTimeoutOverride: null == hasIdleTimeoutOverride ? _self.hasIdleTimeoutOverride : hasIdleTimeoutOverride // ignore: cast_nullable_to_non_nullable
as bool,managementCapabilities: null == managementCapabilities ? _self._managementCapabilities : managementCapabilities // ignore: cast_nullable_to_non_nullable
as Set<PluginManagementCapability>,mcpScopes: freezed == mcpScopes ? _self._mcpScopes : mcpScopes // ignore: cast_nullable_to_non_nullable
as Set<McpScopeKind>?,actionHint: freezed == actionHint ? _self.actionHint : actionHint // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,accounts: null == accounts ? _self._accounts : accounts // ignore: cast_nullable_to_non_nullable
as List<HarnessAccountSummary>,accountsSupport: freezed == accountsSupport ? _self.accountsSupport : accountsSupport // ignore: cast_nullable_to_non_nullable
as HarnessAccountsSupport?,accountDefaultName: freezed == accountDefaultName ? _self.accountDefaultName : accountDefaultName // ignore: cast_nullable_to_non_nullable
as HarnessAccountDefaultName?,accountRemovalNotice: freezed == accountRemovalNotice ? _self.accountRemovalNotice : accountRemovalNotice // ignore: cast_nullable_to_non_nullable
as HarnessAccountRemovalNotice?,computerAccountEmail: freezed == computerAccountEmail ? _self.computerAccountEmail : computerAccountEmail // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of PluginManagementMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PluginSetupMetadataCopyWith<$Res> get setup {
  
  return $PluginSetupMetadataCopyWith<$Res>(_self.setup, (value) {
    return _then(_self.copyWith(setup: value));
  });
}/// Create a copy of PluginManagementMetadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PluginInstallProgressCopyWith<$Res>? get installProgress {
    if (_self.installProgress == null) {
    return null;
  }

  return $PluginInstallProgressCopyWith<$Res>(_self.installProgress!, (value) {
    return _then(_self.copyWith(installProgress: value));
  });
}
}


/// @nodoc
mixin _$HarnessAccountSummary {

 String get id; String get label;/// The email the account's login reports, when the harness keeps one on
/// the computer. Null when it keeps none.
 String? get email;
/// Create a copy of HarnessAccountSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HarnessAccountSummaryCopyWith<HarnessAccountSummary> get copyWith => _$HarnessAccountSummaryCopyWithImpl<HarnessAccountSummary>(this as HarnessAccountSummary, _$identity);

  /// Serializes this HarnessAccountSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HarnessAccountSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HarnessAccountSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.email, _this.email) || other.email == _this.email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HarnessAccountSummary;
  return Object.hash(runtimeType,_this.id,_this.label,_this.email);
}

@override
String toString() {
  final _this = this as HarnessAccountSummary;
  return 'HarnessAccountSummary(id: ${_this.id}, label: ${_this.label}, email: ${_this.email})';
}


}

/// @nodoc
abstract mixin class $HarnessAccountSummaryCopyWith<$Res>  {
  factory $HarnessAccountSummaryCopyWith(HarnessAccountSummary value, $Res Function(HarnessAccountSummary) _then) = _$HarnessAccountSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String label, String? email
});




}
/// @nodoc
class _$HarnessAccountSummaryCopyWithImpl<$Res>
    implements $HarnessAccountSummaryCopyWith<$Res> {
  _$HarnessAccountSummaryCopyWithImpl(this._self, this._then);

  final HarnessAccountSummary _self;
  final $Res Function(HarnessAccountSummary) _then;

/// Create a copy of HarnessAccountSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? label = null,Object? email = freezed,}) {
  return _then(HarnessAccountSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HarnessAccountSummary implements HarnessAccountSummary {
  const _HarnessAccountSummary({required this.id, required this.label, required this.email});
  factory _HarnessAccountSummary.fromJson(Map<String, dynamic> json) => _$HarnessAccountSummaryFromJson(json);

@override final  String id;
@override final  String label;
/// The email the account's login reports, when the harness keeps one on
/// the computer. Null when it keeps none.
@override final  String? email;

/// Create a copy of HarnessAccountSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HarnessAccountSummaryCopyWith<_HarnessAccountSummary> get copyWith => __$HarnessAccountSummaryCopyWithImpl<_HarnessAccountSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HarnessAccountSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HarnessAccountSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.label, label) || other.label == label)&&(identical(other.email, email) || other.email == email));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,label,email);
}

@override
String toString() {
    return 'HarnessAccountSummary(id: $id, label: $label, email: $email)';
}


}

/// @nodoc
abstract mixin class _$HarnessAccountSummaryCopyWith<$Res> implements $HarnessAccountSummaryCopyWith<$Res> {
  factory _$HarnessAccountSummaryCopyWith(_HarnessAccountSummary value, $Res Function(_HarnessAccountSummary) _then) = __$HarnessAccountSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String label, String? email
});




}
/// @nodoc
class __$HarnessAccountSummaryCopyWithImpl<$Res>
    implements _$HarnessAccountSummaryCopyWith<$Res> {
  __$HarnessAccountSummaryCopyWithImpl(this._self, this._then);

  final _HarnessAccountSummary _self;
  final $Res Function(_HarnessAccountSummary) _then;

/// Create a copy of HarnessAccountSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? label = null,Object? email = freezed,}) {
  return _then(_HarnessAccountSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$HarnessAccountSessionCountResponse {

 int get count;
/// Create a copy of HarnessAccountSessionCountResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HarnessAccountSessionCountResponseCopyWith<HarnessAccountSessionCountResponse> get copyWith => _$HarnessAccountSessionCountResponseCopyWithImpl<HarnessAccountSessionCountResponse>(this as HarnessAccountSessionCountResponse, _$identity);

  /// Serializes this HarnessAccountSessionCountResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as HarnessAccountSessionCountResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HarnessAccountSessionCountResponse&&(identical(other.count, _this.count) || other.count == _this.count));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as HarnessAccountSessionCountResponse;
  return Object.hash(runtimeType,_this.count);
}

@override
String toString() {
  final _this = this as HarnessAccountSessionCountResponse;
  return 'HarnessAccountSessionCountResponse(count: ${_this.count})';
}


}

/// @nodoc
abstract mixin class $HarnessAccountSessionCountResponseCopyWith<$Res>  {
  factory $HarnessAccountSessionCountResponseCopyWith(HarnessAccountSessionCountResponse value, $Res Function(HarnessAccountSessionCountResponse) _then) = _$HarnessAccountSessionCountResponseCopyWithImpl;
@useResult
$Res call({
 int count
});




}
/// @nodoc
class _$HarnessAccountSessionCountResponseCopyWithImpl<$Res>
    implements $HarnessAccountSessionCountResponseCopyWith<$Res> {
  _$HarnessAccountSessionCountResponseCopyWithImpl(this._self, this._then);

  final HarnessAccountSessionCountResponse _self;
  final $Res Function(HarnessAccountSessionCountResponse) _then;

/// Create a copy of HarnessAccountSessionCountResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? count = null,}) {
  return _then(HarnessAccountSessionCountResponse(
count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _HarnessAccountSessionCountResponse implements HarnessAccountSessionCountResponse {
  const _HarnessAccountSessionCountResponse({required this.count});
  factory _HarnessAccountSessionCountResponse.fromJson(Map<String, dynamic> json) => _$HarnessAccountSessionCountResponseFromJson(json);

@override final  int count;

/// Create a copy of HarnessAccountSessionCountResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HarnessAccountSessionCountResponseCopyWith<_HarnessAccountSessionCountResponse> get copyWith => __$HarnessAccountSessionCountResponseCopyWithImpl<_HarnessAccountSessionCountResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$HarnessAccountSessionCountResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HarnessAccountSessionCountResponse&&(identical(other.count, count) || other.count == count));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,count);
}

@override
String toString() {
    return 'HarnessAccountSessionCountResponse(count: $count)';
}


}

/// @nodoc
abstract mixin class _$HarnessAccountSessionCountResponseCopyWith<$Res> implements $HarnessAccountSessionCountResponseCopyWith<$Res> {
  factory _$HarnessAccountSessionCountResponseCopyWith(_HarnessAccountSessionCountResponse value, $Res Function(_HarnessAccountSessionCountResponse) _then) = __$HarnessAccountSessionCountResponseCopyWithImpl;
@override @useResult
$Res call({
 int count
});




}
/// @nodoc
class __$HarnessAccountSessionCountResponseCopyWithImpl<$Res>
    implements _$HarnessAccountSessionCountResponseCopyWith<$Res> {
  __$HarnessAccountSessionCountResponseCopyWithImpl(this._self, this._then);

  final _HarnessAccountSessionCountResponse _self;
  final $Res Function(_HarnessAccountSessionCountResponse) _then;

/// Create a copy of HarnessAccountSessionCountResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? count = null,}) {
  return _then(_HarnessAccountSessionCountResponse(
count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$AddHarnessAccountRequest {

 String? get label;/// As [StartPluginAuthenticationRequest.acceptsBrowserReturn].
 bool get acceptsBrowserReturn;

  /// Serializes this AddHarnessAccountRequest to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable()

class _AddHarnessAccountRequest implements AddHarnessAccountRequest {
  const _AddHarnessAccountRequest({required this.label, this.acceptsBrowserReturn = false});
  factory _AddHarnessAccountRequest.fromJson(Map<String, dynamic> json) => _$AddHarnessAccountRequestFromJson(json);

@override final  String? label;
/// As [StartPluginAuthenticationRequest.acceptsBrowserReturn].
@override@JsonKey() final  bool acceptsBrowserReturn;


@override
Map<String, dynamic> toJson() {
  return _$AddHarnessAccountRequestToJson(this, );
}





}





/// @nodoc
mixin _$StartPluginAuthenticationRequest {

/// Whether the app can open the harness's sign-in page and pass its return
/// on, so a harness that offers both may skip the code.
 bool get acceptsBrowserReturn;

  /// Serializes this StartPluginAuthenticationRequest to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable()

class _StartPluginAuthenticationRequest implements StartPluginAuthenticationRequest {
  const _StartPluginAuthenticationRequest({this.acceptsBrowserReturn = false});
  factory _StartPluginAuthenticationRequest.fromJson(Map<String, dynamic> json) => _$StartPluginAuthenticationRequestFromJson(json);

/// Whether the app can open the harness's sign-in page and pass its return
/// on, so a harness that offers both may skip the code.
@override@JsonKey() final  bool acceptsBrowserReturn;


@override
Map<String, dynamic> toJson() {
  return _$StartPluginAuthenticationRequestToJson(this, );
}





}





/// @nodoc
mixin _$RenameHarnessAccountRequest {

 String get label;

  /// Serializes this RenameHarnessAccountRequest to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable()

class _RenameHarnessAccountRequest implements RenameHarnessAccountRequest {
  const _RenameHarnessAccountRequest({required this.label});
  factory _RenameHarnessAccountRequest.fromJson(Map<String, dynamic> json) => _$RenameHarnessAccountRequestFromJson(json);

@override final  String label;


@override
Map<String, dynamic> toJson() {
  return _$RenameHarnessAccountRequestToJson(this, );
}





}




PluginAuthenticationChallengeResponse _$PluginAuthenticationChallengeResponseFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'deviceCode':
          return PluginAuthenticationDeviceCodeChallengeResponse.fromJson(
            json
          );
                case 'browser':
          return PluginAuthenticationBrowserChallengeResponse.fromJson(
            json
          );
                case 'pastedCode':
          return PluginAuthenticationPastedCodeChallengeResponse.fromJson(
            json
          );
                case 'link':
          return PluginAuthenticationLinkChallengeResponse.fromJson(
            json
          );
        
          default:
            return PluginAuthenticationUnknownChallengeResponse.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$PluginAuthenticationChallengeResponse {



  /// Serializes this PluginAuthenticationChallengeResponse to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable()

class PluginAuthenticationDeviceCodeChallengeResponse implements PluginAuthenticationChallengeResponse {
  const PluginAuthenticationDeviceCodeChallengeResponse({required this.verificationUrl, required this.userCode,  String? $type}): $type = $type ?? 'deviceCode';
  factory PluginAuthenticationDeviceCodeChallengeResponse.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationDeviceCodeChallengeResponseFromJson(json);

 final  String verificationUrl;
 final  String userCode;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationDeviceCodeChallengeResponseToJson(this, );
}





}




/// @nodoc
@JsonSerializable()

class PluginAuthenticationBrowserChallengeResponse implements PluginAuthenticationChallengeResponse {
  const PluginAuthenticationBrowserChallengeResponse({required this.authorizationUrl, required this.expectedCallbackUrl,  String? $type}): $type = $type ?? 'browser';
  factory PluginAuthenticationBrowserChallengeResponse.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationBrowserChallengeResponseFromJson(json);

 final  String authorizationUrl;
 final  String expectedCallbackUrl;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationBrowserChallengeResponseToJson(this, );
}





}




/// @nodoc
@JsonSerializable()

class PluginAuthenticationPastedCodeChallengeResponse implements PluginAuthenticationChallengeResponse {
  const PluginAuthenticationPastedCodeChallengeResponse({required this.authorizationUrl,  String? $type}): $type = $type ?? 'pastedCode';
  factory PluginAuthenticationPastedCodeChallengeResponse.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationPastedCodeChallengeResponseFromJson(json);

 final  String authorizationUrl;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationPastedCodeChallengeResponseToJson(this, );
}





}




/// @nodoc
@JsonSerializable()

class PluginAuthenticationLinkChallengeResponse implements PluginAuthenticationChallengeResponse {
  const PluginAuthenticationLinkChallengeResponse({required this.authorizationUrl, required this.matchingCode, required this.showsHost,  String? $type}): $type = $type ?? 'link';
  factory PluginAuthenticationLinkChallengeResponse.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationLinkChallengeResponseFromJson(json);

 final  String authorizationUrl;
 final  String? matchingCode;
 final  bool showsHost;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationLinkChallengeResponseToJson(this, );
}





}




/// @nodoc
@JsonSerializable()

class PluginAuthenticationUnknownChallengeResponse implements PluginAuthenticationChallengeResponse {
  const PluginAuthenticationUnknownChallengeResponse({ String? $type}): $type = $type ?? 'unknown';
  factory PluginAuthenticationUnknownChallengeResponse.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationUnknownChallengeResponseFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationUnknownChallengeResponseToJson(this, );
}





}





/// @nodoc
mixin _$PluginAuthenticationRedirectRequest {

 String get redirectUrl;

  /// Serializes this PluginAuthenticationRedirectRequest to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable()

class _PluginAuthenticationRedirectRequest implements PluginAuthenticationRedirectRequest {
  const _PluginAuthenticationRedirectRequest({required this.redirectUrl});
  factory _PluginAuthenticationRedirectRequest.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationRedirectRequestFromJson(json);

@override final  String redirectUrl;


@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationRedirectRequestToJson(this, );
}





}





/// @nodoc
mixin _$PluginAuthenticationCodeRequest {

 String get code;

  /// Serializes this PluginAuthenticationCodeRequest to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable()

class _PluginAuthenticationCodeRequest implements PluginAuthenticationCodeRequest {
  const _PluginAuthenticationCodeRequest({required this.code});
  factory _PluginAuthenticationCodeRequest.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationCodeRequestFromJson(json);

@override final  String code;


@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationCodeRequestToJson(this, );
}





}




PluginAuthenticationProgress _$PluginAuthenticationProgressFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'completed':
          return PluginAuthenticationCompletedProgress.fromJson(
            json
          );
                case 'failed':
          return PluginAuthenticationFailedProgress.fromJson(
            json
          );
                case 'cancelled':
          return PluginAuthenticationCancelledProgress.fromJson(
            json
          );
        
          default:
            return PluginAuthenticationUnknownProgress.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$PluginAuthenticationProgress {



  /// Serializes this PluginAuthenticationProgress to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginAuthenticationProgress);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginAuthenticationProgress()';
}


}





/// @nodoc
@JsonSerializable()

class PluginAuthenticationCompletedProgress implements PluginAuthenticationProgress {
  const PluginAuthenticationCompletedProgress({this.appliesAfterRestart = false,  String? $type}): $type = $type ?? 'completed';
  factory PluginAuthenticationCompletedProgress.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationCompletedProgressFromJson(json);

@JsonKey() final  bool appliesAfterRestart;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationCompletedProgressToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginAuthenticationCompletedProgress&&(identical(other.appliesAfterRestart, appliesAfterRestart) || other.appliesAfterRestart == appliesAfterRestart));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,appliesAfterRestart);
}

@override
String toString() {
    return 'PluginAuthenticationProgress.completed(appliesAfterRestart: $appliesAfterRestart)';
}


}




/// @nodoc
@JsonSerializable()

class PluginAuthenticationFailedProgress implements PluginAuthenticationProgress {
  const PluginAuthenticationFailedProgress({required this.message,  String? $type}): $type = $type ?? 'failed';
  factory PluginAuthenticationFailedProgress.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationFailedProgressFromJson(json);

 final  String message;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationFailedProgressToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginAuthenticationFailedProgress&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,message);
}

@override
String toString() {
    return 'PluginAuthenticationProgress.failed(message: $message)';
}


}




/// @nodoc
@JsonSerializable()

class PluginAuthenticationCancelledProgress implements PluginAuthenticationProgress {
  const PluginAuthenticationCancelledProgress({ String? $type}): $type = $type ?? 'cancelled';
  factory PluginAuthenticationCancelledProgress.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationCancelledProgressFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationCancelledProgressToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginAuthenticationCancelledProgress);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginAuthenticationProgress.cancelled()';
}


}




/// @nodoc
@JsonSerializable()

class PluginAuthenticationUnknownProgress implements PluginAuthenticationProgress {
  const PluginAuthenticationUnknownProgress({ String? $type}): $type = $type ?? 'unknown';
  factory PluginAuthenticationUnknownProgress.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationUnknownProgressFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationUnknownProgressToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginAuthenticationUnknownProgress);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginAuthenticationProgress.unknown()';
}


}





/// @nodoc
mixin _$PluginManagementResponse {

 String get snapshotToken; String get bridgeId; String? get defaultPluginId; int get defaultIdleTimeoutMins; List<PluginManagementMetadata> get plugins;
/// Create a copy of PluginManagementResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginManagementResponseCopyWith<PluginManagementResponse> get copyWith => _$PluginManagementResponseCopyWithImpl<PluginManagementResponse>(this as PluginManagementResponse, _$identity);

  /// Serializes this PluginManagementResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PluginManagementResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginManagementResponse&&(identical(other.snapshotToken, _this.snapshotToken) || other.snapshotToken == _this.snapshotToken)&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.defaultPluginId, _this.defaultPluginId) || other.defaultPluginId == _this.defaultPluginId)&&(identical(other.defaultIdleTimeoutMins, _this.defaultIdleTimeoutMins) || other.defaultIdleTimeoutMins == _this.defaultIdleTimeoutMins)&&const DeepCollectionEquality().equals(other.plugins, _this.plugins));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PluginManagementResponse;
  return Object.hash(runtimeType,_this.snapshotToken,_this.bridgeId,_this.defaultPluginId,_this.defaultIdleTimeoutMins,const DeepCollectionEquality().hash(_this.plugins));
}

@override
String toString() {
  final _this = this as PluginManagementResponse;
  return 'PluginManagementResponse(snapshotToken: ${_this.snapshotToken}, bridgeId: ${_this.bridgeId}, defaultPluginId: ${_this.defaultPluginId}, defaultIdleTimeoutMins: ${_this.defaultIdleTimeoutMins}, plugins: ${_this.plugins})';
}


}

/// @nodoc
abstract mixin class $PluginManagementResponseCopyWith<$Res>  {
  factory $PluginManagementResponseCopyWith(PluginManagementResponse value, $Res Function(PluginManagementResponse) _then) = _$PluginManagementResponseCopyWithImpl;
@useResult
$Res call({
 String snapshotToken, String bridgeId, String? defaultPluginId, int defaultIdleTimeoutMins, List<PluginManagementMetadata> plugins
});




}
/// @nodoc
class _$PluginManagementResponseCopyWithImpl<$Res>
    implements $PluginManagementResponseCopyWith<$Res> {
  _$PluginManagementResponseCopyWithImpl(this._self, this._then);

  final PluginManagementResponse _self;
  final $Res Function(PluginManagementResponse) _then;

/// Create a copy of PluginManagementResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? snapshotToken = null,Object? bridgeId = null,Object? defaultPluginId = freezed,Object? defaultIdleTimeoutMins = null,Object? plugins = null,}) {
  return _then(PluginManagementResponse(
snapshotToken: null == snapshotToken ? _self.snapshotToken : snapshotToken // ignore: cast_nullable_to_non_nullable
as String,bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,defaultPluginId: freezed == defaultPluginId ? _self.defaultPluginId : defaultPluginId // ignore: cast_nullable_to_non_nullable
as String?,defaultIdleTimeoutMins: null == defaultIdleTimeoutMins ? _self.defaultIdleTimeoutMins : defaultIdleTimeoutMins // ignore: cast_nullable_to_non_nullable
as int,plugins: null == plugins ? _self.plugins : plugins // ignore: cast_nullable_to_non_nullable
as List<PluginManagementMetadata>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _PluginManagementResponse implements PluginManagementResponse {
  const _PluginManagementResponse({required this.snapshotToken, required this.bridgeId, required this.defaultPluginId, required this.defaultIdleTimeoutMins, required  List<PluginManagementMetadata> plugins}): _plugins = plugins;
  factory _PluginManagementResponse.fromJson(Map<String, dynamic> json) => _$PluginManagementResponseFromJson(json);

@override final  String snapshotToken;
@override final  String bridgeId;
@override final  String? defaultPluginId;
@override final  int defaultIdleTimeoutMins;
 final  List<PluginManagementMetadata> _plugins;
@override List<PluginManagementMetadata> get plugins {
  if (_plugins is EqualUnmodifiableListView) return _plugins;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_plugins);
}


/// Create a copy of PluginManagementResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PluginManagementResponseCopyWith<_PluginManagementResponse> get copyWith => __$PluginManagementResponseCopyWithImpl<_PluginManagementResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PluginManagementResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PluginManagementResponse&&(identical(other.snapshotToken, snapshotToken) || other.snapshotToken == snapshotToken)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.defaultPluginId, defaultPluginId) || other.defaultPluginId == defaultPluginId)&&(identical(other.defaultIdleTimeoutMins, defaultIdleTimeoutMins) || other.defaultIdleTimeoutMins == defaultIdleTimeoutMins)&&const DeepCollectionEquality().equals(other.plugins, _plugins));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,snapshotToken,bridgeId,defaultPluginId,defaultIdleTimeoutMins,const DeepCollectionEquality().hash(_plugins));
}

@override
String toString() {
    return 'PluginManagementResponse(snapshotToken: $snapshotToken, bridgeId: $bridgeId, defaultPluginId: $defaultPluginId, defaultIdleTimeoutMins: $defaultIdleTimeoutMins, plugins: $plugins)';
}


}

/// @nodoc
abstract mixin class _$PluginManagementResponseCopyWith<$Res> implements $PluginManagementResponseCopyWith<$Res> {
  factory _$PluginManagementResponseCopyWith(_PluginManagementResponse value, $Res Function(_PluginManagementResponse) _then) = __$PluginManagementResponseCopyWithImpl;
@override @useResult
$Res call({
 String snapshotToken, String bridgeId, String? defaultPluginId, int defaultIdleTimeoutMins, List<PluginManagementMetadata> plugins
});




}
/// @nodoc
class __$PluginManagementResponseCopyWithImpl<$Res>
    implements _$PluginManagementResponseCopyWith<$Res> {
  __$PluginManagementResponseCopyWithImpl(this._self, this._then);

  final _PluginManagementResponse _self;
  final $Res Function(_PluginManagementResponse) _then;

/// Create a copy of PluginManagementResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? snapshotToken = null,Object? bridgeId = null,Object? defaultPluginId = freezed,Object? defaultIdleTimeoutMins = null,Object? plugins = null,}) {
  return _then(_PluginManagementResponse(
snapshotToken: null == snapshotToken ? _self.snapshotToken : snapshotToken // ignore: cast_nullable_to_non_nullable
as String,bridgeId: null == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String,defaultPluginId: freezed == defaultPluginId ? _self.defaultPluginId : defaultPluginId // ignore: cast_nullable_to_non_nullable
as String?,defaultIdleTimeoutMins: null == defaultIdleTimeoutMins ? _self.defaultIdleTimeoutMins : defaultIdleTimeoutMins // ignore: cast_nullable_to_non_nullable
as int,plugins: null == plugins ? _self._plugins : plugins // ignore: cast_nullable_to_non_nullable
as List<PluginManagementMetadata>,
  ));
}


}

PluginLifecycleCommandRequest _$PluginLifecycleCommandRequestFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'enable':
          return PluginLifecycleEnableRequest.fromJson(
            json
          );
                case 'disable':
          return PluginLifecycleDisableRequest.fromJson(
            json
          );
                case 'restart':
          return PluginLifecycleRestartRequest.fromJson(
            json
          );
                case 'refresh':
          return PluginLifecycleRefreshRequest.fromJson(
            json
          );
                case 'install':
          return PluginLifecycleInstallRequest.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'type',
  'PluginLifecycleCommandRequest',
  'Invalid union type "${json['type']}"!'
);
        }
      
}

/// @nodoc
mixin _$PluginLifecycleCommandRequest {



  /// Serializes this PluginLifecycleCommandRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginLifecycleCommandRequest);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginLifecycleCommandRequest()';
}


}





/// @nodoc
@JsonSerializable()

class PluginLifecycleEnableRequest implements PluginLifecycleCommandRequest {
  const PluginLifecycleEnableRequest({ String? $type}): $type = $type ?? 'enable';
  factory PluginLifecycleEnableRequest.fromJson(Map<String, dynamic> json) => _$PluginLifecycleEnableRequestFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginLifecycleEnableRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginLifecycleEnableRequest);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginLifecycleCommandRequest.enable()';
}


}




/// @nodoc
@JsonSerializable()

class PluginLifecycleDisableRequest implements PluginLifecycleCommandRequest {
  const PluginLifecycleDisableRequest({required this.mode,  String? $type}): $type = $type ?? 'disable';
  factory PluginLifecycleDisableRequest.fromJson(Map<String, dynamic> json) => _$PluginLifecycleDisableRequestFromJson(json);

 final  PluginStopMode mode;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginLifecycleDisableRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginLifecycleDisableRequest&&(identical(other.mode, mode) || other.mode == mode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,mode);
}

@override
String toString() {
    return 'PluginLifecycleCommandRequest.disable(mode: $mode)';
}


}




/// @nodoc
@JsonSerializable()

class PluginLifecycleRestartRequest implements PluginLifecycleCommandRequest {
  const PluginLifecycleRestartRequest({required this.mode,  String? $type}): $type = $type ?? 'restart';
  factory PluginLifecycleRestartRequest.fromJson(Map<String, dynamic> json) => _$PluginLifecycleRestartRequestFromJson(json);

 final  PluginStopMode mode;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginLifecycleRestartRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginLifecycleRestartRequest&&(identical(other.mode, mode) || other.mode == mode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,mode);
}

@override
String toString() {
    return 'PluginLifecycleCommandRequest.restart(mode: $mode)';
}


}




/// @nodoc
@JsonSerializable()

class PluginLifecycleRefreshRequest implements PluginLifecycleCommandRequest {
  const PluginLifecycleRefreshRequest({ String? $type}): $type = $type ?? 'refresh';
  factory PluginLifecycleRefreshRequest.fromJson(Map<String, dynamic> json) => _$PluginLifecycleRefreshRequestFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginLifecycleRefreshRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginLifecycleRefreshRequest);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginLifecycleCommandRequest.refresh()';
}


}




/// @nodoc
@JsonSerializable()

class PluginLifecycleInstallRequest implements PluginLifecycleCommandRequest {
  const PluginLifecycleInstallRequest({ String? $type}): $type = $type ?? 'install';
  factory PluginLifecycleInstallRequest.fromJson(Map<String, dynamic> json) => _$PluginLifecycleInstallRequestFromJson(json);



@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginLifecycleInstallRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginLifecycleInstallRequest);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginLifecycleCommandRequest.install()';
}


}




PluginIdleTimeoutUpdateRequest _$PluginIdleTimeoutUpdateRequestFromJson(
  Map<String, dynamic> json
) {
        switch (json['type']) {
                  case 'applyAll':
          return PluginIdleTimeoutApplyAllRequest.fromJson(
            json
          );
                case 'setOverride':
          return PluginIdleTimeoutSetOverrideRequest.fromJson(
            json
          );
                case 'clearOverride':
          return PluginIdleTimeoutClearOverrideRequest.fromJson(
            json
          );
        
          default:
            throw CheckedFromJsonException(
  json,
  'type',
  'PluginIdleTimeoutUpdateRequest',
  'Invalid union type "${json['type']}"!'
);
        }
      
}

/// @nodoc
mixin _$PluginIdleTimeoutUpdateRequest {



  /// Serializes this PluginIdleTimeoutUpdateRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginIdleTimeoutUpdateRequest);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PluginIdleTimeoutUpdateRequest()';
}


}





/// @nodoc
@JsonSerializable()

class PluginIdleTimeoutApplyAllRequest implements PluginIdleTimeoutUpdateRequest {
  const PluginIdleTimeoutApplyAllRequest({@strictIntJsonConverter required this.idleTimeoutMins,  String? $type}): $type = $type ?? 'applyAll';
  factory PluginIdleTimeoutApplyAllRequest.fromJson(Map<String, dynamic> json) => _$PluginIdleTimeoutApplyAllRequestFromJson(json);

@strictIntJsonConverter final  int idleTimeoutMins;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginIdleTimeoutApplyAllRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginIdleTimeoutApplyAllRequest&&(identical(other.idleTimeoutMins, idleTimeoutMins) || other.idleTimeoutMins == idleTimeoutMins));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,idleTimeoutMins);
}

@override
String toString() {
    return 'PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: $idleTimeoutMins)';
}


}




/// @nodoc
@JsonSerializable()

class PluginIdleTimeoutSetOverrideRequest implements PluginIdleTimeoutUpdateRequest {
  const PluginIdleTimeoutSetOverrideRequest({required this.pluginId, @strictIntJsonConverter required this.idleTimeoutMins,  String? $type}): $type = $type ?? 'setOverride';
  factory PluginIdleTimeoutSetOverrideRequest.fromJson(Map<String, dynamic> json) => _$PluginIdleTimeoutSetOverrideRequestFromJson(json);

 final  String pluginId;
@strictIntJsonConverter final  int idleTimeoutMins;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginIdleTimeoutSetOverrideRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginIdleTimeoutSetOverrideRequest&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.idleTimeoutMins, idleTimeoutMins) || other.idleTimeoutMins == idleTimeoutMins));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,idleTimeoutMins);
}

@override
String toString() {
    return 'PluginIdleTimeoutUpdateRequest.setOverride(pluginId: $pluginId, idleTimeoutMins: $idleTimeoutMins)';
}


}




/// @nodoc
@JsonSerializable()

class PluginIdleTimeoutClearOverrideRequest implements PluginIdleTimeoutUpdateRequest {
  const PluginIdleTimeoutClearOverrideRequest({required this.pluginId,  String? $type}): $type = $type ?? 'clearOverride';
  factory PluginIdleTimeoutClearOverrideRequest.fromJson(Map<String, dynamic> json) => _$PluginIdleTimeoutClearOverrideRequestFromJson(json);

 final  String pluginId;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$PluginIdleTimeoutClearOverrideRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginIdleTimeoutClearOverrideRequest&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId);
}

@override
String toString() {
    return 'PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: $pluginId)';
}


}





/// @nodoc
mixin _$PluginLifecycleConflict {

 String get pluginId;@JsonKey(unknownEnumValue: PluginLifecycleConflictReason.unknown) List<PluginLifecycleConflictReason> get reasons; PluginManagementMetadata get current;
/// Create a copy of PluginLifecycleConflict
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginLifecycleConflictCopyWith<PluginLifecycleConflict> get copyWith => _$PluginLifecycleConflictCopyWithImpl<PluginLifecycleConflict>(this as PluginLifecycleConflict, _$identity);

  /// Serializes this PluginLifecycleConflict to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PluginLifecycleConflict;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginLifecycleConflict&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&const DeepCollectionEquality().equals(other.reasons, _this.reasons)&&(identical(other.current, _this.current) || other.current == _this.current));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PluginLifecycleConflict;
  return Object.hash(runtimeType,_this.pluginId,const DeepCollectionEquality().hash(_this.reasons),_this.current);
}

@override
String toString() {
  final _this = this as PluginLifecycleConflict;
  return 'PluginLifecycleConflict(pluginId: ${_this.pluginId}, reasons: ${_this.reasons}, current: ${_this.current})';
}


}

/// @nodoc
abstract mixin class $PluginLifecycleConflictCopyWith<$Res>  {
  factory $PluginLifecycleConflictCopyWith(PluginLifecycleConflict value, $Res Function(PluginLifecycleConflict) _then) = _$PluginLifecycleConflictCopyWithImpl;
@useResult
$Res call({
 String pluginId,@JsonKey(unknownEnumValue: PluginLifecycleConflictReason.unknown) List<PluginLifecycleConflictReason> reasons, PluginManagementMetadata current
});


$PluginManagementMetadataCopyWith<$Res> get current;

}
/// @nodoc
class _$PluginLifecycleConflictCopyWithImpl<$Res>
    implements $PluginLifecycleConflictCopyWith<$Res> {
  _$PluginLifecycleConflictCopyWithImpl(this._self, this._then);

  final PluginLifecycleConflict _self;
  final $Res Function(PluginLifecycleConflict) _then;

/// Create a copy of PluginLifecycleConflict
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pluginId = null,Object? reasons = null,Object? current = null,}) {
  return _then(PluginLifecycleConflict(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,reasons: null == reasons ? _self.reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<PluginLifecycleConflictReason>,current: null == current ? _self.current : current // ignore: cast_nullable_to_non_nullable
as PluginManagementMetadata,
  ));
}
/// Create a copy of PluginLifecycleConflict
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PluginManagementMetadataCopyWith<$Res> get current {
  
  return $PluginManagementMetadataCopyWith<$Res>(_self.current, (value) {
    return _then(_self.copyWith(current: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _PluginLifecycleConflict implements PluginLifecycleConflict {
  const _PluginLifecycleConflict({required this.pluginId, @JsonKey(unknownEnumValue: PluginLifecycleConflictReason.unknown) required  List<PluginLifecycleConflictReason> reasons, required this.current}): _reasons = reasons;
  factory _PluginLifecycleConflict.fromJson(Map<String, dynamic> json) => _$PluginLifecycleConflictFromJson(json);

@override final  String pluginId;
 final  List<PluginLifecycleConflictReason> _reasons;
@override@JsonKey(unknownEnumValue: PluginLifecycleConflictReason.unknown) List<PluginLifecycleConflictReason> get reasons {
  if (_reasons is EqualUnmodifiableListView) return _reasons;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reasons);
}

@override final  PluginManagementMetadata current;

/// Create a copy of PluginLifecycleConflict
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PluginLifecycleConflictCopyWith<_PluginLifecycleConflict> get copyWith => __$PluginLifecycleConflictCopyWithImpl<_PluginLifecycleConflict>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PluginLifecycleConflictToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PluginLifecycleConflict&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&const DeepCollectionEquality().equals(other.reasons, _reasons)&&(identical(other.current, current) || other.current == current));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,const DeepCollectionEquality().hash(_reasons),current);
}

@override
String toString() {
    return 'PluginLifecycleConflict(pluginId: $pluginId, reasons: $reasons, current: $current)';
}


}

/// @nodoc
abstract mixin class _$PluginLifecycleConflictCopyWith<$Res> implements $PluginLifecycleConflictCopyWith<$Res> {
  factory _$PluginLifecycleConflictCopyWith(_PluginLifecycleConflict value, $Res Function(_PluginLifecycleConflict) _then) = __$PluginLifecycleConflictCopyWithImpl;
@override @useResult
$Res call({
 String pluginId,@JsonKey(unknownEnumValue: PluginLifecycleConflictReason.unknown) List<PluginLifecycleConflictReason> reasons, PluginManagementMetadata current
});


@override $PluginManagementMetadataCopyWith<$Res> get current;

}
/// @nodoc
class __$PluginLifecycleConflictCopyWithImpl<$Res>
    implements _$PluginLifecycleConflictCopyWith<$Res> {
  __$PluginLifecycleConflictCopyWithImpl(this._self, this._then);

  final _PluginLifecycleConflict _self;
  final $Res Function(_PluginLifecycleConflict) _then;

/// Create a copy of PluginLifecycleConflict
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? reasons = null,Object? current = null,}) {
  return _then(_PluginLifecycleConflict(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,reasons: null == reasons ? _self._reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<PluginLifecycleConflictReason>,current: null == current ? _self.current : current // ignore: cast_nullable_to_non_nullable
as PluginManagementMetadata,
  ));
}

/// Create a copy of PluginLifecycleConflict
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PluginManagementMetadataCopyWith<$Res> get current {
  
  return $PluginManagementMetadataCopyWith<$Res>(_self.current, (value) {
    return _then(_self.copyWith(current: value));
  });
}
}


/// @nodoc
mixin _$PluginAuthenticationConflict {

 String get pluginId;@JsonKey(unknownEnumValue: PluginAuthenticationConflictReason.unknown) List<PluginAuthenticationConflictReason> get reasons; PluginManagementMetadata get current;
/// Create a copy of PluginAuthenticationConflict
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PluginAuthenticationConflictCopyWith<PluginAuthenticationConflict> get copyWith => _$PluginAuthenticationConflictCopyWithImpl<PluginAuthenticationConflict>(this as PluginAuthenticationConflict, _$identity);

  /// Serializes this PluginAuthenticationConflict to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PluginAuthenticationConflict;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PluginAuthenticationConflict&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&const DeepCollectionEquality().equals(other.reasons, _this.reasons)&&(identical(other.current, _this.current) || other.current == _this.current));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PluginAuthenticationConflict;
  return Object.hash(runtimeType,_this.pluginId,const DeepCollectionEquality().hash(_this.reasons),_this.current);
}

@override
String toString() {
  final _this = this as PluginAuthenticationConflict;
  return 'PluginAuthenticationConflict(pluginId: ${_this.pluginId}, reasons: ${_this.reasons}, current: ${_this.current})';
}


}

/// @nodoc
abstract mixin class $PluginAuthenticationConflictCopyWith<$Res>  {
  factory $PluginAuthenticationConflictCopyWith(PluginAuthenticationConflict value, $Res Function(PluginAuthenticationConflict) _then) = _$PluginAuthenticationConflictCopyWithImpl;
@useResult
$Res call({
 String pluginId,@JsonKey(unknownEnumValue: PluginAuthenticationConflictReason.unknown) List<PluginAuthenticationConflictReason> reasons, PluginManagementMetadata current
});


$PluginManagementMetadataCopyWith<$Res> get current;

}
/// @nodoc
class _$PluginAuthenticationConflictCopyWithImpl<$Res>
    implements $PluginAuthenticationConflictCopyWith<$Res> {
  _$PluginAuthenticationConflictCopyWithImpl(this._self, this._then);

  final PluginAuthenticationConflict _self;
  final $Res Function(PluginAuthenticationConflict) _then;

/// Create a copy of PluginAuthenticationConflict
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pluginId = null,Object? reasons = null,Object? current = null,}) {
  return _then(PluginAuthenticationConflict(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,reasons: null == reasons ? _self.reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<PluginAuthenticationConflictReason>,current: null == current ? _self.current : current // ignore: cast_nullable_to_non_nullable
as PluginManagementMetadata,
  ));
}
/// Create a copy of PluginAuthenticationConflict
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PluginManagementMetadataCopyWith<$Res> get current {
  
  return $PluginManagementMetadataCopyWith<$Res>(_self.current, (value) {
    return _then(_self.copyWith(current: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _PluginAuthenticationConflict implements PluginAuthenticationConflict {
  const _PluginAuthenticationConflict({required this.pluginId, @JsonKey(unknownEnumValue: PluginAuthenticationConflictReason.unknown) required  List<PluginAuthenticationConflictReason> reasons, required this.current}): _reasons = reasons;
  factory _PluginAuthenticationConflict.fromJson(Map<String, dynamic> json) => _$PluginAuthenticationConflictFromJson(json);

@override final  String pluginId;
 final  List<PluginAuthenticationConflictReason> _reasons;
@override@JsonKey(unknownEnumValue: PluginAuthenticationConflictReason.unknown) List<PluginAuthenticationConflictReason> get reasons {
  if (_reasons is EqualUnmodifiableListView) return _reasons;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_reasons);
}

@override final  PluginManagementMetadata current;

/// Create a copy of PluginAuthenticationConflict
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PluginAuthenticationConflictCopyWith<_PluginAuthenticationConflict> get copyWith => __$PluginAuthenticationConflictCopyWithImpl<_PluginAuthenticationConflict>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PluginAuthenticationConflictToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PluginAuthenticationConflict&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&const DeepCollectionEquality().equals(other.reasons, _reasons)&&(identical(other.current, current) || other.current == current));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,const DeepCollectionEquality().hash(_reasons),current);
}

@override
String toString() {
    return 'PluginAuthenticationConflict(pluginId: $pluginId, reasons: $reasons, current: $current)';
}


}

/// @nodoc
abstract mixin class _$PluginAuthenticationConflictCopyWith<$Res> implements $PluginAuthenticationConflictCopyWith<$Res> {
  factory _$PluginAuthenticationConflictCopyWith(_PluginAuthenticationConflict value, $Res Function(_PluginAuthenticationConflict) _then) = __$PluginAuthenticationConflictCopyWithImpl;
@override @useResult
$Res call({
 String pluginId,@JsonKey(unknownEnumValue: PluginAuthenticationConflictReason.unknown) List<PluginAuthenticationConflictReason> reasons, PluginManagementMetadata current
});


@override $PluginManagementMetadataCopyWith<$Res> get current;

}
/// @nodoc
class __$PluginAuthenticationConflictCopyWithImpl<$Res>
    implements _$PluginAuthenticationConflictCopyWith<$Res> {
  __$PluginAuthenticationConflictCopyWithImpl(this._self, this._then);

  final _PluginAuthenticationConflict _self;
  final $Res Function(_PluginAuthenticationConflict) _then;

/// Create a copy of PluginAuthenticationConflict
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? reasons = null,Object? current = null,}) {
  return _then(_PluginAuthenticationConflict(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,reasons: null == reasons ? _self._reasons : reasons // ignore: cast_nullable_to_non_nullable
as List<PluginAuthenticationConflictReason>,current: null == current ? _self.current : current // ignore: cast_nullable_to_non_nullable
as PluginManagementMetadata,
  ));
}

/// Create a copy of PluginAuthenticationConflict
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PluginManagementMetadataCopyWith<$Res> get current {
  
  return $PluginManagementMetadataCopyWith<$Res>(_self.current, (value) {
    return _then(_self.copyWith(current: value));
  });
}
}

// dart format on
