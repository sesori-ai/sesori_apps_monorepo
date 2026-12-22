import "package:freezed_annotation/freezed_annotation.dart";

import "command_info.dart";
import "message_handoff.dart";

part "queued_prompt.freezed.dart";

part "queued_prompt.g.dart";

/// Dispatch ownership of an accepted prompt awaiting its visible user echo.
/// Unknown peers cannot establish whether cancellation is still possible.
enum QueuedPromptDispatchState() {
  unknown,
  queued,
  dispatched,

  /// It could not be sent. The bridge keeps it until the user cancels it.
  // COMPATIBILITY 2026-12-22 (v2.0.0): Older apps parse notSent as unknown: a waiting prompt they can cancel.
  notSent,

  /// As [notSent], but the bridge ended while the harness was being given it,
  /// so nobody knows whether the harness has it.
  // COMPATIBILITY 2026-12-22 (v2.0.0): Older apps parse maybeSent as unknown: a waiting prompt they can cancel.
  maybeSent;

  /// Whether it stays as it is until the user sends it again or removes it.
  bool get waitsForUser => switch (this) {
    notSent || maybeSent => true,
    unknown || queued || dispatched => false,
  };
}

/// An accepted prompt retained until its user message becomes visible.
/// [QueuedPromptDispatchState.queued] reports pre-dispatch ownership;
/// [QueuedPromptDispatchState.unknown] still allows best-effort cancellation
/// on older peers. [QueuedPromptDispatchState.dispatched] disables that action.
/// Only a successful cancellation response confirms the prompt was cancelled.
@Freezed(fromJson: true, toJson: true)
sealed class QueuedSessionPrompt with _$QueuedSessionPrompt {
  const factory({
    /// The prompt id: client-supplied `SendPromptRequest.promptId`, or a
    /// bridge-generated fallback for clients that predate it.
    required String id,

    // COMPATIBILITY 2026-09-14 (v1.8.4): Older bridges omit dispatch ownership.
    // Retire unknown when all supported production bridges report this field.
    @JsonKey(unknownEnumValue: QueuedPromptDispatchState.unknown)
    @Default(QueuedPromptDispatchState.unknown)
    QueuedPromptDispatchState dispatchState,

    /// User-visible prompt text. Null for an attachment-only prompt — never
    /// an empty string.
    required String? text,

    /// Bare slash-command name for a command send, without the leading `/`.
    /// Null for a plain prompt.
    required String? command,

    /// Source of [command] when the bridge knows it. Null for a plain prompt
    /// and from bridges that cannot name invocations.
    @JsonKey(unknownEnumValue: CommandSource.unknown) required CommandSource? commandSource,

    /// The handoff stamp the prompt's user message will carry when the bridge
    /// sent it to send one session into another; null for every other prompt.
    /// Clients that predate it ignore the key.
    required MessageHandoff? handoff,

    /// Number of file attachments carried by the prompt.
    @Default(0) int attachmentCount,

    /// Bridge acceptance time in milliseconds since the Unix epoch.
    required int createdAt,
  }) = _QueuedSessionPrompt;

  factory fromJson(Map<String, dynamic> json) => _$QueuedSessionPromptFromJson(json);
}

/// Response body for `POST /session/queued_prompts`.
@Freezed(fromJson: true, toJson: true)
sealed class QueuedPromptResponse with _$QueuedPromptResponse {
  const factory({
    required List<QueuedSessionPrompt> data,
  }) = _QueuedPromptResponse;

  factory fromJson(Map<String, dynamic> json) => _$QueuedPromptResponseFromJson(json);
}

/// Request body for `POST /session/prompt/cancel`.
@Freezed(fromJson: true, toJson: true)
sealed class CancelQueuedPromptRequest with _$CancelQueuedPromptRequest {
  const factory({
    required String sessionId,
    required String promptId,
  }) = _CancelQueuedPromptRequest;

  factory fromJson(Map<String, dynamic> json) => _$CancelQueuedPromptRequestFromJson(json);
}

/// Request body for `POST /session/prompt/retry`, which sends a prompt listed
/// as [QueuedPromptDispatchState.notSent] or
/// [QueuedPromptDispatchState.maybeSent] again.
@Freezed(fromJson: true, toJson: true)
sealed class RetryQueuedPromptRequest with _$RetryQueuedPromptRequest {
  const factory({
    required String sessionId,
    required String promptId,
  }) = _RetryQueuedPromptRequest;

  factory fromJson(Map<String, dynamic> json) => _$RetryQueuedPromptRequestFromJson(json);
}
