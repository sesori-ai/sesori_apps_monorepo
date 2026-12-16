/// A list of settled inbox items, folded until the user unfolds it.
enum InboxSettledSection({
  /// The persisted spelling of this section. Pinned here rather than derived
  /// from the enum name so renaming a case cannot orphan a stored preference.
  required final String storageValue,
}) {
  /// The Inbox's Answered list, of settled pages.
  answeredPages(storageValue: "answered_pages"),

  /// The Inbox's Closed list, of settled To-dos.
  closedTodos(storageValue: "closed_todos"),
}
