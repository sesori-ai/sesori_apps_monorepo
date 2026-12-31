import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

import "session_detail_resolvers.dart";
import "transcript_turns.dart";

/// Where a listed prompt's content comes from.
@immutable
sealed class const TranscriptPromptSource();

/// A prompt the transcript has loaded.
final class const TranscriptPromptLoaded({
  /// The prompt's whole text, else its first attachment's name; null when it
  /// has neither.
  required final String? fullText,
}) extends TranscriptPromptSource;

/// A prompt only the bridge's prompt index knows, older than the loaded
/// range; loading through [seq] brings it into the transcript.
final class const TranscriptPromptUnloaded({
  required final int seq,

  /// The start of the prompt's text, else its first attachment's name; null
  /// when it has neither.
  required final String? preview,
}) extends TranscriptPromptSource;

/// One of the user's own prompts, as the Prompts screen lists it.
@immutable
sealed class const TranscriptPromptEntry({
  required final String messageId,

  /// The source text's first line that holds more than whitespace, trimmed,
  /// for a one-line row; null when there is none. For an [invocation], the
  /// first such line of its arguments.
  required final String? text,

  /// The command, skill or MCP prompt the prompt ran, as the bridge named it;
  /// null for any other prompt.
  required final CommandInvocation? invocation,

  required final TranscriptPromptSource source,

  /// When the prompt was sent, in milliseconds since the epoch; null when
  /// nothing observed it.
  required final int? createdAt,

  /// Midnight of the local day the row groups under; null for the undated
  /// group.
  required final DateTime? dayKey,

  /// Its position among all the session's user messages, from 1; null when
  /// the bridge sent no count to start from.
  required final int? number,
}) {
  /// The text search matches: the whole prompt when loaded, else its preview.
  String? get searchText => switch (source) {
    TranscriptPromptLoaded(:final fullText) => fullText,
    TranscriptPromptUnloaded(:final preview) => preview,
  };
}

/// A prompt that opened a turn, or one before the first turn opened.
final class const TranscriptPromptOpener({
  required super.messageId,
  required super.text,
  required super.invocation,
  required super.source,
  required super.createdAt,
  required super.dayKey,
  required super.number,
}) extends TranscriptPromptEntry;

/// A prompt that joined the turn [openerMessageId] opened, such as one sent
/// while that turn ran.
final class const TranscriptPromptFollowUp({
  required super.messageId,
  required super.text,
  required super.invocation,
  required super.source,
  required super.createdAt,
  required super.dayKey,
  required super.number,
  required final String openerMessageId,
}) extends TranscriptPromptEntry;

/// The listed prompts, oldest first in the transcript's own order, each
/// follow-up after the prompt it belongs to.
final class const TranscriptPromptList({
  required final List<TranscriptPromptEntry> entries,

  /// Whether the bridge's prompt index built the list, so it holds every
  /// prompt in the history rather than only the loaded ones.
  required final bool isIndexed,
}) {
  /// Whether any listed prompt has a time; a session nothing ever timed shows
  /// no time column and no day headers.
  bool get hasTimes => entries.any((entry) => entry.createdAt != null);

  int get promptCount => entries.length;
}

/// Lists the user's rendered prompts for the Prompts screen.
///
/// Pure and stateless like [TranscriptTurnBuilder], over the same messages the
/// transcript renders. One oldest-first pass sets both the order and the
/// numbers, so nothing is reordered afterwards.
class const TranscriptPromptListBuilder() {
  /// Lists [entries] alone, a gapless stretch of the bridge's prompt index
  /// that no transcript has loaded.
  TranscriptPromptList ofIndex({required List<SessionPromptIndexEntry> entries}) => build(
    messages: const [],
    turns: const TranscriptTurnBuilder().build(
      messages: const [],
      hasOlderMessages: true,
      turnEndMessageIds: const {},
    ),
    userMessagesBefore: null,
    promptBefore: null,
    index: entries,
    olderMessagesCursor: switch (entries.lastOrNull) {
      SessionPromptIndexEntry(:final seq) => seq + 1,
      null => null,
    },
  );

  TranscriptPromptList build({
    required List<MessageWithParts> messages,

    /// [TranscriptTurnBuilder]'s turns for [messages], which decide which
    /// prompts are follow-ups.
    required TranscriptTurns turns,

    /// How many user messages precede [messages] in the session; null when
    /// the bridge did not say, which leaves every row unnumbered.
    required int? userMessagesBefore,

    /// The newest prompt older than [messages], listed before the loaded ones
    /// until [index] lists them all.
    required SessionPromptBefore? promptBefore,

    /// The bridge's prompt index over the whole history, or null to list only
    /// the loaded prompts and [promptBefore]. When present it decides every listed prompt's
    /// kind, number and time, since it folds the whole history while
    /// [turns] can misread the loaded range's first prompt.
    required List<SessionPromptIndexEntry>? index,

    /// The lowest `seq` [messages] covers, or null when they start the
    /// history: an indexed prompt below it is unloaded, and one at or above
    /// it that [messages] lacks is no longer shown.
    required int? olderMessagesCursor,
  }) {
    final loaded = _loadedEntries(messages: messages, turns: turns, userMessagesBefore: userMessagesBefore);
    if (index == null) {
      final before = switch (promptBefore) {
        SessionPromptBeforePage(
          :final messageId,
          :final seq,
          :final number,
          :final createdAt,
          :final preview,
          :final invocation,
        ) =>
          TranscriptPromptOpener(
            messageId: messageId,
            text: _rowText(invocation: invocation, text: preview),
            invocation: invocation,
            source: TranscriptPromptUnloaded(seq: seq, preview: preview),
            createdAt: createdAt,
            dayKey: createdAt == null ? null : _dayOf(createdAt: createdAt),
            number: number,
          ),
        SessionPromptBeforeNone() || null => null,
      };
      return TranscriptPromptList(entries: List.unmodifiable([?before, ...loaded]), isIndexed: false);
    }

    final loadedById = {for (final entry in loaded) entry.messageId: entry};
    final entries = <TranscriptPromptEntry>[];
    final dayKeyByOpenerId = <String, DateTime?>{};
    for (final indexed in index) {
      final loadedEntry = loadedById[indexed.messageId];
      // The run a row shows, which its text then follows.
      final invocation = loadedEntry?.invocation ?? indexed.invocation;
      final TranscriptPromptSource source;
      final String? text;
      if (loadedEntry != null) {
        source = loadedEntry.source;
        text = _rowText(invocation: invocation, text: loadedEntry.text);
      } else if (olderMessagesCursor != null && indexed.seq < olderMessagesCursor) {
        source = TranscriptPromptUnloaded(seq: indexed.seq, preview: indexed.preview);
        text = _rowText(invocation: invocation, text: indexed.preview);
      } else {
        continue;
      }
      final ownDay = switch (indexed.createdAt) {
        final createdAt? => _dayOf(createdAt: createdAt),
        null => null,
      };
      switch (indexed) {
        case SessionPromptIndexOpener():
          dayKeyByOpenerId[indexed.messageId] = ownDay;
          entries.add(
            TranscriptPromptOpener(
              messageId: indexed.messageId,
              text: text,
              invocation: invocation,
              source: source,
              createdAt: indexed.createdAt,
              dayKey: ownDay,
              number: indexed.number,
            ),
          );
        case SessionPromptIndexFollowUp(:final openerMessageId):
          entries.add(
            TranscriptPromptFollowUp(
              messageId: indexed.messageId,
              text: text,
              invocation: invocation,
              source: source,
              createdAt: indexed.createdAt,
              // An undated follow-up belongs to its turn's day.
              dayKey: ownDay ?? dayKeyByOpenerId[openerMessageId],
              number: indexed.number,
              openerMessageId: openerMessageId,
            ),
          );
      }
    }
    // Prompts sent after the index was fetched, as the loaded range reads them.
    final indexedIds = {for (final indexed in index) indexed.messageId};
    entries.addAll(loaded.where((entry) => !indexedIds.contains(entry.messageId)));
    return TranscriptPromptList(entries: List.unmodifiable(entries), isIndexed: true);
  }

  /// The unloaded prompt to pin above the rendered messages [turns] split,
  /// while they start inside its turn: [promptBefore] them, or, from a bridge
  /// that does not send it, the last [index] entry before the first prompt they
  /// hold. Null when they start with a prompt or at the start of the history.
  ///
  /// It reads where the rendered messages start rather than the transcript's
  /// cursor, so a list still showing what it froze while the reader scrolled
  /// back pins the prompt above what it shows.
  SessionPromptBeforePage? pinAbove({
    required TranscriptTurns turns,
    required SessionPromptBefore? promptBefore,
    required List<SessionPromptIndexEntry>? index,
  }) {
    if (turns.turns.firstOrNull is! TranscriptPartialTurn) return null;
    switch (promptBefore) {
      case final SessionPromptBeforePage before:
        return before;
      case SessionPromptBeforeNone():
        return null;
      case null:
        if (index == null) return null;
        final firstLoaded = index.indexWhere((entry) => turns.turnIndexByMessageId.containsKey(entry.messageId));
        final entry = (firstLoaded < 0 ? index : index.take(firstLoaded)).lastOrNull;
        if (entry == null) return null;
        return SessionPromptBeforePage(
          messageId: entry.messageId,
          seq: entry.seq,
          number: entry.number,
          createdAt: entry.createdAt,
          preview: entry.preview,
          invocation: entry.invocation,
        );
    }
  }

  List<TranscriptPromptEntry> _loadedEntries({
    required List<MessageWithParts> messages,
    required TranscriptTurns turns,
    required int? userMessagesBefore,
  }) {
    final entries = <TranscriptPromptEntry>[];
    final dayKeyByOpenerId = <String, DateTime?>{};
    var userMessages = 0;
    for (final message in messages) {
      final info = message.info;
      if (info is! MessageUser) continue;
      // A hidden user message still takes a number, as the bridge counts it.
      userMessages++;
      if (!message.hasRenderableUserContent) continue;

      final id = info.id;
      final createdAt = info.time?.created;
      final fullText = message.promptText;
      final invocation = info.invocation;
      final text = _rowText(invocation: invocation, text: fullText);
      final source = TranscriptPromptLoaded(fullText: fullText);
      final number = userMessagesBefore == null ? null : userMessagesBefore + userMessages;
      final ownDay = createdAt == null ? null : _dayOf(createdAt: createdAt);
      final turnIndex = turns.turnIndexByMessageId[id];
      // Before the first prompt there is no turn to be a child of.
      final turn = turnIndex == null ? null : turns.turns[turnIndex];
      if (turn case TranscriptPromptTurn(:final opener) when opener.info.id != id) {
        entries.add(
          TranscriptPromptFollowUp(
            messageId: id,
            text: text,
            invocation: invocation,
            source: source,
            createdAt: createdAt,
            // An undated follow-up belongs to its turn's day.
            dayKey: ownDay ?? dayKeyByOpenerId[opener.info.id],
            number: number,
            openerMessageId: opener.info.id,
          ),
        );
      } else {
        dayKeyByOpenerId[id] = ownDay;
        entries.add(
          TranscriptPromptOpener(
            messageId: id,
            text: text,
            invocation: invocation,
            source: source,
            createdAt: createdAt,
            dayKey: ownDay,
            number: number,
          ),
        );
      }
    }
    return entries;
  }

  /// A row's one line: an invocation's arguments, else the prompt's [text].
  static String? _rowText({required CommandInvocation? invocation, required String? text}) {
    final shown = invocation == null ? text : invocation.arguments;
    return shown == null ? null : firstNonBlankLine(text: shown);
  }

  static DateTime _dayOf({required int createdAt}) {
    final local = DateTime.fromMillisecondsSinceEpoch(createdAt);
    return DateTime(local.year, local.month, local.day);
  }
}
