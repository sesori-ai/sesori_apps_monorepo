/// How far the updater is with a newer version it found, until that version is
/// ready; never persisted or exchanged with peers. Internal builds share the
/// product [version], so [internalBuildNumber] tells them apart; it is null on
/// the stable channel.
sealed class const DesktopUpdateProgress({required final String version, required final int? internalBuildNumber});

/// The version downloads. [bytes] is null while the updater can't tell them.
final class const DesktopUpdateDownloading({
  required super.version,
  required super.internalBuildNumber,
  required final DesktopUpdateDownloadBytes? bytes,
}) extends DesktopUpdateProgress;

/// The download is complete; the updater verifies and unpacks it.
final class const DesktopUpdatePreparing({required super.version, required super.internalBuildNumber})
    extends DesktopUpdateProgress;

/// How much of a download has arrived; [total] is above zero.
class const DesktopUpdateDownloadBytes({required final int received, required final int total});
