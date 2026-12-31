import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

enum SupportChannel({required final String wireValue}) {
  email(wireValue: "email"),
  discord(wireValue: "discord"),
  x(wireValue: "x"),
}

enum OnboardingSurface({required final String wireValue}) {
  connectSetup(wireValue: "connect_setup"),
  bridgeOffline(wireValue: "bridge_offline"),
}

enum BridgeInstallMethod({required final String wireValue}) {
  curl(wireValue: "curl"),
  powershell(wireValue: "powershell"),
  npm(wireValue: "npm"),
  bun(wireValue: "bun"),
}

enum BridgeInstallOs({required final String wireValue}) {
  unix(wireValue: "unix"),
  windows(wireValue: "windows"),
}

enum AnalyticsScreen({required final String wireValue}) {
  login(wireValue: "login"),
  settings(wireValue: "settings"),
  settingsDefaultInput(wireValue: "settings_default_input"),
  settingsNotifications(wireValue: "settings_notifications"),
  settingsProfile(wireValue: "settings_profile"),
  sessions(wireValue: "sessions"),
  newSession(wireValue: "new_session"),
  sessionDetail(wireValue: "session_detail"),
}

enum AnalyticsInputMode({required final String wireValue}) {
  typed(wireValue: "typed"),
  voiceAssisted(wireValue: "voice_assisted"),
}

enum AnalyticsInventoryState({required final String wireValue}) {
  empty(wireValue: "empty"),
  nonEmpty(wireValue: "non_empty"),
}

enum AnalyticsActivityState({required final String wireValue}) {
  empty(wireValue: "empty"),
  nonEmpty(wireValue: "non_empty"),
}

enum AnalyticsSubmissionKind({required final String wireValue}) {
  text(wireValue: "text"),
  command(wireValue: "command"),
}

@immutable
sealed class const AnalyticsSubmission() {
  const factory text({required AnalyticsInputMode inputMode}) = AnalyticsTextSubmission;
  const factory command() = AnalyticsCommandSubmission;

  AnalyticsSubmissionKind get kind;
  AnalyticsInputMode get inputMode;
}

final class const AnalyticsTextSubmission({@override required final AnalyticsInputMode inputMode})
    extends AnalyticsSubmission {
  @override
  AnalyticsSubmissionKind get kind => AnalyticsSubmissionKind.text;
}

final class const AnalyticsCommandSubmission() extends AnalyticsSubmission {
  @override
  AnalyticsSubmissionKind get kind => AnalyticsSubmissionKind.command;

  @override
  AnalyticsInputMode get inputMode => AnalyticsInputMode.typed;
}

/// The harness that ran an accepted message, so reporting can see which
/// harnesses accounts actually use. A plugin ID no built-in harness claims
/// reports [other]; the raw ID never reaches the wire.
enum AnalyticsHarness({required final String wireValue}) {
  opencode(wireValue: "opencode"),
  codex(wireValue: "codex"),
  githubCopilot(wireValue: "github_copilot"),
  cursor(wireValue: "cursor"),
  claudeCode(wireValue: "claude_code"),
  hermesAgent(wireValue: "hermes_agent"),
  pi(wireValue: "pi"),
  ohMyPi(wireValue: "oh_my_pi"),
  deepseek(wireValue: "deepseek"),
  grokBuild(wireValue: "grok_build"),
  antigravity(wireValue: "antigravity"),
  museCode(wireValue: "muse_code"),
  other(wireValue: "other");

  static AnalyticsHarness fromPluginId({required String pluginId}) => switch (Harness.values.asNameMap()[pluginId]) {
    null => AnalyticsHarness.other,
    Harness.opencode => AnalyticsHarness.opencode,
    Harness.codex => AnalyticsHarness.codex,
    Harness.copilot => AnalyticsHarness.githubCopilot,
    Harness.cursor => AnalyticsHarness.cursor,
    Harness.claude => AnalyticsHarness.claudeCode,
    Harness.hermes => AnalyticsHarness.hermesAgent,
    Harness.pi => AnalyticsHarness.pi,
    Harness.omp => AnalyticsHarness.ohMyPi,
    Harness.deepseek => AnalyticsHarness.deepseek,
    Harness.grok => AnalyticsHarness.grokBuild,
    Harness.antigravity => AnalyticsHarness.antigravity,
    Harness.muse => AnalyticsHarness.museCode,
  };
}

enum AnalyticsWorkspaceKind({required final String wireValue}) {
  project(wireValue: "project"),
  dedicatedWorktree(wireValue: "dedicated_worktree"),
  noProject(wireValue: "no_project"),
}

enum AnalyticsSessionCreationFailureReason({required final String wireValue}) {
  notAuthenticated(wireValue: "not_authenticated"),
  serverRejected(wireValue: "server_rejected"),
  networkDown(wireValue: "network_down"),
  badResponse(wireValue: "bad_response"),
  unknown(wireValue: "unknown"),
}

enum AnalyticsPermissionDecision({required final String wireValue}) {
  once(wireValue: "once"),
  always(wireValue: "always"),
  reject(wireValue: "reject"),
}

/// Outcome of a client-triggered managed harness runtime install. Bounded on
/// purpose: the harness identity and any failure text stay off the wire.
enum AnalyticsHarnessInstallOutcome({required final String wireValue}) {
  completed(wireValue: "completed"),
  failed(wireValue: "failed"),
}

/// What opened the Prompts screen.
enum AnalyticsPromptsEntry({required final String wireValue}) {
  sessionBar(wireValue: "session_bar"),
  pinch(wireValue: "pinch"),

  /// The chat's search: the phone's menu row or the computer's button.
  search(wireValue: "search"),
}

enum AnalyticsFeedbackSource({required final String wireValue}) {
  automatic(wireValue: "automatic"),
  settings(wireValue: "settings"),
}

/// How one rating sheet ended. Both love values are a positive answer; they
/// differ in whether a store review was requested afterwards.
enum AnalyticsFeedbackAnswer({required final String wireValue}) {
  loveReviewRequested(wireValue: "love_review_requested"),
  loveNoReview(wireValue: "love_no_review"),
  couldBeBetter(wireValue: "could_be_better"),
  dismissed(wireValue: "dismissed"),
}

/// What private feedback carried: a message, typed or with a dictated
/// transcript inserted, else only ticked issues, else nothing.
enum AnalyticsFeedbackInput({required final String wireValue}) {
  typed(wireValue: "typed"),
  voiceAssisted(wireValue: "voice_assisted"),
  issuesOnly(wireValue: "issues_only"),
  empty(wireValue: "empty"),
}

/// Where a switch to another computer started.
enum ComputerSwitchSource({required final String wireValue}) {
  menu(wireValue: "menu"),
  offlineScreen(wireValue: "offline_screen"),
  settings(wireValue: "settings"),
  alert(wireValue: "alert"),
  notification(wireValue: "notification"),
  computersPage(wireValue: "computers_page"),
  commandPalette(wireValue: "command_palette"),
}

/// What the user did to a computer from the Computers page.
enum ComputerManageAction({required final String wireValue}) {
  renamed(wireValue: "renamed"),
  removed(wireValue: "removed"),
}

/// Where the CEO call invitation was shown or acted on.
enum FounderCallSurface({required final String wireValue}) {
  computerConnectedSheet(wireValue: "computer_connected_sheet"),
  settings(wireValue: "settings"),
}

/// What became of a dictation's words.
enum AnalyticsVoiceFinish({required final String wireValue}) {
  sent(wireValue: "sent"),
  edited(wireValue: "edited"),
  cutOff(wireValue: "cut_off"),
}

/// How a dictation actually ran, so a fallback reports [afterRecording].
enum AnalyticsVoiceMode({required final String wireValue}) {
  live(wireValue: "live"),
  afterRecording(wireValue: "after_recording"),

  /// The device's own engine, whether or not the words showed.
  onDevice(wireValue: "on_device"),
}

/// How many saved files an accepted prompt carried.
enum AnalyticsFileCountBucket({required final String wireValue}) {
  one(wireValue: "1"),
  twoToFour(wireValue: "2_4"),
  fivePlus(wireValue: "5_plus"),
}

/// How a prompt's saved files were added; [mixed] means more than one way.
enum AnalyticsFileSource({required final String wireValue}) {
  picker(wireValue: "picker"),
  drop(wireValue: "drop"),
  paste(wireValue: "paste"),
  mixed(wireValue: "mixed"),
}

/// How the bridge answered one edit and resend of an earlier message.
enum AnalyticsMessageEditOutcome({required final String wireValue}) {
  /// The bridge removed the message and what followed it, and sent the edit.
  succeeded(wireValue: "succeeded"),

  /// The session was running a turn.
  refusedBusy(wireValue: "refused_busy"),

  /// The harness cannot cut the conversation at the message, such as before
  /// Claude Code's latest compaction.
  branchPointUnavailable(wireValue: "branch_point_unavailable"),

  /// The bridge refused the edit otherwise: the selected options changed, the
  /// harness refused the prompt, or a reason this app doesn't know.
  refused(wireValue: "refused"),

  /// The request failed or timed out, so the edit may or may not have run.
  failed(wireValue: "failed"),
}

/// How one side question ended.
enum AnalyticsSideQuestionOutcome({required final String wireValue}) {
  /// The bridge stored an answer.
  answered(wireValue: "answered"),

  /// The model gave no usable answer, or repeated its running reply.
  noAnswer(wireValue: "no_answer"),

  /// The bridge refused before the model answered: the harness can't, the
  /// session has no turn yet, the question was too long, or a reason this app
  /// doesn't know.
  unavailable(wireValue: "unavailable"),

  /// The request failed or timed out, or the bridge sent a response this app
  /// doesn't know.
  failed(wireValue: "failed"),
}

/// When the user asked Sesori Desktop to restart into its update.
enum AnalyticsDesktopRestartTiming({required final String wireValue}) {
  now(wireValue: "now"),
  whenIdle(wireValue: "when_idle");

  static AnalyticsDesktopRestartTiming of({required DesktopRestartTiming timing}) => switch (timing) {
    DesktopRestartTiming.now => now,
    DesktopRestartTiming.whenIdle => whenIdle,
  };
}

/// How the user settled an agent's question page.
enum AnalyticsQuestionPageOutcome({required final String wireValue}) {
  answered(wireValue: "answered"),
  dismissed(wireValue: "dismissed"),
}

/// How many questions an agent's page asked.
enum AnalyticsQuestionCountBucket({required final String wireValue}) {
  none(wireValue: "0"),
  one(wireValue: "1"),
  twoToFive(wireValue: "2_5"),
  sixPlus(wireValue: "6_plus");

  static AnalyticsQuestionCountBucket of({required int count}) => switch (count) {
    <= 0 => none,
    1 => one,
    <= 5 => twoToFive,
    _ => sixPlus,
  };

  /// The bucket of how many questions [page] asks across its sections.
  static AnalyticsQuestionCountBucket ofPage({required PendingPage page}) =>
      of(count: page.sections.fold(0, (count, section) => count + section.questions.length));
}

/// Where the user settled a question page in Sesori's inbox.
enum AnalyticsInboxPageSurface({required final String wireValue}) {
  /// The full page.
  page(wireValue: "page"),
}

/// How the user closed a To-do in Sesori's inbox.
enum AnalyticsInboxTodoOutcome({required final String wireValue}) {
  /// The user marked it done.
  done(wireValue: "done"),

  /// The user rejected it; the bridge's wire calls this "can't do".
  dismissed(wireValue: "dismissed"),
}

/// A first step through Sesori, each reported once per installation, so a
/// funnel can order them. [firstReplyReceived] is activation; see
/// [ProductAnalyticsEvent.isActivation].
enum SesoriFunnelMilestone({required final String wireName}) {
  /// The bridge accepted the user's first message in Sesori's chat.
  firstMessageSent(wireName: "sesori_first_message_sent"),

  /// Sesori finished its first reply to a message the user sent in its chat.
  firstReplyReceived(wireName: "sesori_first_reply_received"),

  /// A profile on the computer has its first agent.
  firstAgentCreated(wireName: "sesori_first_agent_created"),

  /// An agent on the computer completed its first work item.
  firstAgentWorkCompleted(wireName: "sesori_first_agent_work_completed"),
}

@immutable
sealed class const ProductAnalyticsEvent() {
  const factory analyticsSchemaReady() = AnalyticsSchemaReadyEvent;
  const factory analyticsActivationReady() = AnalyticsActivationReadyEvent;
  const factory projectInventoryLoaded({
    required AnalyticsInventoryState inventoryState,
  }) = ProjectInventoryLoadedEvent;
  const factory sessionActivityViewed({
    required AnalyticsActivityState activityState,
  }) = SessionActivityViewedEvent;
  const factory sessionMessageSent({
    required AnalyticsSubmission submission,
    required AnalyticsHarness harness,
  }) = SessionMessageSentEvent;
  const factory sessionCreatedWithMessage({
    required AnalyticsSubmission submission,
    required AnalyticsWorkspaceKind workspaceKind,
    required AnalyticsHarness harness,
  }) = SessionCreatedWithMessageEvent;
  const factory promptFilesSent({
    required AnalyticsFileCountBucket fileCount,
    required AnalyticsFileSource source,
  }) = PromptFilesSentEvent;
  const factory sessionCreationFailed({
    required AnalyticsSessionCreationFailureReason failureReason,
    required AnalyticsWorkspaceKind workspaceKind,
  }) = SessionCreationFailedEvent;
  const factory voiceTranscriptionCompleted({
    required AnalyticsVoiceFinish finish,
    required AnalyticsVoiceMode mode,
  }) = VoiceTranscriptionCompletedEvent;
  const factory sessionQuestionAnswered() = SessionQuestionAnsweredEvent;
  const factory sessionQuestionRejected() = SessionQuestionRejectedEvent;
  const factory sessionPermissionAnswered({
    required AnalyticsPermissionDecision decision,
  }) = SessionPermissionAnsweredEvent;
  const factory sessionAbortSucceeded() = SessionAbortSucceededEvent;
  const factory harnessInstallFinished({
    required AnalyticsHarnessInstallOutcome outcome,
  }) = HarnessInstallFinishedEvent;
  const factory transcriptPromptsOpened({
    required AnalyticsPromptsEntry entry,
  }) = TranscriptPromptsOpenedEvent;
  const factory feedbackPromptAnswered({
    required AnalyticsFeedbackAnswer answer,
    required AnalyticsFeedbackSource source,
  }) = FeedbackPromptAnsweredEvent;
  const factory privateFeedbackSent({
    required AnalyticsFeedbackInput input,
    required AnalyticsFeedbackSource source,
  }) = PrivateFeedbackSentEvent;
  const factory needHelpMenuOpened({required OnboardingSurface surface}) = NeedHelpMenuOpenedEvent;
  const factory supportLinkOpened({
    required SupportChannel channel,
    required OnboardingSurface surface,
  }) = SupportLinkOpenedEvent;
  const factory whyBridgeOpened({required OnboardingSurface surface}) = WhyBridgeOpenedEvent;
  const factory installCommandCopied({
    required BridgeInstallMethod method,
    required BridgeInstallOs os,
    required OnboardingSurface surface,
  }) = InstallCommandCopiedEvent;
  const factory installCommandShared({
    required BridgeInstallMethod method,
    required BridgeInstallOs os,
    required OnboardingSurface surface,
  }) = InstallCommandSharedEvent;
  const factory runCommandCopied({required OnboardingSurface surface}) = RunCommandCopiedEvent;
  const factory runCommandShared({required OnboardingSurface surface}) = RunCommandSharedEvent;
  const factory desktopLinkCopied({required OnboardingSurface surface}) = DesktopLinkCopiedEvent;
  const factory desktopLinkShared({required OnboardingSurface surface}) = DesktopLinkSharedEvent;
  const factory desktopLinkEmailed() = DesktopLinkEmailedEvent;
  const factory screenViewed({required AnalyticsScreen screen}) = ProductScreenViewedEvent;
  const factory computerSwitched({
    required ComputerSwitchSource source,
    required bool targetOnline,
  }) = ComputerSwitchedEvent;
  const factory computerManaged({required ComputerManageAction action}) = ComputerManagedEvent;
  const factory sessionPinChanged({required bool pinned}) = SessionPinChangedEvent;
  const factory founderCallShown({required FounderCallSurface surface}) = FounderCallShownEvent;
  const factory founderCallLinkOpened({required FounderCallSurface surface}) = FounderCallLinkOpenedEvent;
  const factory founderCallDeclined({required FounderCallSurface surface}) = FounderCallDeclinedEvent;
  const factory sideQuestionAsked({
    required AnalyticsHarness harness,
    required AnalyticsSideQuestionOutcome outcome,
  }) = SideQuestionAskedEvent;
  const factory sessionMessageEdited({
    required AnalyticsHarness harness,
    required AnalyticsMessageEditOutcome outcome,
  }) = SessionMessageEditedEvent;
  const factory questionPageFinished({
    required AnalyticsQuestionPageOutcome outcome,
    required AnalyticsQuestionCountBucket questionCount,
    required bool hasImages,
  }) = QuestionPageFinishedEvent;
  const factory desktopRestartRequested({required AnalyticsDesktopRestartTiming timing}) = DesktopRestartRequestedEvent;
  const factory sesoriFunnelStep({required SesoriFunnelMilestone milestone}) = SesoriFunnelStepEvent;
  const factory inboxQuestionPageOpened({
    required AnalyticsQuestionCountBucket questionCount,
  }) = InboxQuestionPageOpenedEvent;
  const factory inboxQuestionPageFinished({
    required AnalyticsQuestionPageOutcome outcome,
    required AnalyticsInboxPageSurface surface,
    required AnalyticsQuestionCountBucket questionCount,
  }) = InboxQuestionPageFinishedEvent;
  const factory inboxTodoFinished({required AnalyticsInboxTodoOutcome outcome}) = InboxTodoFinishedEvent;
  const factory inboxTodoRefineRequested() = InboxTodoRefineRequestedEvent;

  String get wireName;
  Map<String, String> get parameters;

  /// Whether this outcome is activation (schema version 2): Sesori's first
  /// reply in its chat, so the bridge is set up, a device is paired and Sesori
  /// answered. It reports Singular's activation event, and the analytics
  /// preference holds it back until the preference is known.
  bool get isActivation => switch (this) {
    SesoriFunnelStepEvent(milestone: SesoriFunnelMilestone.firstReplyReceived) => true,
    AnalyticsSchemaReadyEvent() ||
    AnalyticsActivationReadyEvent() ||
    ProjectInventoryLoadedEvent() ||
    SessionActivityViewedEvent() ||
    SessionMessageSentEvent() ||
    SessionCreatedWithMessageEvent() ||
    PromptFilesSentEvent() ||
    SessionCreationFailedEvent() ||
    VoiceTranscriptionCompletedEvent() ||
    SessionQuestionAnsweredEvent() ||
    SessionQuestionRejectedEvent() ||
    SessionPermissionAnsweredEvent() ||
    SessionAbortSucceededEvent() ||
    HarnessInstallFinishedEvent() ||
    TranscriptPromptsOpenedEvent() ||
    FeedbackPromptAnsweredEvent() ||
    PrivateFeedbackSentEvent() ||
    NeedHelpMenuOpenedEvent() ||
    SupportLinkOpenedEvent() ||
    WhyBridgeOpenedEvent() ||
    InstallCommandCopiedEvent() ||
    InstallCommandSharedEvent() ||
    RunCommandCopiedEvent() ||
    RunCommandSharedEvent() ||
    DesktopLinkCopiedEvent() ||
    DesktopLinkSharedEvent() ||
    DesktopLinkEmailedEvent() ||
    ProductScreenViewedEvent() ||
    ComputerSwitchedEvent() ||
    ComputerManagedEvent() ||
    SessionPinChangedEvent() ||
    FounderCallShownEvent() ||
    FounderCallLinkOpenedEvent() ||
    FounderCallDeclinedEvent() ||
    SideQuestionAskedEvent() ||
    SessionMessageEditedEvent() ||
    QuestionPageFinishedEvent() ||
    DesktopRestartRequestedEvent() ||
    SesoriFunnelStepEvent() ||
    InboxQuestionPageOpenedEvent() ||
    InboxQuestionPageFinishedEvent() ||
    InboxTodoFinishedEvent() ||
    InboxTodoRefineRequestedEvent() => false,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductAnalyticsEvent &&
          wireName == other.wireName &&
          parameters.length == other.parameters.length &&
          parameters.entries.every((entry) => other.parameters[entry.key] == entry.value);

  @override
  int get hashCode => Object.hash(
    wireName,
    Object.hashAllUnordered(parameters.entries.map((entry) => Object.hash(entry.key, entry.value))),
  );
}

final class const AnalyticsSchemaReadyEvent() extends ProductAnalyticsEvent {
  @override
  String get wireName => "analytics_schema_ready";

  @override
  Map<String, String> get parameters => const {};
}

final class const AnalyticsActivationReadyEvent() extends ProductAnalyticsEvent {
  @override
  String get wireName => "analytics_activation_ready";

  @override
  Map<String, String> get parameters => const {"activation_schema_version": "2"};
}

final class const ProjectInventoryLoadedEvent({required final AnalyticsInventoryState inventoryState})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => "project_inventory_loaded";

  @override
  Map<String, String> get parameters => {"inventory_state": inventoryState.wireValue};
}

final class const SessionActivityViewedEvent({required final AnalyticsActivityState activityState})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => "session_activity_viewed";

  @override
  Map<String, String> get parameters => {"activity_state": activityState.wireValue};
}

final class const SessionMessageSentEvent({
  required final AnalyticsSubmission submission,
  required final AnalyticsHarness harness,
}) extends ProductAnalyticsEvent {
  AnalyticsSubmissionKind get submissionKind => submission.kind;
  AnalyticsInputMode get inputMode => submission.inputMode;

  @override
  String get wireName => "session_message_sent";

  @override
  Map<String, String> get parameters => {
    "submission_kind": submissionKind.wireValue,
    "input_mode": inputMode.wireValue,
    "harness": harness.wireValue,
  };
}

final class const SessionCreatedWithMessageEvent({
  required final AnalyticsSubmission submission,
  required final AnalyticsWorkspaceKind workspaceKind,
  required final AnalyticsHarness harness,
}) extends ProductAnalyticsEvent {
  AnalyticsSubmissionKind get submissionKind => submission.kind;
  AnalyticsInputMode get inputMode => submission.inputMode;

  @override
  String get wireName => "session_created_with_message";

  @override
  Map<String, String> get parameters => {
    "submission_kind": submissionKind.wireValue,
    "input_mode": inputMode.wireValue,
    "workspace_kind": workspaceKind.wireValue,
    "harness": harness.wireValue,
  };
}

/// A prompt carrying at least one file the bridge saves was accepted, reported
/// beside its `session_message_sent` or `session_created_with_message`. Inline
/// images don't count, and the files' names, types, sizes and paths stay off
/// the wire.
final class const PromptFilesSentEvent({
  required final AnalyticsFileCountBucket fileCount,
  required final AnalyticsFileSource source,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "prompt_files_sent";

  @override
  Map<String, String> get parameters => {"file_count": fileCount.wireValue, "source": source.wireValue};
}

final class const SessionCreationFailedEvent({
  required final AnalyticsSessionCreationFailureReason failureReason,
  required final AnalyticsWorkspaceKind workspaceKind,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "session_creation_failed";

  @override
  Map<String, String> get parameters => {
    "failure_reason": failureReason.wireValue,
    "workspace_kind": workspaceKind.wireValue,
  };
}

final class const VoiceTranscriptionCompletedEvent({
  required final AnalyticsVoiceFinish finish,
  required final AnalyticsVoiceMode mode,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "voice_transcription_completed";

  @override
  Map<String, String> get parameters => {"finish": finish.wireValue, "mode": mode.wireValue};
}

final class const SessionQuestionAnsweredEvent() extends ProductAnalyticsEvent {
  @override
  String get wireName => "session_question_answered";

  @override
  Map<String, String> get parameters => const {};
}

final class const SessionQuestionRejectedEvent() extends ProductAnalyticsEvent {
  @override
  String get wireName => "session_question_rejected";

  @override
  Map<String, String> get parameters => const {};
}

final class const SessionPermissionAnsweredEvent({required final AnalyticsPermissionDecision decision})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => "session_permission_answered";

  @override
  Map<String, String> get parameters => {"decision": decision.wireValue};
}

final class const SessionAbortSucceededEvent() extends ProductAnalyticsEvent {
  @override
  String get wireName => "session_abort_succeeded";

  @override
  Map<String, String> get parameters => const {};
}

/// Whether a client-triggered harness runtime install actually succeeded — the
/// managed-install adoption signal. Reported at the bridge's terminal install
/// event, not at the tap.
final class const HarnessInstallFinishedEvent({required final AnalyticsHarnessInstallOutcome outcome})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => "harness_install_finished";

  @override
  Map<String, String> get parameters => {"outcome": outcome.wireValue};
}

/// The Prompts screen opened: reported once per opening, with what opened it.
final class const TranscriptPromptsOpenedEvent({required final AnalyticsPromptsEntry entry})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => "transcript_prompts_opened";

  @override
  Map<String, String> get parameters => {"entry": entry.wireValue};
}

/// A rating sheet closed: reported once per presentation, after its route has
/// closed, with the answer it ended with.
final class const FeedbackPromptAnsweredEvent({
  required final AnalyticsFeedbackAnswer answer,
  required final AnalyticsFeedbackSource source,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "feedback_prompt_answered";

  @override
  Map<String, String> get parameters => {"answer": answer.wireValue, "source": source.wireValue};
}

/// The auth server accepted private feedback. Its text and issues stay off
/// the wire.
final class const PrivateFeedbackSentEvent({
  required final AnalyticsFeedbackInput input,
  required final AnalyticsFeedbackSource source,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "private_feedback_sent";

  @override
  Map<String, String> get parameters => {"input": input.wireValue, "source": source.wireValue};
}

final class const NeedHelpMenuOpenedEvent({required final OnboardingSurface surface}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "onboarding_need_help_opened";

  @override
  Map<String, String> get parameters => {"surface": surface.wireValue};
}

final class const SupportLinkOpenedEvent({
  required final SupportChannel channel,
  required final OnboardingSurface surface,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "onboarding_support_link_opened";

  @override
  Map<String, String> get parameters => {"channel": channel.wireValue, "surface": surface.wireValue};
}

final class const WhyBridgeOpenedEvent({required final OnboardingSurface surface}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "onboarding_why_bridge_opened";

  @override
  Map<String, String> get parameters => {"surface": surface.wireValue};
}

final class const InstallCommandCopiedEvent({
  required final BridgeInstallMethod method,
  required final BridgeInstallOs os,
  required final OnboardingSurface surface,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "bridge_install_command_copied";

  @override
  Map<String, String> get parameters => {
    "method": method.wireValue,
    "os": os.wireValue,
    "surface": surface.wireValue,
  };
}

final class const InstallCommandSharedEvent({
  required final BridgeInstallMethod method,
  required final BridgeInstallOs os,
  required final OnboardingSurface surface,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "bridge_install_command_shared";

  @override
  Map<String, String> get parameters => {
    "method": method.wireValue,
    "os": os.wireValue,
    "surface": surface.wireValue,
  };
}

final class const RunCommandCopiedEvent({required final OnboardingSurface surface}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "bridge_run_command_copied";

  @override
  Map<String, String> get parameters => {"surface": surface.wireValue};
}

final class const RunCommandSharedEvent({required final OnboardingSurface surface}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "bridge_run_command_shared";

  @override
  Map<String, String> get parameters => {"surface": surface.wireValue};
}

/// The Sesori Desktop download link reached the clipboard from an onboarding
/// surface.
final class const DesktopLinkCopiedEvent({required final OnboardingSurface surface}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "desktop_link_copied";

  @override
  Map<String, String> get parameters => {"surface": surface.wireValue};
}

/// The native share sheet confirmed handing off the Sesori Desktop download
/// link from an onboarding surface.
final class const DesktopLinkSharedEvent({required final OnboardingSurface surface}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "desktop_link_shared";

  @override
  Map<String, String> get parameters => {"surface": surface.wireValue};
}

/// The auth server emailed the Sesori Desktop link to the account's own
/// address, from the connect screen.
final class const DesktopLinkEmailedEvent() extends ProductAnalyticsEvent {
  @override
  String get wireName => "desktop_link_emailed";

  @override
  Map<String, String> get parameters => const {};
}

final class const ProductScreenViewedEvent({required final AnalyticsScreen screen}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "product_screen_viewed";

  @override
  Map<String, String> get parameters => {"screen": screen.wireValue};
}

/// The app switched to another computer. Which computers were involved stays
/// off the wire; only where the switch started and whether the computer picked
/// was online.
final class const ComputerSwitchedEvent({
  required final ComputerSwitchSource source,
  required final bool targetOnline,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "computer_switched";

  @override
  Map<String, String> get parameters => {"source": source.wireValue, "target_online": targetOnline.toString()};
}

/// The user renamed or removed a computer. Which computer, and any name, stays
/// off the wire.
final class const ComputerManagedEvent({required final ComputerManageAction action}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "computer_managed";

  @override
  Map<String, String> get parameters => {"action": action.wireValue};
}

/// The user pinned or unpinned a session, once the bridge confirmed it. Which
/// session, and its title, stays off the wire.
final class const SessionPinChangedEvent({required final bool pinned}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "session_pin_changed";

  @override
  Map<String, String> get parameters => {"pinned": pinned.toString()};
}

/// The CEO call invitation appeared by itself; the A/B test's activation event.
final class const FounderCallShownEvent({required final FounderCallSurface surface}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "founder_call_shown";

  @override
  Map<String, String> get parameters => {"surface": surface.wireValue};
}

/// The booking page opened; the A/B test's goal event.
final class const FounderCallLinkOpenedEvent({required final FounderCallSurface surface})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => "founder_call_link_opened";

  @override
  Map<String, String> get parameters => {"surface": surface.wireValue};
}

/// The invitation closed without opening the booking page.
final class const FounderCallDeclinedEvent({required final FounderCallSurface surface}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "founder_call_declined";

  @override
  Map<String, String> get parameters => {"surface": surface.wireValue};
}

/// A side question got its result from the bridge. The question, the answer,
/// the session and the side chat stay off the wire.
final class const SideQuestionAskedEvent({
  required final AnalyticsHarness harness,
  required final AnalyticsSideQuestionOutcome outcome,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "side_question_asked";

  @override
  Map<String, String> get parameters => {"harness": harness.wireValue, "outcome": outcome.wireValue};
}

/// The bridge answered an edit and resend of an earlier message. The text,
/// the attachments, the session and the message stay off the wire.
final class const SessionMessageEditedEvent({
  required final AnalyticsHarness harness,
  required final AnalyticsMessageEditOutcome outcome,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "session_message_edited";

  @override
  Map<String, String> get parameters => {"harness": harness.wireValue, "outcome": outcome.wireValue};
}

/// The bridge confirmed the user answered or dismissed an agent's question
/// page. The page's title, text, images, answers and ids stay off the wire.
final class const QuestionPageFinishedEvent({
  required final AnalyticsQuestionPageOutcome outcome,
  required final AnalyticsQuestionCountBucket questionCount,

  /// Whether any section, question or option carried an image.
  required final bool hasImages,
}) extends ProductAnalyticsEvent {
  factory of({required AnalyticsQuestionPageOutcome outcome, required PendingPage page}) {
    final questions = [for (final section in page.sections) ...section.questions];
    return QuestionPageFinishedEvent(
      outcome: outcome,
      questionCount: AnalyticsQuestionCountBucket.of(count: questions.length),
      hasImages:
          page.sections.any((section) => section.images.isNotEmpty) ||
          questions.any(
            (question) =>
                question.images.isNotEmpty ||
                switch (question.kind) {
                  PageSingleChoice(:final options) ||
                  PageMultipleChoice(:final options) => options.any((option) => option.image != null),
                  PageTextInput() || PageSecretInput() || PageQuestionKindUnknown() => false,
                },
          ),
    );
  }

  @override
  String get wireName => "question_page_finished";

  @override
  Map<String, String> get parameters => {
    "outcome": outcome.wireValue,
    "question_count": questionCount.wireValue,
    "has_images": hasImages.toString(),
  };
}

/// A Desktop-supervised bridge accepted a request to restart Sesori Desktop
/// into its ready update. The version, the computer and the running sessions
/// stay off the wire.
final class const DesktopRestartRequestedEvent({required final AnalyticsDesktopRestartTiming timing})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => "desktop_restart_requested";

  @override
  Map<String, String> get parameters => {"timing": timing.wireValue};
}

/// The user reached [milestone] of Sesori's funnel for the first time on this
/// installation. Each milestone is its own parameter-free event.
final class const SesoriFunnelStepEvent({required final SesoriFunnelMilestone milestone})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => milestone.wireName;

  @override
  Map<String, String> get parameters => const {};
}

/// The user opened a question page in Sesori's inbox for the first time, once
/// the bridge confirmed it, which stops agents adding questions to it. The
/// page's text, answers and ids stay off the wire.
final class const InboxQuestionPageOpenedEvent({required final AnalyticsQuestionCountBucket questionCount})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => "inbox_question_page_opened";

  @override
  Map<String, String> get parameters => {"question_count": questionCount.wireValue};
}

/// The bridge accepted the user's answers to, or rejection of, a question page
/// in Sesori's inbox. The page's text, answers, note and ids stay off the wire.
final class const InboxQuestionPageFinishedEvent({
  required final AnalyticsQuestionPageOutcome outcome,
  required final AnalyticsInboxPageSurface surface,
  required final AnalyticsQuestionCountBucket questionCount,
}) extends ProductAnalyticsEvent {
  @override
  String get wireName => "inbox_question_page_finished";

  @override
  Map<String, String> get parameters => {
    "outcome": outcome.wireValue,
    "surface": surface.wireValue,
    "question_count": questionCount.wireValue,
  };
}

/// The bridge accepted the user's outcome for a To-do in Sesori's inbox. The
/// To-do's title, text, note and id stay off the wire.
final class const InboxTodoFinishedEvent({required final AnalyticsInboxTodoOutcome outcome})
    extends ProductAnalyticsEvent {
  @override
  String get wireName => "inbox_todo_finished";

  @override
  Map<String, String> get parameters => {"outcome": outcome.wireValue};
}

/// The bridge accepted the user's request that Sesori refine an open To-do.
/// The request's text and the To-do stay off the wire.
final class const InboxTodoRefineRequestedEvent() extends ProductAnalyticsEvent {
  @override
  String get wireName => "inbox_todo_refine_requested";

  @override
  Map<String, String> get parameters => const {};
}

final class ProductAnalyticsEnvelope({required final ProductAnalyticsEvent event, required DateTime occurredAtUtc}) {
  final DateTime occurredAtUtc = occurredAtUtc.toUtc();
}
