import "package:sesori_bridge/src/server/services/left_behind_process_service.dart";

/// Has nothing left behind, unless [refusal] is set.
class FakeLeftBehindProcesses() implements LeftBehindProcessService {
  Exception? refusal;
  final List<({String pluginId, String directory})> checked = [];

  @override
  Future<void> endLeftBehindProcesses() async {}

  @override
  Future<void> requireEnded({required String pluginId, required String directory}) async {
    checked.add((pluginId: pluginId, directory: directory));
    if (refusal case final refusal?) throw refusal;
  }
}
