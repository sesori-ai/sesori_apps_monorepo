/// The sessions the bridge runs for itself and never shows: session lists,
/// SSE, project activity and pushes leave them out. Held only in this
/// process: one a crash leaves behind shows as a plain session after a
/// restart.
class HiddenSessionRepository() {
  final Set<String> _hidden = <String>{};

  void hide({required String sessionId}) => _hidden.add(sessionId);

  void reveal({required String sessionId}) => _hidden.remove(sessionId);

  bool isHidden({required String sessionId}) => _hidden.contains(sessionId);
}
