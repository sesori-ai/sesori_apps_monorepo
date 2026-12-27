import "package:freezed_annotation/freezed_annotation.dart";

import "../../foundation/platform/file_access_permission.dart";

part "file_access_state.freezed.dart";

@Freezed()
sealed class const FileAccessState._() with _$FileAccessState {
  const factory({
    required FileAccessStatus status,
    required bool dismissed,

    /// Whether the user went to System Settings from the first setup's screen,
    /// which now waits for access and moves on by itself once it is on.
    required bool waiting,

    /// Whether access just turned on after a denial, so the first setup says so
    /// for a moment before it moves on. Access that was always on never sets it.
    required bool justGranted,
  }) = _FileAccessState;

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
}
