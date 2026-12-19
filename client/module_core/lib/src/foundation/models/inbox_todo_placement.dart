import "package:sesori_shared/sesori_shared.dart";

/// Where a To-do waits in the Inbox, and whether it counts as the user's.
enum InboxTodoPlacement() {
  /// Pinned on top: an agent waits on the user's answer. Counted.
  approval,

  /// Among the user's own work, under its priority. Counted.
  usersWork,

  /// Apart, as an agent's bug report for Sesori: not the user's work, so not
  /// counted.
  bugReport;

  /// [kind]'s place. Each kind is named, so a new one needs its own decision.
  static InboxTodoPlacement of({required SesoriInboxTodoKind kind}) => switch (kind) {
    SesoriInboxApproval() => InboxTodoPlacement.approval,
    SesoriInboxIssueReport() => InboxTodoPlacement.bugReport,
    SesoriInboxTodoOrdinary() ||
    SesoriInboxTodoMcpSignIn() ||
    SesoriInboxTodoNotification() => InboxTodoPlacement.usersWork,
  };

  /// Whether a To-do placed here counts as one waiting for the user.
  bool get counts => switch (this) {
    InboxTodoPlacement.approval || InboxTodoPlacement.usersWork => true,
    InboxTodoPlacement.bugReport => false,
  };
}
