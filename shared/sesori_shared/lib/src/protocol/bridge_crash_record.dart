import "package:freezed_annotation/freezed_annotation.dart";
import "package:path/path.dart" as path;

part "bridge_crash_record.freezed.dart";
part "bridge_crash_record.g.dart";

/// What the bridge writes to [fileName] in its data directory when an
/// uncaught error is about to end the process. The desktop supervisor reads
/// it, deletes it, and sends it to the crash sweep.
///
/// It holds the error's runtime type and stack frames only: the error's
/// message can contain secret-derived text, so it is never written.
@Freezed(fromJson: true, toJson: true)
sealed class BridgeCrashRecord with _$BridgeCrashRecord {
  const factory({
    required String type,
    required List<String> frames,
    required String bridgeVersion,
    required DateTime at,
  }) = _BridgeCrashRecord;

  factory fromJson(Map<String, dynamic> json) => _$BridgeCrashRecordFromJson(json);

  static const String fileName = "crash_record.json";

  /// The most stack frames a record keeps.
  static const int maxFrames = 64;

  /// The record's path inside a bridge data directory.
  static String pathIn({required String dataDirectory}) => path.join(dataDirectory, fileName);
}

/// The bridge's default data directory, where it keeps `sesori.db`: the one a
/// desktop-supervised bridge uses, since the desktop never passes
/// `--data-dir`. Null when the platform's home variable is unset.
///
/// Mirrors the bridge's `sesoriDataDirectory()`; a bridge test keeps the two
/// equal.
String? defaultBridgeDataDirectory({required Map<String, String> environment, required bool isWindows}) {
  if (isWindows) {
    final String? localAppData = environment["LOCALAPPDATA"];
    if (localAppData == null || localAppData.isEmpty) return null;
    return "$localAppData/sesori";
  }
  for (final String key in const <String>["HOME", "USERPROFILE"]) {
    final String? home = environment[key];
    if (home != null && home.trim().isNotEmpty) return "$home/.local/share/sesori";
  }
  return null;
}
