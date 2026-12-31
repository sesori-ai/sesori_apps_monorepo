class RouteStack({required List<String> paths}) {
  final List<String> paths = List<String>.unmodifiable(paths);
}

abstract interface class RouteDispatcher() {
  /// The path of the shell's home, where a replaced stack starts: Sesori's
  /// home, on the phone and on the desktop.
  String get homePath;

  /// Dismisses root popups, preserving pages and their Back stack.
  /// Implementations order this with [replaceStack] after navigator readiness.
  void dismissPopups();

  /// Closes everything open over the routed pages, popups and pushed pages
  /// alike, without asking them, then lands on the home. For when the app moves
  /// to another computer, where nothing that was open still applies.
  void returnHome();

  /// Closes everything open over the routed pages like [returnHome], then lands
  /// where the shell asks to sign in.
  void returnToSignIn();

  void replaceStack({required RouteStack stack});
}
