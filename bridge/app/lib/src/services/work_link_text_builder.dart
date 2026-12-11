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
  String status({required WorkLink link}) => switch (link.resolution) {
    null => "${label(link: link)}: waiting",
    WorkLinkResolution(:final outcome, :final detail) => [label(link: link), _outcome(outcome: outcome), ?detail].join(
      ": ",
    ),
  };

  /// [links]' statuses in one line.
  String statuses({required Iterable<WorkLink> links}) => [for (final link in links) status(link: link)].join("; ");

  /// What [block] waits on, in one line: "Sesori decides", or its links'
  /// statuses.
  String waits({required WorkBlock block}) => switch (block.until) {
    WorkUnblockSesoriDecides() => "Sesori decides",
    WorkUnblockLinks(:final links) when block.waitsOnSesori => "Sesori decides after ${statuses(links: links)}",
    WorkUnblockLinks(:final links) => "waiting on ${statuses(links: links)}",
  };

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
