// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_detail_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SessionDetailState {

/// Messages sent before this session existed that its launch still owes,
/// so a failed load keeps their Retry and Remove actions in view.
 List<LaunchFollowUp> get launchFollowUps;/// What this screen still owes, as in [SessionDetailFailed], so a session
/// just created keeps its unsent messages and their actions in view.
 List<AwaitingBridgeSubmission> get awaitingBridgeSubmissions;/// Prompts sent before the first load that are still waiting for it, so
/// a failed load never hides them. Retry sends them once it loads.
 List<QueuedSessionSubmission> get queuedMessages;/// Those of [queuedMessages] the computer may hold, which offer no action;
/// see `PromptSendQueue.lockedPromptIds`.
 Set<String> get lockedPromptIds;/// Whether each user turn this state renders is a card or a bubble, as
/// the cubit resolved it.
 PromptTurnShapes get promptTurnShapes;
/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionDetailStateCopyWith<SessionDetailState> get copyWith => _$SessionDetailStateCopyWithImpl<SessionDetailState>(this as SessionDetailState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SessionDetailState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionDetailState&&const DeepCollectionEquality().equals(other.launchFollowUps, _this.launchFollowUps)&&const DeepCollectionEquality().equals(other.awaitingBridgeSubmissions, _this.awaitingBridgeSubmissions)&&const DeepCollectionEquality().equals(other.queuedMessages, _this.queuedMessages)&&const DeepCollectionEquality().equals(other.lockedPromptIds, _this.lockedPromptIds)&&(identical(other.promptTurnShapes, _this.promptTurnShapes) || other.promptTurnShapes == _this.promptTurnShapes));
}


@override
int get hashCode {
  final _this = this as SessionDetailState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.launchFollowUps),const DeepCollectionEquality().hash(_this.awaitingBridgeSubmissions),const DeepCollectionEquality().hash(_this.queuedMessages),const DeepCollectionEquality().hash(_this.lockedPromptIds),_this.promptTurnShapes);
}

@override
String toString() {
  final _this = this as SessionDetailState;
  return 'SessionDetailState(launchFollowUps: ${_this.launchFollowUps}, awaitingBridgeSubmissions: ${_this.awaitingBridgeSubmissions}, queuedMessages: ${_this.queuedMessages}, lockedPromptIds: ${_this.lockedPromptIds}, promptTurnShapes: ${_this.promptTurnShapes})';
}


}

/// @nodoc
abstract mixin class $SessionDetailStateCopyWith<$Res>  {
  factory $SessionDetailStateCopyWith(SessionDetailState value, $Res Function(SessionDetailState) _then) = _$SessionDetailStateCopyWithImpl;
@useResult
$Res call({
 List<LaunchFollowUp> launchFollowUps, List<AwaitingBridgeSubmission> awaitingBridgeSubmissions, List<QueuedSessionSubmission> queuedMessages, Set<String> lockedPromptIds, PromptTurnShapes promptTurnShapes
});


$PromptTurnShapesCopyWith<$Res> get promptTurnShapes;

}
/// @nodoc
class _$SessionDetailStateCopyWithImpl<$Res>
    implements $SessionDetailStateCopyWith<$Res> {
  _$SessionDetailStateCopyWithImpl(this._self, this._then);

  final SessionDetailState _self;
  final $Res Function(SessionDetailState) _then;

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? launchFollowUps = null,Object? awaitingBridgeSubmissions = null,Object? queuedMessages = null,Object? lockedPromptIds = null,Object? promptTurnShapes = null,}) {
  return _then(_self.copyWith(
launchFollowUps: null == launchFollowUps ? _self.launchFollowUps : launchFollowUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,awaitingBridgeSubmissions: null == awaitingBridgeSubmissions ? _self.awaitingBridgeSubmissions : awaitingBridgeSubmissions // ignore: cast_nullable_to_non_nullable
as List<AwaitingBridgeSubmission>,queuedMessages: null == queuedMessages ? _self.queuedMessages : queuedMessages // ignore: cast_nullable_to_non_nullable
as List<QueuedSessionSubmission>,lockedPromptIds: null == lockedPromptIds ? _self.lockedPromptIds : lockedPromptIds // ignore: cast_nullable_to_non_nullable
as Set<String>,promptTurnShapes: null == promptTurnShapes ? _self.promptTurnShapes : promptTurnShapes // ignore: cast_nullable_to_non_nullable
as PromptTurnShapes,
  ));
}
/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PromptTurnShapesCopyWith<$Res> get promptTurnShapes {
  
  return $PromptTurnShapesCopyWith<$Res>(_self.promptTurnShapes, (value) {
    return _then(_self.copyWith(promptTurnShapes: value));
  });
}
}



/// @nodoc


class SessionDetailLoading implements SessionDetailState {
  const SessionDetailLoading({required this.launchHandoff, required this.seededComposer,  List<LaunchFollowUp> launchFollowUps = const [],  List<AwaitingBridgeSubmission> awaitingBridgeSubmissions = const [],  List<QueuedSessionSubmission> queuedMessages = const [],  Set<String> lockedPromptIds = const {}, this.promptTurnShapes = const PromptTurnShapes()}): _launchFollowUps = launchFollowUps,_awaitingBridgeSubmissions = awaitingBridgeSubmissions,_queuedMessages = queuedMessages,_lockedPromptIds = lockedPromptIds;
  

/// The first message of the launch this screen took over, shown as a
/// sending bubble until the transcript shows what replaces it. Null for
/// every ordinary open.
 final  SessionLaunchHandoff? launchHandoff;
/// The launch's composer, when this load builds it before the transcript.
/// Null for every ordinary open.
 final  SeededComposer? seededComposer;
 final  List<LaunchFollowUp> _launchFollowUps;
@override@JsonKey() List<LaunchFollowUp> get launchFollowUps {
  if (_launchFollowUps is EqualUnmodifiableListView) return _launchFollowUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_launchFollowUps);
}

 final  List<AwaitingBridgeSubmission> _awaitingBridgeSubmissions;
@override@JsonKey() List<AwaitingBridgeSubmission> get awaitingBridgeSubmissions {
  if (_awaitingBridgeSubmissions is EqualUnmodifiableListView) return _awaitingBridgeSubmissions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_awaitingBridgeSubmissions);
}

 final  List<QueuedSessionSubmission> _queuedMessages;
@override@JsonKey() List<QueuedSessionSubmission> get queuedMessages {
  if (_queuedMessages is EqualUnmodifiableListView) return _queuedMessages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_queuedMessages);
}

/// Those of [queuedMessages] the computer may hold, which offer no action;
/// see `PromptSendQueue.lockedPromptIds`.
 final  Set<String> _lockedPromptIds;
/// Those of [queuedMessages] the computer may hold, which offer no action;
/// see `PromptSendQueue.lockedPromptIds`.
@override@JsonKey() Set<String> get lockedPromptIds {
  if (_lockedPromptIds is EqualUnmodifiableSetView) return _lockedPromptIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_lockedPromptIds);
}

/// Whether each user turn this state renders is a card or a bubble, as
/// the cubit resolved it.
@override@JsonKey() final  PromptTurnShapes promptTurnShapes;

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionDetailLoadingCopyWith<SessionDetailLoading> get copyWith => _$SessionDetailLoadingCopyWithImpl<SessionDetailLoading>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionDetailLoading&&(identical(other.launchHandoff, launchHandoff) || other.launchHandoff == launchHandoff)&&(identical(other.seededComposer, seededComposer) || other.seededComposer == seededComposer)&&const DeepCollectionEquality().equals(other.launchFollowUps, _launchFollowUps)&&const DeepCollectionEquality().equals(other.awaitingBridgeSubmissions, _awaitingBridgeSubmissions)&&const DeepCollectionEquality().equals(other.queuedMessages, _queuedMessages)&&const DeepCollectionEquality().equals(other.lockedPromptIds, _lockedPromptIds)&&(identical(other.promptTurnShapes, promptTurnShapes) || other.promptTurnShapes == promptTurnShapes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,launchHandoff,seededComposer,const DeepCollectionEquality().hash(_launchFollowUps),const DeepCollectionEquality().hash(_awaitingBridgeSubmissions),const DeepCollectionEquality().hash(_queuedMessages),const DeepCollectionEquality().hash(_lockedPromptIds),promptTurnShapes);
}

@override
String toString() {
    return 'SessionDetailState.loading(launchHandoff: $launchHandoff, seededComposer: $seededComposer, launchFollowUps: $launchFollowUps, awaitingBridgeSubmissions: $awaitingBridgeSubmissions, queuedMessages: $queuedMessages, lockedPromptIds: $lockedPromptIds, promptTurnShapes: $promptTurnShapes)';
}


}

/// @nodoc
abstract mixin class $SessionDetailLoadingCopyWith<$Res> implements $SessionDetailStateCopyWith<$Res> {
  factory $SessionDetailLoadingCopyWith(SessionDetailLoading value, $Res Function(SessionDetailLoading) _then) = _$SessionDetailLoadingCopyWithImpl;
@override @useResult
$Res call({
 SessionLaunchHandoff? launchHandoff, SeededComposer? seededComposer, List<LaunchFollowUp> launchFollowUps, List<AwaitingBridgeSubmission> awaitingBridgeSubmissions, List<QueuedSessionSubmission> queuedMessages, Set<String> lockedPromptIds, PromptTurnShapes promptTurnShapes
});


$SessionLaunchHandoffCopyWith<$Res>? get launchHandoff;@override $PromptTurnShapesCopyWith<$Res> get promptTurnShapes;

}
/// @nodoc
class _$SessionDetailLoadingCopyWithImpl<$Res>
    implements $SessionDetailLoadingCopyWith<$Res> {
  _$SessionDetailLoadingCopyWithImpl(this._self, this._then);

  final SessionDetailLoading _self;
  final $Res Function(SessionDetailLoading) _then;

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? launchHandoff = freezed,Object? seededComposer = freezed,Object? launchFollowUps = null,Object? awaitingBridgeSubmissions = null,Object? queuedMessages = null,Object? lockedPromptIds = null,Object? promptTurnShapes = null,}) {
  return _then(SessionDetailLoading(
launchHandoff: freezed == launchHandoff ? _self.launchHandoff : launchHandoff // ignore: cast_nullable_to_non_nullable
as SessionLaunchHandoff?,seededComposer: freezed == seededComposer ? _self.seededComposer : seededComposer // ignore: cast_nullable_to_non_nullable
as SeededComposer?,launchFollowUps: null == launchFollowUps ? _self._launchFollowUps : launchFollowUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,awaitingBridgeSubmissions: null == awaitingBridgeSubmissions ? _self._awaitingBridgeSubmissions : awaitingBridgeSubmissions // ignore: cast_nullable_to_non_nullable
as List<AwaitingBridgeSubmission>,queuedMessages: null == queuedMessages ? _self._queuedMessages : queuedMessages // ignore: cast_nullable_to_non_nullable
as List<QueuedSessionSubmission>,lockedPromptIds: null == lockedPromptIds ? _self._lockedPromptIds : lockedPromptIds // ignore: cast_nullable_to_non_nullable
as Set<String>,promptTurnShapes: null == promptTurnShapes ? _self.promptTurnShapes : promptTurnShapes // ignore: cast_nullable_to_non_nullable
as PromptTurnShapes,
  ));
}

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionLaunchHandoffCopyWith<$Res>? get launchHandoff {
    if (_self.launchHandoff == null) {
    return null;
  }

  return $SessionLaunchHandoffCopyWith<$Res>(_self.launchHandoff!, (value) {
    return _then(_self.copyWith(launchHandoff: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PromptTurnShapesCopyWith<$Res> get promptTurnShapes {
  
  return $PromptTurnShapesCopyWith<$Res>(_self.promptTurnShapes, (value) {
    return _then(_self.copyWith(promptTurnShapes: value));
  });
}
}

/// @nodoc


class SessionDetailLoaded implements SessionDetailState {
  const SessionDetailLoaded({required this.interaction, required  List<MessageWithParts> messages, required this.olderMessagesCursor, required this.userMessagesBeforeOldest, required this.promptBeforeOldest, this.isLoadingOlderMessages = false, required  List<SessionPromptIndexEntry>? promptIndex, this.isLoadingPromptIndex = false,  Map<ToolOutputKey, ToolOutputFetch> toolOutputs = const {}, required  Map<String, String> streamingText, required this.sessionStatus, required  List<SesoriQuestionAsked> pendingQuestions, required  List<SesoriPermissionAsked> pendingPermissions, required this.sessionTitle, required this.session, this.isUpdatingAutoContinuation = false, required this.pluginId, required this.account, required this.supportsPromptAttachments, required this.supportsFileUploads, required this.offersSessionMcp, required this.namesCommandInvocations, required this.sideQuestions, this.supportsRewind = false, this.composerMode = const SessionComposerMode.normal(), required this.assistantAgentModel, required  List<Session> children, required  Map<String, SessionStatus> childStatuses, required this.isRootSession, required this.isArchived, this.archivedSideChatCount = 0, required this.cannotContinueMessage, required  List<QueuedSessionSubmission> queuedMessages, required this.localSend,  List<QueuedSessionPrompt> bridgeQueuedPrompts = const [],  Set<String> lockedPromptIds = const {},  Set<String> removingBridgePromptIds = const {}, required  Map<String, List<ComposerAttachment>> bridgePromptAttachments,  List<AwaitingBridgeSubmission> awaitingBridgeSubmissions = const [],  List<LaunchFollowUp> launchFollowUps = const [], required  List<AgentInfo> availableAgents, required  List<ProviderInfo> availableProviders, required  List<CommandInfo> availableCommands, required this.selectedAgent, required this.selectedAgentModel, required this.promptDefaults, required this.fastMode, required this.stagedCommand, this.composerRestorations = 0, this.composerLeftOutCount = 0, required this.isRefreshing, this.bridgeYolo = const YoloSettingsResponse(enabled: false), this.mainAgentRunning = false,  List<ActiveSessionBackgroundCommand> backgroundCommands = const [],  Set<String> stoppingBackgroundCommandIds = const {}, this.isUpdatingApproval = false, this.editsAutoAccepted = false, required this.launchHandoff, this.promptTurnShapes = const PromptTurnShapes(), this.interruptedTurn = const InterruptedTurnView.absent(), this.failedTurn = const FailedTurnView.absent(),  List<HarnessAccountSummary> accountChoices = const <HarnessAccountSummary>[], required this.computerAccountEmail, this.sesoriChatMatch = SesoriChatMatch.unknown}): _messages = messages,_promptIndex = promptIndex,_toolOutputs = toolOutputs,_streamingText = streamingText,_pendingQuestions = pendingQuestions,_pendingPermissions = pendingPermissions,_children = children,_childStatuses = childStatuses,_queuedMessages = queuedMessages,_bridgeQueuedPrompts = bridgeQueuedPrompts,_lockedPromptIds = lockedPromptIds,_removingBridgePromptIds = removingBridgePromptIds,_bridgePromptAttachments = bridgePromptAttachments,_awaitingBridgeSubmissions = awaitingBridgeSubmissions,_launchFollowUps = launchFollowUps,_availableAgents = availableAgents,_availableProviders = availableProviders,_availableCommands = availableCommands,_backgroundCommands = backgroundCommands,_stoppingBackgroundCommandIds = stoppingBackgroundCommandIds,_accountChoices = accountChoices;
  

 final  SessionInteractionState interaction;
 final  List<MessageWithParts> _messages;
 List<MessageWithParts> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}

/// Cursor for the page of messages before [messages], or null when the
/// start of the transcript is loaded — so the UI shows no load-older
/// affordance. Also null against a bridge that predates pagination, which
/// always sends the whole transcript.
 final  int? olderMessagesCursor;
/// How many of the session's user messages precede [messages], from the
/// oldest page loaded, so prompts can be numbered absolutely. Null when
/// the bridge does not count them, and then no prompt shows a number.
 final  int? userMessagesBeforeOldest;
/// The newest prompt older than [messages]. Null when the bridge does not
/// send it, and then [promptIndex] names it.
 final  SessionPromptBefore? promptBeforeOldest;
/// Whether a load-older request is in flight, so the action is not
/// re-issued while it runs.
@JsonKey() final  bool isLoadingOlderMessages;
/// Every prompt in the session's history, oldest first, so the Prompts
/// screen can list the ones not loaded yet; the screen opening fetches it.
/// Null until it arrives, when the bridge predates it or its fetch failed,
/// and when the transcript already loaded the whole history.
 final  List<SessionPromptIndexEntry>? _promptIndex;
/// Every prompt in the session's history, oldest first, so the Prompts
/// screen can list the ones not loaded yet; the screen opening fetches it.
/// Null until it arrives, when the bridge predates it or its fetch failed,
/// and when the transcript already loaded the whole history.
 List<SessionPromptIndexEntry>? get promptIndex {
  final value = _promptIndex;
  if (value == null) return null;
  if (_promptIndex is EqualUnmodifiableListView) return _promptIndex;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// Whether [promptIndex] is on its way.
@JsonKey() final  bool isLoadingPromptIndex;
/// The fetched output of summary tool parts the user expanded. It
/// outlives a refresh, which brings the summaries back, so an expanded
/// row keeps its output. A full part for the same key wins over it.
 final  Map<ToolOutputKey, ToolOutputFetch> _toolOutputs;
/// The fetched output of summary tool parts the user expanded. It
/// outlives a refresh, which brings the summaries back, so an expanded
/// row keeps its output. A full part for the same key wins over it.
@JsonKey() Map<ToolOutputKey, ToolOutputFetch> get toolOutputs {
  if (_toolOutputs is EqualUnmodifiableMapView) return _toolOutputs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_toolOutputs);
}

 final  Map<String, String> _streamingText;
 Map<String, String> get streamingText {
  if (_streamingText is EqualUnmodifiableMapView) return _streamingText;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_streamingText);
}

/// The session's status as the bridge last said it, by a status event or
/// a status read that covered the session's harness. Null while unknown,
/// as after a failed read; views show that as idle
/// ([SessionDetailLoadedX.shownSessionStatus]).
 final  SessionStatus? sessionStatus;
 final  List<SesoriQuestionAsked> _pendingQuestions;
 List<SesoriQuestionAsked> get pendingQuestions {
  if (_pendingQuestions is EqualUnmodifiableListView) return _pendingQuestions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingQuestions);
}

 final  List<SesoriPermissionAsked> _pendingPermissions;
 List<SesoriPermissionAsked> get pendingPermissions {
  if (_pendingPermissions is EqualUnmodifiableListView) return _pendingPermissions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pendingPermissions);
}

 final  String? sessionTitle;
 final  Session session;
@JsonKey() final  bool isUpdatingAutoContinuation;
 final  String? pluginId;
/// The added account [session] runs on, as the harness snapshot lists it.
/// Null on the computer's own login, and when the account is gone or the
/// snapshot has not loaded.
 final  HarnessAccountSummary? account;
 final  bool? supportsPromptAttachments;
 final  bool? supportsFileUploads;
 final  bool offersSessionMcp;
 final  bool namesCommandInvocations;
 final  SideQuestionAvailability sideQuestions;
/// Whether the bridge can edit and resend this session's earlier messages.
@JsonKey() final  bool supportsRewind;
/// What Send does: add a prompt, or resend an edited earlier message.
@JsonKey() final  SessionComposerMode composerMode;
 final  AgentModel? assistantAgentModel;
 final  List<Session> _children;
 List<Session> get children {
  if (_children is EqualUnmodifiableListView) return _children;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_children);
}

 final  Map<String, SessionStatus> _childStatuses;
 Map<String, SessionStatus> get childStatuses {
  if (_childStatuses is EqualUnmodifiableMapView) return _childStatuses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_childStatuses);
}

 final  bool? isRootSession;
 final  bool isArchived;
/// How many side chats an archived session's notice offers to read. It is
/// counted after the load, so it stays 0 until then, for a session that
/// isn't archived, on a bridge without side chats, or when the count fails.
@JsonKey() final  int archivedSideChatCount;
/// The harness's explanation of why this session can no longer be
/// continued, shown above the transcript; null when nothing restricts it.
 final  String? cannotContinueMessage;
 final  List<QueuedSessionSubmission> _queuedMessages;
@override List<QueuedSessionSubmission> get queuedMessages {
  if (_queuedMessages is EqualUnmodifiableListView) return _queuedMessages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_queuedMessages);
}

 final  LocalSendPhase localSend;
 final  List<QueuedSessionPrompt> _bridgeQueuedPrompts;
@JsonKey() List<QueuedSessionPrompt> get bridgeQueuedPrompts {
  if (_bridgeQueuedPrompts is EqualUnmodifiableListView) return _bridgeQueuedPrompts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_bridgeQueuedPrompts);
}

/// Those of [queuedMessages] the computer may hold, which offer no action;
/// see `PromptSendQueue.lockedPromptIds`.
 final  Set<String> _lockedPromptIds;
/// Those of [queuedMessages] the computer may hold, which offer no action;
/// see `PromptSendQueue.lockedPromptIds`.
@override@JsonKey() Set<String> get lockedPromptIds {
  if (_lockedPromptIds is EqualUnmodifiableSetView) return _lockedPromptIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_lockedPromptIds);
}

 final  Set<String> _removingBridgePromptIds;
@JsonKey() Set<String> get removingBridgePromptIds {
  if (_removingBridgePromptIds is EqualUnmodifiableSetView) return _removingBridgePromptIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_removingBridgePromptIds);
}

 final  Map<String, List<ComposerAttachment>> _bridgePromptAttachments;
 Map<String, List<ComposerAttachment>> get bridgePromptAttachments {
  if (_bridgePromptAttachments is EqualUnmodifiableMapView) return _bridgePromptAttachments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_bridgePromptAttachments);
}

 final  List<AwaitingBridgeSubmission> _awaitingBridgeSubmissions;
@override@JsonKey() List<AwaitingBridgeSubmission> get awaitingBridgeSubmissions {
  if (_awaitingBridgeSubmissions is EqualUnmodifiableListView) return _awaitingBridgeSubmissions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_awaitingBridgeSubmissions);
}

 final  List<LaunchFollowUp> _launchFollowUps;
@override@JsonKey() List<LaunchFollowUp> get launchFollowUps {
  if (_launchFollowUps is EqualUnmodifiableListView) return _launchFollowUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_launchFollowUps);
}

 final  List<AgentInfo> _availableAgents;
 List<AgentInfo> get availableAgents {
  if (_availableAgents is EqualUnmodifiableListView) return _availableAgents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_availableAgents);
}

 final  List<ProviderInfo> _availableProviders;
 List<ProviderInfo> get availableProviders {
  if (_availableProviders is EqualUnmodifiableListView) return _availableProviders;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_availableProviders);
}

 final  List<CommandInfo> _availableCommands;
 List<CommandInfo> get availableCommands {
  if (_availableCommands is EqualUnmodifiableListView) return _availableCommands;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_availableCommands);
}

 final  String selectedAgent;
 final  AgentModel? selectedAgentModel;
/// The session's prompt defaults as the bridge last reported them, before
/// any catalog fallback, or null when it holds none.
 final  SessionPromptDefaults? promptDefaults;
/// The user's fast-mode choice, reconciled from the bridge's prompt
/// defaults. It only runs while the selected model's fast mode is
/// available; see [SessionDetailLoadedX.runsFastMode].
 final  bool fastMode;
 final  CommandInfo? stagedCommand;
/// How often unsent messages moved back into the composer on this screen,
/// by a stop or by Edit. The composer takes up its restored
/// draft and images once each time this grows.
@JsonKey() final  int composerRestorations;
/// How many attachments of messages Edit moved into the composer could not
/// be brought back, until the composer is sent or cleared.
@JsonKey() final  int composerLeftOutCount;
 final  bool isRefreshing;
/// The connected bridge's YOLO setting, as last known by
/// `BridgeSettingsService`. See [SessionDetailLoadedX.approvalControl].
@JsonKey() final  YoloSettingsResponse bridgeYolo;
/// Whether the bridge reports the main agent mid-turn, as last known by
/// `SseEventTracker`. Its root status alone cannot tell, since some
/// harnesses hold it busy while only sub-agents work.
@JsonKey() final  bool mainAgentRunning;
/// Commands the agent left running after its turn ended, as last known by
/// `SseEventTracker`.
 final  List<ActiveSessionBackgroundCommand> _backgroundCommands;
/// Commands the agent left running after its turn ended, as last known by
/// `SseEventTracker`.
@JsonKey() List<ActiveSessionBackgroundCommand> get backgroundCommands {
  if (_backgroundCommands is EqualUnmodifiableListView) return _backgroundCommands;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_backgroundCommands);
}

/// The [backgroundCommands] a stop was sent for. An id leaves when its
/// stop fails or the command leaves [backgroundCommands].
 final  Set<String> _stoppingBackgroundCommandIds;
/// The [backgroundCommands] a stop was sent for. An id leaves when its
/// stop fails or the command leaves [backgroundCommands].
@JsonKey() Set<String> get stoppingBackgroundCommandIds {
  if (_stoppingBackgroundCommandIds is EqualUnmodifiableSetView) return _stoppingBackgroundCommandIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_stoppingBackgroundCommandIds);
}

/// Whether a change to the session's approval mode awaits the bridge.
@JsonKey() final  bool isUpdatingApproval;
/// Whether the session's file edits run without asking for the rest of
/// the session, as the bridge last reported it.
@JsonKey() final  bool editsAutoAccepted;
/// The taken launch's first message, kept until [SessionDetailLoadedLaunch.showsLaunchReplacement]
/// holds; see [SessionDetailLoading.launchHandoff].
 final  SessionLaunchHandoff? launchHandoff;
/// Whether each user turn this state renders is a card or a bubble, as
/// the cubit resolved it.
@override@JsonKey() final  PromptTurnShapes promptTurnShapes;
/// How the transcript ends the turn a bridge stop cut off, as the cubit
/// resolved it from [session]'s interruption.
@JsonKey() final  InterruptedTurnView interruptedTurn;
/// The failed turn [messages] end with, as the cubit resolved it.
@JsonKey() final  FailedTurnView failedTurn;
/// The added accounts the session's harness can switch it to, beside the
/// computer's own login, as the cubit resolved them. Only the
/// orchestrator's chat on a bridge that can switch it has any.
 final  List<HarnessAccountSummary> _accountChoices;
/// The added accounts the session's harness can switch it to, beside the
/// computer's own login, as the cubit resolved them. Only the
/// orchestrator's chat on a bridge that can switch it has any.
@JsonKey() List<HarnessAccountSummary> get accountChoices {
  if (_accountChoices is EqualUnmodifiableListView) return _accountChoices;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_accountChoices);
}

/// The email of the computer's own login among [accountChoices]' harness,
/// when it keeps one.
 final  String? computerAccountEmail;
/// Whether this is a Sesori profile's orchestrator chat, as the cubit
/// last learned from Sesori's profiles.
@JsonKey() final  SesoriChatMatch sesoriChatMatch;

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionDetailLoadedCopyWith<SessionDetailLoaded> get copyWith => _$SessionDetailLoadedCopyWithImpl<SessionDetailLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionDetailLoaded&&(identical(other.interaction, interaction) || other.interaction == interaction)&&const DeepCollectionEquality().equals(other.messages, _messages)&&(identical(other.olderMessagesCursor, olderMessagesCursor) || other.olderMessagesCursor == olderMessagesCursor)&&(identical(other.userMessagesBeforeOldest, userMessagesBeforeOldest) || other.userMessagesBeforeOldest == userMessagesBeforeOldest)&&(identical(other.promptBeforeOldest, promptBeforeOldest) || other.promptBeforeOldest == promptBeforeOldest)&&(identical(other.isLoadingOlderMessages, isLoadingOlderMessages) || other.isLoadingOlderMessages == isLoadingOlderMessages)&&const DeepCollectionEquality().equals(other.promptIndex, _promptIndex)&&(identical(other.isLoadingPromptIndex, isLoadingPromptIndex) || other.isLoadingPromptIndex == isLoadingPromptIndex)&&const DeepCollectionEquality().equals(other.toolOutputs, _toolOutputs)&&const DeepCollectionEquality().equals(other.streamingText, _streamingText)&&(identical(other.sessionStatus, sessionStatus) || other.sessionStatus == sessionStatus)&&const DeepCollectionEquality().equals(other.pendingQuestions, _pendingQuestions)&&const DeepCollectionEquality().equals(other.pendingPermissions, _pendingPermissions)&&(identical(other.sessionTitle, sessionTitle) || other.sessionTitle == sessionTitle)&&(identical(other.session, session) || other.session == session)&&(identical(other.isUpdatingAutoContinuation, isUpdatingAutoContinuation) || other.isUpdatingAutoContinuation == isUpdatingAutoContinuation)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.account, account) || other.account == account)&&(identical(other.supportsPromptAttachments, supportsPromptAttachments) || other.supportsPromptAttachments == supportsPromptAttachments)&&(identical(other.supportsFileUploads, supportsFileUploads) || other.supportsFileUploads == supportsFileUploads)&&(identical(other.offersSessionMcp, offersSessionMcp) || other.offersSessionMcp == offersSessionMcp)&&(identical(other.namesCommandInvocations, namesCommandInvocations) || other.namesCommandInvocations == namesCommandInvocations)&&(identical(other.sideQuestions, sideQuestions) || other.sideQuestions == sideQuestions)&&(identical(other.supportsRewind, supportsRewind) || other.supportsRewind == supportsRewind)&&(identical(other.composerMode, composerMode) || other.composerMode == composerMode)&&(identical(other.assistantAgentModel, assistantAgentModel) || other.assistantAgentModel == assistantAgentModel)&&const DeepCollectionEquality().equals(other.children, _children)&&const DeepCollectionEquality().equals(other.childStatuses, _childStatuses)&&(identical(other.isRootSession, isRootSession) || other.isRootSession == isRootSession)&&(identical(other.isArchived, isArchived) || other.isArchived == isArchived)&&(identical(other.archivedSideChatCount, archivedSideChatCount) || other.archivedSideChatCount == archivedSideChatCount)&&(identical(other.cannotContinueMessage, cannotContinueMessage) || other.cannotContinueMessage == cannotContinueMessage)&&const DeepCollectionEquality().equals(other.queuedMessages, _queuedMessages)&&(identical(other.localSend, localSend) || other.localSend == localSend)&&const DeepCollectionEquality().equals(other.bridgeQueuedPrompts, _bridgeQueuedPrompts)&&const DeepCollectionEquality().equals(other.lockedPromptIds, _lockedPromptIds)&&const DeepCollectionEquality().equals(other.removingBridgePromptIds, _removingBridgePromptIds)&&const DeepCollectionEquality().equals(other.bridgePromptAttachments, _bridgePromptAttachments)&&const DeepCollectionEquality().equals(other.awaitingBridgeSubmissions, _awaitingBridgeSubmissions)&&const DeepCollectionEquality().equals(other.launchFollowUps, _launchFollowUps)&&const DeepCollectionEquality().equals(other.availableAgents, _availableAgents)&&const DeepCollectionEquality().equals(other.availableProviders, _availableProviders)&&const DeepCollectionEquality().equals(other.availableCommands, _availableCommands)&&(identical(other.selectedAgent, selectedAgent) || other.selectedAgent == selectedAgent)&&(identical(other.selectedAgentModel, selectedAgentModel) || other.selectedAgentModel == selectedAgentModel)&&(identical(other.promptDefaults, promptDefaults) || other.promptDefaults == promptDefaults)&&(identical(other.fastMode, fastMode) || other.fastMode == fastMode)&&(identical(other.stagedCommand, stagedCommand) || other.stagedCommand == stagedCommand)&&(identical(other.composerRestorations, composerRestorations) || other.composerRestorations == composerRestorations)&&(identical(other.composerLeftOutCount, composerLeftOutCount) || other.composerLeftOutCount == composerLeftOutCount)&&(identical(other.isRefreshing, isRefreshing) || other.isRefreshing == isRefreshing)&&(identical(other.bridgeYolo, bridgeYolo) || other.bridgeYolo == bridgeYolo)&&(identical(other.mainAgentRunning, mainAgentRunning) || other.mainAgentRunning == mainAgentRunning)&&const DeepCollectionEquality().equals(other.backgroundCommands, _backgroundCommands)&&const DeepCollectionEquality().equals(other.stoppingBackgroundCommandIds, _stoppingBackgroundCommandIds)&&(identical(other.isUpdatingApproval, isUpdatingApproval) || other.isUpdatingApproval == isUpdatingApproval)&&(identical(other.editsAutoAccepted, editsAutoAccepted) || other.editsAutoAccepted == editsAutoAccepted)&&(identical(other.launchHandoff, launchHandoff) || other.launchHandoff == launchHandoff)&&(identical(other.promptTurnShapes, promptTurnShapes) || other.promptTurnShapes == promptTurnShapes)&&(identical(other.interruptedTurn, interruptedTurn) || other.interruptedTurn == interruptedTurn)&&(identical(other.failedTurn, failedTurn) || other.failedTurn == failedTurn)&&const DeepCollectionEquality().equals(other.accountChoices, _accountChoices)&&(identical(other.computerAccountEmail, computerAccountEmail) || other.computerAccountEmail == computerAccountEmail)&&(identical(other.sesoriChatMatch, sesoriChatMatch) || other.sesoriChatMatch == sesoriChatMatch));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,interaction,const DeepCollectionEquality().hash(_messages),olderMessagesCursor,userMessagesBeforeOldest,promptBeforeOldest,isLoadingOlderMessages,const DeepCollectionEquality().hash(_promptIndex),isLoadingPromptIndex,const DeepCollectionEquality().hash(_toolOutputs),const DeepCollectionEquality().hash(_streamingText),sessionStatus,const DeepCollectionEquality().hash(_pendingQuestions),const DeepCollectionEquality().hash(_pendingPermissions),sessionTitle,session,isUpdatingAutoContinuation,pluginId,account,supportsPromptAttachments,supportsFileUploads,offersSessionMcp,namesCommandInvocations,sideQuestions,supportsRewind,composerMode,assistantAgentModel,const DeepCollectionEquality().hash(_children),const DeepCollectionEquality().hash(_childStatuses),isRootSession,isArchived,archivedSideChatCount,cannotContinueMessage,const DeepCollectionEquality().hash(_queuedMessages),localSend,const DeepCollectionEquality().hash(_bridgeQueuedPrompts),const DeepCollectionEquality().hash(_lockedPromptIds),const DeepCollectionEquality().hash(_removingBridgePromptIds),const DeepCollectionEquality().hash(_bridgePromptAttachments),const DeepCollectionEquality().hash(_awaitingBridgeSubmissions),const DeepCollectionEquality().hash(_launchFollowUps),const DeepCollectionEquality().hash(_availableAgents),const DeepCollectionEquality().hash(_availableProviders),const DeepCollectionEquality().hash(_availableCommands),selectedAgent,selectedAgentModel,promptDefaults,fastMode,stagedCommand,composerRestorations,composerLeftOutCount,isRefreshing,bridgeYolo,mainAgentRunning,const DeepCollectionEquality().hash(_backgroundCommands),const DeepCollectionEquality().hash(_stoppingBackgroundCommandIds),isUpdatingApproval,editsAutoAccepted,launchHandoff,promptTurnShapes,interruptedTurn,failedTurn,const DeepCollectionEquality().hash(_accountChoices),computerAccountEmail,sesoriChatMatch]);
}

@override
String toString() {
    return 'SessionDetailState.loaded(interaction: $interaction, messages: $messages, olderMessagesCursor: $olderMessagesCursor, userMessagesBeforeOldest: $userMessagesBeforeOldest, promptBeforeOldest: $promptBeforeOldest, isLoadingOlderMessages: $isLoadingOlderMessages, promptIndex: $promptIndex, isLoadingPromptIndex: $isLoadingPromptIndex, toolOutputs: $toolOutputs, streamingText: $streamingText, sessionStatus: $sessionStatus, pendingQuestions: $pendingQuestions, pendingPermissions: $pendingPermissions, sessionTitle: $sessionTitle, session: $session, isUpdatingAutoContinuation: $isUpdatingAutoContinuation, pluginId: $pluginId, account: $account, supportsPromptAttachments: $supportsPromptAttachments, supportsFileUploads: $supportsFileUploads, offersSessionMcp: $offersSessionMcp, namesCommandInvocations: $namesCommandInvocations, sideQuestions: $sideQuestions, supportsRewind: $supportsRewind, composerMode: $composerMode, assistantAgentModel: $assistantAgentModel, children: $children, childStatuses: $childStatuses, isRootSession: $isRootSession, isArchived: $isArchived, archivedSideChatCount: $archivedSideChatCount, cannotContinueMessage: $cannotContinueMessage, queuedMessages: $queuedMessages, localSend: $localSend, bridgeQueuedPrompts: $bridgeQueuedPrompts, lockedPromptIds: $lockedPromptIds, removingBridgePromptIds: $removingBridgePromptIds, bridgePromptAttachments: $bridgePromptAttachments, awaitingBridgeSubmissions: $awaitingBridgeSubmissions, launchFollowUps: $launchFollowUps, availableAgents: $availableAgents, availableProviders: $availableProviders, availableCommands: $availableCommands, selectedAgent: $selectedAgent, selectedAgentModel: $selectedAgentModel, promptDefaults: $promptDefaults, fastMode: $fastMode, stagedCommand: $stagedCommand, composerRestorations: $composerRestorations, composerLeftOutCount: $composerLeftOutCount, isRefreshing: $isRefreshing, bridgeYolo: $bridgeYolo, mainAgentRunning: $mainAgentRunning, backgroundCommands: $backgroundCommands, stoppingBackgroundCommandIds: $stoppingBackgroundCommandIds, isUpdatingApproval: $isUpdatingApproval, editsAutoAccepted: $editsAutoAccepted, launchHandoff: $launchHandoff, promptTurnShapes: $promptTurnShapes, interruptedTurn: $interruptedTurn, failedTurn: $failedTurn, accountChoices: $accountChoices, computerAccountEmail: $computerAccountEmail, sesoriChatMatch: $sesoriChatMatch)';
}


}

/// @nodoc
abstract mixin class $SessionDetailLoadedCopyWith<$Res> implements $SessionDetailStateCopyWith<$Res> {
  factory $SessionDetailLoadedCopyWith(SessionDetailLoaded value, $Res Function(SessionDetailLoaded) _then) = _$SessionDetailLoadedCopyWithImpl;
@override @useResult
$Res call({
 SessionInteractionState interaction, List<MessageWithParts> messages, int? olderMessagesCursor, int? userMessagesBeforeOldest, SessionPromptBefore? promptBeforeOldest, bool isLoadingOlderMessages, List<SessionPromptIndexEntry>? promptIndex, bool isLoadingPromptIndex, Map<ToolOutputKey, ToolOutputFetch> toolOutputs, Map<String, String> streamingText, SessionStatus? sessionStatus, List<SesoriQuestionAsked> pendingQuestions, List<SesoriPermissionAsked> pendingPermissions, String? sessionTitle, Session session, bool isUpdatingAutoContinuation, String? pluginId, HarnessAccountSummary? account, bool? supportsPromptAttachments, bool? supportsFileUploads, bool offersSessionMcp, bool namesCommandInvocations, SideQuestionAvailability sideQuestions, bool supportsRewind, SessionComposerMode composerMode, AgentModel? assistantAgentModel, List<Session> children, Map<String, SessionStatus> childStatuses, bool? isRootSession, bool isArchived, int archivedSideChatCount, String? cannotContinueMessage, List<QueuedSessionSubmission> queuedMessages, LocalSendPhase localSend, List<QueuedSessionPrompt> bridgeQueuedPrompts, Set<String> lockedPromptIds, Set<String> removingBridgePromptIds, Map<String, List<ComposerAttachment>> bridgePromptAttachments, List<AwaitingBridgeSubmission> awaitingBridgeSubmissions, List<LaunchFollowUp> launchFollowUps, List<AgentInfo> availableAgents, List<ProviderInfo> availableProviders, List<CommandInfo> availableCommands, String selectedAgent, AgentModel? selectedAgentModel, SessionPromptDefaults? promptDefaults, bool fastMode, CommandInfo? stagedCommand, int composerRestorations, int composerLeftOutCount, bool isRefreshing, YoloSettingsResponse bridgeYolo, bool mainAgentRunning, List<ActiveSessionBackgroundCommand> backgroundCommands, Set<String> stoppingBackgroundCommandIds, bool isUpdatingApproval, bool editsAutoAccepted, SessionLaunchHandoff? launchHandoff, PromptTurnShapes promptTurnShapes, InterruptedTurnView interruptedTurn, FailedTurnView failedTurn, List<HarnessAccountSummary> accountChoices, String? computerAccountEmail, SesoriChatMatch sesoriChatMatch
});


$SessionStatusCopyWith<$Res>? get sessionStatus;$SessionCopyWith<$Res> get session;$HarnessAccountSummaryCopyWith<$Res>? get account;$SessionComposerModeCopyWith<$Res> get composerMode;$AgentModelCopyWith<$Res>? get assistantAgentModel;$AgentModelCopyWith<$Res>? get selectedAgentModel;$SessionPromptDefaultsCopyWith<$Res>? get promptDefaults;$CommandInfoCopyWith<$Res>? get stagedCommand;$YoloSettingsResponseCopyWith<$Res> get bridgeYolo;$SessionLaunchHandoffCopyWith<$Res>? get launchHandoff;@override $PromptTurnShapesCopyWith<$Res> get promptTurnShapes;$InterruptedTurnViewCopyWith<$Res> get interruptedTurn;$FailedTurnViewCopyWith<$Res> get failedTurn;

}
/// @nodoc
class _$SessionDetailLoadedCopyWithImpl<$Res>
    implements $SessionDetailLoadedCopyWith<$Res> {
  _$SessionDetailLoadedCopyWithImpl(this._self, this._then);

  final SessionDetailLoaded _self;
  final $Res Function(SessionDetailLoaded) _then;

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? interaction = null,Object? messages = null,Object? olderMessagesCursor = freezed,Object? userMessagesBeforeOldest = freezed,Object? promptBeforeOldest = freezed,Object? isLoadingOlderMessages = null,Object? promptIndex = freezed,Object? isLoadingPromptIndex = null,Object? toolOutputs = null,Object? streamingText = null,Object? sessionStatus = freezed,Object? pendingQuestions = null,Object? pendingPermissions = null,Object? sessionTitle = freezed,Object? session = null,Object? isUpdatingAutoContinuation = null,Object? pluginId = freezed,Object? account = freezed,Object? supportsPromptAttachments = freezed,Object? supportsFileUploads = freezed,Object? offersSessionMcp = null,Object? namesCommandInvocations = null,Object? sideQuestions = null,Object? supportsRewind = null,Object? composerMode = null,Object? assistantAgentModel = freezed,Object? children = null,Object? childStatuses = null,Object? isRootSession = freezed,Object? isArchived = null,Object? archivedSideChatCount = null,Object? cannotContinueMessage = freezed,Object? queuedMessages = null,Object? localSend = null,Object? bridgeQueuedPrompts = null,Object? lockedPromptIds = null,Object? removingBridgePromptIds = null,Object? bridgePromptAttachments = null,Object? awaitingBridgeSubmissions = null,Object? launchFollowUps = null,Object? availableAgents = null,Object? availableProviders = null,Object? availableCommands = null,Object? selectedAgent = null,Object? selectedAgentModel = freezed,Object? promptDefaults = freezed,Object? fastMode = null,Object? stagedCommand = freezed,Object? composerRestorations = null,Object? composerLeftOutCount = null,Object? isRefreshing = null,Object? bridgeYolo = null,Object? mainAgentRunning = null,Object? backgroundCommands = null,Object? stoppingBackgroundCommandIds = null,Object? isUpdatingApproval = null,Object? editsAutoAccepted = null,Object? launchHandoff = freezed,Object? promptTurnShapes = null,Object? interruptedTurn = null,Object? failedTurn = null,Object? accountChoices = null,Object? computerAccountEmail = freezed,Object? sesoriChatMatch = null,}) {
  return _then(SessionDetailLoaded(
interaction: null == interaction ? _self.interaction : interaction // ignore: cast_nullable_to_non_nullable
as SessionInteractionState,messages: null == messages ? _self._messages : messages // ignore: cast_nullable_to_non_nullable
as List<MessageWithParts>,olderMessagesCursor: freezed == olderMessagesCursor ? _self.olderMessagesCursor : olderMessagesCursor // ignore: cast_nullable_to_non_nullable
as int?,userMessagesBeforeOldest: freezed == userMessagesBeforeOldest ? _self.userMessagesBeforeOldest : userMessagesBeforeOldest // ignore: cast_nullable_to_non_nullable
as int?,promptBeforeOldest: freezed == promptBeforeOldest ? _self.promptBeforeOldest : promptBeforeOldest // ignore: cast_nullable_to_non_nullable
as SessionPromptBefore?,isLoadingOlderMessages: null == isLoadingOlderMessages ? _self.isLoadingOlderMessages : isLoadingOlderMessages // ignore: cast_nullable_to_non_nullable
as bool,promptIndex: freezed == promptIndex ? _self._promptIndex : promptIndex // ignore: cast_nullable_to_non_nullable
as List<SessionPromptIndexEntry>?,isLoadingPromptIndex: null == isLoadingPromptIndex ? _self.isLoadingPromptIndex : isLoadingPromptIndex // ignore: cast_nullable_to_non_nullable
as bool,toolOutputs: null == toolOutputs ? _self._toolOutputs : toolOutputs // ignore: cast_nullable_to_non_nullable
as Map<ToolOutputKey, ToolOutputFetch>,streamingText: null == streamingText ? _self._streamingText : streamingText // ignore: cast_nullable_to_non_nullable
as Map<String, String>,sessionStatus: freezed == sessionStatus ? _self.sessionStatus : sessionStatus // ignore: cast_nullable_to_non_nullable
as SessionStatus?,pendingQuestions: null == pendingQuestions ? _self._pendingQuestions : pendingQuestions // ignore: cast_nullable_to_non_nullable
as List<SesoriQuestionAsked>,pendingPermissions: null == pendingPermissions ? _self._pendingPermissions : pendingPermissions // ignore: cast_nullable_to_non_nullable
as List<SesoriPermissionAsked>,sessionTitle: freezed == sessionTitle ? _self.sessionTitle : sessionTitle // ignore: cast_nullable_to_non_nullable
as String?,session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as Session,isUpdatingAutoContinuation: null == isUpdatingAutoContinuation ? _self.isUpdatingAutoContinuation : isUpdatingAutoContinuation // ignore: cast_nullable_to_non_nullable
as bool,pluginId: freezed == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String?,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as HarnessAccountSummary?,supportsPromptAttachments: freezed == supportsPromptAttachments ? _self.supportsPromptAttachments : supportsPromptAttachments // ignore: cast_nullable_to_non_nullable
as bool?,supportsFileUploads: freezed == supportsFileUploads ? _self.supportsFileUploads : supportsFileUploads // ignore: cast_nullable_to_non_nullable
as bool?,offersSessionMcp: null == offersSessionMcp ? _self.offersSessionMcp : offersSessionMcp // ignore: cast_nullable_to_non_nullable
as bool,namesCommandInvocations: null == namesCommandInvocations ? _self.namesCommandInvocations : namesCommandInvocations // ignore: cast_nullable_to_non_nullable
as bool,sideQuestions: null == sideQuestions ? _self.sideQuestions : sideQuestions // ignore: cast_nullable_to_non_nullable
as SideQuestionAvailability,supportsRewind: null == supportsRewind ? _self.supportsRewind : supportsRewind // ignore: cast_nullable_to_non_nullable
as bool,composerMode: null == composerMode ? _self.composerMode : composerMode // ignore: cast_nullable_to_non_nullable
as SessionComposerMode,assistantAgentModel: freezed == assistantAgentModel ? _self.assistantAgentModel : assistantAgentModel // ignore: cast_nullable_to_non_nullable
as AgentModel?,children: null == children ? _self._children : children // ignore: cast_nullable_to_non_nullable
as List<Session>,childStatuses: null == childStatuses ? _self._childStatuses : childStatuses // ignore: cast_nullable_to_non_nullable
as Map<String, SessionStatus>,isRootSession: freezed == isRootSession ? _self.isRootSession : isRootSession // ignore: cast_nullable_to_non_nullable
as bool?,isArchived: null == isArchived ? _self.isArchived : isArchived // ignore: cast_nullable_to_non_nullable
as bool,archivedSideChatCount: null == archivedSideChatCount ? _self.archivedSideChatCount : archivedSideChatCount // ignore: cast_nullable_to_non_nullable
as int,cannotContinueMessage: freezed == cannotContinueMessage ? _self.cannotContinueMessage : cannotContinueMessage // ignore: cast_nullable_to_non_nullable
as String?,queuedMessages: null == queuedMessages ? _self._queuedMessages : queuedMessages // ignore: cast_nullable_to_non_nullable
as List<QueuedSessionSubmission>,localSend: null == localSend ? _self.localSend : localSend // ignore: cast_nullable_to_non_nullable
as LocalSendPhase,bridgeQueuedPrompts: null == bridgeQueuedPrompts ? _self._bridgeQueuedPrompts : bridgeQueuedPrompts // ignore: cast_nullable_to_non_nullable
as List<QueuedSessionPrompt>,lockedPromptIds: null == lockedPromptIds ? _self._lockedPromptIds : lockedPromptIds // ignore: cast_nullable_to_non_nullable
as Set<String>,removingBridgePromptIds: null == removingBridgePromptIds ? _self._removingBridgePromptIds : removingBridgePromptIds // ignore: cast_nullable_to_non_nullable
as Set<String>,bridgePromptAttachments: null == bridgePromptAttachments ? _self._bridgePromptAttachments : bridgePromptAttachments // ignore: cast_nullable_to_non_nullable
as Map<String, List<ComposerAttachment>>,awaitingBridgeSubmissions: null == awaitingBridgeSubmissions ? _self._awaitingBridgeSubmissions : awaitingBridgeSubmissions // ignore: cast_nullable_to_non_nullable
as List<AwaitingBridgeSubmission>,launchFollowUps: null == launchFollowUps ? _self._launchFollowUps : launchFollowUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,availableAgents: null == availableAgents ? _self._availableAgents : availableAgents // ignore: cast_nullable_to_non_nullable
as List<AgentInfo>,availableProviders: null == availableProviders ? _self._availableProviders : availableProviders // ignore: cast_nullable_to_non_nullable
as List<ProviderInfo>,availableCommands: null == availableCommands ? _self._availableCommands : availableCommands // ignore: cast_nullable_to_non_nullable
as List<CommandInfo>,selectedAgent: null == selectedAgent ? _self.selectedAgent : selectedAgent // ignore: cast_nullable_to_non_nullable
as String,selectedAgentModel: freezed == selectedAgentModel ? _self.selectedAgentModel : selectedAgentModel // ignore: cast_nullable_to_non_nullable
as AgentModel?,promptDefaults: freezed == promptDefaults ? _self.promptDefaults : promptDefaults // ignore: cast_nullable_to_non_nullable
as SessionPromptDefaults?,fastMode: null == fastMode ? _self.fastMode : fastMode // ignore: cast_nullable_to_non_nullable
as bool,stagedCommand: freezed == stagedCommand ? _self.stagedCommand : stagedCommand // ignore: cast_nullable_to_non_nullable
as CommandInfo?,composerRestorations: null == composerRestorations ? _self.composerRestorations : composerRestorations // ignore: cast_nullable_to_non_nullable
as int,composerLeftOutCount: null == composerLeftOutCount ? _self.composerLeftOutCount : composerLeftOutCount // ignore: cast_nullable_to_non_nullable
as int,isRefreshing: null == isRefreshing ? _self.isRefreshing : isRefreshing // ignore: cast_nullable_to_non_nullable
as bool,bridgeYolo: null == bridgeYolo ? _self.bridgeYolo : bridgeYolo // ignore: cast_nullable_to_non_nullable
as YoloSettingsResponse,mainAgentRunning: null == mainAgentRunning ? _self.mainAgentRunning : mainAgentRunning // ignore: cast_nullable_to_non_nullable
as bool,backgroundCommands: null == backgroundCommands ? _self._backgroundCommands : backgroundCommands // ignore: cast_nullable_to_non_nullable
as List<ActiveSessionBackgroundCommand>,stoppingBackgroundCommandIds: null == stoppingBackgroundCommandIds ? _self._stoppingBackgroundCommandIds : stoppingBackgroundCommandIds // ignore: cast_nullable_to_non_nullable
as Set<String>,isUpdatingApproval: null == isUpdatingApproval ? _self.isUpdatingApproval : isUpdatingApproval // ignore: cast_nullable_to_non_nullable
as bool,editsAutoAccepted: null == editsAutoAccepted ? _self.editsAutoAccepted : editsAutoAccepted // ignore: cast_nullable_to_non_nullable
as bool,launchHandoff: freezed == launchHandoff ? _self.launchHandoff : launchHandoff // ignore: cast_nullable_to_non_nullable
as SessionLaunchHandoff?,promptTurnShapes: null == promptTurnShapes ? _self.promptTurnShapes : promptTurnShapes // ignore: cast_nullable_to_non_nullable
as PromptTurnShapes,interruptedTurn: null == interruptedTurn ? _self.interruptedTurn : interruptedTurn // ignore: cast_nullable_to_non_nullable
as InterruptedTurnView,failedTurn: null == failedTurn ? _self.failedTurn : failedTurn // ignore: cast_nullable_to_non_nullable
as FailedTurnView,accountChoices: null == accountChoices ? _self._accountChoices : accountChoices // ignore: cast_nullable_to_non_nullable
as List<HarnessAccountSummary>,computerAccountEmail: freezed == computerAccountEmail ? _self.computerAccountEmail : computerAccountEmail // ignore: cast_nullable_to_non_nullable
as String?,sesoriChatMatch: null == sesoriChatMatch ? _self.sesoriChatMatch : sesoriChatMatch // ignore: cast_nullable_to_non_nullable
as SesoriChatMatch,
  ));
}

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionStatusCopyWith<$Res>? get sessionStatus {
    if (_self.sessionStatus == null) {
    return null;
  }

  return $SessionStatusCopyWith<$Res>(_self.sessionStatus!, (value) {
    return _then(_self.copyWith(sessionStatus: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionCopyWith<$Res> get session {
  
  return $SessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HarnessAccountSummaryCopyWith<$Res>? get account {
    if (_self.account == null) {
    return null;
  }

  return $HarnessAccountSummaryCopyWith<$Res>(_self.account!, (value) {
    return _then(_self.copyWith(account: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionComposerModeCopyWith<$Res> get composerMode {
  
  return $SessionComposerModeCopyWith<$Res>(_self.composerMode, (value) {
    return _then(_self.copyWith(composerMode: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get assistantAgentModel {
    if (_self.assistantAgentModel == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.assistantAgentModel!, (value) {
    return _then(_self.copyWith(assistantAgentModel: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get selectedAgentModel {
    if (_self.selectedAgentModel == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.selectedAgentModel!, (value) {
    return _then(_self.copyWith(selectedAgentModel: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionPromptDefaultsCopyWith<$Res>? get promptDefaults {
    if (_self.promptDefaults == null) {
    return null;
  }

  return $SessionPromptDefaultsCopyWith<$Res>(_self.promptDefaults!, (value) {
    return _then(_self.copyWith(promptDefaults: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CommandInfoCopyWith<$Res>? get stagedCommand {
    if (_self.stagedCommand == null) {
    return null;
  }

  return $CommandInfoCopyWith<$Res>(_self.stagedCommand!, (value) {
    return _then(_self.copyWith(stagedCommand: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$YoloSettingsResponseCopyWith<$Res> get bridgeYolo {
  
  return $YoloSettingsResponseCopyWith<$Res>(_self.bridgeYolo, (value) {
    return _then(_self.copyWith(bridgeYolo: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionLaunchHandoffCopyWith<$Res>? get launchHandoff {
    if (_self.launchHandoff == null) {
    return null;
  }

  return $SessionLaunchHandoffCopyWith<$Res>(_self.launchHandoff!, (value) {
    return _then(_self.copyWith(launchHandoff: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PromptTurnShapesCopyWith<$Res> get promptTurnShapes {
  
  return $PromptTurnShapesCopyWith<$Res>(_self.promptTurnShapes, (value) {
    return _then(_self.copyWith(promptTurnShapes: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InterruptedTurnViewCopyWith<$Res> get interruptedTurn {
  
  return $InterruptedTurnViewCopyWith<$Res>(_self.interruptedTurn, (value) {
    return _then(_self.copyWith(interruptedTurn: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FailedTurnViewCopyWith<$Res> get failedTurn {
  
  return $FailedTurnViewCopyWith<$Res>(_self.failedTurn, (value) {
    return _then(_self.copyWith(failedTurn: value));
  });
}
}

/// @nodoc


class SessionDetailHarnessUnavailable implements SessionDetailState {
  const SessionDetailHarnessUnavailable({required this.session, required this.interaction, this.isUpdatingAutoContinuation = false,  List<AwaitingBridgeSubmission> awaitingBridgeSubmissions = const [],  List<LaunchFollowUp> launchFollowUps = const [],  List<QueuedSessionSubmission> queuedMessages = const [],  Set<String> lockedPromptIds = const {}, this.promptTurnShapes = const PromptTurnShapes()}): _awaitingBridgeSubmissions = awaitingBridgeSubmissions,_launchFollowUps = launchFollowUps,_queuedMessages = queuedMessages,_lockedPromptIds = lockedPromptIds;
  

 final  Session session;
 final  SessionInteractionState interaction;
@JsonKey() final  bool isUpdatingAutoContinuation;
/// What this screen still owes, as in [SessionDetailFailed], so a session
/// just created keeps its unsent messages and their actions in view.
 final  List<AwaitingBridgeSubmission> _awaitingBridgeSubmissions;
/// What this screen still owes, as in [SessionDetailFailed], so a session
/// just created keeps its unsent messages and their actions in view.
@override@JsonKey() List<AwaitingBridgeSubmission> get awaitingBridgeSubmissions {
  if (_awaitingBridgeSubmissions is EqualUnmodifiableListView) return _awaitingBridgeSubmissions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_awaitingBridgeSubmissions);
}

 final  List<LaunchFollowUp> _launchFollowUps;
@override@JsonKey() List<LaunchFollowUp> get launchFollowUps {
  if (_launchFollowUps is EqualUnmodifiableListView) return _launchFollowUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_launchFollowUps);
}

 final  List<QueuedSessionSubmission> _queuedMessages;
@override@JsonKey() List<QueuedSessionSubmission> get queuedMessages {
  if (_queuedMessages is EqualUnmodifiableListView) return _queuedMessages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_queuedMessages);
}

/// Those of [queuedMessages] the computer may hold, which offer no action;
/// see `PromptSendQueue.lockedPromptIds`.
 final  Set<String> _lockedPromptIds;
/// Those of [queuedMessages] the computer may hold, which offer no action;
/// see `PromptSendQueue.lockedPromptIds`.
@override@JsonKey() Set<String> get lockedPromptIds {
  if (_lockedPromptIds is EqualUnmodifiableSetView) return _lockedPromptIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_lockedPromptIds);
}

/// Whether each user turn this state renders is a card or a bubble, as
/// the cubit resolved it.
@override@JsonKey() final  PromptTurnShapes promptTurnShapes;

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionDetailHarnessUnavailableCopyWith<SessionDetailHarnessUnavailable> get copyWith => _$SessionDetailHarnessUnavailableCopyWithImpl<SessionDetailHarnessUnavailable>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionDetailHarnessUnavailable&&(identical(other.session, session) || other.session == session)&&(identical(other.interaction, interaction) || other.interaction == interaction)&&(identical(other.isUpdatingAutoContinuation, isUpdatingAutoContinuation) || other.isUpdatingAutoContinuation == isUpdatingAutoContinuation)&&const DeepCollectionEquality().equals(other.awaitingBridgeSubmissions, _awaitingBridgeSubmissions)&&const DeepCollectionEquality().equals(other.launchFollowUps, _launchFollowUps)&&const DeepCollectionEquality().equals(other.queuedMessages, _queuedMessages)&&const DeepCollectionEquality().equals(other.lockedPromptIds, _lockedPromptIds)&&(identical(other.promptTurnShapes, promptTurnShapes) || other.promptTurnShapes == promptTurnShapes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,session,interaction,isUpdatingAutoContinuation,const DeepCollectionEquality().hash(_awaitingBridgeSubmissions),const DeepCollectionEquality().hash(_launchFollowUps),const DeepCollectionEquality().hash(_queuedMessages),const DeepCollectionEquality().hash(_lockedPromptIds),promptTurnShapes);
}

@override
String toString() {
    return 'SessionDetailState.harnessUnavailable(session: $session, interaction: $interaction, isUpdatingAutoContinuation: $isUpdatingAutoContinuation, awaitingBridgeSubmissions: $awaitingBridgeSubmissions, launchFollowUps: $launchFollowUps, queuedMessages: $queuedMessages, lockedPromptIds: $lockedPromptIds, promptTurnShapes: $promptTurnShapes)';
}


}

/// @nodoc
abstract mixin class $SessionDetailHarnessUnavailableCopyWith<$Res> implements $SessionDetailStateCopyWith<$Res> {
  factory $SessionDetailHarnessUnavailableCopyWith(SessionDetailHarnessUnavailable value, $Res Function(SessionDetailHarnessUnavailable) _then) = _$SessionDetailHarnessUnavailableCopyWithImpl;
@override @useResult
$Res call({
 Session session, SessionInteractionState interaction, bool isUpdatingAutoContinuation, List<AwaitingBridgeSubmission> awaitingBridgeSubmissions, List<LaunchFollowUp> launchFollowUps, List<QueuedSessionSubmission> queuedMessages, Set<String> lockedPromptIds, PromptTurnShapes promptTurnShapes
});


$SessionCopyWith<$Res> get session;@override $PromptTurnShapesCopyWith<$Res> get promptTurnShapes;

}
/// @nodoc
class _$SessionDetailHarnessUnavailableCopyWithImpl<$Res>
    implements $SessionDetailHarnessUnavailableCopyWith<$Res> {
  _$SessionDetailHarnessUnavailableCopyWithImpl(this._self, this._then);

  final SessionDetailHarnessUnavailable _self;
  final $Res Function(SessionDetailHarnessUnavailable) _then;

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? session = null,Object? interaction = null,Object? isUpdatingAutoContinuation = null,Object? awaitingBridgeSubmissions = null,Object? launchFollowUps = null,Object? queuedMessages = null,Object? lockedPromptIds = null,Object? promptTurnShapes = null,}) {
  return _then(SessionDetailHarnessUnavailable(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as Session,interaction: null == interaction ? _self.interaction : interaction // ignore: cast_nullable_to_non_nullable
as SessionInteractionState,isUpdatingAutoContinuation: null == isUpdatingAutoContinuation ? _self.isUpdatingAutoContinuation : isUpdatingAutoContinuation // ignore: cast_nullable_to_non_nullable
as bool,awaitingBridgeSubmissions: null == awaitingBridgeSubmissions ? _self._awaitingBridgeSubmissions : awaitingBridgeSubmissions // ignore: cast_nullable_to_non_nullable
as List<AwaitingBridgeSubmission>,launchFollowUps: null == launchFollowUps ? _self._launchFollowUps : launchFollowUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,queuedMessages: null == queuedMessages ? _self._queuedMessages : queuedMessages // ignore: cast_nullable_to_non_nullable
as List<QueuedSessionSubmission>,lockedPromptIds: null == lockedPromptIds ? _self._lockedPromptIds : lockedPromptIds // ignore: cast_nullable_to_non_nullable
as Set<String>,promptTurnShapes: null == promptTurnShapes ? _self.promptTurnShapes : promptTurnShapes // ignore: cast_nullable_to_non_nullable
as PromptTurnShapes,
  ));
}

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionCopyWith<$Res> get session {
  
  return $SessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PromptTurnShapesCopyWith<$Res> get promptTurnShapes {
  
  return $PromptTurnShapesCopyWith<$Res>(_self.promptTurnShapes, (value) {
    return _then(_self.copyWith(promptTurnShapes: value));
  });
}
}

/// @nodoc


class SessionDetailFailed implements SessionDetailState {
  const SessionDetailFailed({required this.reason,  List<AwaitingBridgeSubmission> awaitingBridgeSubmissions = const [],  List<LaunchFollowUp> launchFollowUps = const [],  List<QueuedSessionSubmission> queuedMessages = const [],  Set<String> lockedPromptIds = const {}, this.promptTurnShapes = const PromptTurnShapes()}): _awaitingBridgeSubmissions = awaitingBridgeSubmissions,_launchFollowUps = launchFollowUps,_queuedMessages = queuedMessages,_lockedPromptIds = lockedPromptIds;
  

 final  RemoteFailureReason reason;
/// Sends the bridge took that it has not listed yet, shown read-only so
/// a failed load does not hide a message that went out.
 final  List<AwaitingBridgeSubmission> _awaitingBridgeSubmissions;
/// Sends the bridge took that it has not listed yet, shown read-only so
/// a failed load does not hide a message that went out.
@override@JsonKey() List<AwaitingBridgeSubmission> get awaitingBridgeSubmissions {
  if (_awaitingBridgeSubmissions is EqualUnmodifiableListView) return _awaitingBridgeSubmissions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_awaitingBridgeSubmissions);
}

/// Messages sent before this session existed that its launch still owes,
/// so a failed load keeps their Retry and Remove actions in view.
 final  List<LaunchFollowUp> _launchFollowUps;
/// Messages sent before this session existed that its launch still owes,
/// so a failed load keeps their Retry and Remove actions in view.
@override@JsonKey() List<LaunchFollowUp> get launchFollowUps {
  if (_launchFollowUps is EqualUnmodifiableListView) return _launchFollowUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_launchFollowUps);
}

/// Prompts sent before the first load that are still waiting for it, so
/// a failed load never hides them. Retry sends them once it loads.
 final  List<QueuedSessionSubmission> _queuedMessages;
/// Prompts sent before the first load that are still waiting for it, so
/// a failed load never hides them. Retry sends them once it loads.
@override@JsonKey() List<QueuedSessionSubmission> get queuedMessages {
  if (_queuedMessages is EqualUnmodifiableListView) return _queuedMessages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_queuedMessages);
}

/// Those of [queuedMessages] the computer may hold, which offer no action;
/// see `PromptSendQueue.lockedPromptIds`.
 final  Set<String> _lockedPromptIds;
/// Those of [queuedMessages] the computer may hold, which offer no action;
/// see `PromptSendQueue.lockedPromptIds`.
@override@JsonKey() Set<String> get lockedPromptIds {
  if (_lockedPromptIds is EqualUnmodifiableSetView) return _lockedPromptIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_lockedPromptIds);
}

/// Whether each user turn this state renders is a card or a bubble, as
/// the cubit resolved it.
@override@JsonKey() final  PromptTurnShapes promptTurnShapes;

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionDetailFailedCopyWith<SessionDetailFailed> get copyWith => _$SessionDetailFailedCopyWithImpl<SessionDetailFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionDetailFailed&&(identical(other.reason, reason) || other.reason == reason)&&const DeepCollectionEquality().equals(other.awaitingBridgeSubmissions, _awaitingBridgeSubmissions)&&const DeepCollectionEquality().equals(other.launchFollowUps, _launchFollowUps)&&const DeepCollectionEquality().equals(other.queuedMessages, _queuedMessages)&&const DeepCollectionEquality().equals(other.lockedPromptIds, _lockedPromptIds)&&(identical(other.promptTurnShapes, promptTurnShapes) || other.promptTurnShapes == promptTurnShapes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,reason,const DeepCollectionEquality().hash(_awaitingBridgeSubmissions),const DeepCollectionEquality().hash(_launchFollowUps),const DeepCollectionEquality().hash(_queuedMessages),const DeepCollectionEquality().hash(_lockedPromptIds),promptTurnShapes);
}

@override
String toString() {
    return 'SessionDetailState.failed(reason: $reason, awaitingBridgeSubmissions: $awaitingBridgeSubmissions, launchFollowUps: $launchFollowUps, queuedMessages: $queuedMessages, lockedPromptIds: $lockedPromptIds, promptTurnShapes: $promptTurnShapes)';
}


}

/// @nodoc
abstract mixin class $SessionDetailFailedCopyWith<$Res> implements $SessionDetailStateCopyWith<$Res> {
  factory $SessionDetailFailedCopyWith(SessionDetailFailed value, $Res Function(SessionDetailFailed) _then) = _$SessionDetailFailedCopyWithImpl;
@override @useResult
$Res call({
 RemoteFailureReason reason, List<AwaitingBridgeSubmission> awaitingBridgeSubmissions, List<LaunchFollowUp> launchFollowUps, List<QueuedSessionSubmission> queuedMessages, Set<String> lockedPromptIds, PromptTurnShapes promptTurnShapes
});


@override $PromptTurnShapesCopyWith<$Res> get promptTurnShapes;

}
/// @nodoc
class _$SessionDetailFailedCopyWithImpl<$Res>
    implements $SessionDetailFailedCopyWith<$Res> {
  _$SessionDetailFailedCopyWithImpl(this._self, this._then);

  final SessionDetailFailed _self;
  final $Res Function(SessionDetailFailed) _then;

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? awaitingBridgeSubmissions = null,Object? launchFollowUps = null,Object? queuedMessages = null,Object? lockedPromptIds = null,Object? promptTurnShapes = null,}) {
  return _then(SessionDetailFailed(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as RemoteFailureReason,awaitingBridgeSubmissions: null == awaitingBridgeSubmissions ? _self._awaitingBridgeSubmissions : awaitingBridgeSubmissions // ignore: cast_nullable_to_non_nullable
as List<AwaitingBridgeSubmission>,launchFollowUps: null == launchFollowUps ? _self._launchFollowUps : launchFollowUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,queuedMessages: null == queuedMessages ? _self._queuedMessages : queuedMessages // ignore: cast_nullable_to_non_nullable
as List<QueuedSessionSubmission>,lockedPromptIds: null == lockedPromptIds ? _self._lockedPromptIds : lockedPromptIds // ignore: cast_nullable_to_non_nullable
as Set<String>,promptTurnShapes: null == promptTurnShapes ? _self.promptTurnShapes : promptTurnShapes // ignore: cast_nullable_to_non_nullable
as PromptTurnShapes,
  ));
}

/// Create a copy of SessionDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PromptTurnShapesCopyWith<$Res> get promptTurnShapes {
  
  return $PromptTurnShapesCopyWith<$Res>(_self.promptTurnShapes, (value) {
    return _then(_self.copyWith(promptTurnShapes: value));
  });
}
}

// dart format on
