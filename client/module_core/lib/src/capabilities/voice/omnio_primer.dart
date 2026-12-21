import "package:sesori_shared/sesori_shared.dart";

/// How many chat messages the primer carries at most.
const int omnioPrimerMaxMessages = 6;

/// How long one primer message may be, in characters.
const int omnioPrimerMaxMessageLength = 2000;

/// The primer Omnio starts from: the newest chat messages, oldest first, as
/// text, ending on an Orchestrator message. With the user speaking first, a
/// trailing user message would merge with the user's first words.
///
/// [messages] is a transcript page, oldest first. Messages without text, such
/// as tool-only turns and errors, are left out.
List<OmnioPrimerMessage> buildOmnioPrimer({required List<MessageWithParts> messages}) {
  final primer = <OmnioPrimerMessage>[];
  for (final message in messages) {
    final role = switch (message.info) {
      MessageUser() => OmnioPrimerRole.user,
      MessageAssistant() => OmnioPrimerRole.assistant,
      MessageError() => null,
    };
    if (role == null) continue;
    final text = omnioMessageText(message: message);
    if (text.isEmpty) continue;
    primer.add(
      OmnioPrimerMessage(
        role: role,
        text: text.length > omnioPrimerMaxMessageLength ? text.substring(0, omnioPrimerMaxMessageLength) : text,
      ),
    );
  }
  final lastReply = primer.lastIndexWhere((message) => message.role == OmnioPrimerRole.assistant);
  if (lastReply < 0) return const [];
  final end = lastReply + 1;
  return primer.sublist(end > omnioPrimerMaxMessages ? end - omnioPrimerMaxMessages : 0, end);
}

/// [message]'s text parts, trimmed and joined; empty for a tool-only turn.
String omnioMessageText({required MessageWithParts message}) => message.parts
    .whereType<MessagePartText>()
    .map((part) => part.text.trim())
    .where((text) => text.isNotEmpty)
    .join("\n\n");
