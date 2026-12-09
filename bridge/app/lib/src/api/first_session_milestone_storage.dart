import "dart:io";

import "package:path/path.dart" as path;

import "../foundation/data_directory_hardening.dart";

String firstSessionMilestoneDirectoryPath({required String dataDirectory}) =>
    path.join(dataDirectory, "first_session_milestone");

/// Raw file boundary for opaque markers of the accounts whose first-session
/// milestone the auth server has recorded.
class FirstSessionMilestoneStorage({required final String _directoryPath}) {
  Future<bool> markerExists({required String key}) => Future.value(File(path.join(_directoryPath, key)).existsSync());

  Future<void> writeMarker({required String key}) =>
      writeRestrictedFile(filePath: path.join(_directoryPath, key), contents: "");
}
