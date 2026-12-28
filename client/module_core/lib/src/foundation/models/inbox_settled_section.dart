/// A list of inbox items set aside, settled or snoozed, folded until the user
/// unfolds it.
enum InboxSettledSection({
  /// The persisted spelling of this section. Pinned here rather than derived
  /// from the enum name so renaming a case cannot orphan a stored preference.
  required final String storageValue,
}) {
  /// The Inbox's With Sesori list, of what the user answered or closed and
  /// Sesori or an agent still acts on.
  withSesori(storageValue: "with_sesori"),

  /// The Inbox's Answered list, of settled pages.
  answeredPages(storageValue: "answered_pages"),

  /// The Inbox's Closed list, of settled To-dos.
  closedTodos(storageValue: "closed_todos"),

  /// The Inbox's Snoozed list, of waiting items put away until later.
  snoozed(storageValue: "snoozed"),
}

/// A settled list that continues past what is loaded: Show older loads the
/// next slice below it. With Sesori and Snoozed have none, as every load brings
/// them whole.
enum InboxPagedSection({required final InboxSettledSection section}) {
  answeredPages(section: InboxSettledSection.answeredPages),
  closedTodos(section: InboxSettledSection.closedTodos),
}
