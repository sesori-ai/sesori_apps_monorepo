import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;

import "../repositories/models/work_item.dart";

/// Words for the links a blocked work item waits on, the same in tool
/// results as in the notices that tell how a wait ended.
class const WorkLinkTextBuilder() {
  /// How [link] is named, such as `PR sesori-ai/x#2`.
  String label({required WorkLink link}) => switch (link) {
    WorkLinkPullRequest(:final repo, :final number) => "PR $repo#$number",
    WorkLinkWorkItem(:final itemName, :final itemId) => "work item “$itemName” ($itemId)",
    WorkLinkTodo(:final title) => "To-do “${_unframed(text: title)}”",
    WorkLinkQuestionPage(:final title) => "question page “${_unframed(text: title)}”",
    WorkLinkTime(:final at) => "the time ${at.toIso8601String()}",
  };

  /// "PR sesori-ai/x#2: merged", "To-do “Keys”: can't do: the note", or,
  /// while unresolved, "PR sesori-ai/x#2: waiting".
  String status({required WorkLink link}) => _status(
    label: label(link: link),
    link: link,
  );

  /// [links]' statuses in one line.
  String statuses({required Iterable<WorkLink> links}) => [for (final link in links) status(link: link)].join("; ");

  /// [links]' statuses in one line as the user reads them on a card, without
  /// ids or exact times.
  String cardStatuses({required Iterable<WorkLink> links}) => [
    for (final link in links)
      _status(
        label: switch (link) {
          WorkLinkWorkItem(:final itemName) => "“$itemName”",
          WorkLinkTime() => "its set time",
          WorkLinkPullRequest() || WorkLinkTodo() || WorkLinkQuestionPage() => label(link: link),
        },
        link: link,
      ),
  ].join("; ");

  String _status({required String label, required WorkLink link}) => switch (link.resolution) {
    null => "$label: waiting",
    WorkLinkResolution(:final outcome, :final detail) => [label, _outcome(outcome: outcome), ?detail].join(": "),
  };

  /// The most characters a compact line shows of a block's reason.
  static const int maxReasonPreview = 160;

  /// The most characters a compact line shows of what a block waits on.
  static const int maxWaitsPreview = 300;

  /// [block]'s reason and what it waits on, as one bounded line for compact
  /// lists such as list_work and the check-in digest: line breaks fold into
  /// spaces and long text is cut. get_work_item shows it in full.
  String blockPreview({required WorkBlock block}) =>
      "${_preview(text: block.reason, maxLength: maxReasonPreview)} "
      "(${_preview(
        text: _waits(block: block),
        maxLength: maxWaitsPreview,
      )})";

  /// What [block] waits on: "Sesori decides", or its links' statuses.
  String _waits({required WorkBlock block}) => switch (block.until) {
    WorkUnblockSesoriDecides() => "Sesori decides",
    WorkUnblockLinks(:final links) when block.waitsOnSesori => "Sesori decides after ${statuses(links: links)}",
    WorkUnblockLinks(:final links) => "waiting on ${statuses(links: links)}",
  };

  static String _preview({required String text, required int maxLength}) {
    final line = text.replaceAll(RegExp(r"\s+"), " ").trim();
    return line.length <= maxLength ? line : "${line.substring(0, maxLength - 1)}…";
  }

  /// [text] with its brackets turned to parentheses when it holds a notice
  /// marker, as in relayed answers: Sesori's titles land in work-list
  /// notices.
  static String _unframed({required String text}) =>
      containsSessionNoticeMarker(text: text) ? text.replaceAll("[", "(").replaceAll("]", ")") : text;

  String _outcome({required WorkLinkOutcome outcome}) => switch (outcome) {
    WorkLinkOutcome.approved => "approved",
    WorkLinkOutcome.merged => "merged",
    WorkLinkOutcome.closed => "closed",
    WorkLinkOutcome.completed => "completed",
    WorkLinkOutcome.deleted => "deleted",
    WorkLinkOutcome.done => "done",
    WorkLinkOutcome.cantDo => "can't do",
    WorkLinkOutcome.answered => "answered",
    WorkLinkOutcome.rejected => "rejected",
    WorkLinkOutcome.reached => "reached",
  };
}
