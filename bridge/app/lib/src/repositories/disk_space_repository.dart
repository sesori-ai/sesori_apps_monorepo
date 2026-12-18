import "../api/disk_space_api.dart";

/// The free space on the volume holding the user's home folder, [homePath].
class DiskSpaceRepository({required final DiskSpaceApi _api, required final String homePath}) {
  /// Throws when the free space cannot be read.
  Future<int> homeFreeBytes() => _api.freeBytes(path: homePath);
}
