import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/home_folder_access_api.dart";
import "package:sesori_bridge/src/repositories/known_project_folder_repository.dart";
import "package:test/test.dart";

import "../../helpers/fake_git_cli_api.dart";

void main() {
  late Directory root;
  late String home;
  late _Git git;
  late _Api api;
  late KnownProjectFolderRepository repository;

  setUp(() {
    root = Directory.systemTemp.createTempSync("known_project_folder_test_");
    addTearDown(() => root.deleteSync(recursive: true));
    // The real path, since macOS's temporary folder is itself behind a link.
    home = p.join(root.resolveSymbolicLinksSync(), "home");
    Directory(p.join(home, "Documents", "secret")).createSync(recursive: true);
    Directory(p.join(home, "code", "app")).createSync(recursive: true);
    Link(p.join(home, "code", "docs")).createSync(p.join(home, "Documents", "secret"));
    Link(p.join(home, "code", "relative-docs")).createSync(p.join("..", "Documents", "secret"));
    Link(p.join(home, "code", "drive")).createSync("/Volumes/ExternalSSD/work");
    Link(p.join(home, "code", "app-link")).createSync(p.join(home, "code", "app"));
    git = _Git();
    api = _Api(home: home);
    repository = KnownProjectFolderRepository(homePath: home, api: api, git: git);
  });

  test("an ordinary local repo gets its git state", () async {
    expect(await repository.describe(path: p.join(home, "code", "app")), (
      path: p.join(home, "code", "app"),
      uncommittedChanges: true,
    ));
    expect(git.read, [p.join(home, "code", "app")]);
  });

  test("a link to a local repo is read at its real path", () async {
    final folder = await repository.describe(path: p.join(home, "code", "app-link"));

    expect(folder.uncommittedChanges, isTrue);
    expect(git.read, [p.join(home, "code", "app")]);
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

  test("a linked worktree or submodule whose git data sits in Documents is named only", () async {
    final linked = p.join(home, "src", "linked");
    final relative = p.join(home, "src", "relative");
    final noGitDir = p.join(home, "src", "broken");
    for (final (folder, contents) in [
      (linked, "gitdir: ${p.join(home, "Documents", "source", ".git", "worktrees", "linked")}\n"),
      (relative, "gitdir: ../../Documents/source/.git/modules/relative\n"),
      (noGitDir, "not a git file\n"),
    ]) {
      Directory(folder).createSync(recursive: true);
      File(p.join(folder, ".git")).writeAsStringSync(contents);
    }

    for (final folder in [linked, relative, noGitDir]) {
      expect(await repository.describe(path: folder), (path: folder, uncommittedChanges: null), reason: folder);
    }
    expect(git.read, isEmpty);
  });

  test("a linked worktree whose git data is local gets its git state", () async {
    final main = p.join(home, "src", "main");
    final linked = p.join(home, "src", "feature");
    Directory(p.join(main, ".git", "worktrees", "feature")).createSync(recursive: true);
    Directory(linked).createSync(recursive: true);
    File(p.join(linked, ".git")).writeAsStringSync("gitdir: ../main/.git/worktrees/feature\n");

    expect((await repository.describe(path: linked)).uncommittedChanges, isTrue);
    expect((await repository.describe(path: main)).uncommittedChanges, isTrue);
    expect(git.read, [linked, main]);
  });

  test("a relative path is named only", () async {
    expect(await repository.describe(path: "code/app"), (path: "code/app", uncommittedChanges: null));
  });
}

/// Reads links as the bridge does, and fails the test if anything under a
/// gated folder is read, since that read alone could raise a prompt.
class _Api({required final String home}) implements HomeFolderAccessApi {
  @override
  Future<void> openPrivacyDatabase() => throw UnimplementedError();

  @override
  FileSystemEntityType typeOf({required String path}) {
    _refuseGated(path: path);
    return const HomeFolderAccessApi().typeOf(path: path);
  }

  @override
  String readText({required String path}) {
    _refuseGated(path: path);
    return const HomeFolderAccessApi().readText(path: path);
  }

  @override
  String? linkTarget({required String path}) {
    _refuseGated(path: path);
    return const HomeFolderAccessApi().linkTarget(path: path);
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
  final read = <String>[];

  @override
  Future<bool?> hasUncommittedChanges({required String projectPath}) async {
    read.add(projectPath);
    return true;
  }
}
