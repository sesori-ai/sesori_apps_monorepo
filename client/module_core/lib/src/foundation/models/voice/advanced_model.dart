/// What the console lets dictations do with Android's downloadable speech model.
enum AdvancedModelSwitch() {
  off,
  on,

  /// On, and each dictation says which recognizer wrote it. Only for trying the model.
  onShowingUse,
}

/// Whether the advanced model wrote a dictation, or why the recognizer did instead.
enum AdvancedModelUse() {
  used,
  notDownloaded,
  needsUnmeteredNetwork,

  /// The phone, its Android version or its language has no such model.
  notOnThisPhone,
  failed,
}
