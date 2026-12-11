import "package:path/path.dart" as p;

import "../api/filesystem_api.dart";

/// The folders duty scripts keep their state in between runs, one per duty.
class DutyStateRepository({
  required final FilesystemApi _files,

  /// A duty's state folder: `sesoriDutyStateDirectory` outside tests.
  required final String Function({required String profileId, required String dutyId}) _directoryOf,
}) {
  /// Creates the state folder of the duty [dutyId], which only the user can
  /// open, when it is missing, and returns its path.
  Future<String> prepare({required String profileId, required String dutyId}) async {
    final path = _directoryOf(profileId: profileId, dutyId: dutyId);
    await _files.createOwnerOnlyDirectory(path: path);
    return path;
  }

  /// Moves the state folder of the duty [dutyId] from [fromProfileId]'s
  /// folder to [toProfileId]'s, when it has one.
  Future<void> move({required String dutyId, required String fromProfileId, required String toProfileId}) async {
    final from = _directoryOf(profileId: fromProfileId, dutyId: dutyId);
    if (!_files.directoryExists(path: from)) return;
    final to = _directoryOf(profileId: toProfileId, dutyId: dutyId);
    await _files.createOwnerOnlyDirectory(path: p.dirname(to));
    await _files.renameDirectory(from: from, to: to);
  }
}
