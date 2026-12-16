import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";

import "../models/antigravity_runtime_binary.dart";

/// Layer-1 filesystem boundary for the official Antigravity binary.
class const AntigravityRuntimeStorage() {
  AntigravityRuntimeBinaryReadResult inspectBinary({
    required String path,
    required PlatformTarget target,
  }) {
    final context = p.Context(
      style: target.os == PlatformOs.windows ? p.Style.windows : p.Style.posix,
      current: Directory.current.path,
    );
    try {
      final requested = File(context.normalize(context.absolute(path)));
      final type = FileSystemEntity.typeSync(requested.path, followLinks: true);
      if (type == FileSystemEntityType.notFound) return const AntigravityRuntimeBinaryMissing();
      if (type != FileSystemEntityType.file) return const AntigravityRuntimeBinaryNotAFile();
      return AntigravityRuntimeBinaryFound(
        binary: AntigravityRuntimeBinary(path: requested.resolveSymbolicLinksSync(), target: target),
      );
    } on FileSystemException catch (error, stackTrace) {
      return AntigravityRuntimeStorageFailure(cause: error, stackTrace: stackTrace);
    }
  }
}
