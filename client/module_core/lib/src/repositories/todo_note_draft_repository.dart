import "package:injectable/injectable.dart";

/// The unsent note of each To-do on this surface, keyed by To-do id. They live
/// in memory only, so closing and reopening a To-do keeps what the user wrote
/// until it is sent, the To-do closes or the app quits.
@lazySingleton
class TodoNoteDraftRepository() {
  final Map<String, String> _notes = {};

  String? get({required String todoId}) => _notes[todoId];

  void save({required String todoId, required String note}) => _notes[todoId] = note;

  void remove({required String todoId}) => _notes.remove(todoId);
}
