import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/runtime_file_api.dart";
import "../models/harness_process_record.dart";

/// The durable list of harness processes that should end with the bridge that
/// started them. It outlives a killed bridge, so the next one can end them.
class HarnessProcessRepository({required final RuntimeFileApi _fileApi}) {
  static const String fileName = "harness-processes.json";

  Future<List<HarnessProcessRecord>> readAll() async => _parse(contents: await _fileApi.readFile(name: fileName));

  Future<void> add({required HarnessProcessRecord record}) =>
      _update(change: (records) => [...records.where((other) => other.pid != record.pid), record]);

  Future<void> remove({required Set<HarnessProcessRecord> records}) =>
      _update(change: (current) => current.where((record) => !records.contains(record)).toList());

  Future<void> _update({
    required List<HarnessProcessRecord> Function(List<HarnessProcessRecord> records) change,
  }) async {
    await _fileApi.updateFile(
      name: fileName,
      transform: (current) {
        final records = change(_parse(contents: current));
        return records.isEmpty ? null : jsonEncode(HarnessProcessRecords(processes: records).toJson());
      },
    );
  }

  /// An unreadable list proves nothing about any process, so it counts as
  /// empty and the next change replaces it.
  List<HarnessProcessRecord> _parse({required String? contents}) {
    if (contents == null) return const [];
    try {
      return HarnessProcessRecords.fromJson(jsonDecodeMap(contents)).processes;
    } on Object catch (error, stackTrace) {
      Log.w("Ignoring the invalid harness process list $fileName", error, stackTrace);
      return const [];
    }
  }
}
