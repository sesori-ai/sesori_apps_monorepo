// Freezed forwards `@JsonSerializable` on a factory to the generated class.
// Checked decoding names the key that failed, so a tool error can name it.
// ignore_for_file: invalid_annotation_target

import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart"
    show
        PromptModel,
        SesoriInboxPriority,
        SesoriNotificationKind,
        TaskApprovalMode,
        TaskMissedRunPolicy,
        TaskRunMode,
        TaskSchedule,
        TaskWeekday;
import "package:sesori_tool_interface/sesori_tool_interface.dart" show InvalidToolArguments;

part "sesori_mcp_tool_arguments.freezed.dart";
part "sesori_mcp_tool_arguments.g.dart";

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ListTasksArguments with _$ListTasksArguments {
  @JsonSerializable(checked: true)
  const factory({@JsonKey(name: "project_id") required String? projectId}) = _ListTasksArguments;

  factory fromJson(Map<String, dynamic> json) => _$ListTasksArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class GetTaskArguments with _$GetTaskArguments {
  @JsonSerializable(checked: true)
  const factory({@JsonKey(name: "task_id") required String? taskId}) = _GetTaskArguments;

  factory fromJson(Map<String, dynamic> json) => _$GetTaskArgumentsFromJson(json);
}

/// The arguments of the tools that take only a task.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class TaskIdArguments with _$TaskIdArguments {
  @JsonSerializable(checked: true)
  const factory({@JsonKey(name: "task_id") required String taskId}) = _TaskIdArguments;

  factory fromJson(Map<String, dynamic> json) => _$TaskIdArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class GetTaskRunTranscriptArguments with _$GetTaskRunTranscriptArguments {
  @JsonSerializable(checked: true)
  const factory({
    @JsonKey(name: "task_id") required String taskId,
    @JsonKey(name: "run_id") required String runId,

    /// The previous page's `next_page`; null for the newest page.
    required int? page,
  }) = _GetTaskRunTranscriptArguments;

  factory fromJson(Map<String, dynamic> json) => _$GetTaskRunTranscriptArgumentsFromJson(json);
}

/// Structured fields use the task JSON the app sends; `model` is
/// `provider/model`.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class CreateTaskArguments with _$CreateTaskArguments {
  @JsonSerializable(checked: true)
  const factory({
    required String name,
    required String prompt,
    required TaskSchedule schedule,
    @JsonKey(name: "time_zone") required String timeZone,

    /// Null for the caller's project.
    @JsonKey(name: "project_id") required String? projectId,
    @JsonKey(name: "missed_run_policy") @Default(TaskMissedRunPolicy.runWhenBack) TaskMissedRunPolicy missedRunPolicy,
    @JsonKey(name: "run_mode") @Default(TaskRunMode.newSession()) TaskRunMode runMode,
    required String? model,
    required String? effort,
    @JsonKey(name: "approval_mode") @Default(TaskApprovalMode.ask) TaskApprovalMode approvalMode,
    required String? command,
  }) = _CreateTaskArguments;

  factory fromJson(Map<String, dynamic> json) => _$CreateTaskArgumentsFromJson(json);
}

/// Every field but the task is optional; a missing one keeps its value.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateTaskArguments with _$UpdateTaskArguments {
  @JsonSerializable(checked: true)
  const factory({
    @JsonKey(name: "task_id") required String taskId,
    required String? name,
    required String? prompt,
    @JsonKey(name: "command_arguments") required String? commandArguments,
    required TaskSchedule? schedule,
    @JsonKey(name: "time_zone") required String? timeZone,
    @JsonKey(name: "missed_run_policy") required TaskMissedRunPolicy? missedRunPolicy,
    @JsonKey(name: "run_mode") required TaskRunMode? runMode,
    required String? model,
    required String? effort,
    @JsonKey(name: "approval_mode") required TaskApprovalMode? approvalMode,
    required String? command,

    /// Strict-schema providers send false for a field they leave out.
    @JsonKey(name: "remove_command") @Default(false) bool removeCommand,
  }) = _UpdateTaskArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateTaskArgumentsFromJson(json);
}

// The page arguments reject unknown fields, so a field the agent misspelled
// fails with its name instead of silently dropping content.

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class SendPageArguments with _$SendPageArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String title,
    required String? intro,
    required List<PageSectionArgument> sections,
  }) = _SendPageArguments;

  factory fromJson(Map<String, dynamic> json) => _$SendPageArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class PageSectionArgument with _$PageSectionArgument {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String? heading,
    required String? body,
    required List<PageImageArgument>? images,
    required List<PageQuestionArgument>? questions,
  }) = _PageSectionArgument;

  factory fromJson(Map<String, dynamic> json) => _$PageSectionArgumentFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class PageImageArgument with _$PageImageArgument {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({required String path, required String? caption}) = _PageImageArgument;

  factory fromJson(Map<String, dynamic> json) => _$PageImageArgumentFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class PageQuestionArgument with _$PageQuestionArgument {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String id,
    required String title,
    required String? body,
    required List<PageImageArgument>? images,
    required PageQuestionKindArgument kind,

    /// Only for single and multiple; text questions take none.
    required List<PageOptionArgument>? options,
    @Default(false) bool required,

    /// Only for secret questions, which need all but the note.
    @JsonKey(name: "secret_name") required String? secretName,
    @JsonKey(name: "secret_note") required String? secretNote,
    @JsonKey(name: "secret_form") required PageSecretFormArgument? secretForm,
    @JsonKey(name: "secret_retention") required PageSecretRetentionArgument? secretRetention,
  }) = _PageQuestionArgument;

  factory fromJson(Map<String, dynamic> json) => _$PageQuestionArgumentFromJson(json);
}

enum PageQuestionKindArgument() {
  single,
  multiple,
  text,

  /// Only on question pages, never on send_page.
  secret,
}

enum PageSecretFormArgument() {
  key,
  @JsonValue("username_password")
  usernamePassword,
}

enum PageSecretRetentionArgument() {
  ephemeral,
  persistent,
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class PageOptionArgument with _$PageOptionArgument {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String id,
    required String label,
    required String? description,
    required PageImageArgument? image,
    @Default(false) bool recommended,
  }) = _PageOptionArgument;

  factory fromJson(Map<String, dynamic> json) => _$PageOptionArgumentFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ScheduleWakeUpArguments with _$ScheduleWakeUpArguments {
  @JsonSerializable(checked: true, createToJson: false)
  const factory({
    required String label,
    required String prompt,
    required WakeUpWhenArgument when,

    /// Null for the bridge computer's zone.
    @JsonKey(name: "time_zone") required String? timeZone,

    /// A shell command run right before the prompt is sent.
    required String? command,
  }) = _ScheduleWakeUpArguments;

  factory fromJson(Map<String, dynamic> json) => _$ScheduleWakeUpArgumentsFromJson(json);
}

/// Each kind reads only its own fields, so the empty ones a strict-schema
/// provider fills in for the others are ignored. Times are `HH:MM`.
@Freezed(unionKey: "kind", fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class WakeUpWhenArgument with _$WakeUpWhenArgument {
  @FreezedUnionValue("in")
  const factory after({required int minutes}) = WakeUpWhenAfterArgument;
  const factory every({required int minutes}) = WakeUpWhenEveryArgument;
  const factory daily({required String time}) = WakeUpWhenDailyArgument;
  const factory weekdays({required String time}) = WakeUpWhenWeekdaysArgument;
  const factory weekly({required Set<TaskWeekday> days, required String time}) = WakeUpWhenWeeklyArgument;

  factory fromJson(Map<String, dynamic> json) => _$WakeUpWhenArgumentFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class CancelWakeUpArguments with _$CancelWakeUpArguments {
  @JsonSerializable(checked: true)
  const factory({@JsonKey(name: "wakeup_id") required String wakeUpId}) = _CancelWakeUpArguments;

  factory fromJson(Map<String, dynamic> json) => _$CancelWakeUpArgumentsFromJson(json);
}

// The agent and message arguments reject unknown fields, as their schemas say, so a
// misspelled field fails instead of being dropped.

/// `harness` is a harness id, given to list its models too.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ListHarnessesArguments with _$ListHarnessesArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({required String? harness}) = _ListHarnessesArguments;

  factory fromJson(Map<String, dynamic> json) => _$ListHarnessesArgumentsFromJson(json);
}

/// `model` is `provider/model`; `effort` a variant id of that model.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class CreateAgentArguments with _$CreateAgentArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String name,
    required String role,
    required String harness,
    required String? model,
    required String? effort,
    required String? folder,
    required String? label,
    required String? account,
  }) = _CreateAgentArguments;

  factory fromJson(Map<String, dynamic> json) => _$CreateAgentArgumentsFromJson(json);
}

/// `model` is `provider/model`; `effort` a variant id of that model.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class StartOneOffTaskArguments with _$StartOneOffTaskArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String name,
    required String prompt,
    required String harness,
    required String? model,
    required String? effort,
    required String? folder,
    required String? account,
  }) = _StartOneOffTaskArguments;

  factory fromJson(Map<String, dynamic> json) => _$StartOneOffTaskArgumentsFromJson(json);
}

/// `model` is `provider/model`; `effort` a variant id of that model;
/// `account` an added account id of the agent's harness, and
/// `computer_login` true for the computer's own login instead.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class SetAgentModelArguments with _$SetAgentModelArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String agentId,
    required String? model,
    required String? effort,
    required String? harness,
    required String? account,
    @JsonKey(name: "computer_login") required bool? computerLogin,
  }) = _SetAgentModelArguments;

  factory fromJson(Map<String, dynamic> json) => _$SetAgentModelArgumentsFromJson(json);
}

/// `harness` is a harness id; `folder` an absolute path.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ListOutsideSessionsArguments with _$ListOutsideSessionsArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String? harness,
    required String? folder,
    required int? limit,
    required bool? rescan,
  }) = _ListOutsideSessionsArguments;

  factory fromJson(Map<String, dynamic> json) => _$ListOutsideSessionsArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class CreateAgentFromSessionArguments with _$CreateAgentFromSessionArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "session_id") required String sessionId,
    required String name,
    required String role,
    required String? label,
  }) = _CreateAgentFromSessionArguments;

  factory fromJson(Map<String, dynamic> json) => _$CreateAgentFromSessionArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class AgentIdArguments with _$AgentIdArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({@JsonKey(name: "agent_id") required String agentId}) = _AgentIdArguments;

  factory fromJson(Map<String, dynamic> json) => _$AgentIdArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateAgentArguments with _$UpdateAgentArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String agentId,
    required String? name,
    required String? label,
  }) = _UpdateAgentArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateAgentArgumentsFromJson(json);
}

/// `folder` is an absolute path; `base` a git ref.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class CreateWorktreeArguments with _$CreateWorktreeArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({required String? folder, required String branch, required String? base}) = _CreateWorktreeArguments;

  factory fromJson(Map<String, dynamic> json) => _$CreateWorktreeArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ListWorktreesArguments with _$ListWorktreesArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({@JsonKey(name: "agent_id") required String? agentId}) = _ListWorktreesArguments;

  factory fromJson(Map<String, dynamic> json) => _$ListWorktreesArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class RemoveWorktreeArguments with _$RemoveWorktreeArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({required String path}) = _RemoveWorktreeArguments;

  factory fromJson(Map<String, dynamic> json) => _$RemoveWorktreeArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class MergeAgentArguments with _$MergeAgentArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String agentId,
    @JsonKey(name: "into_agent_id") required String intoAgentId,
  }) = _MergeAgentArguments;

  factory fromJson(Map<String, dynamic> json) => _$MergeAgentArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class MoveAgentArguments with _$MoveAgentArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String agentId,
    @JsonKey(name: "to_profile_id") required String toProfileId,
  }) = _MoveAgentArguments;

  factory fromJson(Map<String, dynamic> json) => _$MoveAgentArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class PauseSelfArguments with _$PauseSelfArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({required String reason}) = _PauseSelfArguments;

  factory fromJson(Map<String, dynamic> json) => _$PauseSelfArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class PauseAgentArguments with _$PauseAgentArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({@JsonKey(name: "agent_id") required String agentId, required String reason}) = _PauseAgentArguments;

  factory fromJson(Map<String, dynamic> json) => _$PauseAgentArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class MessageAgentArguments with _$MessageAgentArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String agentId,
    required String text,
    @JsonKey(name: "work_item") required MessageWorkItemArgument? workItem,
  }) = _MessageAgentArguments;

  factory fromJson(Map<String, dynamic> json) => _$MessageAgentArgumentsFromJson(json);
}

/// The item a message hands over, added to the agent's work list.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class MessageWorkItemArgument with _$MessageWorkItemArgument {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String name,
    required String? summary,
    required String? details,
    required List<String>? subtasks,
  }) = _MessageWorkItemArgument;

  factory fromJson(Map<String, dynamic> json) => _$MessageWorkItemArgumentFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class MessageSesoriArguments with _$MessageSesoriArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({required String text}) = _MessageSesoriArguments;

  factory fromJson(Map<String, dynamic> json) => _$MessageSesoriArgumentsFromJson(json);
}

// The inbox arguments reject unknown fields too.

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class FileQuestionPageArguments with _$FileQuestionPageArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String title,
    required String? intro,
    required List<PageSectionArgument> sections,
    @Default(SesoriInboxPriority.normal) SesoriInboxPriority priority,
    @JsonKey(name: "for_agent") required String? forAgent,
    required QuestionPageOpeningArgument? opening,
  }) = _FileQuestionPageArguments;

  factory fromJson(Map<String, dynamic> json) => _$FileQuestionPageArgumentsFromJson(json);
}

/// Marks one of the first run's two pages, which the app shows as one-tap
/// cards in Sesori's chat.
enum QuestionPageOpeningArgument() {
  @JsonValue("past_sessions")
  pastSessions,
  offer,
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ListQuestionPagesArguments with _$ListQuestionPagesArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @Default(QuestionPageListStatusArgument.waiting) QuestionPageListStatusArgument status,
    required String? query,
  }) = _ListQuestionPagesArguments;

  factory fromJson(Map<String, dynamic> json) => _$ListQuestionPagesArgumentsFromJson(json);
}

/// Which question pages list_question_pages lists.
enum QuestionPageListStatusArgument() {
  waiting,

  /// Answered, rejected or withdrawn.
  settled,
  all,
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class AddToQuestionPageArguments with _$AddToQuestionPageArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "page_id") required String pageId,
    required List<PageSectionArgument> sections,
  }) = _AddToQuestionPageArguments;

  factory fromJson(Map<String, dynamic> json) => _$AddToQuestionPageArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateQuestionPageArguments with _$UpdateQuestionPageArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "page_id") required String pageId,
    required String title,
    required String? intro,
    required List<PageSectionArgument> sections,
    @JsonKey(name: "what_changed") required String? whatChanged,
  }) = _UpdateQuestionPageArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateQuestionPageArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class DismissQuestionPageArguments with _$DismissQuestionPageArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "page_id") required String pageId,
    required String reason,
  }) = _DismissQuestionPageArguments;

  factory fromJson(Map<String, dynamic> json) => _$DismissQuestionPageArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class FileTodoArguments with _$FileTodoArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String title,
    required String details,
    required String? summary,
    @Default(SesoriInboxPriority.normal) SesoriInboxPriority priority,
    @JsonKey(name: "for_agent") required String? forAgent,
    @JsonKey(name: "mcp_server") required String? mcpServer,
  }) = _FileTodoArguments;

  factory fromJson(Map<String, dynamic> json) => _$FileTodoArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ReportIssueArguments with _$ReportIssueArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String title,
    required String description,
    required String? excerpt,
    @Default(SesoriInboxPriority.normal) SesoriInboxPriority priority,
  }) = _ReportIssueArguments;

  factory fromJson(Map<String, dynamic> json) => _$ReportIssueArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class NotifyUserArguments with _$NotifyUserArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required SesoriNotificationKind kind,
    required String title,
    required String body,
    required String reason,
  }) = _NotifyUserArguments;

  factory fromJson(Map<String, dynamic> json) => _$NotifyUserArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateTodoArguments with _$UpdateTodoArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "todo_id") required String todoId,
    required String? title,
    required String? details,
    @JsonKey(name: "append_details") required String? appendDetails,
    required String? summary,
    required String? reply,
    @JsonKey(name: "question_revision") required int? questionRevision,
  }) = _UpdateTodoArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateTodoArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class WithdrawTodoArguments with _$WithdrawTodoArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "todo_id") required String todoId,
    required String reason,
  }) = _WithdrawTodoArguments;

  factory fromJson(Map<String, dynamic> json) => _$WithdrawTodoArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class RunWithSecretArguments with _$RunWithSecretArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "secret_id") required String secretId,
    required String command,
    @JsonKey(name: "allow_for_minutes") required int? allowForMinutes,
    required String? reason,
  }) = _RunWithSecretArguments;

  factory fromJson(Map<String, dynamic> json) => _$RunWithSecretArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class SaveSecretFromCommandArguments with _$SaveSecretFromCommandArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String command,
    required String name,
    required String? note,
    required PageSecretRetentionArgument retention,
  }) = _SaveSecretFromCommandArguments;

  factory fromJson(Map<String, dynamic> json) => _$SaveSecretFromCommandArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateSecretArguments with _$UpdateSecretArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "secret_id") required String secretId,
    required String? name,
    required String? note,
  }) = _UpdateSecretArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateSecretArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ForgetSecretArguments with _$ForgetSecretArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({@JsonKey(name: "secret_id") required String secretId}) = _ForgetSecretArguments;

  factory fromJson(Map<String, dynamic> json) => _$ForgetSecretArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ListAddedToolsArguments with _$ListAddedToolsArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({required String? server, required String? tool}) = _ListAddedToolsArguments;

  factory fromJson(Map<String, dynamic> json) => _$ListAddedToolsArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class CallAddedToolArguments with _$CallAddedToolArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String server,
    required String tool,
    required Map<String, dynamic>? arguments,
  }) = _CallAddedToolArguments;

  factory fromJson(Map<String, dynamic> json) => _$CallAddedToolArgumentsFromJson(json);
}

enum AddedServerSignInArgument() {
  none,
  key,
  browser,
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class RequestAddedServerArguments with _$RequestAddedServerArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String name,
    required String address,
    @JsonKey(name: "sign_in") required AddedServerSignInArgument signIn,
    @JsonKey(name: "all_agents") required bool? allAgents,
    @JsonKey(name: "agent_ids") required List<String>? agentIds,
    required String? purpose,
    required String why,
    @JsonKey(name: "change_address") required bool? changeAddress,
  }) = _RequestAddedServerArguments;

  factory fromJson(Map<String, dynamic> json) => _$RequestAddedServerArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateAddedServerArguments with _$UpdateAddedServerArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    required String server,
    @JsonKey(name: "all_agents") required bool? allAgents,
    @JsonKey(name: "give_to") required List<String>? giveTo,
    @JsonKey(name: "take_from") required List<String>? takeFrom,
    required String? purpose,
  }) = _UpdateAddedServerArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateAddedServerArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class WithdrawSecretRunArguments with _$WithdrawSecretRunArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({@JsonKey(name: "run_id") required String runId}) = _WithdrawSecretRunArguments;

  factory fromJson(Map<String, dynamic> json) => _$WithdrawSecretRunArgumentsFromJson(json);
}

/// A `model` argument, `provider/model`; the model id may itself contain
/// slashes. Null when it is left out.
PromptModel? promptModelArgument({required String? text}) =>
    text == null ? null : requiredPromptModelArgument(text: text);

/// A required `model` argument, `provider/model`.
PromptModel requiredPromptModelArgument({required String text}) {
  final slash = text.indexOf("/");
  if (slash <= 0 || slash == text.length - 1) {
    throw const InvalidToolArguments(reason: "model must be provider/model.");
  }
  return PromptModel(providerID: text.substring(0, slash), modelID: text.substring(slash + 1));
}
