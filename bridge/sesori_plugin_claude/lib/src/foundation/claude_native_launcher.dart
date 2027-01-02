import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";

/// [executable] when it is the launcher Anthropic's installer manages, else
/// null: npm, Homebrew and WinGet install elsewhere, and a launcher the user
/// replaced doesn't link straight to an installed version.
String? claudeNativeLauncher({required String? executable, required Map<String, String> environment}) {
  final home = resolveUserHomeDirectory(environment: environment);
  if (executable == null || home == null) return null;
  final launcher = p.join(home, ".local", "bin", Platform.isWindows ? "claude.exe" : "claude");
  if (!p.equals(executable, launcher)) return null;
  final versions = p.join(home, ".local", "share", "claude", "versions");
  if (Platform.isWindows) {
    // There the launcher is a copy of an installed version, not a link.
    final folder = Directory(versions);
    if (!folder.existsSync()) return null;
    final size = File(launcher).lengthSync();
    return folder.listSync().any((entry) => entry is File && entry.lengthSync() == size) ? launcher : null;
  }
  if (!FileSystemEntity.isLinkSync(launcher)) return null;
  final target = Link(launcher).targetSync();
  final isVersion = SemanticVersion.tryParse(value: p.basename(target)) != null;
  return isVersion && p.equals(p.dirname(target), versions) ? launcher : null;
}
