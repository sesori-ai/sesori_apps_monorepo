import "package:sesori_shared/sesori_shared.dart";

import "composer_attachment.dart";
import "composer_draft.dart";

/// A send the bridge accepted and hasn't listed yet. [since] is when a launch
/// follow-up was sent, so its status line keeps one clock onto the session screen;
/// null for a send from that screen, whose row has timed it from the start.
typedef AwaitingBridgeSubmission = ({QueuedSessionSubmission submission, DateTime? since});

sealed class const QueuedSessionSubmission() {
  const factory text({
    required String promptId,
    required String text,
    required ComposerInputMode inputMode,
    required List<ComposerAttachment> attachments,
    required int missingAttachmentCount,
    required String? agent,
    required AgentModel? agentModel,
    required bool fastMode,
  }) = QueuedTextSubmission;

  const factory command({
    required String promptId,
    required String text,
    required String command,

    /// The command's source as the picker listed it; null when it listed none.
    required CommandSource? commandSource,
    required String? agent,
    required AgentModel? agentModel,
    required bool fastMode,
  }) = QueuedCommandSubmission;

  /// Stable identity for this prompt across retries: the bridge queues,
  /// dedupes, and stamps the eventual transcript message under it.
  String get promptId;
  String get text;
  String? get command;

  /// The source of [command] as the picker listed it, or null for a prompt
  /// and for a command the picker listed none for.
  CommandSource? get commandSource;
  ComposerInputMode get inputMode;
  List<ComposerAttachment> get attachments;

  /// How many attachments were lost when the app closed. Such a message never
  /// goes out: it would reach the agent without them.
  int get missingAttachmentCount;
  String? get agent;
  AgentModel? get agentModel;

  /// Whether this prompt runs in fast mode, resolved against [agentModel].
  bool get fastMode;

  /// The text this submission sends. Only dictated text is marked: commands
  /// always report [ComposerInputMode.typed].
  String get outgoingText => switch (inputMode) {
    ComposerInputMode.typed => text,
    ComposerInputMode.voiceAssisted => wrapDictatedText(text: text),
  };

  /// The words as written, for a draft restored into the composer: the prompt
  /// text or the command with its arguments, or `null` when the submission
  /// carries no text of its own — an attachment-only prompt.
  String? get plainText => command != null
      ? text.trim().isEmpty
            ? "/$command"
            : "/$command ${text.trim()}"
      : text.isEmpty
      ? null
      : text;

  /// What the queued bubble should render, which is what the agent gets, or
  /// `null` when the submission carries no text of its own. Callers decide what
  /// to show in its place rather than reading an empty string as absence.
  String? get displayText => command == null && text.isNotEmpty ? outgoingText : plainText;

  bool get isCommand => command != null;

  QueuedSessionSubmission withPromptId({required String promptId}) => switch (this) {
    QueuedTextSubmission(
      :final text,
      :final inputMode,
      :final attachments,
      :final missingAttachmentCount,
      :final agent,
      :final agentModel,
      :final fastMode,
    ) =>
      QueuedSessionSubmission.text(
        promptId: promptId,
        text: text,
        inputMode: inputMode,
        attachments: attachments,
        missingAttachmentCount: missingAttachmentCount,
        agent: agent,
        agentModel: agentModel,
        fastMode: fastMode,
      ),
    QueuedCommandSubmission(
      :final text,
      :final command,
      :final commandSource,
      :final agent,
      :final agentModel,
      :final fastMode,
    ) =>
      QueuedSessionSubmission.command(
        promptId: promptId,
        text: text,
        command: command,
        commandSource: commandSource,
        agent: agent,
        agentModel: agentModel,
        fastMode: fastMode,
      ),
  };

  QueuedSessionSubmission withSelection({
    required String? agent,
    required AgentModel? agentModel,
    required bool fastMode,
  }) => switch (this) {
    QueuedTextSubmission(
      :final promptId,
      :final text,
      :final inputMode,
      :final attachments,
      :final missingAttachmentCount,
    ) =>
      QueuedSessionSubmission.text(
        missingAttachmentCount: missingAttachmentCount,
        promptId: promptId,
        text: text,
        inputMode: inputMode,
        attachments: attachments,
        agent: agent,
        agentModel: agentModel,
        fastMode: fastMode,
      ),
    QueuedCommandSubmission(:final promptId, :final text, :final command, :final commandSource) =>
      QueuedSessionSubmission.command(
        promptId: promptId,
        text: text,
        command: command,
        commandSource: commandSource,
        agent: agent,
        agentModel: agentModel,
        fastMode: fastMode,
      ),
  };
}

final class const QueuedTextSubmission({
  @override required final String promptId,
  @override required final String text,
  @override required final ComposerInputMode inputMode,
  @override required final List<ComposerAttachment> attachments,

  /// Only a message restored after the app closed has any.
  @override required final int missingAttachmentCount,
  @override required final String? agent,
  @override required final AgentModel? agentModel,
  @override required final bool fastMode,
}) extends QueuedSessionSubmission {
  @override
  String? get command => null;

  @override
  CommandSource? get commandSource => null;
}

final class const QueuedCommandSubmission({
  @override required final String promptId,
  @override required final String text,
  @override required final String command,
  @override required final CommandSource? commandSource,
  @override required final String? agent,
  @override required final AgentModel? agentModel,
  @override required final bool fastMode,
}) extends QueuedSessionSubmission {
  @override
  ComposerInputMode get inputMode => ComposerInputMode.typed;

  /// The bridge's command paths carry only the text part, so a queued command
  /// can never hold images. Keeping that off the variant means a command
  /// submission cannot silently strip attachments on its way to the bridge.
  @override
  List<ComposerAttachment> get attachments => const [];

  @override
  int get missingAttachmentCount => 0;
}
