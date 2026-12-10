/// A list of settled inbox items, folded until the user unfolds it.
enum InboxSettledSection({
  /// The persisted spelling of this section. Pinned here rather than derived
  /// from the enum name so renaming a case cannot orphan a stored preference.
  required final String storageValue,
}) {
  /// The Questions tab's Answered list.
  answeredPages(storageValue: "answered_pages"),

  /// The To-dos tab's Closed list.
  closedTodos(storageValue: "closed_todos"),
}
