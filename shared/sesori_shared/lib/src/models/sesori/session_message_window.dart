import "package:freezed_annotation/freezed_annotation.dart";

import "message_part.dart";
import "message_with_parts.dart";
import "session_prompt_index.dart";

part "session_message_window.freezed.dart";
part "session_message_window.g.dart";

/// The body of `POST /session/messages/window`: up to [limit] stored messages
/// at [position], which need not reach the newest one.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class SessionMessageWindowRequest with _$SessionMessageWindowRequest {
  const factory({
    required String sessionId,
    required int limit,
    required SessionMessageWindowPosition position,
    required MessageAttachmentDelivery attachmentDelivery,
    required ToolOutputDelivery toolOutputDelivery,
  }) = _SessionMessageWindowRequest;

  factory fromJson(Map<String, dynamic> json) => _$SessionMessageWindowRequestFromJson(json);
}

/// Where a window of messages lies. A bridge refuses a kind it doesn't know,
/// since any other window would be the wrong one.
@Freezed(unionKey: "kind", fromJson: true, toJson: true, copyWith: false)
sealed class SessionMessageWindowPosition with _$SessionMessageWindowPosition {
  /// The message at [seq] with about half the window before it. When that
  /// message is gone, the place where it would be.
  @FreezedUnionValue("around")
  const factory around({required int seq}) = SessionMessageWindowAround;

  /// The closest messages newer than [seq], a window's `newerCursor`.
  @FreezedUnionValue("after")
  const factory after({required int seq}) = SessionMessageWindowAfter;

  factory fromJson(Map<String, dynamic> json) => _$SessionMessageWindowPositionFromJson(json);
}

/// A window of the session's messages, oldest first.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class SessionMessageWindowResponse with _$SessionMessageWindowResponse {
  const factory({
    required List<MessageWithParts> messages,

    /// The `before` of `POST /session/messages` for the messages above the
    /// window; null at the start of the history.
    required int? olderCursor,

    /// Null when the window reaches the newest message.
    required int? newerCursor,

    /// How many of the session's user messages are older than [messages].
    required int userMessagesBefore,

    /// The newest prompt older than [messages].
    required SessionPromptBefore promptBefore,
  }) = _SessionMessageWindowResponse;

  factory fromJson(Map<String, dynamic> json) => _$SessionMessageWindowResponseFromJson(json);
}
