import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";

/// Google's official single-binary Antigravity CLI.
final class const AntigravityRuntimeBinary({
  required final String path,
  required final PlatformTarget target,
});

/// Layer-1 result of reading the runtime binary from local storage.
sealed class const AntigravityRuntimeBinaryReadResult();

final class const AntigravityRuntimeBinaryFound({required final AntigravityRuntimeBinary binary})
    extends AntigravityRuntimeBinaryReadResult;

final class const AntigravityRuntimeBinaryMissing() extends AntigravityRuntimeBinaryReadResult;

final class const AntigravityRuntimeBinaryNotAFile() extends AntigravityRuntimeBinaryReadResult;

final class const AntigravityRuntimeStorageFailure({
  required final Object cause,
  required final StackTrace stackTrace,
}) extends AntigravityRuntimeBinaryReadResult;
