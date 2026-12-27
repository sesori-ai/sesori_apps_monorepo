import "../../foundation/platform/file_access_permission.dart";

class const FileAccessState({
  required final FileAccessStatus status,
  required final bool dismissed,

  /// Whether the user went to System Settings from the first setup's screen,
  /// which now waits for access and moves on by itself once it is on.
  required final bool waiting,

  /// Whether access just turned on after a denial, so the first setup says so
  /// for a moment before it moves on. Access that was always on never sets it.
  required final bool justGranted,
}) {
  bool get showPrompt => status == FileAccessStatus.denied && !dismissed;

  /// Whether the first run's Full Disk Access screen stands before the picker:
  /// asking while access is denied, or saying for a moment that it is on.
  bool get showsSetup =>
      !dismissed &&
      switch (status) {
        FileAccessStatus.denied => true,
        FileAccessStatus.granted => justGranted,
        FileAccessStatus.unknown || FileAccessStatus.unsupported => false,
      };

  FileAccessState copyWith({FileAccessStatus? status, bool? dismissed, bool? waiting, bool? justGranted}) =>
      FileAccessState(
        status: status ?? this.status,
        dismissed: dismissed ?? this.dismissed,
        waiting: waiting ?? this.waiting,
        justGranted: justGranted ?? this.justGranted,
      );
}
