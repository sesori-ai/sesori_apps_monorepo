import "dart:convert";

import "package:meta/meta.dart" show immutable;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show sesoriMcpServerName;

const _marker = "[SYSTEM CONTEXT — IMPORTANT]";
const _terminator = "\n---";
final _tokenPrefix = RegExp(r"^\S+ $");
final _leadingLineBreaks = RegExp(r"^[\r\n]+");

/// The bridge-owned note that opens a dedicated-worktree session's first
/// prompt or command arguments. [stripSystemContext] hides it again wherever
/// user text surfaces, so the notes and the strip stay together here.
String buildWorktreeSystemContext({required String worktreePath, required String baseBranch}) {
  return '''
$_marker
A dedicated git worktree has been created for this session:
- Worktree path: $worktreePath
- Based on: $baseBranch

This worktree is on a detached HEAD at the latest commit of $baseBranch. Before your first commit, create a branch for this task, named as this repository's instructions say, or after the work.

IMPORTANT: Perform all work for this task in this dedicated worktree. You may switch branches or create additional branches here as needed. Do NOT create another worktree or working directory — even if other instructions suggest it.

---
''';
}

/// The bridge-owned note that opens a scheduled run's text prompt when the
/// run's session gets Sesori's own tools, asking the agent to propose
/// improvements to its task through them.
String buildScheduledRunContext({required String taskName, required String taskId}) {
  return '''
$_marker
This message is a scheduled run of the Sesori task "$taskName" (id $taskId). It repeats on a schedule, usually while nobody is watching.

Do the task below. If you learn something that would make future runs better, such as a clearer instruction, a step that keeps failing or a schedule that no longer fits, propose a change to this task with the update_task tool from the $sesoriMcpServerName server, leaving out every field you are not changing. The user approves each change on their phone, so propose at most one focused change per run. get_task and list_task_runs show the current task and how recent runs went.

---
''';
}

/// The bridge-owned note that opens the prompt of a one-off task, which
/// Sesori or one of its agents started in a session of its own.
String buildOneOffTaskContext() {
  return '''
$_marker
Another AI on this computer started this session for the one task below. Nobody watches it: when you stop, your last message goes back as the answer.

- Finish the whole task before you stop, and ask nobody. Decide what you can, and put open questions in your last message.
- Make your last message complete by itself: what you found or did, how you checked it, and what is left.
- Every action is approved automatically, but that is not permission for everything. Never do anything public or send anything from the user's accounts, change production, spend money, delete the user's data or widen access. Say in your last message what would need it.

---
''';
}

/// The bridge-owned note that opens a scheduled run's prompt when its task
/// ran [command] in [workingDirectory] first; [result] is the block that
/// reports how it went. Every line of both is indented, so a line of output
/// that starts with `---` cannot end the note early.
String buildScheduledCommandContext({
  required String command,
  required String workingDirectory,
  required String result,
}) {
  String indented(String text) => text.split("\n").map((line) => "  $line").join("\n");
  return '''
$_marker
Before this run, Sesori ran the task's command in $workingDirectory:
${indented(command)}

Its result:
${indented(result)}

---
''';
}

/// Removes every leading bridge note ([buildWorktreeSystemContext],
/// [buildScheduledRunContext], [buildScheduledCommandContext],
/// [buildOneOffTaskContext]) from [text], so a first prompt that carries
/// several is fully hidden.
///
/// The notes may follow one command token and a space (a harness that renders
/// a command as `<token> <arguments>`); the token is kept. Matching is on the
/// marker and the `---` line rather than the exact wording, so notes written
/// by older bridges are hidden too. Returns [text] itself when it does not open
/// with a note, and `null` when nothing remains.
String? stripSystemContext({required String text}) {
  var current = text;
  while (true) {
    final stripped = _stripOneNote(text: current);
    if (stripped == null || identical(stripped, current)) return stripped;
    current = stripped;
  }
}

String? _stripOneNote({required String text}) {
  final markerIndex = text.indexOf(_marker);
  if (markerIndex < 0) return text;
  final prefix = text.substring(0, markerIndex);
  if (prefix.isNotEmpty && !_tokenPrefix.hasMatch(prefix)) return text;
  final terminatorIndex = text.indexOf(_terminator, markerIndex);
  if (terminatorIndex < 0) return text;
  final rest = text.substring(terminatorIndex + _terminator.length).replaceFirst(_leadingLineBreaks, "");
  final token = prefix.trimRight();
  if (rest.trim().isEmpty) return token.isEmpty ? null : token;
  return token.isEmpty ? rest : "$token $rest";
}

const _noticeStart = "[SESORI NOTICE]\n";
const _noticeAgentPart = "\n[FOR THE AGENT]\n";
const _noticeEnd = "\n[END SESORI NOTICE]";
const _noticePageReference = "[SESORI PAGE] ";
const _noticeSideChatMergeReference = "[SESORI SIDE CHAT] ";
final _pageRequestIdPattern = RegExp(r"^\S+$");
final _exchangeCountPattern = RegExp(r"^[0-9]+$");
const _noticeFrameReference = "[SESORI NOTICE KIND] ";
final _noticeFramePattern = RegExp(r"^(\S+) (\{.*\})$", dotAll: true);

/// What a notice is about, for apps that show it as more than its summary
/// line: a [kind] and the JSON object [payload] that kind needs to display.
/// Bridge code that knows the kinds decodes it; this layer only carries it.
typedef SessionNoticeFrame = ({String kind, Map<String, Object?> payload});

/// What a session notice refers to, written on the first line of the agent's
/// part by [buildSessionNotice] and read back by [parseSessionNotice].
@immutable
sealed class const SessionNoticeReference();

/// The notice settles the page [requestId].
final class const SessionNoticePage({required final String requestId}) extends SessionNoticeReference {
  @override
  bool operator ==(Object other) => other is SessionNoticePage && other.requestId == requestId;

  @override
  int get hashCode => requestId.hashCode;

  @override
  String toString() => "SessionNoticePage(requestId: $requestId)";
}

/// The notice carries a side chat of [exchangeCount] exchanges that the user
/// merged into the session.
final class const SessionNoticeSideChatMerge({required final int exchangeCount}) extends SessionNoticeReference {
  @override
  bool operator ==(Object other) => other is SessionNoticeSideChatMerge && other.exchangeCount == exchangeCount;

  @override
  int get hashCode => exchangeCount.hashCode;

  @override
  String toString() => "SessionNoticeSideChatMerge(exchangeCount: $exchangeCount)";
}

/// A message Sesori sends into a session on its own behalf: [summary] is the
/// line the user sees, addressed to them, and [guidance] tells the agent what
/// to do about it. [reference] names what the notice refers to, on the first
/// line of the agent's part, and [frame] says what the notice is about, on the
/// line after it. [parseSessionNotice] reads the [summary], the reference and
/// the frame back wherever the message surfaces.
String buildSessionNotice({
  required String summary,
  required String guidance,
  required SessionNoticeReference? reference,
  required SessionNoticeFrame? frame,
}) {
  final referenceLine = switch (reference) {
    null => "",
    SessionNoticePage(:final requestId) => "$_noticePageReference$requestId\n",
    SessionNoticeSideChatMerge(:final exchangeCount) => "$_noticeSideChatMergeReference$exchangeCount\n",
  };
  return "$_noticeStart$summary$_noticeAgentPart"
      "$referenceLine"
      // JSON escapes line breaks, so the frame always stays on one line.
      "${frame == null ? "" : "$_noticeFrameReference${frame.kind} ${jsonEncode(frame.payload)}\n"}"
      "Sesori wrote this message, not the user. The user sees only the line above,\n"
      "addressed to them.\n"
      "$guidance$_noticeEnd";
}

/// Whether [text] holds one of the markers that frame a session notice, so
/// placing it in a notice would let it hide text from the user or fake a
/// part of the frame.
bool containsSessionNoticeMarker({required String text}) =>
    [_noticeStart, _noticeAgentPart, _noticeEnd].any((marker) => text.contains(marker.trim()));

/// The summary, reference and frame of the notice [buildSessionNotice] wrote,
/// when [text] is exactly one notice apart from surrounding whitespace,
/// otherwise null.
///
/// The reference and the frame count only on the lines where
/// [buildSessionNotice] writes them, ahead of its fixed wording: the guidance
/// can quote the user's own words, so a line anywhere else is never one.
({String summary, SessionNoticeReference? reference, SessionNoticeFrame? frame})? parseSessionNotice({
  required String text,
}) {
  final notice = text.trim();
  if (!notice.startsWith(_noticeStart) || !notice.endsWith(_noticeEnd)) return null;
  // Another frame inside means several messages were joined into one.
  final isOneNotice =
      notice.indexOf(_noticeStart, 1) < 0 && notice.indexOf(_noticeEnd) == notice.length - _noticeEnd.length;
  final agentPartIndex = notice.indexOf(_noticeAgentPart, _noticeStart.length);
  if (!isOneNotice || agentPartIndex < 0) return null;
  final agentLines = notice.substring(agentPartIndex + _noticeAgentPart.length).split("\n");
  final hasReferenceLine =
      agentLines.first.startsWith(_noticePageReference) || agentLines.first.startsWith(_noticeSideChatMergeReference);
  final frameLine = agentLines.elementAtOrNull(hasReferenceLine ? 1 : 0);
  return (
    summary: notice.substring(_noticeStart.length, agentPartIndex),
    reference: _parseReference(line: agentLines.first),
    frame: frameLine != null && frameLine.startsWith(_noticeFrameReference)
        ? _parseNoticeFrame(line: frameLine.substring(_noticeFrameReference.length))
        : null,
  );
}

SessionNoticeReference? _parseReference({required String line}) {
  if (line.startsWith(_noticePageReference)) {
    final requestId = line.substring(_noticePageReference.length);
    return _pageRequestIdPattern.hasMatch(requestId) ? SessionNoticePage(requestId: requestId) : null;
  }
  if (line.startsWith(_noticeSideChatMergeReference)) {
    final count = line.substring(_noticeSideChatMergeReference.length);
    final exchangeCount = _exchangeCountPattern.hasMatch(count) ? int.tryParse(count) : null;
    return exchangeCount != null && exchangeCount > 0 ? SessionNoticeSideChatMerge(exchangeCount: exchangeCount) : null;
  }
  return null;
}

/// The frame on [line], or null when it is not one [buildSessionNotice] could
/// have written.
SessionNoticeFrame? _parseNoticeFrame({required String line}) {
  final match = _noticeFramePattern.firstMatch(line);
  if (match == null) return null;
  final Object? payload;
  try {
    payload = jsonDecode(match[2] ?? "");
  } on FormatException {
    return null;
  }
  return switch ((match[1], payload)) {
    (final String kind, final Map<String, Object?> payload) => (kind: kind, payload: payload),
    _ => null,
  };
}

const _toolDetailReference = "[SESORI TOOL DETAIL] ";

/// What one of Sesori's own tools did as [detail], on a first line of its
/// own, followed by the call's result [text]. The agent reads that line too;
/// [parseSesoriToolDetail] reads it back from the tool part's output, so apps
/// can show the call as what it did rather than as a tool. It comes first
/// because plugins keep only the start of a long tool output.
String withSesoriToolDetail({required String text, required SessionNoticeFrame detail}) =>
    "$_toolDetailReference${detail.kind} ${jsonEncode(detail.payload)}\n$text";

/// The text and detail of a tool result [withSesoriToolDetail] wrote, or null
/// when [output] does not start with a detail line. Harnesses may add
/// whitespace around the result, so leading whitespace is skipped.
({String text, SessionNoticeFrame detail})? parseSesoriToolDetail({required String output}) {
  final trimmed = output.trimLeft();
  if (!trimmed.startsWith(_toolDetailReference)) return null;
  final end = trimmed.indexOf("\n");
  final line = trimmed.substring(_toolDetailReference.length, end < 0 ? null : end);
  final detail = _parseNoticeFrame(line: line);
  if (detail == null) return null;
  return (text: end < 0 ? "" : trimmed.substring(end + 1), detail: detail);
}
