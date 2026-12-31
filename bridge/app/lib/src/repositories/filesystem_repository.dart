import "dart:async" show TimeoutException;
import "dart:convert";
import "dart:io";
import "dart:math" show max, min;
import "dart:typed_data";

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show resolveUserHomeDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart"
    show
        FilePartResponse,
        FilePreviewResponse,
        FilesystemSuggestion,
        FilesystemSuggestions,
        filePartBytes,
        maxFilePreviewBytes,
        maxTranscriptImageBytes;

import "../api/drive_roots_api.dart";
import "../api/filesystem_api.dart";
import "../foundation/filesystem_permission_validator.dart";

/// Thrown when a filesystem operation fails because the host OS denied access
/// (e.g. macOS Full Disk Access not granted to the application or terminal
/// running the bridge). Carries the [path] that could not be accessed.
class FilesystemPermissionDeniedException({required final String path}) implements Exception {
  @override
  String toString() => "FilesystemPermissionDeniedException: permission denied: $path";
}

/// Thrown when a directory that was expected to exist could not be found.
class FilesystemDirectoryNotFoundException({required final String path}) implements Exception {
  @override
  String toString() => "FilesystemDirectoryNotFoundException: directory not found: $path";
}

/// The kind of entity at a path, as resolved by [FilesystemRepository.classifyPath].
enum FilesystemEntityKind() {
  notFound,
  notDirectory,
  directory,
}

/// The outcome of preparing a directory for creation. [alreadyExists] covers
/// any entity occupying the target path, not only a directory.
enum CreatableDirectoryStatus() {
  creatable,
  parentMissing,
  alreadyExists,
}

sealed class BoundedTextFileReadResult();

class BoundedTextFileContent({required final String content}) extends BoundedTextFileReadResult;

class BoundedTextFileMissing() extends BoundedTextFileReadResult;

class BoundedTextFileBinary() extends BoundedTextFileReadResult;

class BoundedTextFileTooLarge() extends BoundedTextFileReadResult;

class BoundedTextFileReadFailure() extends BoundedTextFileReadResult;

/// What [FilesystemRepository.readImageFile] found at a path.
sealed class const ImageFileReadResult();

/// The file's bytes and the MIME type its extension names; the bytes are not
/// checked against it.
final class const ImageFileContent({required final Uint8List bytes, required final String mime})
    extends ImageFileReadResult;

final class const ImageFileMissing() extends ImageFileReadResult;

final class const ImageFileDenied() extends ImageFileReadResult;

/// Over [maxTranscriptImageBytes].
final class const ImageFileTooLarge({required final int byteLength}) extends ImageFileReadResult;

/// Not a regular file, or its extension is not a previewable image's.
final class const ImageFileUnsupported() extends ImageFileReadResult;

/// Layer 2 aggregator over [FilesystemApi]. Owns the mapping from raw
/// `dart:io` results into shared models and the classification of
/// [FileSystemException]s into typed domain errors. Handlers consume the typed
/// results/exceptions and map them to HTTP statuses.
class FilesystemRepository({
  required final FilesystemApi _filesystemApi,
  required final FilesystemPermissionValidator _permissionValidator,
  required final DriveRootsApi _driveRootsApi,
}) {
  static const _driveProbeTimeout = Duration(seconds: 2);

  /// How long a folder's links may take to resolve, so a stalled network
  /// mount cannot hold up a folder comparison.
  static const _folderResolveTimeout = Duration(seconds: 2);

  /// The OS errors of a missing path: `ENOENT` on macOS and Linux, and
  /// `ERROR_FILE_NOT_FOUND` and `ERROR_PATH_NOT_FOUND` on Windows.
  static const _missingPathErrors = {2, 3};

  static const _binaryExtensions = <String>{
    "png",
    "jpg",
    "jpeg",
    "gif",
    "ico",
    "webp",
    "bmp",
    "tiff",
    "woff",
    "woff2",
    "ttf",
    "otf",
    "eot",
    "zip",
    "tar",
    "gz",
    "bz2",
    "xz",
    "7z",
    "rar",
    "mp3",
    "mp4",
    "wav",
    "ogg",
    "webm",
    "avi",
    "mov",
    "flac",
    "pdf",
    "doc",
    "docx",
    "xls",
    "xlsx",
    "ppt",
    "pptx",
    "exe",
    "dll",
    "so",
    "dylib",
    "bin",
    "wasm",
    "class",
    "pyc",
    "sqlite",
    "db",
  };

  /// Image extensions a file preview returns as an image, with their MIME types.
  static const _previewImageMimeTypes = <String, String>{
    "png": "image/png",
    "jpg": "image/jpeg",
    "jpeg": "image/jpeg",
    "gif": "image/gif",
    "webp": "image/webp",
  };

  /// Video extensions a file preview returns as a video: formats the iOS and
  /// Android web views play.
  static const _previewVideoExtensions = <String>{"mp4", "m4v", "mov"};

  bool directoryExists({required String path}) {
    return _guard(path: path, () => _filesystemApi.directoryExists(path: path));
  }

  /// The host directory shown when the client has not selected a prefix yet.
  String get defaultBrowsePath {
    return resolveUserHomeDirectory(environment: _filesystemApi.environment) ?? _filesystemApi.currentDirectoryPath();
  }

  /// [path] with a leading `~` expanded against the user's home and
  /// normalised, so without a trailing slash. Links are kept as spelled.
  String expandFolder({required String path}) {
    final home = resolveUserHomeDirectory(environment: _filesystemApi.environment);
    final expanded = switch (home) {
      final home? when path == "~" => home,
      final home? when path.startsWith("~/") || path.startsWith("~${p.separator}") => p.join(home, path.substring(2)),
      _ => path,
    };
    return p.normalize(expanded);
  }

  /// The absolute [path] with its symlinks resolved, such as macOS's `/tmp` to
  /// `/private/tmp`. When [path] does not exist, its nearest existing ancestor
  /// is resolved and the rest appended, so a deleted folder under a linked
  /// parent still compares equal. A relative [path], or one that cannot be
  /// resolved within [_folderResolveTimeout], is returned as is.
  Future<String> canonicalFolder({required String path}) async {
    if (!p.isAbsolute(path)) return path;
    try {
      return await _filesystemApi.resolveDirectoryPathAsync(path: path).timeout(_folderResolveTimeout);
    } on FileSystemException catch (error, stackTrace) {
      if (!_missingPathErrors.contains(error.osError?.errorCode)) {
        Log.w("FilesystemRepository: could not resolve links in $path; comparing it as given", error, stackTrace);
        return path;
      }
      final parent = p.dirname(path);
      if (parent == path) return path;
      return p.join(await canonicalFolder(path: parent), p.basename(path));
    } on TimeoutException catch (error, stackTrace) {
      Log.w("FilesystemRepository: resolving links in $path timed out; comparing it as given", error, stackTrace);
      return path;
    }
  }

  /// The drives the folder browser lists beside Home: a Windows host's mounted
  /// drive roots, such as `C:\`, in letter order, or the writable disks and
  /// partitions mounted in a macOS or Linux host's usual mount folders, in
  /// path order. Empty when the mount table is unreadable.
  ///
  /// Every candidate is probed at once, and a probe that fails or has not
  /// answered within [_driveProbeTimeout] counts as unmounted, so an
  /// inaccessible or disconnected network drive cannot hold up or fail the
  /// listing it rides on.
  Future<List<String>> listDriveRoots() async {
    final List<String> candidates;
    try {
      candidates = await _driveRootsApi.listCandidates();
    } on Exception catch (error, stackTrace) {
      Log.w("FilesystemRepository: omitting mounted drives after a failed mount-table read", error, stackTrace);
      return const [];
    }
    final mounted = await Future.wait([for (final root in candidates) _probeDrive(root: root)]);
    return [
      for (final (index, root) in candidates.indexed)
        if (mounted[index]) root,
    ];
  }

  Future<bool> _probeDrive({required String root}) async {
    try {
      return await _filesystemApi.directoryExistsAsync(path: root).timeout(_driveProbeTimeout, onTimeout: () => false);
    } on FileSystemException catch (error, stackTrace) {
      Log.w("FilesystemRepository: omitting drive $root after a failed probe", error, stackTrace);
      return false;
    }
  }

  /// The folder browser's listing: the children of [prefix], or, for the
  /// browser's opening request without a prefix, the children of
  /// [defaultBrowsePath] together with the host's drives. Only the
  /// opening request carries the drives: they do not change while it browses.
  ///
  /// Throws like [listSuggestions].
  Future<FilesystemSuggestions> listBrowserSuggestions({required String? prefix, required int maxResults}) async {
    if (prefix != null) return listSuggestions(prefix: prefix, maxResults: maxResults);
    final suggestions = listSuggestions(prefix: defaultBrowsePath, maxResults: maxResults);
    return suggestions.copyWith(driveRoots: await listDriveRoots());
  }

  bool isKnownBinaryFile({required String relativePath}) {
    return _binaryExtensions.contains(_extensionOf(path: relativePath));
  }

  /// The lowercase extension of [path] without its dot, or null without one.
  String? _extensionOf({required String path}) {
    final extension = p.extension(path).toLowerCase();
    return extension.isEmpty ? null : extension.substring(1);
  }

  /// A read-only preview of the file at [absolutePath], following links: its
  /// text up to [maxFilePreviewBytes], a known image up to
  /// [maxTranscriptImageBytes], or, when the client [acceptsPdf] or
  /// [acceptsVideo], a PDF or a known video up to [maxFilePreviewBytes].
  ///
  /// Rethrows a [FileSystemException] that is neither a permission denial nor
  /// a missing file.
  FilePreviewResponse readPreviewFile({
    required String absolutePath,
    required bool acceptsPdf,
    required bool acceptsVideo,
  }) {
    final extension = _extensionOf(path: absolutePath);
    if (_previewImageMimeTypes.containsKey(extension)) {
      return switch (readImageFile(absolutePath: absolutePath)) {
        ImageFileContent(:final bytes, :final mime) => FilePreviewResponse.image(
          mime: mime,
          base64: base64Encode(bytes),
          byteLength: bytes.length,
        ),
        ImageFileMissing() => const FilePreviewResponse.missing(),
        ImageFileDenied() => const FilePreviewResponse.denied(),
        ImageFileTooLarge(:final byteLength) => FilePreviewResponse.tooLarge(byteLength: byteLength),
        ImageFileUnsupported() => const FilePreviewResponse.unsupported(),
      };
    }
    final limit = _previewLimitOf(extension: extension);
    FilePreviewResponse tooLarge() =>
        FilePreviewResponse.tooLarge(byteLength: _filesystemApi.fileLength(path: absolutePath));
    return _readRegularFile(
      path: absolutePath,
      missing: const FilePreviewResponse.missing(),
      denied: const FilePreviewResponse.denied(),
      notRegularFile: const FilePreviewResponse.unsupported(),
      read: () {
        if (extension == "pdf" && acceptsPdf) {
          final bytes = _filesystemApi.readFilePrefix(path: absolutePath, maxBytes: limit);
          if (bytes.length > limit) return tooLarge();
          return FilePreviewResponse.pdf(base64: base64Encode(bytes));
        }
        if (acceptsVideo && _previewVideoExtensions.contains(extension)) {
          final bytes = _filesystemApi.readFilePrefix(path: absolutePath, maxBytes: limit);
          if (bytes.length > limit) return tooLarge();
          return FilePreviewResponse.video(base64: base64Encode(bytes));
        }
        // Asked before reading too, so a large archive is refused as one.
        if (_isBinary(extension: extension, bytes: const [])) return const FilePreviewResponse.unsupported();

        final bytes = _filesystemApi.readFilePrefix(path: absolutePath, maxBytes: limit);
        if (bytes.length > limit) return tooLarge();
        if (_isBinary(extension: extension, bytes: bytes)) return const FilePreviewResponse.unsupported();
        try {
          return FilePreviewResponse.text(content: utf8.decode(bytes));
        } on FormatException {
          return const FilePreviewResponse.unsupported();
        }
      },
    );
  }

  /// Part [part] of the file at [absolutePath], [filePartBytes] long but for
  /// the last. Every part follows [readPreviewFile]'s rules for the whole file,
  /// as it is now: only a file over the limit for its kind is read in parts,
  /// and [_isBinary] sees its first part along with the asked one. Whether the
  /// whole text is UTF-8 is up to the client, as a part can end inside a
  /// character.
  ///
  /// Rethrows a [FileSystemException] that is neither a permission denial nor
  /// a missing file.
  FilePartResponse readFilePart({required String absolutePath, required int part}) {
    final extension = _extensionOf(path: absolutePath);
    final isMedia =
        extension == "pdf" ||
        _previewImageMimeTypes.containsKey(extension) ||
        _previewVideoExtensions.contains(extension);
    return _readRegularFile(
      path: absolutePath,
      missing: const FilePartResponse.missing(),
      denied: const FilePartResponse.denied(),
      notRegularFile: const FilePartResponse.unsupported(),
      read: () {
        if (!isMedia && _isBinary(extension: extension, bytes: const [])) return const FilePartResponse.unsupported();

        // Right before opening: a file that changes from here on has another
        // mark in the next part.
        final modified = _filesystemApi.fileStat(path: absolutePath).modified;
        // The size and all bytes come from this one opened file, so a file
        // swapped in meanwhile is never judged by the other's content.
        final file = _filesystemApi.openFileForReading(path: absolutePath);
        try {
          final byteLength = file.lengthSync();
          if (byteLength <= _previewLimitOf(extension: extension)) return const FilePartResponse.withinLimit();
          final bytes = _readPart(file: file, part: part, byteLength: byteLength);
          if (!isMedia) {
            final first = part == 0 ? bytes : _readPart(file: file, part: 0, byteLength: byteLength);
            if (_isBinary(extension: extension, bytes: first) || _isBinary(extension: extension, bytes: bytes)) {
              return const FilePartResponse.unsupported();
            }
          }
          return FilePartResponse.part(
            base64: base64Encode(bytes),
            byteLength: byteLength,
            changeMark: "$byteLength-${modified.millisecondsSinceEpoch}",
          );
        } finally {
          file.closeSync();
        }
      },
    );
  }

  /// All bytes of part [part] of [file], which is [byteLength] long. One read
  /// may return fewer than asked for.
  Uint8List _readPart({required RandomAccessFile file, required int part, required int byteLength}) {
    final start = part * filePartBytes;
    final bytes = Uint8List(min(filePartBytes, max(0, byteLength - start)));
    file.setPositionSync(start);
    var filled = 0;
    while (filled < bytes.length) {
      final count = file.readIntoSync(bytes, filled);
      if (count == 0) break;
      filled += count;
    }
    return Uint8List.sublistView(bytes, 0, filled);
  }

  /// The largest file with [extension] that a preview returns whole.
  int _previewLimitOf({required String? extension}) =>
      _previewImageMimeTypes.containsKey(extension) ? maxTranscriptImageBytes : maxFilePreviewBytes;

  /// Whether no preview shows a file with [extension] that holds [bytes]. Not
  /// asked for the images, PDFs and videos a preview does show.
  bool _isBinary({required String? extension, required List<int> bytes}) =>
      _binaryExtensions.contains(extension) || bytes.contains(0);

  /// The image at [absolutePath], following links, when its extension is a
  /// previewable image's (png, jpg, jpeg, gif or webp), up to
  /// [maxTranscriptImageBytes]. Files are classified as [readPreviewFile]
  /// classifies them.
  ///
  /// Rethrows a [FileSystemException] that is neither a permission denial nor
  /// a missing file.
  ImageFileReadResult readImageFile({required String absolutePath}) {
    final extension = _extensionOf(path: absolutePath);
    final mime = _previewImageMimeTypes[extension];
    if (mime == null) return const ImageFileUnsupported();
    final limit = _previewLimitOf(extension: extension);
    return _readRegularFile(
      path: absolutePath,
      missing: const ImageFileMissing(),
      denied: const ImageFileDenied(),
      notRegularFile: const ImageFileUnsupported(),
      read: () {
        final bytes = _filesystemApi.readFilePrefix(path: absolutePath, maxBytes: limit);
        if (bytes.length > limit) {
          return ImageFileTooLarge(byteLength: _filesystemApi.fileLength(path: absolutePath));
        }
        return ImageFileContent(bytes: Uint8List.fromList(bytes), mime: mime);
      },
    );
  }

  /// [read]'s result when [path] is a regular file, following links, and
  /// [missing], [denied] or [notRegularFile] otherwise. Only a regular file
  /// is opened: reading a pipe, socket or device could block the bridge.
  ///
  /// Rethrows a [FileSystemException] that is neither a permission denial nor
  /// a missing file.
  T _readRegularFile<T>({
    required String path,
    required T missing,
    required T denied,
    required T notRegularFile,
    required T Function() read,
  }) {
    try {
      var entityType = _filesystemApi.entityType(path: path);
      // Resolving follows a link to its target. A failed lookup also reports
      // notFound, so resolving surfaces its real cause, such as a denied
      // parent folder, as a FileSystemException. Neither opens the file.
      if (entityType == FileSystemEntityType.link || entityType == FileSystemEntityType.notFound) {
        entityType = _filesystemApi.entityType(path: _filesystemApi.resolveFilePath(path: path));
      }
      if (entityType == FileSystemEntityType.notFound) return missing;
      if (entityType != FileSystemEntityType.file) return notRegularFile;
      return read();
    } on FileSystemException catch (error) {
      if (_permissionValidator.isPermissionDenied(error: error)) return denied;
      // Dart raises PathNotFoundException for Windows' missing-folder error
      // (code 3), which isFileMissing does not recognise.
      if (error is PathNotFoundException || _permissionValidator.isFileMissing(error: error)) return missing;
      rethrow;
    }
  }

  BoundedTextFileReadResult readBoundedTextFile({
    required String rootDirectoryPath,
    required String relativePath,
    required int maxBytes,
  }) {
    if (isKnownBinaryFile(relativePath: relativePath)) {
      return BoundedTextFileBinary();
    }

    final absoluteRootPath = p.normalize(p.absolute(rootDirectoryPath));
    final candidatePath = p.normalize(p.absolute(p.join(rootDirectoryPath, relativePath)));
    if (candidatePath != absoluteRootPath && !p.isWithin(absoluteRootPath, candidatePath)) {
      return BoundedTextFileReadFailure();
    }

    try {
      final entityType = _filesystemApi.entityType(path: candidatePath);
      if (entityType == FileSystemEntityType.link) {
        return BoundedTextFileReadFailure();
      }
      if (entityType == FileSystemEntityType.notFound) {
        return BoundedTextFileMissing();
      }

      final resolvedPath = p.normalize(_filesystemApi.resolveFilePath(path: candidatePath));
      final resolvedRootPath = p.normalize(_filesystemApi.resolveDirectoryPath(path: rootDirectoryPath));
      if (resolvedPath != resolvedRootPath && !p.isWithin(resolvedRootPath, resolvedPath)) {
        return BoundedTextFileReadFailure();
      }

      final bytes = _filesystemApi.readFilePrefix(
        path: candidatePath,
        maxBytes: maxBytes,
      );
      if (bytes.length > maxBytes) {
        return BoundedTextFileTooLarge();
      }
      if (bytes.contains(0)) {
        return BoundedTextFileBinary();
      }
      try {
        return BoundedTextFileContent(content: utf8.decode(bytes));
      } on FormatException {
        return BoundedTextFileBinary();
      }
    } on FileSystemException {
      return BoundedTextFileReadFailure();
    }
  }

  /// Lists child directories of [prefix], skipping dotfiles, mapped to shared
  /// [FilesystemSuggestion]s sorted by name.
  ///
  /// Throws [FilesystemPermissionDeniedException] on an OS permission denial,
  /// [FilesystemDirectoryNotFoundException] when [prefix] does not exist.
  FilesystemSuggestions listSuggestions({required String prefix, required int maxResults}) {
    return _guard(path: prefix, () {
      if (!_filesystemApi.directoryExists(path: prefix)) {
        throw FilesystemDirectoryNotFoundException(path: prefix);
      }

      // Filter, sort, and truncate by name FIRST, then probe `.git` only for
      // the selected entries. Probing every child up front would stat
      // directories that will never be returned and, because the probe runs
      // inside _guard, an unreadable out-of-page child could 403 the whole
      // listing.
      final selected =
          _filesystemApi
              .listDirectories(path: prefix)
              .map((d) => (path: d.path, name: p.basename(d.path)))
              .where((e) => !e.name.startsWith("."))
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));

      final suggestions = selected
          .take(maxResults)
          .map(
            (e) => FilesystemSuggestion(
              path: e.path,
              name: e.name,
              isGitRepo: _filesystemApi.gitDirectoryExists(directoryPath: e.path),
            ),
          )
          .toList();

      return FilesystemSuggestions(data: suggestions, path: prefix);
    });
  }

  /// Classifies what exists at [path].
  ///
  /// Throws [FilesystemPermissionDeniedException] on an OS permission denial.
  /// A directory that can be stat'ed but not read (e.g. macOS Full Disk
  /// Access/TCC denial) is probed here so the open-project path surfaces the
  /// same actionable permission error as browsing/creation, instead of
  /// returning [FilesystemEntityKind.directory] and failing later as a generic
  /// upstream error.
  FilesystemEntityKind classifyPath({required String path}) {
    return _guard(path: path, () {
      final type = _filesystemApi.entityType(path: path);
      if (type == FileSystemEntityType.notFound) {
        return FilesystemEntityKind.notFound;
      }
      // A link to a folder opens as that folder on macOS and Linux, where the
      // project then stores the folder it resolves to. Windows stores a path
      // as spelled, so a link there would open beside its target as a second
      // project; it stays refused.
      final isLinkedDirectory =
          type == FileSystemEntityType.link && !Platform.isWindows && _filesystemApi.directoryExists(path: path);
      if (type != FileSystemEntityType.directory && !isLinkedDirectory) {
        return FilesystemEntityKind.notDirectory;
      }
      // Probe readability: a stat-only success is not enough to open the
      // directory as a project. A permission denial here is translated to
      // FilesystemPermissionDeniedException by _guard.
      _filesystemApi.listDirectories(path: path);
      return FilesystemEntityKind.directory;
    });
  }

  /// Checks whether [path] can be created as a new project directory.
  ///
  /// Anything already occupying [path] — a directory, a file, or a link —
  /// reports [CreatableDirectoryStatus.alreadyExists]: the name is taken either
  /// way, and creation would fail on all of them. Reporting only the directory
  /// case would leave a file with that name to surface later as a generic
  /// creation failure rather than the name conflict it is.
  ///
  /// Throws [FilesystemPermissionDeniedException] on an OS permission denial.
  CreatableDirectoryStatus checkCreatableDirectory({required String path}) {
    return _guard(path: path, () {
      if (!_filesystemApi.directoryExists(path: _filesystemApi.parentPath(path: path))) {
        return CreatableDirectoryStatus.parentMissing;
      }
      if (_filesystemApi.entityType(path: path) != FileSystemEntityType.notFound) {
        return CreatableDirectoryStatus.alreadyExists;
      }
      return CreatableDirectoryStatus.creatable;
    });
  }

  /// Creates the directory at [path].
  ///
  /// Throws [FilesystemPermissionDeniedException] on an OS permission denial.
  void createDirectory({required String path}) {
    _guard(path: path, () {
      _filesystemApi.createDirectory(path: path);
    });
  }

  Set<String> listDirectoryEntryNames({required String path}) {
    return _guard(path: path, () => _filesystemApi.listEntryNames(path: path).toSet());
  }

  void deleteDirectoryRecursively({required String path}) {
    _guard(path: path, () => _filesystemApi.deleteDirectoryRecursively(path: path));
  }

  /// Runs [action], translating any [FileSystemException] permission denial
  /// into a [FilesystemPermissionDeniedException] for [path]. Non-permission
  /// failures rethrow unchanged for the caller to map to a generic error.
  T _guard<T>(T Function() action, {required String path}) {
    try {
      return action();
    } on FileSystemException catch (error) {
      if (_permissionValidator.isPermissionDenied(error: error)) {
        throw FilesystemPermissionDeniedException(path: path);
      }
      rethrow;
    }
  }
}
