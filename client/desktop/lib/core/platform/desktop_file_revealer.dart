import "dart:io";

import "package:dbus/dbus.dart";
import "package:flutter/foundation.dart" show TargetPlatform, defaultTargetPlatform, visibleForTesting;
import "package:injectable/injectable.dart";
import "package:path/path.dart" as path;
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Selects a file in Finder, File Explorer or the Linux desktop's file manager.
///
/// The paths come from agent-written text: each goes out as one argument, never
/// through a shell, and only to a command that selects a file and never opens it.
@lazySingleton
class DesktopFileRevealer.forTesting({
  required final ConnectionService _connectionService,
  required final ActiveBridgeLocality _locality,
  required final Future<int> Function({required String executable, required List<String> arguments}) _runProcess,
  required final DBusClient Function() _connectToSessionBus,
}) {
  @factoryMethod
  new({required ConnectionService connectionService, required ActiveBridgeLocality locality})
    : this.forTesting(
        connectionService: connectionService,
        locality: locality,
        runProcess: ({required executable, required arguments}) async =>
            (await Process.run(executable, arguments)).exitCode,
        connectToSessionBus: DBusClient.session,
      );

  @visibleForTesting
  this;

  /// Whether the connected bridge runs on this computer.
  bool get canReveal {
    final bridgeId = _connectionService.activeConfig?.bridgeId;
    return bridgeId != null && _locality.isLocalBridge(bridgeId: bridgeId);
  }

  Future<FileRevealOutcome> reveal({required String path}) async {
    try {
      if (FileSystemEntity.typeSync(path) == FileSystemEntityType.notFound) return FileRevealOutcome.missing;
      final shown = await switch (defaultTargetPlatform) {
        TargetPlatform.macOS => _revealInFinder(filePath: path),
        TargetPlatform.windows => _revealInFileExplorer(filePath: path),
        TargetPlatform.linux => _revealInFileManager(filePath: path),
        TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => Future.value(false),
      };
      return shown ? FileRevealOutcome.shown : FileRevealOutcome.failed;
    } on Object catch (error, stackTrace) {
      logw("Showing $path in the file manager failed", error, stackTrace);
      return FileRevealOutcome.failed;
    }
  }

  Future<bool> _revealInFinder({required String filePath}) async =>
      await _runProcess(executable: "/usr/bin/open", arguments: ["-R", filePath]) == 0;

  Future<bool> _revealInFileExplorer({required String filePath}) async {
    // A comma separates File Explorer's arguments, and a path is only quoted
    // when it has a space.
    if (filePath.contains(",") && !filePath.contains(" ")) return false;
    await _runProcess(
      executable: path.windows.join(Platform.environment["SystemRoot"] ?? r"C:\Windows", "explorer.exe"),
      // File Explorer selects nothing in a path with forward slashes.
      arguments: ["/select,", path.windows.normalize(filePath)],
    );
    // It exits with 1 even when it showed the file.
    return true;
  }

  Future<bool> _revealInFileManager({required String filePath}) async {
    final client = _connectToSessionBus();
    try {
      await client.callMethod(
        destination: "org.freedesktop.FileManager1",
        path: DBusObjectPath("/org/freedesktop/FileManager1"),
        interface: "org.freedesktop.FileManager1",
        name: "ShowItems",
        values: [
          DBusArray.string([Uri.file(filePath, windows: false).toString()]),
          const DBusString(""),
        ],
        replySignature: DBusSignature.empty,
      );
      return true;
    } finally {
      await client.close();
    }
  }
}
