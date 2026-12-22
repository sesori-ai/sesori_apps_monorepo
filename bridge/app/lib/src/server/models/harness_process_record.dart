import "package:freezed_annotation/freezed_annotation.dart";
import "package:path/path.dart" as path;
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
    required String startMarker,
    required String executable,

    /// Only the last argument: it is enough to recognise the launch, and the
    /// others can hold prompts or settings that do not belong on disk. For
    /// every harness it is a fixed word, an id, an address or a path.
    required String? lastArgument,
    required List<String> sharedHelperArguments,
    required int bridgePid,
    required String bridgeStartMarker,

    /// Not its command line, which can hold a password option.
    required String? bridgeExecutable,
  }) = _HarnessProcessRecord;

  factory fromJson(Map<String, dynamic> json) => _$HarnessProcessRecordFromJson(json);

  /// Whether [identity] is the recorded process: same pid, same OS start
  /// marker and still the program the bridge launched.
  bool matches({required ProcessIdentity identity}) =>
      identity.pid == pid && identity.startMarker == startMarker && _runsRecordedProgram(identity: identity);

  /// A launcher script shows as `node <script> <args>`, and a harness can
  /// replace its whole command line with its name (Pi shows as `pi`), so
  /// either the launch's last argument or the program's name has to be there.
  bool _runsRecordedProgram({required ProcessIdentity identity}) {
    final liveExecutable = identity.executablePath;
    if (liveExecutable != null && path.basename(liveExecutable) == path.basename(executable)) return true;
    final argument = lastArgument;
    return argument != null && argument.isNotEmpty && identity.commandLine.endsWith(" $argument");
  }
}
