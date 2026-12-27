/// Full Disk Access on this computer, and how far the user is with turning it on.
enum FileAccessState() {
  /// Not checked yet, or the check failed.
  unknown,

  /// This platform has no such permission.
  unsupported,

  /// Access is off, and nothing came of asking for it yet.
  denied,

  /// Access is off, and the first setup waits for it: the user went to System
  /// Settings from its screen, which moves on by itself once access is on.
  waiting,

  /// Access is off, and the user picked Not now.
  dismissed,

  /// Access just turned on, which the first setup says for a moment before it
  /// moves on. Access that was always on never passes through this.
  justGranted,

  /// Access is on.
  granted;

  bool get showPrompt => switch (this) {
    denied || waiting => true,
    unknown || unsupported || dismissed || justGranted || granted => false,
  };

  /// Whether the first run's Full Disk Access screen stands before the picker:
  /// asking while access is off, or saying for a moment that it is on.
  bool get showsSetup => showPrompt || this == justGranted;
}
