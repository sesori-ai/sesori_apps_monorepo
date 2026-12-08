class RouteStack({required List<String> paths}) {
  final List<String> paths = List<String>.unmodifiable(paths);
}

abstract interface class RouteDispatcher() {
  /// The path of the shell's home, where a replaced stack starts: Sesori's
  /// home on the phone, the session list on the desktop.
  String get homePath;

  /// Dismisses root popups, preserving pages and their Back stack.
  /// Implementations order this with [replaceStack] after navigator readiness.
  void dismissPopups();

  void replaceStack({required RouteStack stack});
}
