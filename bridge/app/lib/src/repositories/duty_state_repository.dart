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
}
