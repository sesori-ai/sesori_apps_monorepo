import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

typedef _StreamingPart = ({String messageId, MessagePart Function(String text) withText, StringBuffer text});

/// The text and reasoning each running reply has streamed so far, which the
/// chat history stores only once a part is finished.
///
/// A part starts with its empty announcement, grows with each delta, and is
/// dropped when its full text arrives, it is removed or the turn ends.
class StreamingTextService() {
  final Map<String, Map<String, _StreamingPart>> _parts = {};
  // Synchronous, so a served part enters the event queue at the exact text it
  // was read at: every earlier delta before it, every later one behind it.
  final StreamController<MessagePart> _servedParts = StreamController<MessagePart>.broadcast(sync: true);

  /// Each part [withTextSoFar] served, to be sent as a part update.
  ///
  /// A client replays the deltas it received while loading onto the page it
  /// loaded, although the page already holds them. This update, queued behind
  /// those deltas, sets the part back to the text the next delta continues.
  Stream<MessagePart> get servedParts => _servedParts.stream;

  /// Follows [event]; call it as the event joins the clients' queues.
  void observe({required SesoriSseEvent event}) {
    if (event case SesoriMessagePartDelta(:final sessionID, :final partID, :final delta)) {
      _parts[sessionID]?[partID]?.text.write(delta);
    } else if (event case SesoriMessagePartUpdated(:final part)) {
      if (part case MessagePartText(text: "")) {
        _start(
          part: part,
          withText: (text) => part.copyWith(text: text),
        );
      } else if (part case MessagePartReasoning(text: "")) {
        _start(
          part: part,
          withText: (text) => part.copyWith(text: text),
        );
      } else {
        _parts[part.sessionID]?.remove(part.id);
      }
    } else if (event case SesoriMessagePartRemoved(:final sessionID, :final partID)) {
      _parts[sessionID]?.remove(partID);
    } else if (event case SesoriMessageRemoved(:final sessionID, :final messageID)) {
      _parts[sessionID]?.removeWhere((_, streaming) => streaming.messageId == messageID);
    } else if (event case SesoriSessionStatus(:final sessionID, status: SessionStatusIdle())) {
      _parts.remove(sessionID);
    } else if (event case SesoriSessionDeleted(:final info)) {
      _parts.remove(info.id);
    }
  }

  /// [messages] of [sessionId] with the text streamed so far in place of the
  /// empty parts the store holds. Call it last, as the answer is returned: a
  /// delta that arrives in between would be missing from it.
  List<MessageWithParts> withTextSoFar({required String sessionId, required List<MessageWithParts> messages}) {
    final streaming = _parts[sessionId];
    if (streaming == null || streaming.isEmpty) return messages;
    return [
      for (final message in messages)
        message.copyWith(
          parts: streaming.values
              .where((part) => part.messageId == message.info.id && part.text.isNotEmpty)
              .map((part) => part.withText(part.text.toString()))
              .fold(message.parts, (parts, part) => _serve(parts: parts, served: part)),
        ),
    ];
  }

  Future<void> dispose() => _servedParts.close();

  void _start({required MessagePart part, required MessagePart Function(String text) withText}) {
    (_parts[part.sessionID] ??= {})[part.id] = (messageId: part.messageID, withText: withText, text: StringBuffer());
  }

  List<MessagePart> _serve({required List<MessagePart> parts, required MessagePart served}) {
    _servedParts.add(served);
    final index = parts.indexWhere((part) => part.id == served.id);
    return index < 0 ? [...parts, served] : ([...parts]..[index] = served);
  }
}
