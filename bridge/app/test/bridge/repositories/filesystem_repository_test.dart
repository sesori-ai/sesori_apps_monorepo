import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math" show Random;
import "dart:typed_data";

import "package:fake_async/fake_async.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/drive_roots_api.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/filesystem_permission_validator.dart";
import "package:sesori_bridge/src/foundation/relay_plaintext_codec.dart";
import "package:sesori_bridge/src/repositories/filesystem_repository.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_filesystem_api.dart";
import "../../helpers/fake_process_runner.dart";
import "../../helpers/test_drive_roots_api.dart";

void main() {
  group("FilesystemRepository", () {
    late Directory tempDir;
    late FilesystemRepository repository;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync("fs_repo_test_");
      repository = FilesystemRepository(
        filesystemApi: const FilesystemApi(),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test("directoryExists delegates directory probes", () {
      expect(repository.directoryExists(path: tempDir.path), isTrue);
      expect(repository.directoryExists(path: "${tempDir.path}/missing"), isFalse);
    });

    test("reads SVG files as bounded text", () {
      File("${tempDir.path}/icon.svg").writeAsStringSync("<svg></svg>");

      final result = repository.readBoundedTextFile(
        rootDirectoryPath: tempDir.path,
        relativePath: "icon.svg",
        maxBytes: 100,
      );

      expect(result, isA<BoundedTextFileContent>());
    });

    test("returns read failure for symlinks instead of missing content", () {
      File("${tempDir.path}/target.txt").writeAsStringSync("target");
      Link("${tempDir.path}/link.txt").createSync("${tempDir.path}/target.txt");

      final result = repository.readBoundedTextFile(
        rootDirectoryPath: tempDir.path,
        relativePath: "link.txt",
        maxBytes: 100,
      );

      expect(result, isA<BoundedTextFileReadFailure>());
    });

    test("classifies a max-plus-one prefix as too large", () {
      final growingRepository = FilesystemRepository(
        filesystemApi: _GrowingFilesystemApi(),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      final result = growingRepository.readBoundedTextFile(
        rootDirectoryPath: "/root",
        relativePath: "growing.txt",
        maxBytes: 5,
      );

      expect(result, isA<BoundedTextFileTooLarge>());
    });

    test("listSuggestions maps directories and flags git repos", () {
      Directory("${tempDir.path}/plain").createSync();
      final repo = Directory("${tempDir.path}/with_git")..createSync();
      Directory("${repo.path}/.git").createSync();
      final worktree = Directory("${tempDir.path}/worktree")..createSync();
      File("${worktree.path}/.git").writeAsStringSync("gitdir: ../.git/worktrees/worktree");

      final result = repository.listSuggestions(prefix: tempDir.path, maxResults: 10);

      expect(result.data, hasLength(3));
      final byName = {for (final s in result.data) s.name: s};
      expect(byName["plain"]?.isGitRepo, isFalse);
      expect(byName["with_git"]?.isGitRepo, isTrue);
      expect(byName["worktree"]?.isGitRepo, isTrue);
    });

    test("defaultBrowsePath skips empty environment values", () {
      final repo = FilesystemRepository(
        filesystemApi: _EnvironmentFilesystemApi(
          environment: {"HOME": "", "USERPROFILE": r"C:\Users\dev"},
          currentDirectory: "/fallback",
        ),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(repo.defaultBrowsePath, r"C:\Users\dev");
    });

    test("listDriveRoots lists mounted Windows drives in letter order", () async {
      final repo = FilesystemRepository(
        filesystemApi: _DriveFilesystemApi(
          probes: {r"D:\": Future.value(true), r"C:\": Future.value(true), r"E:\": Future.value(false)},
        ),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(await repo.listDriveRoots(), [r"C:\", r"D:\"]);
    });

    test("listDriveRoots omits a drive whose probe fails and keeps the others", () async {
      final repo = FilesystemRepository(
        filesystemApi: _DriveFilesystemApi(
          probes: {
            r"C:\": Future.value(true),
            r"E:\": Future<bool>(() => throw const FileSystemException("Access is denied", r"E:\")),
            r"F:\": Future.value(true),
          },
        ),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(await repo.listDriveRoots(), [r"C:\", r"F:\"]);
    });

    test("listDriveRoots skips a drive whose probe stalls", () {
      fakeAsync((async) {
        final repo = FilesystemRepository(
          filesystemApi: _DriveFilesystemApi(probes: {r"C:\": Future.value(true), r"Z:\": Completer<bool>().future}),
          permissionValidator: const FilesystemPermissionValidator(),
          driveRootsApi: windowsDriveRootsApi,
        );

        List<String>? roots;
        unawaited(repo.listDriveRoots().then((value) => roots = value));
        async.elapse(const Duration(seconds: 1));
        expect(roots, isNull);
        async.elapse(const Duration(seconds: 2));
        expect(roots, [r"C:\"]);
      });
    });

    test("listDriveRoots probes the volumes macOS mount lists", () async {
      final processRunner = RecordingProcessRunner(
        stdout: """
/dev/disk3s3 on /Volumes/Recovery (apfs, local, journaled, nobrowse)
/dev/disk5s1 on /Volumes/Work SSD (apfs, local, nodev, nosuid, journaled, noowners)
//dev@nas/share on /Volumes/share (smbfs, nodev, nosuid, mounted by dev)
""",
      );
      final repo = FilesystemRepository(
        filesystemApi: _DriveFilesystemApi(probes: {"/Volumes/Work SSD": Future.value(true)}),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: DriveRootsApi.forPlatform(
          platform: PlatformOs.macos,
          processRunner: processRunner,
        ),
      );

      expect(await repo.listDriveRoots(), ["/Volumes/Work SSD"]);
      expect(processRunner.executable, "/sbin/mount");
    });

    test("listDriveRoots is empty when the mount table cannot be read", () async {
      final repo = FilesystemRepository(
        filesystemApi: _DriveFilesystemApi(probes: const {}),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: DriveRootsApi.forPlatform(
          platform: PlatformOs.macos,
          processRunner: RecordingProcessRunner(exitCode: 1, stderr: "mount: failed"),
        ),
      );

      expect(await repo.listDriveRoots(), isEmpty);
    });

    test("listSuggestions ignores a dangling .git symlink", () {
      final directory = Directory("${tempDir.path}/dangling")..createSync();
      Link("${directory.path}/.git").createSync("${tempDir.path}/missing-git-target");

      final result = repository.listSuggestions(prefix: tempDir.path, maxResults: 10);

      expect(result.data.singleWhere((entry) => entry.name == "dangling").isGitRepo, isFalse);
    });

    test("listSuggestions follows a valid .git symlink", () {
      final gitTarget = Directory("${tempDir.path}/git-target")..createSync();
      final directory = Directory("${tempDir.path}/linked")..createSync();
      Link("${directory.path}/.git").createSync(gitTarget.path);

      final result = repository.listSuggestions(prefix: tempDir.path, maxResults: 10);

      expect(result.data.singleWhere((entry) => entry.name == "linked").isGitRepo, isTrue);
    });

    test("listSuggestions throws not-found for a missing prefix", () {
      expect(
        () => repository.listSuggestions(prefix: "${tempDir.path}/missing", maxResults: 10),
        throwsA(isA<FilesystemDirectoryNotFoundException>()),
      );
    });

    test("classifyPath distinguishes directories, files, and missing paths", () {
      final file = File("${tempDir.path}/a.txt")..createSync();
      expect(repository.classifyPath(path: tempDir.path), FilesystemEntityKind.directory);
      expect(repository.classifyPath(path: file.path), FilesystemEntityKind.notDirectory);
      expect(repository.classifyPath(path: "${tempDir.path}/none"), FilesystemEntityKind.notFound);
    });

    test("classifyPath follows a link to a folder", () {
      final folder = Directory("${tempDir.path}/folder")..createSync();
      final file = File("${tempDir.path}/a.txt")..createSync();
      Link("${tempDir.path}/folder-link").createSync(folder.path);
      Link("${tempDir.path}/file-link").createSync(file.path);
      Link("${tempDir.path}/dangling-link").createSync("${tempDir.path}/none");

      expect(repository.classifyPath(path: "${tempDir.path}/folder-link"), FilesystemEntityKind.directory);
      expect(repository.classifyPath(path: "${tempDir.path}/file-link"), FilesystemEntityKind.notDirectory);
      expect(repository.classifyPath(path: "${tempDir.path}/dangling-link"), FilesystemEntityKind.notDirectory);
    }, testOn: "!windows");

    test("listSuggestions returns deterministic alphabetical top-N when truncating", () {
      for (final name in ["c", "a", "d", "b"]) {
        Directory("${tempDir.path}/$name").createSync();
      }

      final result = repository.listSuggestions(prefix: tempDir.path, maxResults: 2);

      expect(result.data.map((s) => s.name).toList(), ["a", "b"]);
    });

    test("listSuggestions returns every child when maxResults exceeds the directory size", () {
      // Guards the reported bug: a directory of 152 folders listed only its
      // first 50 because the client asked for 50. maxResults must be the only
      // bound in this path — no other cap may re-truncate a listing that fits.
      const childCount = 152;
      for (var index = 0; index < childCount; index++) {
        Directory("${tempDir.path}/project-${index.toString().padLeft(3, "0")}").createSync();
      }

      final result = repository.listSuggestions(prefix: tempDir.path, maxResults: 1000);

      expect(result.data, hasLength(childCount));
      expect(result.data.first.name, "project-000");
      expect(result.data.last.name, "project-151");
    });

    test("translates a permission denial into FilesystemPermissionDeniedException", () {
      final repo = FilesystemRepository(
        filesystemApi: _PermissionDeniedFilesystemApi(),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(
        () => repo.listSuggestions(prefix: "/protected", maxResults: 10),
        throwsA(
          isA<FilesystemPermissionDeniedException>().having((e) => e.path, "path", "/protected"),
        ),
      );
    });

    test("classifyPath probes readability and reports a permission denial", () {
      // A directory that stats fine but cannot be listed (e.g. macOS Full Disk
      // Access denial) must surface as a permission denial, not a plain
      // directory, so the open-project path returns 403.
      final repo = FilesystemRepository(
        filesystemApi: _PermissionDeniedFilesystemApi(),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(
        () => repo.classifyPath(path: "/protected"),
        throwsA(isA<FilesystemPermissionDeniedException>()),
      );
    });
  });

  group("FilesystemRepository.readPreviewFile", () {
    late Directory tempDir;
    late FilesystemRepository repository;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync("fs_preview_test_");
      repository = FilesystemRepository(
        filesystemApi: const FilesystemApi(),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    FilePreviewResponse preview(String name) =>
        repository.readPreviewFile(absolutePath: "${tempDir.path}/$name", acceptsPdf: false, acceptsVideo: false);

    test("returns UTF-8 text", () {
      File("${tempDir.path}/notes.md").writeAsStringSync("# Héllo\n");

      expect(preview("notes.md"), const FilePreviewResponse.text(content: "# Héllo\n"));
    });

    test("returns text at exactly the cap and refuses one byte more", () {
      File("${tempDir.path}/fits.txt").writeAsBytesSync(List.filled(maxFilePreviewBytes, 0x61));
      File("${tempDir.path}/over.txt").writeAsBytesSync(List.filled(maxFilePreviewBytes + 1, 0x61));

      expect(preview("fits.txt"), isA<FilePreviewText>());
      expect(preview("over.txt"), const FilePreviewResponse.tooLarge(byteLength: maxFilePreviewBytes + 1));
    });

    test("returns a known image as base64 with its MIME type", () {
      final bytes = [0x89, 0x50, 0x4E, 0x47, 0x00, 0x01];
      File("${tempDir.path}/shot.PNG").writeAsBytesSync(bytes);

      expect(
        preview("shot.PNG"),
        FilePreviewResponse.image(mime: "image/png", base64: base64Encode(bytes), byteLength: bytes.length),
      );
    });

    test("refuses an image over the transcript image cap", () {
      final oversizedRepository = FilesystemRepository(
        filesystemApi: _PrefixFilesystemApi(bytes: List.filled(maxTranscriptImageBytes + 1, 0), error: null),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(
        oversizedRepository.readPreviewFile(absolutePath: "/big.jpg", acceptsPdf: false, acceptsVideo: false),
        const FilePreviewResponse.tooLarge(byteLength: maxTranscriptImageBytes + 1),
      );
    });

    test("returns a PDF as base64 only when the client accepts PDFs", () {
      final bytes = utf8.encode("%PDF-1.7\n");
      File("${tempDir.path}/report.PDF").writeAsBytesSync(bytes);

      expect(
        repository.readPreviewFile(absolutePath: "${tempDir.path}/report.PDF", acceptsPdf: true, acceptsVideo: false),
        FilePreviewResponse.pdf(base64: base64Encode(bytes)),
      );
      expect(preview("report.PDF"), const FilePreviewResponse.unsupported());
    });

    test("refuses a PDF over the preview cap", () {
      final oversizedRepository = FilesystemRepository(
        filesystemApi: _PrefixFilesystemApi(bytes: List.filled(maxFilePreviewBytes + 1, 0), error: null),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(
        oversizedRepository.readPreviewFile(absolutePath: "/big.pdf", acceptsPdf: true, acceptsVideo: false),
        const FilePreviewResponse.tooLarge(byteLength: maxFilePreviewBytes + 1),
      );
    });

    test("returns a known video as base64 only when the client accepts videos", () {
      final bytes = [0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70];
      File("${tempDir.path}/clip.MP4").writeAsBytesSync(bytes);
      File("${tempDir.path}/clip.mov").writeAsBytesSync(bytes);

      FilePreviewResponse video(String name) =>
          repository.readPreviewFile(absolutePath: "${tempDir.path}/$name", acceptsPdf: false, acceptsVideo: true);

      expect(video("clip.MP4"), FilePreviewResponse.video(base64: base64Encode(bytes)));
      expect(video("clip.mov"), FilePreviewResponse.video(base64: base64Encode(bytes)));
      expect(preview("clip.MP4"), const FilePreviewResponse.unsupported());
    });

    test("refuses a video over the preview cap", () {
      final oversizedRepository = FilesystemRepository(
        filesystemApi: _PrefixFilesystemApi(bytes: List.filled(maxFilePreviewBytes + 1, 0), error: null),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(
        oversizedRepository.readPreviewFile(absolutePath: "/big.mp4", acceptsPdf: false, acceptsVideo: true),
        const FilePreviewResponse.tooLarge(byteLength: maxFilePreviewBytes + 1),
      );
    });

    test("reports a missing file", () {
      expect(preview("absent.txt"), const FilePreviewResponse.missing());
    });

    test("reports a file in a missing folder as missing", () {
      final windowsRepository = FilesystemRepository(
        filesystemApi: _LookupFilesystemApi(
          type: FileSystemEntityType.notFound,
          resolveError: const PathNotFoundException(
            r"C:\absent\a.txt",
            OSError("The system cannot find the path specified.", 3),
          ),
        ),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(preview("absent-folder/a.txt"), const FilePreviewResponse.missing());
      expect(
        windowsRepository.readPreviewFile(absolutePath: r"C:\absent\a.txt", acceptsPdf: false, acceptsVideo: false),
        const FilePreviewResponse.missing(),
      );
    });

    test("reports a link whose target is missing as missing", () {
      Link("${tempDir.path}/dangling.txt").createSync("${tempDir.path}/absent.txt");

      expect(preview("dangling.txt"), const FilePreviewResponse.missing());
    });

    test("refuses other binary extensions, NUL bytes, invalid UTF-8 and directories", () {
      File("${tempDir.path}/archive.zip").writeAsStringSync("plain");
      File("${tempDir.path}/nul.txt").writeAsBytesSync([0x61, 0x00, 0x62]);
      File("${tempDir.path}/latin1.txt").writeAsBytesSync([0x61, 0xE9, 0x62]);
      Directory("${tempDir.path}/folder").createSync();
      Link("${tempDir.path}/folder-link").createSync("${tempDir.path}/folder");

      for (final name in ["archive.zip", "nul.txt", "latin1.txt", "folder", "folder-link"]) {
        expect(preview(name), const FilePreviewResponse.unsupported(), reason: name);
      }
    });

    test("follows a link to a file outside its folder", () {
      final outside = Directory.systemTemp.createTempSync("fs_preview_outside_");
      addTearDown(() => outside.deleteSync(recursive: true));
      File("${outside.path}/target.txt").writeAsStringSync("linked");
      Link("${tempDir.path}/link.txt").createSync("${outside.path}/target.txt");

      expect(preview("link.txt"), const FilePreviewResponse.text(content: "linked"));
    });

    test("reports a permission denial as denied", () {
      final deniedRepository = FilesystemRepository(
        filesystemApi: _PrefixFilesystemApi(
          bytes: const [],
          error: const FileSystemException("denied", "/secret.txt", OSError("Permission denied", 13)),
        ),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(
        deniedRepository.readPreviewFile(absolutePath: "/secret.txt", acceptsPdf: false, acceptsVideo: false),
        const FilePreviewResponse.denied(),
      );
      expect(deniedRepository.readImageFile(absolutePath: "/secret.png"), isA<ImageFileDenied>());
    });

    test("readImageFile returns an image's bytes and MIME type, and refuses anything else", () {
      File("${tempDir.path}/shot.WEBP").writeAsBytesSync([1, 2, 3]);
      File("${tempDir.path}/notes.txt").writeAsStringSync("text");
      Directory("${tempDir.path}/folder.png").createSync();

      final read = repository.readImageFile(absolutePath: "${tempDir.path}/shot.WEBP");
      expect(read, isA<ImageFileContent>().having((content) => content.mime, "mime", "image/webp"));
      expect((read as ImageFileContent).bytes, [1, 2, 3]);
      for (final name in ["notes.txt", "folder.png"]) {
        expect(repository.readImageFile(absolutePath: "${tempDir.path}/$name"), isA<ImageFileUnsupported>());
      }
      expect(repository.readImageFile(absolutePath: "${tempDir.path}/absent.png"), isA<ImageFileMissing>());
    });

    test("reports a denied lookup as denied rather than missing", () {
      final deniedRepository = FilesystemRepository(
        filesystemApi: _LookupFilesystemApi(
          type: FileSystemEntityType.notFound,
          resolveError: const FileSystemException("denied", "/locked/a.txt", OSError("Permission denied", 13)),
        ),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(
        deniedRepository.readPreviewFile(absolutePath: "/locked/a.txt", acceptsPdf: false, acceptsVideo: false),
        const FilePreviewResponse.denied(),
      );
    });

    test("refuses pipes and sockets without opening them", () {
      for (final type in [FileSystemEntityType.pipe, FileSystemEntityType.unixDomainSock]) {
        final repository = FilesystemRepository(
          filesystemApi: _LookupFilesystemApi(type: type, resolveError: null),
          permissionValidator: const FilesystemPermissionValidator(),
          driveRootsApi: windowsDriveRootsApi,
        );

        expect(
          repository.readPreviewFile(absolutePath: "/run/a.txt", acceptsPdf: false, acceptsVideo: false),
          const FilePreviewResponse.unsupported(),
        );
      }
    });

    test(
      "never opens a FIFO, a link to one, or a device",
      () {
        Process.runSync("mkfifo", ["${tempDir.path}/queue.txt"]);
        Link("${tempDir.path}/queue-link.txt").createSync("${tempDir.path}/queue.txt");

        expect(preview("queue.txt"), const FilePreviewResponse.unsupported());
        expect(preview("queue-link.txt"), const FilePreviewResponse.unsupported());
        expect(
          repository.readPreviewFile(absolutePath: "/dev/null", acceptsPdf: false, acceptsVideo: false),
          isNot(isA<FilePreviewText>()),
        );
      },
      testOn: "!windows",
    );

    test("rethrows other filesystem failures", () {
      final failingRepository = FilesystemRepository(
        filesystemApi: _PrefixFilesystemApi(
          bytes: const [],
          error: const FileSystemException("read failed", "/broken.txt", OSError("Input/output error", 5)),
        ),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(
        () => failingRepository.readPreviewFile(absolutePath: "/broken.txt", acceptsPdf: false, acceptsVideo: false),
        throwsA(isA<FileSystemException>()),
      );
    });
  });

  group("FilesystemRepository.readFilePart", () {
    late Directory tempDir;
    late FilesystemRepository repository;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync("fs_part_test_");
      repository = FilesystemRepository(
        filesystemApi: const FilesystemApi(),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    FilePartResponse part(String name, {required int offset, required int length}) =>
        repository.readFilePart(absolutePath: "${tempDir.path}/$name", offset: offset, length: length);

    FilePartContent content(String name, {required int offset, required int length}) =>
        switch (part(name, offset: offset, length: length)) {
          final FilePartContent content => content,
          final FilePartMissing other => fail("$other"),
          final FilePartUnsupported other => fail("$other"),
          final FilePartDenied other => fail("$other"),
        };

    test("reads the first, a middle and the last part, and nothing past the end", () {
      File("${tempDir.path}/clip.mp4").writeAsBytesSync([0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);

      final parts = [
        for (final offset in [0, 4, 8, 10, 50]) content("clip.mp4", offset: offset, length: 4),
      ];

      expect(
        [for (final part in parts) base64Decode(part.base64)],
        [
          [0, 1, 2, 3],
          [4, 5, 6, 7],
          [8, 9],
          isEmpty,
          isEmpty,
        ],
      );
      expect({for (final part in parts) part.byteLength}, {10});
      expect({for (final part in parts) part.changeMark}, hasLength(1));
    });

    test("returns at most the cap, however much is asked for", () {
      File("${tempDir.path}/big.pdf").writeAsBytesSync(Uint8List(maxFilePartBytes + 1));

      final first = content("big.pdf", offset: 0, length: 1 << 40);

      expect(base64Decode(first.base64), hasLength(maxFilePartBytes));
      expect(first.byteLength, maxFilePartBytes + 1);
    });

    test("marks a file that grew, or changed at the same size, as changed", () {
      final file = File("${tempDir.path}/log.txt")
        ..writeAsStringSync("one")
        ..setLastModifiedSync(DateTime(2026));
      final first = content("log.txt", offset: 0, length: 2);

      file.writeAsStringSync("one more");
      file.setLastModifiedSync(DateTime(2026));
      final grown = content("log.txt", offset: 2, length: 2);
      expect(grown.changeMark, isNot(first.changeMark));
      expect(grown.byteLength, 8);

      file.writeAsStringSync("two more");
      file.setLastModifiedSync(DateTime(2027));
      expect(content("log.txt", offset: 2, length: 2).changeMark, isNot(grown.changeMark));
    });

    test("reports a file deleted between two parts as missing", () {
      final file = File("${tempDir.path}/shot.png")..writeAsBytesSync([1, 2, 3]);
      content("shot.png", offset: 0, length: 2);

      file.deleteSync();

      expect(part("shot.png", offset: 2, length: 2), const FilePartResponse.missing());
    });

    test("reads a part that ends inside a character", () {
      File("${tempDir.path}/notes.md").writeAsStringSync("é!");

      expect(base64Decode(content("notes.md", offset: 0, length: 1).base64), [0xC3]);
    });

    test("refuses what a preview refuses: other binary files, NUL bytes in text, and directories", () {
      File("${tempDir.path}/archive.zip").writeAsStringSync("plain");
      File("${tempDir.path}/nul.txt").writeAsBytesSync([0x61, 0x00]);
      Directory("${tempDir.path}/folder").createSync();

      for (final name in ["archive.zip", "nul.txt", "folder"]) {
        expect(part(name, offset: 0, length: 4), const FilePartResponse.unsupported(), reason: name);
      }
    });

    test("reports a permission denial as denied, and never opens a pipe", () {
      final denied = FilesystemRepository(
        filesystemApi: _LookupFilesystemApi(
          type: FileSystemEntityType.notFound,
          resolveError: const FileSystemException("denied", "/locked/a.txt", OSError("Permission denied", 13)),
        ),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );
      final pipe = FilesystemRepository(
        filesystemApi: _LookupFilesystemApi(type: FileSystemEntityType.pipe, resolveError: null),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );

      expect(
        denied.readFilePart(absolutePath: "/locked/a.txt", offset: 0, length: 1),
        const FilePartResponse.denied(),
      );
      expect(
        pipe.readFilePart(absolutePath: "/run/a.txt", offset: 0, length: 1),
        const FilePartResponse.unsupported(),
      );
    });

    test("adds little to a part of random bytes on the wire once deflated", () {
      final random = Random(1);
      File("${tempDir.path}/clip.mov").writeAsBytesSync([for (var i = 0; i < 512 * 1024; i++) random.nextInt(256)]);

      final json = utf8.encode(jsonEncode(content("clip.mov", offset: 0, length: 512 * 1024)));

      expect(encodeRelayPlaintext(json: json, deflate: true).length, lessThan(512 * 1024 * 1.05));
    });
  });

  group("FilesystemRepository folders", () {
    FilesystemRepository repositoryOver(FilesystemApi api) => FilesystemRepository(
      filesystemApi: api,
      permissionValidator: const FilesystemPermissionValidator(),
      driveRootsApi: windowsDriveRootsApi,
    );

    test("expandFolder drops a trailing slash and expands ~", () {
      final repository = repositoryOver(FakeFilesystemApi(environment: {"HOME": "/home/me"}));
      expect(repository.expandFolder(path: "/a/proj/"), "/a/proj");
      expect(repository.expandFolder(path: "~"), "/home/me");
      expect(repository.expandFolder(path: "~/proj/"), "/home/me/proj");
      expect(repository.expandFolder(path: "proj"), "proj");
    });

    test("canonicalFolder resolves a real symlink, and a deleted folder under one", () async {
      final temp = Directory.systemTemp.createTempSync("folder_canonical_");
      addTearDown(() => temp.deleteSync(recursive: true));
      final real = Directory(p.join(temp.path, "real", "proj"))..createSync(recursive: true);
      final link = Link(p.join(temp.path, "link"))..createSync(p.join(temp.path, "real"));
      final repository = repositoryOver(const FilesystemApi());
      final realPath = await repository.canonicalFolder(path: real.path);

      expect(await repository.canonicalFolder(path: p.join(link.path, "proj")), realPath);
      expect(
        await repository.canonicalFolder(path: p.join(link.path, "proj", "gone", "deeper")),
        p.join(realPath, "gone", "deeper"),
      );
    });

    test("canonicalFolder keeps a folder whose links fail or stall to resolve as given", () {
      final denied = repositoryOver(
        _ResolveFilesystemApi(
          resolve: (_) => Future.error(const FileSystemException("denied", "/x", OSError("denied", 13))),
        ),
      );
      expect(denied.canonicalFolder(path: "/x"), completion("/x"));

      fakeAsync((async) {
        final stalled = repositoryOver(_ResolveFilesystemApi(resolve: (_) => Completer<String>().future));
        String? result;
        unawaited(stalled.canonicalFolder(path: "/stalled").then((value) => result = value));
        async.elapse(const Duration(seconds: 2));
        expect(result, "/stalled");
      });
    });

    test("canonicalFolder treats Windows' path-not-found as a missing folder", () {
      final repository = repositoryOver(
        _ResolveFilesystemApi(
          resolve: (path) => path == "/base"
              ? Future.value("/real")
              : Future.error(FileSystemException("missing", path, const OSError("path not found", 3))),
        ),
      );
      expect(repository.canonicalFolder(path: "/base/gone"), completion("/real/gone"));
    });
  });
}

/// Fake whose link resolution answers with [resolve].
class _ResolveFilesystemApi({required final Future<String> Function(String path) resolve}) implements FilesystemApi {
  @override
  Future<String> resolveDirectoryPathAsync({required String path}) => resolve(path);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fake that reports a plain file and returns [bytes] or throws [error] when read.
class _PrefixFilesystemApi({required final List<int> bytes, required final FileSystemException? error})
    implements FilesystemApi {
  @override
  FileSystemEntityType entityType({required String path}) => FileSystemEntityType.file;

  @override
  List<int> readFilePrefix({required String path, required int maxBytes}) {
    final failure = error;
    if (failure != null) throw failure;
    return bytes;
  }

  @override
  int fileLength({required String path}) => bytes.length;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fake that reports [type] for every path, throws [resolveError] when
/// resolving, and fails the test if anything is opened.
class _LookupFilesystemApi({required final FileSystemEntityType type, required final FileSystemException? resolveError})
    implements FilesystemApi {
  @override
  FileSystemEntityType entityType({required String path}) => type;

  @override
  String resolveFilePath({required String path}) {
    final failure = resolveError;
    if (failure != null) throw failure;
    return path;
  }

  @override
  List<int> readFilePrefix({required String path, required int maxBytes}) => fail("opened $path");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Fake that reports the directory exists but raises an EACCES on listing.
class _PermissionDeniedFilesystemApi() implements FilesystemApi {
  @override
  Future<bool> haveSameContent({required String path, required String otherPath}) => throw UnimplementedError();

  @override
  String? linkTarget({required String path}) => throw UnimplementedError();

  @override
  String readText({required String path}) => throw UnimplementedError();

  @override
  Future<void> openAndClose({required String path}) => throw UnimplementedError();

  @override
  String currentDirectoryPath() => "/";

  @override
  Future<void> renameFile({required String from, required String to}) => throw UnimplementedError();

  @override
  Future<void> renameDirectory({required String from, required String to}) => throw UnimplementedError();

  @override
  void deleteDirectoryRecursively({required String path}) {}

  @override
  Future<void> deleteDirectoryRecursivelyAsync({required String path}) => throw UnimplementedError();

  @override
  Future<void> createDirectoryRecursively({required String path}) => throw UnimplementedError();

  @override
  Future<String> createTemporaryDirectory({required String parent, required String prefix}) =>
      throw UnimplementedError();

  @override
  Future<void> writeOwnerOnlyFile({required String path, required List<int> bytes}) => throw UnimplementedError();

  @override
  Future<RandomAccessFile> openOwnerOnlyFileForWriting({required String path}) => throw UnimplementedError();

  @override
  Future<List<Directory>> listDirectoriesAsync({required String path}) => throw UnimplementedError();

  @override
  Future<void> createOwnerOnlyDirectory({required String path}) => throw UnimplementedError();

  @override
  Future<String> createOwnerOnlyTemporaryDirectory({required String parent, required String prefix}) =>
      throw UnimplementedError();

  @override
  bool directoryExists({required String path}) => true;

  @override
  List<Directory> listDirectories({required String path}) {
    throw FileSystemException("denied", path, const OSError("Permission denied", 13));
  }

  @override
  FileSystemEntityType entityType({required String path}) => FileSystemEntityType.directory;

  @override
  String parentPath({required String path}) => "/";

  @override
  void createDirectory({required String path}) {}

  @override
  bool gitDirectoryExists({required String directoryPath}) => false;

  @override
  Map<String, String> get environment => const {};

  @override
  Future<bool> directoryExistsAsync({required String path}) async => true;

  @override
  List<String> listEntryNames({required String path}) => throw UnimplementedError();

  @override
  List<int> readFilePrefix({required String path, required int maxBytes}) => throw UnimplementedError();

  @override
  int fileLength({required String path}) => throw UnimplementedError();

  @override
  FileStat fileStat({required String path}) => throw UnimplementedError();

  @override
  Uint8List readFilePart({required String path, required int offset, required int length}) =>
      throw UnimplementedError();

  @override
  String resolveDirectoryPath({required String path}) => throw UnimplementedError();

  @override
  Future<String> resolveDirectoryPathAsync({required String path}) => throw UnimplementedError();

  @override
  String resolveFilePath({required String path}) => throw UnimplementedError();
}

class _GrowingFilesystemApi() implements FilesystemApi {
  @override
  FileSystemEntityType entityType({required String path}) => FileSystemEntityType.file;

  @override
  List<int> readFilePrefix({required String path, required int maxBytes}) => "123456".codeUnits;

  @override
  String resolveDirectoryPath({required String path}) => path;

  @override
  String resolveFilePath({required String path}) => path;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EnvironmentFilesystemApi({
  @override required final Map<String, String> environment,
  required final String currentDirectory,
}) implements FilesystemApi {
  @override
  String currentDirectoryPath() => currentDirectory;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DriveFilesystemApi({required final Map<String, Future<bool>> _probes}) implements FilesystemApi {
  @override
  Future<bool> directoryExistsAsync({required String path}) => _probes[path] ?? Future.value(false);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
