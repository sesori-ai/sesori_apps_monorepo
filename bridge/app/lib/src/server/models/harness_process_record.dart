import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

part "harness_process_record.freezed.dart";
part "harness_process_record.g.dart";

/// The harness processes a bridge has running, as stored on disk.
@freezed
sealed class const HarnessProcessRecords._() with _$HarnessProcessRecords {
  const factory({
    required List<HarnessProcessRecord> processes,
  }) = _HarnessProcessRecords;

  factory fromJson(Map<String, dynamic> json) => _$HarnessProcessRecordsFromJson(json);
}

/// One harness process that should end with the bridge that started it, with
/// what proves later that a running process is still that one.
@freezed
sealed class const HarnessProcessRecord._() with _$HarnessProcessRecord {
  const factory({
    required int pid,

    /// The harness that runs in it, or null for one a sign-in or setup check
    /// started, which holds no session.
    required String? pluginId,
    required String? workingDirectory,
    required String startMarker,

    /// The name of the launched program. Its arguments are never stored, since
    /// they can hold prompts, settings or keys.
    required String program,

    /// The harness's fixed markers of its shared helpers.
    required List<String> sharedHelperArguments,
    required int bridgePid,
    required String bridgeStartMarker,

    /// Not its command line, which can hold a password option.
    required String? bridgeExecutable,
  }) = _HarnessProcessRecord;

  factory fromJson(Map<String, dynamic> json) => _$HarnessProcessRecordFromJson(json);

  /// Whether [identity] is the recorded process: same pid, same OS start
  /// marker, and a command line that still names the launched program, as its
  /// own name (Pi replaces everything else with it), in a script's path or in a
  /// Python module's name (`hermes_cli`).
  bool matches({required ProcessIdentity identity}) =>
      identity.pid == pid &&
      identity.startMarker == startMarker &&
      RegExp("(^|[^a-zA-Z0-9])${RegExp.escape(program)}([^a-zA-Z0-9]|\$)").hasMatch(identity.commandLine);
}
