/// A list of inbox items set aside, settled or snoozed, folded until the user
/// unfolds it.
enum InboxSettledSection({
  /// The persisted spelling of this section. Pinned here rather than derived
  /// from the enum name so renaming a case cannot orphan a stored preference.
  required final String storageValue,
}) {
  /// The Inbox's Answered list, of settled pages.
  answeredPages(storageValue: "answered_pages"),

  /// The Inbox's Closed list, of settled To-dos.
  closedTodos(storageValue: "closed_todos"),

  /// The Inbox's Snoozed list, of waiting items put away until later.
  snoozed(storageValue: "snoozed"),
}

/// A settled list that continues past what is loaded: Show older loads the
/// next slice below it. Snoozed has none, as every snoozed item comes with the
/// waiting ones.
enum InboxPagedSection({required final InboxSettledSection section}) {
  answeredPages(section: InboxSettledSection.answeredPages),
  closedTodos(section: InboxSettledSection.closedTodos),
}
