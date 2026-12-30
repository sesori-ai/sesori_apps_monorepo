import "dart:math" as math;

import "package:sesori_shared/sesori_shared.dart";

import "../foundation/models/composer/composer_attachment.dart";
import "../foundation/models/composer/composer_draft.dart";
import "../foundation/models/composer/queued_session_submission.dart";

/// A queued message going back into the composer: its words, or null when it
/// carries only images, and its images.
typedef ReturnedPrompt = ({String promptId, ComposerDraft? draft, List<ComposerAttachment> attachments});

/// Pure edit transformations for composer text and voice-origin spans.
final class const ComposerDraftCalculator() {
  ComposerDraft applyTypedEdit({
    required ComposerDraft draft,
    required String newText,
    required ({int start, int end})? previousSelection,
    required ({int start, int end})? currentSelection,
  }) {
    if (draft.text == newText) return draft;
    if (newText.trim().isEmpty) return ComposerDraft.typed(text: newText);

    final selection = previousSelection;
    if (selection != null &&
        selection.start >= 0 &&
        selection.end >= selection.start &&
        selection.end <= draft.text.length) {
      if (selection.start == selection.end) {
        final caretResult = _applyCollapsedCaretEdit(
          draft: draft,
          newText: newText,
          previousCaret: selection.start,
          currentSelection: currentSelection,
        );
        if (caretResult != null) return caretResult;
      }
      final prefix = draft.text.substring(0, selection.start);
      final suffix = draft.text.substring(selection.end);
      final replacementLength = newText.length - prefix.length - suffix.length;
      if (replacementLength >= 0 && newText.startsWith(prefix) && newText.endsWith(suffix)) {
        return replaceTyped(
          draft: draft,
          start: selection.start,
          end: selection.end,
          replacement: newText.substring(selection.start, selection.start + replacementLength),
        );
      }
    }

    var prefixLength = 0;
    while (prefixLength < draft.text.length &&
        prefixLength < newText.length &&
        draft.text.codeUnitAt(prefixLength) == newText.codeUnitAt(prefixLength)) {
      prefixLength++;
    }

    var suffixLength = 0;
    while (suffixLength < draft.text.length - prefixLength &&
        suffixLength < newText.length - prefixLength &&
        draft.text.codeUnitAt(draft.text.length - suffixLength - 1) ==
            newText.codeUnitAt(newText.length - suffixLength - 1)) {
      suffixLength++;
    }

    return replaceTyped(
      draft: draft,
      start: prefixLength,
      end: draft.text.length - suffixLength,
      replacement: newText.substring(prefixLength, newText.length - suffixLength),
    );
  }

  ComposerDraft? _applyCollapsedCaretEdit({
    required ComposerDraft draft,
    required String newText,
    required int previousCaret,
    required ({int start, int end})? currentSelection,
  }) {
    final current = currentSelection;
    if (current == null || current.start != current.end || current.start < 0 || current.start > newText.length) {
      return null;
    }
    final delta = newText.length - draft.text.length;
    if (delta > 0 && current.start == previousCaret + delta) {
      return _validatedTypedReplacement(
        draft: draft,
        newText: newText,
        start: previousCaret,
        end: previousCaret,
      );
    }
    if (delta < 0) {
      final deletedLength = -delta;
      if (current.start == previousCaret - deletedLength) {
        return _validatedTypedReplacement(
          draft: draft,
          newText: newText,
          start: current.start,
          end: previousCaret,
        );
      }
      if (current.start == previousCaret) {
        return _validatedTypedReplacement(
          draft: draft,
          newText: newText,
          start: previousCaret,
          end: previousCaret + deletedLength,
        );
      }
    }
    return null;
  }

  ComposerDraft? _validatedTypedReplacement({
    required ComposerDraft draft,
    required String newText,
    required int start,
    required int end,
  }) {
    if (start < 0 || end < start || end > draft.text.length) return null;
    final replacementLength = newText.length - (draft.text.length - (end - start));
    if (replacementLength < 0 || start + replacementLength > newText.length) return null;
    final prefix = draft.text.substring(0, start);
    final suffix = draft.text.substring(end);
    if (!newText.startsWith(prefix) || !newText.endsWith(suffix)) return null;
    return replaceTyped(
      draft: draft,
      start: start,
      end: end,
      replacement: newText.substring(start, start + replacementLength),
    );
  }

  ComposerDraft trim({required ComposerDraft draft}) {
    var result = draft;
    final trimmedRightLength = result.text.trimRight().length;
    if (trimmedRightLength != result.text.length) {
      result = replaceTyped(
        draft: result,
        start: trimmedRightLength,
        end: result.text.length,
        replacement: "",
      );
    }
    final leadingWhitespaceLength = result.text.length - result.text.trimLeft().length;
    if (leadingWhitespaceLength != 0) {
      result = replaceTyped(
        draft: result,
        start: 0,
        end: leadingWhitespaceLength,
        replacement: "",
      );
    }
    return result;
  }

  ComposerDraft replaceTyped({
    required ComposerDraft draft,
    required int start,
    required int end,
    required String replacement,
  }) => _replace(
    draft: draft,
    start: start,
    end: end,
    replacement: replacement,
    replacementIsVoice: false,
  );

  /// The words of a queued [submission] as the composer held them, or null
  /// for one that carries only images.
  ComposerDraft? submissionDraft({required QueuedSessionSubmission submission}) {
    final text = submission.plainText;
    if (text == null) return null;
    return submission.command == null && submission.inputMode == ComposerInputMode.voiceAssisted
        ? ComposerDraft(
            text: text,
            voiceSpans: [VoiceOriginSpan(start: 0, end: text.length)],
          )
        : ComposerDraft.typed(text: text);
  }

  /// The [prompt] a bridge queue lists as a message of this app's own, to be
  /// sent with what the composer shows, as the list does not say what it was
  /// sent with. [attachments] are those the app still has.
  QueuedSessionSubmission bridgePromptSubmission({
    required QueuedSessionPrompt prompt,
    required List<ComposerAttachment> attachments,
    required String? agent,
    required AgentModel? agentModel,
    required bool fastMode,
  }) {
    final text = prompt.text ?? "";
    if (prompt.command case final command?) {
      return QueuedSessionSubmission.command(
        promptId: prompt.id,
        text: text,
        command: command,
        commandSource: prompt.commandSource,
        agent: agent,
        agentModel: agentModel,
        fastMode: fastMode,
      );
    }
    final words = unwrapDictatedText(text: text);
    final dictated = words != text && words.isNotEmpty;
    return QueuedSessionSubmission.text(
      promptId: prompt.id,
      text: dictated ? words : text,
      inputMode: dictated ? ComposerInputMode.voiceAssisted : ComposerInputMode.typed,
      attachments: attachments,
      missingAttachmentCount: math.max(0, prompt.attachmentCount - attachments.length),
      agent: agent,
      agentModel: agentModel,
      fastMode: fastMode,
    );
  }

  /// The words of a bridge-queued [prompt], with a dictated one's marker taken
  /// off again, or null for one that carries only attachments.
  ComposerDraft? bridgePromptDraft({required QueuedSessionPrompt prompt}) =>
      switch ((command: prompt.command, text: prompt.text)) {
        (command: null, text: null) => null,
        (:final String command, text: null) => ComposerDraft.typed(text: "/$command"),
        (:final String command, :final String text) => ComposerDraft.typed(text: "/$command $text"),
        (command: null, :final String text) => switch (unwrapDictatedText(text: text)) {
          final words when words == text || words.isEmpty => ComposerDraft.typed(text: text),
          final words => ComposerDraft(
            text: words,
            voiceSpans: [VoiceOriginSpan(start: 0, end: words.length)],
          ),
        },
      };

  /// [prompts] once per promptId, in the order each first appears. Several
  /// owners can list one message; the bridge lists a launch follow-up's images
  /// by count only while the launch's submission holds them, so a kept entry
  /// without images takes the first later entry's.
  List<ReturnedPrompt> uniqueReturned({required List<ReturnedPrompt> prompts}) {
    final byId = <String, ReturnedPrompt>{};
    for (final prompt in prompts) {
      final promptId = prompt.promptId;
      switch (byId[promptId]) {
        case null:
          byId[promptId] = prompt;
        case final kept when kept.attachments.isEmpty && prompt.attachments.isNotEmpty:
          byId[promptId] = (promptId: promptId, draft: kept.draft, attachments: prompt.attachments);
        case _:
          break;
      }
    }
    return [...byId.values];
  }

  /// [args], the composer's words under a staged [command], as the literal
  /// "/command args" text, so dictated arguments keep their spans.
  ComposerDraft typedCommand({required String command, required ComposerDraft args}) {
    final trimmed = trim(draft: args);
    if (trimmed.text.isEmpty) return ComposerDraft.typed(text: "/$command");
    return replaceTyped(draft: trimmed, start: 0, end: 0, replacement: "/$command ");
  }

  /// [drafts] in order as one draft, a blank line between each, so every
  /// draft keeps its voice spans at its new offset. Blank drafts add nothing.
  ComposerDraft joinParagraphs({required List<ComposerDraft> drafts}) {
    final text = StringBuffer();
    final voiceSpans = <VoiceOriginSpan>[];
    for (final draft in drafts) {
      if (draft.text.trim().isEmpty) continue;
      if (text.isNotEmpty) text.write("\n\n");
      final offset = text.length;
      for (final span in draft.voiceSpans) {
        voiceSpans.add(VoiceOriginSpan(start: offset + span.start, end: offset + span.end));
      }
      text.write(draft.text);
    }
    return ComposerDraft(text: text.toString(), voiceSpans: voiceSpans);
  }

  /// [restored], the words of returned messages, put back into [held], the
  /// composer's draft, so everything returned stays oldest first: after
  /// [restoredPrefix], what earlier returns put at the draft's front, while
  /// [held] still starts with it, and otherwise ahead of all of [held]. Also
  /// gives the draft's returned front, for the next return to go after.
  ({ComposerDraft draft, String restoredPrefix}) restoreParagraphs({
    required ComposerDraft held,
    required String restoredPrefix,
    required List<ComposerDraft> restored,
  }) {
    final prefixEnd = restoredPrefix.length;
    if (!_keepsPrefix(held: held, restoredPrefix: restoredPrefix)) {
      final front = joinParagraphs(drafts: restored);
      return (draft: joinParagraphs(drafts: [front, held]), restoredPrefix: front.text);
    }
    final earlier = replaceTyped(draft: held, start: prefixEnd, end: held.text.length, replacement: "");
    final restEnd = held.text.length == prefixEnd ? prefixEnd : prefixEnd + 2;
    final rest = replaceTyped(draft: held, start: 0, end: restEnd, replacement: "");
    final front = joinParagraphs(drafts: [earlier, ...restored]);
    return (draft: joinParagraphs(drafts: [front, rest]), restoredPrefix: front.text);
  }

  /// [restoreParagraphs] for a composer whose [args] are the arguments of a
  /// staged [command], spelled out as literal "/command args" text. A command
  /// staged after earlier returns holds them in [args], so a later return goes
  /// after them there; otherwise it goes ahead of the literal command.
  ({ComposerDraft draft, String restoredPrefix}) restoreParagraphsUnderCommand({
    required String command,
    required ComposerDraft args,
    required String restoredPrefix,
    required List<ComposerDraft> restored,
  }) {
    if (!_keepsPrefix(held: args, restoredPrefix: restoredPrefix)) {
      return restoreParagraphs(
        held: typedCommand(command: command, args: args),
        restoredPrefix: restoredPrefix,
        restored: restored,
      );
    }
    final inArgs = restoreParagraphs(held: args, restoredPrefix: restoredPrefix, restored: restored);
    final draft = typedCommand(command: command, args: inArgs.draft);
    final prefix = typedCommand(
      command: command,
      args: ComposerDraft.typed(text: inArgs.restoredPrefix),
    ).text;
    return (draft: draft, restoredPrefix: draft.text.startsWith(prefix) ? prefix : "");
  }

  /// Whether [held] still starts with [restoredPrefix] as a paragraph of its own.
  bool _keepsPrefix({required ComposerDraft held, required String restoredPrefix}) =>
      restoredPrefix.isNotEmpty &&
      held.text.startsWith(restoredPrefix) &&
      (held.text.length == restoredPrefix.length || held.text.startsWith("\n\n", restoredPrefix.length));

  ComposerDraft appendVoiceTranscript({
    required ComposerDraft draft,
    required String transcript,
  }) {
    if (transcript.isEmpty) return draft;
    final separator = draft.text.isNotEmpty && !draft.text.endsWith(" ") ? " " : "";
    final withSeparator = separator.isEmpty
        ? draft
        : replaceTyped(
            draft: draft,
            start: draft.text.length,
            end: draft.text.length,
            replacement: separator,
          );
    return _replace(
      draft: withSeparator,
      start: withSeparator.text.length,
      end: withSeparator.text.length,
      replacement: transcript,
      replacementIsVoice: true,
    );
  }

  ComposerDraft _replace({
    required ComposerDraft draft,
    required int start,
    required int end,
    required String replacement,
    required bool replacementIsVoice,
  }) {
    if (start < 0 || end < start || end > draft.text.length) {
      throw RangeError.range(end, start, draft.text.length, "end");
    }

    final delta = replacement.length - (end - start);
    final transformed = <VoiceOriginSpan>[];
    for (final span in draft.voiceSpans) {
      if (span.end <= start) {
        transformed.add(span);
        continue;
      }
      if (span.start >= end) {
        transformed.add(VoiceOriginSpan(start: span.start + delta, end: span.end + delta));
        continue;
      }
      if (span.start < start) {
        transformed.add(VoiceOriginSpan(start: span.start, end: start));
      }
      if (span.end > end) {
        transformed.add(
          VoiceOriginSpan(
            start: start + replacement.length,
            end: span.end + delta,
          ),
        );
      }
    }
    if (replacementIsVoice && replacement.isNotEmpty) {
      transformed.add(VoiceOriginSpan(start: start, end: start + replacement.length));
    }
    transformed.sort((a, b) => a.start.compareTo(b.start));

    final compact = <VoiceOriginSpan>[];
    for (final span in transformed) {
      if (compact.isEmpty || span.start > compact.last.end) {
        compact.add(span);
      } else {
        final previous = compact.removeLast();
        compact.add(
          VoiceOriginSpan(
            start: previous.start,
            end: span.end > previous.end ? span.end : previous.end,
          ),
        );
      }
    }

    return ComposerDraft(
      text: draft.text.replaceRange(start, end, replacement),
      voiceSpans: compact,
    );
  }
}
