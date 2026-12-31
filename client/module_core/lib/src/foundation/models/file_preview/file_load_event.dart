import "dart:typed_data";

import "long_text.dart";

/// The outcome of asking the bridge for one part of a file.
sealed class const FilePartResult();

/// What reading a file in parts reports. The stream ends after a
/// [FileLoadStopped], [FileLoadChanged] or [FileLoadWithinLimit], or once
/// everything asked for is read.
sealed class const FilePartEvent();

/// The next part of a file.
final class const FileLoadPart({
  required final Uint8List bytes,

  /// How much of the file is loaded with these bytes.
  required final int loadedBytes,

  /// The size of the whole file.
  required final int byteLength,

  /// Differs once the file changed.
  required final String changeMark,
}) extends FilePartEvent implements FilePartResult;

/// The connection to the computer is lost. Loading goes on by itself.
final class const FileLoadConnectionLost()
    extends FilePartEvent
    implements FilePartResult, LongTextEvent, VideoStreamEvent;

/// The connection is back, and loading goes on.
final class const FileLoadConnectionBack() extends FilePartEvent implements LongTextEvent, VideoStreamEvent;

/// The file changed while it was loading, and now has [byteLength] bytes.
final class const FileLoadChanged({required final int byteLength})
    extends FilePartEvent
    implements FilePartResult, LongTextEvent, LargeFileEvent, VideoStreamEvent;

/// The file is no longer over the preview limit, so its preview shows it.
final class const FileLoadWithinLimit()
    extends FilePartEvent
    implements FilePartResult, LongTextEvent, LargeFileEvent, VideoStreamEvent;

/// Loading ended before the file was read, for [reason].
final class const FileLoadStopped({required final FileLoadStopReason reason})
    extends FilePartEvent
    implements FilePartResult, LongTextEvent, LargeFileEvent, VideoStreamEvent;

/// What loading a large file to disk reports. The stream ends after anything
/// but a [LargeFileProgress].
sealed class const LargeFileEvent();

final class const LargeFileProgress({
  required final int loadedBytes,
  required final int byteLength,
  required final bool waitsForConnection,
}) extends LargeFileEvent;

/// Only [freeBytes] are free on this device.
final class const LargeFileNeedsSpace({required final int freeBytes}) extends LargeFileEvent;

/// The whole file is at [filePath], which now belongs to the listener.
final class const LargeFileFinished({required final String filePath}) extends LargeFileEvent;

/// What loading the next part of a long text reports. The stream ends after a
/// [LongTextLoaded], [FileLoadStopped], [FileLoadChanged] or
/// [FileLoadWithinLimit].
sealed class const LongTextEvent();

/// All of the file that is loaded by now.
final class const LongTextLoaded({required final LongText text}) extends LongTextEvent;

/// What playing a video while it loads reports. After a [FileLoadStopped],
/// [FileLoadChanged] or [FileLoadWithinLimit] nothing more of it loads.
sealed class const VideoStreamEvent();

/// The video plays from [address], which replaces an earlier one. Never log it.
final class const VideoStreamReady({required final Uri address}) extends VideoStreamEvent;

/// A player that has not started by now needs the whole file.
final class const VideoStreamNotStarting() extends VideoStreamEvent;

enum FileLoadStopReason() {
  /// The app is connected to another computer than the file's.
  otherComputer,
  missing,
  unsupported,
  denied,
  failed,
}
