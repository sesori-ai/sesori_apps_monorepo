/// What the user's Undo of Sesori sharing a skill with everyone came to.
enum SkillShareUndo() {
  /// The skill went back to the agents that had it.
  undone,

  /// It was not shared any more, such as after an Undo before a reload.
  alreadyUndone,

  /// The profile has no such skill now.
  skillGone,

  /// The bridge could not be reached or failed.
  failed,
}
