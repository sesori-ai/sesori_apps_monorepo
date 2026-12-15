import "dart:convert";
import "dart:io" as io;

import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "models/codex_auth_file_dto.dart";

/// Layer-1 filesystem boundary for Codex account homes. Makes no decisions;
/// `CodexAccountHomeRepository` holds the rules.
class const CodexAccountHomeApi() {
  Future<void> ensureDirectory({required String path}) => io.Directory(path).create(recursive: true);

  /// Creates an empty file at [path] unless one exists.
  Future<void> ensureFile({required String path}) => io.File(path).create(recursive: true);

  Future<List<String>> listEntryNames({required String directory}) =>
      io.Directory(directory).list(followLinks: false).map((entry) => p.basename(entry.path)).toList();

  /// Whether anything, a dangling link included, sits at [path].
  bool entryExists({required String path}) =>
      io.FileSystemEntity.typeSync(path, followLinks: false) != io.FileSystemEntityType.notFound;

  Future<void> createLink({required String path, required String target}) => io.Link(path).create(target);

  /// The ID token claims of the login file `auth.json` at [path]. Null when
  /// there is no file (a keychain login, or none) or it holds no ID token, as
  /// an API key login does. Only the token's payload is decoded.
  Future<CodexIdTokenClaimsDto?> readIdTokenClaims({required String path}) async {
    final file = io.File(path);
    if (!file.existsSync()) return null;
    final idToken = CodexAuthFileDto.fromJson(jsonDecodeMap(await file.readAsString())).tokens?.idToken;
    final payload = idToken?.split(".").elementAtOrNull(1);
    if (payload == null) return null;
    return CodexIdTokenClaimsDto.fromJson(jsonDecodeMap(utf8.decode(base64Url.decode(base64Url.normalize(payload)))));
  }

  Future<void> deleteFileIfExists({required String path}) async {
    final file = io.File(path);
    if (file.existsSync()) await file.delete();
  }
}
