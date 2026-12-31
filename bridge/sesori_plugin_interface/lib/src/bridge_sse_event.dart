import "models/plugin_agent.dart";
import "models/plugin_form_decline_reason.dart";
import "models/plugin_message.dart";
import "models/plugin_pending_question.dart";
import "models/plugin_queued_prompt.dart";
import "models/plugin_quota_interruption.dart";
import "models/plugin_session_status.dart";
import "models/plugin_turn_usage.dart";
import "models/plugin_weekly_allowance.dart";

sealed class const BridgeSseEvent();

/// Mapping provenance for reconciliation synthesized during a forced stop.
///
/// This wrapper carries no stop-fence authority. The generation runtime owns
/// that authorization separately, so a plugin-emitted wrapper remains an
/// ordinary fenced event.
class const BridgeSseTerminalHandoff({required final BridgeSseEvent event}) extends BridgeSseEvent;

class const BridgeSseServerConnected() extends BridgeSseEvent;

class const BridgeSseServerHeartbeat() extends BridgeSseEvent;

class const BridgeSseServerInstanceDisposed({final String? directory}) extends BridgeSseEvent;

class const BridgeSseGlobalDisposed() extends BridgeSseEvent;

/// Signals that the emitting plugin's process-wide command catalog changed.
class const BridgeSseCommandCatalogUpdated() extends BridgeSseEvent;

class const BridgeSseSessionCreated({required final Map<String, dynamic> info}) extends BridgeSseEvent;

class const BridgeSseSessionUpdated({required final Map<String, dynamic> info, required final bool titleChanged})
    extends BridgeSseEvent;

/// Signals that session-creation options changed for a backend session.
///
/// This is an internal plugin event. [sessionID] is the backend's session
/// identity so bridge core can resolve its stable persisted binding.
class const BridgeSseSessionOptionsChanged({required final String sessionID}) extends BridgeSseEvent;

/// Internal quota observation after native retry/turn settlement.
///
/// Both the session and error message identities belong to the emitting plugin.
/// This event is not a client-facing SSE payload.
class const BridgeSseSessionQuotaBlocked({
  required final String sessionID,
  required final PluginQuotaInterruption interruption,
}) extends BridgeSseEvent;

/// The plugin's weekly plan allowance after a turn, for a plugin that
/// implements `WeeklyAllowancePluginApi`. Not tied to a session.
class const BridgeSseWeeklyAllowanceChanged({required final PluginWeeklyAllowance allowance}) extends BridgeSseEvent;

/// The tokens a turn used, once per ended turn, whether it completed, failed or
/// was interrupted. The bridge counts it for the token growth metric; it never
/// reaches clients.
class const BridgeSseTurnUsage({required final PluginTurnUsage usage}) extends BridgeSseEvent;

/// Signals that a backend changed the effective defaults for future turns.
class const BridgeSseSessionPromptDefaultsChanged({
  required final String sessionID,
  required final String? agent,
  required final PluginAgentModel? model,
}) extends BridgeSseEvent;

/// Signals whether the session's file edits now run without asking, after the
/// user allowed them for the rest of the session or turned that off.
class const BridgeSseSessionEditsAutoAcceptedChanged({
  required final String sessionID,
  required final bool editsAutoAccepted,
}) extends BridgeSseEvent;

class const BridgeSseSessionDeleted({required final Map<String, dynamic> info}) extends BridgeSseEvent;

class const BridgeSseSessionError({required final String? sessionID}) extends BridgeSseEvent;

/// A turn failed because the harness, or the account the session runs on, is
/// not signed in. It comes beside the turn's own error, and only from plugins
/// whose harness says so explicitly. Not a client-facing SSE payload.
class const BridgeSseSessionSignInFailed({
  required final String sessionID,

  /// Whether the harness's own login was refused, so the plugin also reports a
  /// `PluginAuthenticationRequiredException` right after this event.
  required final bool failsHarness,
}) extends BridgeSseEvent;

/// A form an MCP server or a tool asked the user to fill in was declined
/// without showing it. Never carries the form's texts, fields or values. Not a
/// client-facing SSE payload.
class const BridgeSseFormDeclined({
  /// The session whose chat the form would have shown in.
  required final String sessionID,

  /// The MCP server that asked, or null when the harness doesn't name it.
  required final String? serverName,
  required final PluginFormDeclineReason reason,
}) extends BridgeSseEvent;

class const BridgeSseSessionCompacted({required final String sessionID}) extends BridgeSseEvent;

/// The live events of [sessionID] leave out part of its transcript, such as the
/// prompt of a turn another client sent. The bridge reads the transcript from
/// the harness again at the next open; the event never reaches clients.
class const BridgeSseSessionHistoryIncomplete({required final String sessionID}) extends BridgeSseEvent;

/// Confirms that an accepted prompt completed without a queue or transcript representation.
class const BridgeSsePromptSettled({required final String sessionID, required final String promptID})
    extends BridgeSseEvent;

class const BridgeSseSessionStatus({required final String sessionID, required final PluginSessionStatus status})
    extends BridgeSseEvent;

class const BridgeSseSessionIdle({required final String sessionID}) extends BridgeSseEvent;

class const BridgeSseCommandExecuted({
  required final String name,
  required final String sessionID,
  required final String arguments,
  required final String messageID,
}) extends BridgeSseEvent;

/// Full replacement of [sessionID]'s queued-prompt list.
///
/// Emitted by queue-owning plugins on every change (accept, cancel, dispatch,
/// abort, failure) with the complete current list, so a missed event
/// self-heals on the next one. [sessionID] is the backend session identity;
/// bridge core translates it to the stable binding before relaying.
class const BridgeSseQueuedPromptsUpdated({
  required final String sessionID,
  required final List<PluginQueuedPrompt> prompts,
}) extends BridgeSseEvent;

class const BridgeSseMessageUpdated({required final PluginMessage info}) extends BridgeSseEvent;

class const BridgeSseMessageRemoved({
  required final String sessionID,
  required final String messageID,

  /// Whether it was a notice of Sesori's that its agent never read. Such a
  /// removal counts even while the harness is being stopped.
  required final bool isUnreadNotice,
}) extends BridgeSseEvent;

class const BridgeSseMessagePartUpdated({required final PluginMessagePart part}) extends BridgeSseEvent;

class const BridgeSseMessagePartDelta({
  required final String sessionID,
  required final String messageID,
  required final String partID,
  required final String field,
  required final String delta,
}) extends BridgeSseEvent;

class const BridgeSseMessagePartRemoved({
  required final String sessionID,
  required final String messageID,
  required final String partID,
}) extends BridgeSseEvent;

class const BridgeSsePermissionAsked({
  required final String requestID,
  required final String sessionID,

  /// Top-most root session this request should be surfaced under (for a
  /// child/sub-agent session's request). Null when unknown.
  required final String? displaySessionId,
  required final String tool,
  required final String description,
  required final bool allowAlways,
}) extends BridgeSseEvent;

class const BridgeSsePermissionReplied({
  required final String requestID,
  required final String sessionID,

  /// Root session this request is surfaced under. Null when unknown.
  required final String? displaySessionId,
  required final String reply,
}) extends BridgeSseEvent;

class const BridgeSsePermissionUpdated() extends BridgeSseEvent;

class const BridgeSseQuestionAsked({
  required final PluginQuestionInteractionKind interactionKind,
  required final String id,
  required final String sessionID,

  /// Top-most root session this request should be surfaced under (for a
  /// child/sub-agent session's request). Null when unknown.
  required final String? displaySessionId,
  required final List<PluginQuestionInfo> questions,
}) extends BridgeSseEvent;

class const BridgeSseQuestionReplied({
  required final String requestID,
  required final String sessionID,

  /// Root session this request is surfaced under. Null when unknown.
  required final String? displaySessionId,
}) extends BridgeSseEvent;

class const BridgeSseQuestionRejected({
  required final String requestID,
  required final String sessionID,

  /// Root session this request is surfaced under. Null when unknown.
  required final String? displaySessionId,
}) extends BridgeSseEvent;

class const BridgeSseTodoUpdated({required final String sessionID}) extends BridgeSseEvent;

class const BridgeSseProjectUpdated() extends BridgeSseEvent;

class const BridgeSseVcsBranchUpdated() extends BridgeSseEvent;

class const BridgeSseFileEdited({final String? file}) extends BridgeSseEvent;

/// OpenCode reports a newer version of itself; the bridge pushes it as an
/// immediate installation-update notification.
class const BridgeSseInstallationUpdateAvailable({final String? version}) extends BridgeSseEvent;

/// Transient backend guidance. [sessionID] is the backend session identity
/// before bridge-core remapping; null means genuinely global or unattributed.
class const BridgeSseTuiToastShow({
  required final String? sessionID,
  required final String? title,
  required final String? message,
  required final String? variant,
}) extends BridgeSseEvent;
