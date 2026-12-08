import "dart:io" show Platform;

import "package:path/path.dart" as path;

import "platform_target.dart";

/// Resolves the current user's home directory from platform environment values.
///
/// Prefers `USERPROFILE` on Windows and `HOME` elsewhere, then falls back to
/// the other value. Missing and whitespace-only values are ignored.
String? resolveUserHomeDirectory({required Map<String, String> environment}) {
  final keys = Platform.isWindows ? const ["USERPROFILE", "HOME"] : const ["HOME", "USERPROFILE"];
  for (final key in keys) {
    final value = environment[key];
    if (value != null && value.trim().isNotEmpty) return value;
  }
  return null;
}

/// The single canonical Sesori application data directory for the host bridge.
///
/// `<LOCALAPPDATA>/sesori` on Windows, `<HOME>/.local/share/sesori` elsewhere.
/// One resolution shared by every consumer (the auth token store, the SQLite
/// database, …) so the bridge never disagrees with itself about where its files
/// live. Throws [StateError] when the platform's home environment variable is
/// unset.
String sesoriDataDirectory() {
  if (Platform.isWindows) {
    final localAppData = Platform.environment["LOCALAPPDATA"];
    if (localAppData == null || localAppData.isEmpty) {
      throw StateError("LOCALAPPDATA environment variable not set");
    }
    return "$localAppData/sesori";
  }
  final homeDir = resolveUserHomeDirectory(environment: Platform.environment);
  if (homeDir == null) {
    throw StateError("HOME environment variable not set");
  }
  return "$homeDir/.local/share/sesori";
}

/// The root that holds every bridge-created git worktree: `<home>/.sesori/worktrees`.
///
/// Outside every project, so editors opening a project do not index its
/// worktrees as nested projects, and under a home dot-folder, so history
/// import hides sessions run there instead of listing them as projects.
/// Shared by every bridge data directory, like the attachment root. Throws
/// [StateError] when the home environment variable is unset.
String sesoriWorktreesDirectory() => path.join(_sesoriHomeDirectory(), "worktrees");

/// The root that holds one bridge-created folder per project-less session:
/// `<home>/.sesori/scratch`.
///
/// A hidden home folder, so cloud-sync tools and editors leave the sessions'
/// files alone. Shared by every bridge data directory, like the worktree root.
/// Throws [StateError] when the home environment variable is unset.
String sesoriScratchDirectory() => path.join(_sesoriHomeDirectory(), "scratch");

/// The root that holds the files sent with prompts, one folder per session:
/// `<home>/.sesori/uploads`.
///
/// A hidden home folder, like the scratch root, so cloud-sync tools and
/// editors leave the files alone, and outside every project, so agents read
/// them by absolute path. Shared by every bridge data directory. Throws
/// [StateError] when the home environment variable is unset.
String sesoriUploadsDirectory() => path.join(_sesoriHomeDirectory(), "uploads");

/// The root that holds the Markdown transcripts sent into sessions, one folder
/// per receiving session: `<home>/.sesori/transcripts`.
///
/// Beside the uploads root and for the same reasons: hidden from cloud-sync
/// tools and editors, and outside every project, so agents read the files by
/// absolute path. Shared by every bridge data directory. Throws [StateError]
/// when the home environment variable is unset.
String sesoriTranscriptsDirectory() => path.join(_sesoriHomeDirectory(), "transcripts");

/// The root that holds the copies of the images agents send on pages, one
/// folder per sending session: `<home>/.sesori/page-images`.
///
/// Beside the uploads root and for the same reasons. Shared by every bridge
/// data directory. Throws [StateError] when the home environment variable is
/// unset.
String sesoriPageImagesDirectory() => path.join(_sesoriHomeDirectory(), "page-images");

/// The root that holds the output of the shell commands wake-ups and tasks
/// run, one folder per session: `<home>/.sesori/command-output`.
///
/// Beside the uploads root and for the same reasons, and unlike `/tmp` it
/// survives a reboot. Shared by every bridge data directory. Throws
/// [StateError] when the home environment variable is unset.
String sesoriCommandOutputDirectory() => path.join(_sesoriHomeDirectory(), "command-output");

/// The folder that holds what the orchestrator and agents of the Sesori
/// profile [profileId] learn: `<home>/.sesori/profiles/<profileId>/learning`.
///
/// Beside the scratch root and for the same reasons. Profile ids are random,
/// so every bridge data directory can share the root. Throws [StateError]
/// when the home environment variable is unset.
String sesoriProfileLearningDirectory({required String profileId}) =>
    path.join(_sesoriHomeDirectory(), "profiles", profileId, "learning");

/// The folder the script of the duty [dutyId], of the Sesori profile
/// [profileId], keeps its state in between runs:
/// `<home>/.sesori/profiles/<profileId>/duties/<dutyId>`.
///
/// Beside the profile's learning folder. Throws [StateError] when the home
/// environment variable is unset.
String sesoriDutyStateDirectory({required String profileId, required String dutyId}) =>
    path.join(_sesoriHomeDirectory(), "profiles", profileId, "duties", dutyId);

/// `<home>/.sesori`, the one home folder that holds Sesori's worktrees,
/// scratch folders, prompt uploads, sent transcripts, page images, command
/// output and profile files.
String _sesoriHomeDirectory() => path.join(_requireUserHome(environment: Platform.environment), ".sesori");

/// Resolves the persistent attachment root shared by every bridge data directory
/// for the current OS user.
String sesoriAttachmentsDirectory() => resolveSesoriAttachmentsDirectory(
  environment: Platform.environment,
  operatingSystem: PlatformOs.fromOperatingSystem(
    operatingSystem: Platform.operatingSystem,
  ),
);

/// Resolves the shared attachment root for an explicit environment and OS.
///
/// Linux intentionally honors an absolute `XDG_DATA_HOME` even though the older
/// [sesoriDataDirectory] convention predates that support. Attachments are a
/// new platform-native store rather than another account-bound data directory.
String resolveSesoriAttachmentsDirectory({
  required Map<String, String> environment,
  required PlatformOs operatingSystem,
}) {
  final pathContext = operatingSystem == PlatformOs.windows
      ? path.Context(style: path.Style.windows)
      : path.Context(style: path.Style.posix);
  final xdgDataHome = _nonBlank(environment["XDG_DATA_HOME"]);
  return switch (operatingSystem) {
    PlatformOs.macos => pathContext.join(
      _requireUserHome(environment: environment),
      "Library",
      "Application Support",
      "Sesori Attachments",
    ),
    PlatformOs.linux => pathContext.join(
      xdgDataHome != null && pathContext.isAbsolute(xdgDataHome)
          ? xdgDataHome
          : pathContext.join(
              _requireUserHome(environment: environment),
              ".local",
              "share",
            ),
      "sesori-attachments",
    ),
    PlatformOs.windows => pathContext.join(
      _nonBlank(environment["LOCALAPPDATA"]) ?? (throw StateError("LOCALAPPDATA environment variable not set")),
      "Sesori Attachments",
    ),
  };
}

String _requireUserHome({required Map<String, String> environment}) =>
    resolveUserHomeDirectory(environment: environment) ?? (throw StateError("HOME environment variable not set"));

String? _nonBlank(String? value) => value == null || value.trim().isEmpty ? null : value;
