import "../api/disk_space_api.dart";

/// The space of the volume holding the user's home folder, [homePath].
class DiskSpaceRepository({required final DiskSpaceApi _api, required final String homePath}) {
  /// Throws when the space cannot be read.
  Future<DiskSpace> homeSpace() => _api.read(path: homePath);
}
