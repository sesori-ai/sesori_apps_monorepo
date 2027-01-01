import "package:freezed_annotation/freezed_annotation.dart";

import "sesori_declined_form.dart";
import "sesori_message_direction.dart";
import "sesori_work_list.dart";

part "sesori_notice.freezed.dart";

part "sesori_notice.g.dart";

/// What a message Sesori sent into a session is about, so apps can show it as
/// more than its summary line. Each kind carries everything it needs to
/// display.
///
/// Only ever add optional or defaulted fields to an existing kind; never
/// remove, rename or retype one. `Message.fromJson` has no fallback for a
/// known kind whose fields no longer fit.
/// Joins the texts of a [SesoriNotice.agentMessage] in its summary, one
/// piece per message id.
const sesoriAgentMessageSeparator = "\n\n---\n\n";

@Freezed(unionKey: "kind", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriNotice with _$SesoriNotice {
  /// Sesori now runs on the harness [harnessName], plugin [pluginId].
  const factory harnessSet({required String pluginId, required String harnessName}) = SesoriNoticeHarnessSet;

  /// The messages [messageIds] between Sesori's orchestrator and its agent
  /// [agentName] ([agentId]), going [direction]. The summary carries their
  /// text, joined by [sesoriAgentMessageSeparator].
  const factory agentMessage({
    required List<String> messageIds,
    required String agentId,
    required String agentName,
    required SesoriMessageDirection direction,
  }) = SesoriNoticeAgentMessage;

  /// Sesori's orchestrator, or a duty while the agent was paused, changed the
  /// work list of its agent [agentName] ([agentId]): [items], in the order
  /// they changed. The summary line says what changed.
  const factory workChanged({
    required String agentId,
    required String agentName,
    required List<SesoriWorkItemRef> items,
  }) = SesoriNoticeWorkChanged;

  /// The duty [dutyName] fired and added the work item [itemName], with
  /// [subtaskCount] subtasks, to the list of the session it went to.
  const factory dutyFired({required String dutyName, required String itemName, required int subtaskCount}) =
      SesoriNoticeDutyFired;

  /// The script duty [dutyName] fired and added its new output to the work
  /// item [itemName] it added before, which is not completed yet.
  const factory dutyOutputAdded({required String dutyName, required String itemName}) = SesoriNoticeDutyOutputAdded;

  /// The agent [agentName] ([agentId]) learned the new skill [name]
  /// ([skillId]), which only it loads. Sent to the profile's orchestrator.
  const factory skillLearned({
    required String skillId,
    required String name,
    required String agentId,
    required String agentName,
  }) = SesoriNoticeSkillLearned;

  /// The duties [dutyIds], adopted from the scheduled tasks the computer ran
  /// before Sesori was set up, were handed to Sesori to give each an owner.
  const factory reassignDuties({required List<String> dutyIds}) = SesoriNoticeReassignDuties;

  /// The script of the duty [dutyId] failed several runs in a row; the last
  /// one ended with [lastLines] of its output.
  const factory dutyScriptFailing({required String dutyId, required List<String> lastLines}) =
      SesoriNoticeDutyScriptFailing;

  /// Sesori lost its conversation and starts a new one on the harness
  /// [harnessName], plugin [pluginId], keeping its profile.
  const factory sesoriRestarted({required String pluginId, required String harnessName}) = SesoriNoticeSesoriRestarted;

  /// Sesori or one of its agents moved to this new conversation on the
  /// harness [harnessName], plugin [pluginId]; its earlier conversation stays
  /// as the session [previousSessionId].
  const factory harnessChanged({
    required String pluginId,
    required String harnessName,
    required String previousSessionId,
  }) = SesoriNoticeHarnessChanged;

  /// An agent asked the user a question of its own, which Sesori refused:
  /// agents ask through Sesori.
  const factory questionGuidance() = SesoriNoticeQuestionGuidance;

  /// Sesori's regular check-in: it looks over its profile by itself, without
  /// a message from the user.
  const factory checkIn() = SesoriNoticeCheckIn;

  /// The user answered or rejected the question pages [pageIds] and settled
  /// the To-dos [todoIds] since Sesori last heard, oldest first. The summary
  /// line says what the user did.
  const factory pagesAnswered({required List<String> pageIds, required List<String> todoIds}) =
      SesoriNoticePagesAnswered;

  /// The user asked [question] about the To-do [todoTitle] ([todoId]), which
  /// stays open until they settle it or Sesori withdraws it.
  const factory todoQuestion({required String todoId, required String todoTitle, required String question}) =
      SesoriNoticeTodoQuestion;

  /// The bridge restarted, which may have stopped what the session had running
  /// in the background; it relaunches only what stopped and continues.
  const factory bridgeRestarted() = SesoriNoticeBridgeRestarted;

  /// The agent [agentName] ([agentId]) sat idle with the open, unblocked
  /// [items] on its work list, so the bridge woke it to continue them.
  const factory continueWork({
    required String agentId,
    required String agentName,
    required List<SesoriWorkItemRef> items,
  }) = SesoriNoticeContinueWork;

  /// The agent [agentName] ([agentId]) was woken for its open [items] and
  /// changed nothing on its list, so the bridge stopped waking it. Sent to
  /// the profile's orchestrator.
  const factory agentStalled({
    required String agentId,
    required String agentName,
    required List<SesoriWorkItemRef> items,
  }) = SesoriNoticeAgentStalled;

  /// Something failed. The first paragraph of the summary says what, in plain
  /// text, and any others what that means.
  const factory failure() = SesoriNoticeFailure;

  /// The one-off task [name], in the session [sessionId] of the project
  /// [projectId] on the harness [harnessName], ended. [preview] is Markdown:
  /// the start of its answer, or, when it is not [done], why.
  const factory oneOffTaskEnded({
    required String sessionId,
    required String projectId,
    required String name,
    required String harnessName,
    required bool done,
    required String preview,
  }) = SesoriNoticeOneOffTaskEnded;

  /// Sesori declined [forms] in a turn of this session without showing them.
  const factory formsDeclined({required List<SesoriDeclinedForm> forms}) = SesoriNoticeFormsDeclined;

  /// A kind this build does not know, shown as its summary line only.
  const factory unknown() = SesoriNoticeUnknown;

  factory fromJson(Map<String, dynamic> json) => _$SesoriNoticeFromJson(json);
}
