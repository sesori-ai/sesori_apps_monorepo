import "dart:io";

import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/gated_folders.dart";
import "package:sesori_bridge/src/repositories/home_folder_access_repository.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;

/// Home folder access with nothing gated, as on Linux.
HomeFolderAccessRepository openHomeAccess() => HomeFolderAccessRepository(
  platform: PlatformOs.linux,
  filesystem: const FilesystemApi(),
  gated: const GatedFolders(homePath: "/home/user"),
);

/// Home folder access on macOS with the home folder at [home], with Full Disk
/// Access while [fullDiskAccess] says so; the real file system otherwise.
HomeFolderAccessRepository macHomeAccess({required String home, required bool Function() fullDiskAccess}) =>
    HomeFolderAccessRepository(
      platform: PlatformOs.macos,
      filesystem: _PrivacyProbe(granted: fullDiskAccess),
      gated: GatedFolders(homePath: home),
    );

class _PrivacyProbe({required final bool Function() _granted}) extends FilesystemApi {
  @override
  Future<void> openAndClose({required String path}) async {
    if (!_granted()) throw const FileSystemException("Cannot open", "TCC.db", OSError("Operation not permitted", 1));
  }
}
