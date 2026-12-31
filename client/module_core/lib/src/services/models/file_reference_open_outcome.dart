import "../../capabilities/server_connection/request_computer.dart";
import "../../foundation/models/file_reference/file_reference.dart";

/// Outcome of opening a file a chat message refers to.
sealed class const FileReferenceOpenOutcome();

/// The file is on this computer and its default app opened it.
final class const FileReferenceOpenedLocally() extends FileReferenceOpenOutcome;

/// The file must be shown in the in-app preview, read from [computer]: it is on
/// another computer, or the default app could not open it.
final class const FileReferenceNeedsPreview({
  required final FileReference reference,
  required final OnlyComputer computer,
}) extends FileReferenceOpenOutcome;
