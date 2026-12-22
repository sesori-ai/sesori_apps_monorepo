import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show HostJsonStore;

/// The ids of the Hermes sessions Sesori started, one empty file each. Hermes
/// itself only records that a session came over ACP, which other editors use too.
class HermesStartedSessionRepository({required final HostJsonStore _store}) {
  static const String directoryName = "started-sessions";

  Future<void> add({required String sessionId}) => _store.write(name: sessionId, contents: "");

  Future<bool> contains({required String sessionId}) async => await _store.read(name: sessionId) != null;

  Future<void> remove({required String sessionId}) => _store.delete(name: sessionId);
}
