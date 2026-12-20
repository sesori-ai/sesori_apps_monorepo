import "../../foundation/platform/file_access_permission.dart";

class const FileAccessState({
  required final FileAccessStatus status,
  required final bool dismissed,

  /// Whether a check this run found access denied. It stays set for the rest
  /// of the run, so a later grant can be told from access that was always on.
  required final bool deniedThisRun,
}) {
  bool get showPrompt => status == FileAccessStatus.denied && !dismissed;

  /// Whether the first run's Full Disk Access screen stands before the picker:
  /// asking while access is denied, or saying it is on once a grant follows a
  /// denial this run, until the user puts it away.
  bool get showsSetup =>
      !dismissed &&
      switch (status) {
        FileAccessStatus.denied => true,
        FileAccessStatus.granted => deniedThisRun,
        FileAccessStatus.unknown || FileAccessStatus.unsupported => false,
      };
}
