import "package:sesori_shared/sesori_shared.dart";

import "../models/message_text.dart";

/// Tells what of a stored message a search can find.
class const MessageTextMapper() {
  /// What the user wrote, or what the agent replied. Null for a notice, an
  /// error, a hidden message, and a step that only thought or used tools.
  MessageText? textOf({required MessageWithParts message}) {
    final (author, text) = switch (message.info) {
      MessageUser() => (MessageAuthor.user, message.hasRenderableUserContent ? message.promptText : null),
      MessageAssistant(:final sender) => switch (sender) {
        MessageSender.agent => (
          MessageAuthor.agent,
          message.parts.whereType<MessagePartText>().map((part) => part.text).join("\n"),
        ),
        MessageSender.system || MessageSender.sesori || MessageSender.unknown => (MessageAuthor.agent, null),
      },
      MessageError() => (MessageAuthor.agent, null),
    };
    return text == null || text.isEmpty ? null : (messageId: message.info.id, author: author, text: text);
  }
}
