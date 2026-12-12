import "package:meta/meta.dart";
import "package:path/path.dart" as p;

/// A file a chat message points at, resolved to an absolute path on the
/// bridge's computer, with the line the reference named, if any.
@immutable
final class const FileReference({
  required final String absolutePath,
  required final int? line,
}) {
  /// The last segment of [absolutePath].
  String get fileName => _pathContextFor(path: absolutePath).basename(absolutePath);

  @override
  bool operator ==(Object other) => other is FileReference && other.absolutePath == absolutePath && other.line == line;

  @override
  int get hashCode => Object.hash(absolutePath, line);

  @override
  String toString() => "FileReference($absolutePath, line: $line)";
}

/// A `scheme:` prefix, which marks a URL rather than a path.
final _scheme = RegExp(r"^[A-Za-z][A-Za-z0-9+.\-]*:");

/// An optional `:line` or `:line:col` suffix.
final _location = RegExp(r"^(.+?)(?::(\d+)(?::\d+)?)?$");

/// A file name ending in an extension that contains a letter, so `v1.2/3.4`
/// and version-like text are not files.
final _extension = RegExp(r"\.[A-Za-z0-9_\-]*[A-Za-z][A-Za-z0-9_\-]*$");

/// A Windows drive path, such as `C:\src\a.cs` or `C:/src/a.cs`.
final _windowsDrive = RegExp(r"^[A-Za-z]:[\\/]");

/// A path separator on either POSIX or Windows.
final _separator = RegExp(r"[\\/]");

/// Characters that never appear in a path a message means to point at.
final _excluded = RegExp(r"""[\s*?<>|"'`~]""");

/// A path as written in a message, before it is resolved, with its line.
typedef RecognizedFilePath = ({String path, int? line});

/// The last segment of a recognised [path], split on either separator.
String recognizedFileName({required String path}) => path.split(_separator).last;

/// Recognises [raw] as a path to a file: a local `file://` URI, an absolute
/// POSIX or Windows path, or a relative path, each containing a separator and
/// ending in a file extension, with an optional `:line` or `:line:col` suffix.
/// Returns `null` for anything else, including a URL (`https://…` or a
/// schemeless host such as `i.redd.it/a.jpg`).
RecognizedFilePath? recognizeFilePath({required String raw}) {
  var text = raw.trim();
  final isUri = text.toLowerCase().startsWith("file://");
  if (isUri) {
    final uri = Uri.tryParse(text);
    if (uri == null || (uri.host.isNotEmpty && uri.host != "localhost")) return null;
    text = uri.path;
    // `file:///C:/a.cs` carries a Windows drive after the leading slash.
    if (text.startsWith("/") && _windowsDrive.hasMatch(text.substring(1))) text = text.substring(1);
  } else if (text.contains("://") || (_scheme.hasMatch(text) && !_windowsDrive.hasMatch(text))) {
    return null;
  }
  final match = _location.firstMatch(text);
  if (match == null) return null;
  final encoded = match.group(1);
  if (encoded == null || !encoded.contains(_separator) || _excluded.hasMatch(encoded)) return null;
  final path = isUri ? Uri.decodeComponent(encoded) : encoded;
  if (!_extension.hasMatch(recognizedFileName(path: path))) return null;
  if (_isSchemelessUrl(path: path)) return null;
  final lineText = match.group(2);
  final line = lineText == null ? null : int.tryParse(lineText);
  return (path: path, line: line == null || line < 1 ? null : line);
}

/// Windows path semantics for a path on a drive, POSIX for anything else.
p.Context _pathContextFor({required String path}) => _windowsDrive.hasMatch(path) ? p.windows : p.posix;

/// A lowercase dotted name, such as `i.redd.it`, with its last label captured.
final _hostLike = RegExp(r"^(?:[a-z0-9-]+\.)+([a-z]+)$");

// ponytail: a short list of common web TLDs, so dotted project folders such as
// `Runner.xcodeproj`, `en.lproj` or `MyApp.app` stay paths. It leaves out TLDs
// that double as folder or file extensions (`app`, `md`, `py`, `rs`, `swift`).
// A host on an unlisted TLD still reads as a path; extend the list if one shows
// up in practice.
final _webTopLevelDomains =
    "ai au be ca cn co com de dev edu eu fr gg gov in info io it jp ly me net nl org ru sh so to tv uk us xyz"
        .split(" ")
        .toSet();

/// Whether [path] is a URL written without a scheme: its first segment is a
/// host (`i.redd.it`, `github.com`) rather than a directory, so resolving it
/// against the session directory would invent a missing file. An absolute
/// path, `./`, `../` and a hidden directory (`.github`) never match, and
/// neither does a folder like `v1.2` whose last label is not a web TLD.
bool _isSchemelessUrl({required String path}) {
  final host = _hostLike.firstMatch(path.split(_separator).first)?.group(1);
  return host != null && _webTopLevelDomains.contains(host);
}

/// Whether [raw] reads as a reference to a file, before it is resolved
/// against a session's directory.
bool looksLikeFileReference({required String raw}) => recognizeFilePath(raw: raw) != null;

/// Parses [raw] as a [FileReference] when it names an absolute path, for a
/// Markdown link with no session directory to resolve a relative path
/// against. Markdown percent-encodes a link's spaces and non-ASCII letters,
/// so a plain path is decoded first; a `file://` URI decodes itself. Returns
/// `null` when [raw] is not a file reference or is relative.
FileReference? parseAbsoluteFileReference({required String raw}) {
  final recognized = recognizeFilePath(raw: raw);
  if (recognized == null) return null;
  final path = raw.trim().toLowerCase().startsWith("file://") ? recognized.path : _decodePercents(raw: recognized.path);
  final context = _pathContextFor(path: path);
  if (!context.isAbsolute(path)) return null;
  return FileReference(absolutePath: context.normalize(path), line: recognized.line);
}

/// [raw] with its percent escapes decoded, or as it is when one is malformed,
/// as in a file literally named `100%.txt`.
String _decodePercents({required String raw}) {
  if (_malformedPercent.hasMatch(raw)) return raw;
  try {
    return Uri.decodeFull(raw);
  } on FormatException {
    // Escapes that are not UTF-8.
    return raw;
  }
}

final _malformedPercent = RegExp("%(?![0-9A-Fa-f]{2})");

/// Parses [raw] as a [FileReference], resolving a relative path against
/// [sessionDirectory], with the path semantics of that directory's host.
/// Returns `null` when [raw] is not a file reference.
FileReference? parseFileReference({required String raw, required String sessionDirectory}) {
  final recognized = recognizeFilePath(raw: raw);
  if (recognized == null) return null;
  final path = recognized.path;
  final context = _pathContextFor(path: sessionDirectory);
  final absolutePath = context.normalize(context.isAbsolute(path) ? path : context.join(sessionDirectory, path));
  if (!context.isAbsolute(absolutePath)) return null;
  return FileReference(absolutePath: absolutePath, line: recognized.line);
}
