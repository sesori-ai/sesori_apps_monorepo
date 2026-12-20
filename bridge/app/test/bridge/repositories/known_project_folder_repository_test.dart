import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/gated_folders.dart";
import "package:sesori_bridge/src/repositories/home_folder_access_repository.dart";
import "package:sesori_bridge/src/repositories/known_project_folder_repository.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:test/test.dart";

import "../../helpers/fake_git_cli_api.dart";

void main() {
  late Directory root;
  late String home;
  late _Git git;
  late KnownProjectFolderRepository repository;

  /// Writes [folder]'s `.git` file, pointing at [gitDir].
  void gitFile({required String folder, required String gitDir}) {
    Directory(folder).createSync(recursive: true);
    File(p.join(folder, ".git")).writeAsStringSync("gitdir: $gitDir\n");
  }

  /// A linked worktree's git data: [gitDir] with its `commondir` file.
  void worktreeData({required String gitDir, required String commonDir}) {
    Directory(gitDir).createSync(recursive: true);
    File(p.join(gitDir, "commondir")).writeAsStringSync("$commonDir\n");
  }

  setUp(() {
    root = Directory.systemTemp.createTempSync("known_project_folder_test_");
    addTearDown(() => root.deleteSync(recursive: true));
    // The real path, since macOS's temporary folder is itself behind a link.
    home = p.join(root.resolveSymbolicLinksSync(), "home");
    Directory(p.join(home, "Documents", "secret")).createSync(recursive: true);
    Directory(p.join(home, "code", "app", ".git")).createSync(recursive: true);
    Directory(p.join(home, "code", "app", "client", "app")).createSync(recursive: true);
    Directory(p.join(home, "code", "plain")).createSync(recursive: true);
    Link(p.join(home, "code", "docs")).createSync(p.join(home, "Documents", "secret"));
    Link(p.join(home, "code", "relative-docs")).createSync(p.join("..", "Documents", "secret"));
    Link(p.join(home, "code", "drive")).createSync("/Volumes/ExternalSSD/work");
    Link(p.join(home, "code", "app-link")).createSync(p.join(home, "code", "app"));
    git = _Git();
    repository = KnownProjectFolderRepository(
      homeAccess: HomeFolderAccessRepository(
        platform: PlatformOs.macos,
        filesystem: _Filesystem(home: home),
        gated: GatedFolders(homePath: home),
      ),
      filesystem: _Filesystem(home: home),
      git: git,
    );
  });

  test("an ordinary local repo gets its git state, with git held to that repo", () async {
    final app = p.join(home, "code", "app");

    expect(await repository.describe(path: app), (path: app, uncommittedChanges: true));
    expect(git.read, [(folder: app, repositoryRoot: app)]);
  });

  test("a subfolder of a local repo, as in a monorepo, gets the repo's git state", () async {
    final app = p.join(home, "code", "app");
    final subfolder = p.join(app, "client", "app");

    expect((await repository.describe(path: subfolder)).uncommittedChanges, isTrue);
    expect(git.read, [(folder: subfolder, repositoryRoot: app)]);
  });

  test("a link to a local repo is read at its real path", () async {
    final folder = await repository.describe(path: p.join(home, "code", "app-link"));

    expect(folder.uncommittedChanges, isTrue);
    expect(git.read, [(folder: p.join(home, "code", "app"), repositoryRoot: p.join(home, "code", "app"))]);
  });

  test("a folder in no repository is named only", () async {
    final plain = p.join(home, "code", "plain");

    expect(await repository.describe(path: plain), (path: plain, uncommittedChanges: null));
    expect(git.read, isEmpty);
  });

  test("a link into Documents, however written, is named only and never read", () async {
    for (final path in [
      p.join(home, "code", "docs"),
      p.join(home, "code", "relative-docs"),
      p.join(home, "Documents", "secret"),
      p.join(home, "documents", "secret"),
      p.join(home, "Library", "Mobile Documents", "com~apple~CloudDocs", "app"),
      "/System/Volumes/Data${p.join(home, "Downloads", "app")}",
    ]) {
      expect(await repository.describe(path: path), (path: path, uncommittedChanges: null), reason: path);
    }
    expect(git.read, isEmpty);
  });

  test("a removable or network volume, or a link to one, is named only", () async {
    for (final path in ["/Volumes/ExternalSSD/work", p.join(home, "code", "drive"), "/Network/Servers/nas/work"]) {
      expect(await repository.describe(path: path), (path: path, uncommittedChanges: null), reason: path);
    }
    expect(git.read, isEmpty);
  });

  test("a worktree or submodule whose git data sits in Documents is named only, and so is any folder in it", () async {
    final source = p.join(home, "Documents", "source", ".git");
    final linked = p.join(home, "src", "linked");
    gitFile(folder: linked, gitDir: p.join(source, "worktrees", "linked"));
    final relative = p.join(home, "src", "relative");
    gitFile(folder: relative, gitDir: "../../Documents/source/.git/modules/relative");
    final broken = p.join(home, "src", "broken");
    Directory(broken).createSync(recursive: true);
    File(p.join(broken, ".git")).writeAsStringSync("not a git file\n");
    // A local gitdir whose commondir, the main repository's .git, is in Documents.
    final local = p.join(home, "src", "local-data");
    worktreeData(gitDir: p.join(home, "src", "gitdata", "local-data"), commonDir: source);
    gitFile(folder: local, gitDir: p.join(home, "src", "gitdata", "local-data"));
    final relativeCommon = p.join(home, "src", "relative-common");
    worktreeData(
      gitDir: p.join(home, "src", "gitdata", "relative-common"),
      commonDir: "../../../Documents/source/.git",
    );
    gitFile(folder: relativeCommon, gitDir: p.join(home, "src", "gitdata", "relative-common"));

    for (final worktree in [linked, relative, broken, local, relativeCommon]) {
      final subfolder = p.join(worktree, "client", "app");
      Directory(subfolder).createSync(recursive: true);
      for (final folder in [worktree, subfolder]) {
        expect(await repository.describe(path: folder), (path: folder, uncommittedChanges: null), reason: folder);
      }
    }
    expect(git.read, isEmpty);
  });

  test("a linked worktree whose git data and main repository are local gets its git state, in any subfolder", () async {
    final main = p.join(home, "src", "main");
    Directory(p.join(main, ".git")).createSync(recursive: true);
    worktreeData(gitDir: p.join(main, ".git", "worktrees", "feature"), commonDir: "../..");
    final linked = p.join(home, "src", "feature");
    gitFile(folder: linked, gitDir: "../main/.git/worktrees/feature");
    final subfolder = p.join(linked, "client", "app");
    Directory(subfolder).createSync(recursive: true);

    expect((await repository.describe(path: linked)).uncommittedChanges, isTrue);
    expect((await repository.describe(path: subfolder)).uncommittedChanges, isTrue);
    expect(git.read, [(folder: linked, repositoryRoot: linked), (folder: subfolder, repositoryRoot: linked)]);
  });

  test("a folder in a repository that holds the home folder is named only, and git never runs", () async {
    // A home folder kept in git, as some keep their dotfiles: git status there
    // would walk Desktop, Documents and Downloads.
    Directory(p.join(home, ".git")).createSync();
    final plain = p.join(home, "code", "plain");

    expect(await repository.describe(path: plain), (path: plain, uncommittedChanges: null));
    expect(await repository.describe(path: home), (path: home, uncommittedChanges: null));
    expect(git.read, isEmpty);
  });

  test("a folder whose repository holds a gated folder is named only", () async {
    Directory(p.join(root.resolveSymbolicLinksSync(), ".git")).createSync();
    final plain = p.join(home, "code", "plain");

    expect(await repository.describe(path: plain), (path: plain, uncommittedChanges: null));
    expect(git.read, isEmpty);
  });

  test("a git failure is logged with its details, and the folder is named only", () async {
    final app = p.join(home, "code", "app");
    git.error = const ProcessException(
      "git",
      ["status", "--porcelain", "--", "."],
      "exited with 128: fatal: index file corrupt",
      128,
    );
    final log = _StderrBuffer();

    final folder = await IOOverrides.runZoned(() => repository.describe(path: app), stderr: () => log);

    expect(folder, (path: app, uncommittedChanges: null));
    expect(log.text, contains("Could not read the git state of $app"));
    expect(log.text, contains("exited with 128: fatal: index file corrupt"));
    expect(log.text, contains("git status --porcelain -- ."));
  });

  test("a relative path is named only", () async {
    expect(await repository.describe(path: "code/app"), (path: "code/app", uncommittedChanges: null));
  });
}

/// Reads the file system as the bridge does, and fails the test if anything
/// under a gated folder is read, since that read alone could raise a prompt.
class _Filesystem({required final String home}) extends FilesystemApi {
  @override
  FileSystemEntityType entityType({required String path}) {
    _refuseGated(path: path);
    return super.entityType(path: path);
  }

  @override
  String readText({required String path}) {
    _refuseGated(path: path);
    return super.readText(path: path);
  }

  @override
  String? linkTarget({required String path}) {
    _refuseGated(path: path);
    return super.linkTarget(path: path);
  }

  void _refuseGated({required String path}) {
    for (final gated in ["Desktop", "Documents", "Downloads", "Library"]) {
      final folder = p.join(home, gated);
      if (p.equals(folder, path) || p.isWithin(folder, path)) fail("read gated $path");
    }
    if (path.startsWith("/Volumes")) fail("read a volume at $path");
  }
}

class _Git() extends FakeGitCliApi {
  final read = <({String folder, String repositoryRoot})>[];
  Object? error;

  @override
  Future<bool?> hasUncommittedChanges({required String projectPath, required String repositoryRoot}) async {
    read.add((folder: projectPath, repositoryRoot: repositoryRoot));
    if (error case final error?) throw error;
    return true;
  }
}

class _StderrBuffer() implements Stdout {
  final StringBuffer _buffer = StringBuffer();

  String get text => _buffer.toString();

  @override
  bool get hasTerminal => false;

  @override
  bool get supportsAnsiEscapes => false;

  @override
  void writeln([Object? object = ""]) => _buffer.writeln(object);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
