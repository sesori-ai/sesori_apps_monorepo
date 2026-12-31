import "package:sesori_shared/sesori_shared.dart";

/// The most UTF-16 code units an index entry's preview carries.
const promptIndexPreviewLength = 300;

/// One stored message with its position in the session's history.
typedef SequencedMessage = ({int seq, MessageWithParts message});

/// Builds a session's prompt index from its stored history.
class const PromptIndexMapper() {
  /// The prompt index of a whole transcript, oldest first: one entry per
  /// rendered user message, kinded by the shared [splitPromptTurns] rule.
  ///
  /// [messages] must be the session's history in `seq` order, complete or from
  /// a prompt that opened a turn on, so the fold sees every turn. The numbers go
  /// on from [userMessagesBefore], how many user messages are older. A prompt in
  /// the leading segment is an opener, as the app lists it.
  /// [turnEndMessageIds] end turns as the transcript does, so a prompt after
  /// a bridge stop opens a new turn here too.
  List<SessionPromptIndexEntry> indexOf({
    required List<SequencedMessage> messages,
    required int userMessagesBefore,
    required Set<String> turnEndMessageIds,
  }) {
    final openerIdByMessageId = <String, String>{
      for (final segment in splitPromptTurns(
        messages: [for (final entry in messages) entry.message],
        turnEndMessageIds: turnEndMessageIds,
      ))
        if (segment case PromptSegment(:final opener))
          for (final message in segment.messages) message.info.id: opener.info.id,
    };
    final entries = <SessionPromptIndexEntry>[];
    var number = userMessagesBefore;
    for (final (:seq, :message) in messages) {
      if (message.info is! MessageUser) continue;
      // A hidden user message still takes a number, as the page count does.
      number++;
      if (!message.hasRenderableUserContent) continue;
      final messageId = message.info.id;
      final createdAt = message.info.time?.created;
      final preview = _previewOf(text: message.promptText);
      final invocation = _invocationOf(info: message.info);
      entries.add(switch (openerIdByMessageId[messageId]) {
        final openerId? when openerId != messageId => SessionPromptIndexEntry.followUp(
          messageId: messageId,
          seq: seq,
          number: number,
          createdAt: createdAt,
          preview: preview,
          openerMessageId: openerId,
          invocation: invocation,
        ),
        _ => SessionPromptIndexEntry.opener(
          messageId: messageId,
          seq: seq,
          number: number,
          createdAt: createdAt,
          preview: preview,
          invocation: invocation,
        ),
      });
    }
    return entries;
  }

  /// The first of [userMessages] the transcript shows. They are the user
  /// messages right before a page, newest first, of [userMessagesBefore] in all.
  SessionPromptBefore promptBefore({
    required Iterable<SequencedMessage> userMessages,
    required int userMessagesBefore,
  }) {
    for (final (index, (:seq, :message)) in userMessages.indexed) {
      if (!message.hasRenderableUserContent) continue;
      final info = message.info;
      return SessionPromptBefore.prompt(
        messageId: info.id,
        seq: seq,
        number: userMessagesBefore - index,
        createdAt: info.time?.created,
        preview: _previewOf(text: message.promptText),
        invocation: _invocationOf(info: info),
      );
    }
    return const SessionPromptBefore.none();
  }

  CommandInvocation? _invocationOf({required Message info}) => switch (info) {
    MessageUser(:final invocation) => invocation,
    MessageAssistant() || MessageError() => null,
  };

  /// [text] without leading whitespace, cut to [promptIndexPreviewLength] code
  /// units without splitting a surrogate pair; null when nothing is left.
  String? _previewOf({required String? text}) {
    final trimmed = text?.trimLeft();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length <= promptIndexPreviewLength) return trimmed;
    final lastKept = trimmed.codeUnitAt(promptIndexPreviewLength - 1);
    final isLeadSurrogate = lastKept >= 0xD800 && lastKept <= 0xDBFF;
    return trimmed.substring(0, isLeadSurrogate ? promptIndexPreviewLength - 1 : promptIndexPreviewLength);
  }
}
