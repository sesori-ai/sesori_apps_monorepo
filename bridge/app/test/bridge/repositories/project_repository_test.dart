import "dart:async";
import "dart:io";
import "dart:math" show max;

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/projects_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/tables/projects_table.dart";
import "package:sesori_bridge/src/api/database/tables/session_table.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/repositories/models/project_activity.dart";
import "package:sesori_bridge/src/repositories/models/project_not_found_exception.dart";
import "package:sesori_bridge/src/repositories/project_activity_repository.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/project_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/services/project_activity_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_filesystem_api.dart";
import "../../helpers/fake_git_cli_api.dart";
import "../../helpers/fakes/fake_derived_bridge_plugin.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  group("ProjectRepository", () {
    late AppDatabase db;
    late _FakeBridgePlugin plugin;
    late ProjectRepository repo;
    late ProjectActivityRepository activityRepo;

    setUp(() {
      db = createTestDatabase();
      plugin = _FakeBridgePlugin();
      repo = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
      );
      activityRepo = singlePluginProjectActivityRepository(
        plugin: plugin,
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test("getProjects reads stored projects, filters hidden, and keeps SQL order", () async {
      plugin.projectsResult = const [
        PluginProject(id: "p1", directory: "p1", name: "P1"),
        PluginProject(id: "p2", directory: "p2", name: "P2"),
        PluginProject(id: "p3", directory: "p3", name: "P3"),
      ];

      // Pre-hide p2 and stamp each visible project's persisted updatedAt so
      // the sort order is deterministic and comes from the DTO, not the plugin.
      await db.projectsDao.hideProject(projectId: "p2");
      await db.projectsDao.setActivity(
        projectId: "p1",
        createdAt: 0,
        updatedAt: 100,
      );
      await db.projectsDao.setActivity(
        projectId: "p3",
        createdAt: 0,
        updatedAt: 300,
      );

      final result = await repo.getProjects();

      expect(plugin.getProjectsCallCount, 0);
      expect(result, everyElement(isA<ProjectSummary>()));
      final rows = await db.select(db.projectsTable).get();
      expect(
        rows.map((r) => r.projectId).toSet(),
        equals({"p1", "p2", "p3"}),
        reason: "catalog reads must not alter stored projects",
      );

      // (b) Returned list filters p2 out.
      expect(result, hasLength(2));

      // (c) Order is [p3, p1] — sorted by persisted updatedAt descending.
      expect(result.map((p) => p.id).toList(), equals(["p3", "p1"]));
    });

    test("getProjects maps the stored path independently from the project id", () async {
      plugin.projectsResult = const [
        PluginProject(id: "backend-project-1", directory: "/projects/one", name: "One"),
      ];

      await db.projectsDao.recordOpenedProject(
        projectId: "backend-project-1",
        path: "/projects/one",
        displayName: null,
        createdAt: 1,
        updatedAt: 2,
      );

      final result = await repo.getProjects();

      expect(result.single.id, "backend-project-1");
      expect(result.single.path, "/projects/one");
      expect(
        (await db.projectsDao.getProject(projectId: "backend-project-1"))?.path,
        "/projects/one",
      );
      expect(plugin.getProjectsCallCount, 0);
    });

    test("getProjects maps kind by project id, not by path", () async {
      await db.projectsDao.insertProjectIfMissing(
        projectId: "/scratch",
        path: "/scratch",
        hidden: false,
        displayName: "No project",
      );
      await db.projectsDao.insertProjectIfMissing(
        projectId: "other-project",
        path: "/scratch",
        hidden: false,
        displayName: null,
      );

      final kinds = {for (final project in await repo.getProjects()) project.id: project.kind};

      expect(kinds, {"/scratch": ProjectKind.scratch, "other-project": ProjectKind.folder});
    });

    test("native activity neither inserts nor reports a scratch folder's project", () async {
      plugin.projectsResult = const [
        PluginProject(
          id: "scratch-folder",
          directory: "/scratch/2026-10-25-abc",
          activity: PluginProjectActivity(createdAt: 10, updatedAt: 20),
        ),
        PluginProject(
          id: "ordinary",
          directory: "/projects/ordinary",
          activity: PluginProjectActivity(createdAt: 10, updatedAt: 20),
        ),
      ];

      final observation =
          await activityRepo.listProjectActivityEvidence(pluginId: plugin.id) ??
          fail("no project activity was observed");

      expect(observation.evidence.map((item) => item.projectId), ["ordinary"]);
      expect((await db.projectsDao.getAllProjects()).map((project) => project.projectId), ["ordinary"]);
    });

    test("zero-plugin mode keeps catalog reads, project opens, and renames online", () async {
      await db.projectsDao.recordOpenedProject(
        projectId: "stored-project",
        path: "/projects/stored",
        displayName: "Stored",
        createdAt: 1,
        updatedAt: 2,
      );
      final zeroPluginRepository = ProjectRepository(
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
        gitCliApi: FakeGitCliApi(),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
      );

      final projects = await zeroPluginRepository.getProjects();

      expect(projects.map((project) => project.id), ["stored-project"]);
      final target = await zeroPluginRepository.resolveProjectOpenTarget(path: "/projects/new/.");

      expect(target.id, "/projects/new");
      expect(target.name, "new");
      expect(target.path, "/projects/new");
      final renamed = await zeroPluginRepository.renameProject(
        projectId: "stored-project",
        name: "Renamed locally",
      );
      expect(renamed.name, "Renamed locally");
    });

    test("activity reconciliation seeds native directories and preserves existing paths", () async {
      plugin.projectsResult = const [
        PluginProject(
          id: "new-project",
          directory: "/projects/new",
          activity: PluginProjectActivity(createdAt: 10, updatedAt: 20),
        ),
        PluginProject(
          id: "moved-project",
          directory: "/projects/backend-path",
          activity: PluginProjectActivity(createdAt: 50, updatedAt: 60),
        ),
      ];
      await db.projectsDao.recordOpenedProject(
        projectId: "moved-project",
        path: "/projects/moved",
        displayName: null,
        createdAt: 1,
        updatedAt: 1,
      );
      final service = ProjectActivityService(
        projectRepository: repo,
        projectActivityRepository: activityRepo,
        now: () => 9999,
      );
      addTearDown(service.dispose);

      await service.reconcile(pluginId: null);

      final newProject = await db.projectsDao.getProject(projectId: "new-project");
      expect(newProject?.path, "/projects/new");
      expect(newProject?.hidden, isFalse);
      expect(newProject?.createdAt, 10);
      expect(newProject?.updatedAt, 20);
      final movedProject = await db.projectsDao.getProject(projectId: "moved-project");
      expect(movedProject?.path, "/projects/moved");
      expect(movedProject?.hidden, isFalse);
      expect(movedProject?.updatedAt, 60, reason: "stable native identity must retain activity after a move");
    });

    test("native activity reuses an existing path-canonical project row", () async {
      const directory = "/projects/shared";
      plugin.projectsResult = const [
        PluginProject(
          id: "native-project-id",
          directory: directory,
          activity: PluginProjectActivity(createdAt: 10, updatedAt: 20),
        ),
      ];
      await db.projectsDao.recordOpenedProject(
        projectId: directory,
        path: directory,
        displayName: null,
        createdAt: 1,
        updatedAt: 2,
      );

      final observation =
          await activityRepo.listProjectActivityEvidence(pluginId: plugin.id) ??
          fail("no project activity was observed");

      expect(observation.evidence.single.projectId, directory);
      expect((await db.projectsDao.getAllProjects()).map((project) => project.projectId), [directory]);
    });

    test("native activity atomically resolves identity against catalog import", () async {
      const directory = "/projects/shared";
      const nativeProjectId = "native-project-id";
      const importedProjectId = "catalog-project-id";
      plugin.projectsResult = const [
        PluginProject(
          id: nativeProjectId,
          directory: directory,
          activity: PluginProjectActivity(createdAt: 10, updatedAt: 20),
        ),
      ];
      final projectsDao = _BlockingSnapshotProjectsDao(database: db);
      final racingActivityRepo = singlePluginProjectActivityRepository(
        plugin: plugin,
        projectsDao: projectsDao,
        sessionDao: db.sessionDao,
      );

      final reconciliation = racingActivityRepo.listProjectActivityEvidence(pluginId: plugin.id);
      await projectsDao.snapshotTaken.future;
      final catalogImport = db.transaction(() async {
        final storedProjects = await db.projectsDao.getAllProjects();
        final existing =
            ProjectCatalogIdentityCalculator(
              scratchRoot: "/scratch",
              scratchRootRealPath: "/scratch",
              pathContext: p.context,
            ).calculate(
              projectsById: {
                for (final project in storedProjects) project.projectId: project,
              },
              projectsByNormalizedPath: {
                for (final project in storedProjects) project.path: project,
              },
              preferredProjectId: importedProjectId,
              observedPath: directory,
            );
        if (existing == null) {
          await db.projectsDao.recordOpenedProject(
            projectId: importedProjectId,
            path: directory,
            displayName: null,
            createdAt: 1,
            updatedAt: 2,
          );
        }
      });
      await Future<void>.delayed(Duration.zero);
      projectsDao.releaseSnapshot.complete();

      final observation = await reconciliation ?? fail("no project activity was observed");
      await catalogImport;

      final rows = await db.projectsDao.getAllProjects();
      expect(rows, hasLength(1));
      expect(observation.evidence.single.projectId, rows.single.projectId);
    });

    test("native activity drops evidence and project insertion when its generation is replaced", () async {
      plugin.projectsResult = const [
        PluginProject(
          id: "retired-project",
          directory: "/projects/retired",
          activity: PluginProjectActivity(createdAt: 10, updatedAt: 20),
        ),
      ];
      final runtime = createTestPluginRuntime(plugins: [plugin]);
      final projectsDao = _BlockingSnapshotProjectsDao(database: db);
      final generationAwareActivityRepo = ProjectActivityRepository(
        runtime: runtime,
        projectsDao: projectsDao,
        sessionDao: db.sessionDao,
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        aggregateSourceDeadline: const Duration(seconds: 5),
      );

      final reconciliation = generationAwareActivityRepo.listProjectActivityEvidence(pluginId: plugin.id);
      await projectsDao.snapshotTaken.future;
      runtime.generationCurrent = false;
      projectsDao.releaseSnapshot.complete();

      await expectLater(
        reconciliation,
        throwsA(
          isA<PluginOperationException>().having(
            (error) => error.message,
            "message",
            contains("generation changed"),
          ),
        ),
      );
      expect(await db.projectsDao.getProject(projectId: "retired-project"), isNull);
    });

    test("activity publication rejects evidence from a replaced generation", () async {
      await db.projectsDao.setActivity(
        projectId: "stable-project",
        createdAt: 1,
        updatedAt: 2,
      );
      final runtime = createTestPluginRuntime(plugins: [plugin]);
      final generationAwareActivityRepo = ProjectActivityRepository(
        runtime: runtime,
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        aggregateSourceDeadline: const Duration(seconds: 5),
      );
      runtime.generationCurrent = false;

      await expectLater(
        generationAwareActivityRepo.commitActivities(
          observation: (pluginId: plugin.id, generation: 1, evidence: const []),
          activities: const {
            "stable-project": (createdAt: 1, updatedAt: 99),
          },
        ),
        throwsA(isA<PluginOperationException>()),
      );

      final stored = await db.projectsDao.getProject(projectId: "stable-project");
      expect(stored?.updatedAt, 2);
    });

    test("getProjects completes from the catalog when plugin enumeration throws", () async {
      plugin.getProjectsError = PluginApiException(endpoint: "/project", statusCode: 500);
      await db.projectsDao.setActivity(projectId: "stored", createdAt: 1, updatedAt: 2);

      final projects = await repo.getProjects().timeout(const Duration(seconds: 1));

      expect(projects.single.id, "stored");
      expect(plugin.getProjectsCallCount, 0);
    });

    test("project list and detail complete independently while plugin reads never complete", () async {
      plugin.getProjectsFuture = Completer<List<PluginProject>>().future;
      await db.projectsDao.setActivity(projectId: "stored", createdAt: 1, updatedAt: 2);

      final projects = await repo.getProjects().timeout(const Duration(seconds: 1));
      final project = await repo.getProject(projectId: "stored").timeout(const Duration(seconds: 1));

      expect(projects.single.id, project.id);
      expect(projects.single.path, project.path);
      expect(project.supportsDedicatedWorktrees, isFalse);
      expect(plugin.getProjectsCallCount, 0);
      expect(plugin.lastGetProjectId, isNull);
    });

    test("getProjects does not seed projects that only exist in the plugin", () async {
      plugin.projectsResult = const [
        PluginProject(id: "p1", directory: "p1"),
        PluginProject(id: "p2", directory: "p2"),
        PluginProject(id: "p3", directory: "p3"),
        PluginProject(id: "p4", directory: "p4"),
      ];

      await repo.getProjects();

      final rows = await db.select(db.projectsTable).get();
      expect(rows, isEmpty);
      expect(plugin.getProjectsCallCount, 0);
    });

    test("getProjects maps stored activity without plugin evidence", () async {
      plugin.projectsResult = const [
        PluginProject(
          id: "direct",
          directory: "direct",
          activity: PluginProjectActivity(createdAt: 10, updatedAt: 20),
        ),
        PluginProject(id: "default", directory: "default"),
      ];

      await db.projectsDao.setActivity(projectId: "direct", createdAt: 10, updatedAt: 20);
      await db.projectsDao.setActivity(projectId: "default", createdAt: 1234, updatedAt: 1234);
      final result = await repo.getProjects();
      final rows = {for (final row in await db.projectsDao.getAllProjects()) row.projectId: row};

      expect(rows["direct"]?.createdAt, 10);
      expect(rows["direct"]?.updatedAt, 20);
      expect(rows["default"]?.createdAt, 1234);
      expect(rows["default"]?.updatedAt, 1234);
      expect(result.every((project) => project.time != null), isTrue);
    });

    test("getProjects uses one catalog project query", () async {
      plugin.projectsResult = const [
        PluginProject(
          id: "new",
          directory: "new",
          activity: PluginProjectActivity(createdAt: 10, updatedAt: 20),
        ),
      ];
      final projectsDao = _CountingProjectsDao(database: db);
      final countingRepo = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
      );
      await db.projectsDao.setActivity(projectId: "new", createdAt: 10, updatedAt: 20);

      final result = await countingRepo.getProjects();

      expect(projectsDao.getCatalogProjectsCallCount, 1);
      expect(result.single.time, const ProjectTime(created: 10, updated: 20));
    });

    test("getProjects probes each folder once and makes no Git calls", () async {
      final paths = [
        for (var index = 0; index < 9; index++) "/project-${index.toString().padLeft(2, "0")}",
      ];
      for (final (index, path) in paths.indexed) {
        await db.projectsDao.setActivity(
          projectId: path,
          createdAt: 1,
          updatedAt: paths.length - index,
        );
      }
      final gitCliApi = _RecordingGitCliApi();
      final filesystemApi = _RecordingFilesystemApi();
      final catalogRepo = singlePluginProjectRepository(
        gitCliApi: gitCliApi,
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: filesystemApi,
      );

      final projects = await catalogRepo.getProjects();

      expect(projects.map((project) => project.path), paths);
      expect(filesystemApi.directoryExistsCallCount, paths.length);
      expect(gitCliApi.isGitInitializedCallCount, 0);
      expect(gitCliApi.hasAtLeastOneCommitCallCount, 0);
    });

    test("getProjects flags a missing folder and reads an unreadable one as present", () async {
      for (final path in ["/present", "/gone", "/locked"]) {
        await db.projectsDao.setActivity(projectId: path, createdAt: 1, updatedAt: 2);
      }
      final catalogRepo = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(missingPaths: {"/gone"}, throwingPaths: {"/locked"}),
      );

      final projects = await catalogRepo.getProjects();

      expect(
        {for (final project in projects) project.path: project.directoryMissing},
        {"/present": false, "/gone": true, "/locked": false},
      );
    });

    test("isProjectGone is true for an unknown project or a deleted folder only", () async {
      for (final path in ["/present", "/gone", "/locked"]) {
        await db.projectsDao.setActivity(projectId: path, createdAt: 1, updatedAt: 2);
      }
      final catalogRepo = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(missingPaths: {"/gone"}, throwingPaths: {"/locked"}),
      );

      expect(
        {
          for (final id in ["/present", "/gone", "/locked", "/unknown"])
            id: await catalogRepo.isProjectGone(projectId: id),
        },
        {"/present": false, "/gone": true, "/locked": false, "/unknown": true},
      );
    });

    test("getProjects breaks equal timestamps by project id descending", () async {
      plugin.projectsResult = const [
        PluginProject(id: "z", directory: "z", name: "Beta"),
        PluginProject(id: "b", directory: "b", name: "Alpha"),
        PluginProject(id: "a", directory: "a", name: "Alpha"),
      ];
      for (final id in ["z", "b", "a"]) {
        await db.projectsDao.setActivity(projectId: id, createdAt: 1, updatedAt: 10);
      }

      final result = await repo.getProjects();

      expect(result.map((project) => project.id), ["z", "b", "a"]);
    });

    test("openProject reuses and unhides the bridge-owned same-path row without calling a plugin", () async {
      plugin.projectResult = const PluginProject(
        id: "p-open",
        directory: "/tmp/p-open",
        name: "Opened",
      );
      await db.projectsDao.recordOpenedProject(
        projectId: "p-open",
        path: "/tmp/p-open",
        displayName: "Stored name",
        createdAt: 1,
        updatedAt: 1,
      );
      await db.projectsDao.hideProject(projectId: "p-open");

      final target = await repo.resolveProjectOpenTarget(path: "/tmp/p-open");
      final commit = await repo.persistOpenedProject(
        target: target,
        observedAt: 2,
      );
      final result = await repo.mapOpenedProject(
        project: commit.committedProject,
        committedActivity: commit.committedActivity,
      );

      expect(plugin.lastGetProjectId, isNull);
      expect(result.id, equals("p-open"));
      expect(result.name, equals("Stored name"));
      final hiddenIds = await db.projectsDao.getHiddenProjectIds();
      expect(hiddenIds, isNot(contains("p-open")));
    });

    test("opening a new project uses local path metadata without persisting a plugin name", () async {
      plugin.projectResult = const PluginProject(
        id: "p-new",
        directory: "/tmp/p-new",
        name: "Backend project name",
      );

      final target = await repo.resolveProjectOpenTarget(path: "/tmp/p-new");
      await repo.persistOpenedProject(
        target: target,
        observedAt: 2,
      );

      expect(plugin.lastGetProjectId, isNull);
      expect((await repo.getProjects()).single.name, "p-new");
    });

    test("opening reuses the normalized-path durable catalog row", () async {
      const directory = "/tmp/projects/shared";
      plugin.projectResult = const PluginProject(
        id: "native-project-id",
        directory: directory,
        name: "Native project",
      );
      await db.projectsDao.recordOpenedProject(
        projectId: directory,
        path: "$directory/.",
        displayName: null,
        createdAt: 1,
        updatedAt: 1,
      );

      final target = await repo.resolveProjectOpenTarget(path: directory);
      final commit = await repo.persistOpenedProject(
        target: target,
        observedAt: 2,
      );
      final opened = await repo.mapOpenedProject(
        project: commit.committedProject,
        committedActivity: commit.committedActivity,
      );

      expect(opened.id, directory);
      expect(plugin.lastGetProjectId, isNull);
      expect((await db.projectsDao.getAllProjects()).map((project) => project.projectId), [directory]);
    });

    // Imports before links were resolved stored some folders under the spelling
    // a harness reported (`/tmp/x/demo-app` for `/private/tmp/x/demo-app`).
    group("a project stored under a link's spelling", () {
      late String folder;
      late String link;
      late ProjectRepository resolvingRepo;

      setUp(() {
        final root = Directory.systemTemp.createTempSync("sesori-open-link-").resolveSymbolicLinksSync();
        addTearDown(() => Directory(root).deleteSync(recursive: true));
        // A link to a parent, as `/tmp` is to `/private/tmp`.
        folder = p.join(root, "real", "demo-app");
        Directory(folder).createSync(recursive: true);
        Link(p.join(root, "linked")).createSync(p.join(root, "real"));
        link = p.join(root, "linked", "demo-app");
        resolvingRepo = singlePluginProjectRepository(
          gitCliApi: FakeGitCliApi(),
          projectsDao: db.projectsDao,
          sessionDao: db.sessionDao,
          unseenCalculator: const SessionUnseenCalculator(),
          filesystemApi: const FilesystemApi(),
        );
      });

      Future<Project> open({required String path}) async {
        final target = await resolvingRepo.resolveProjectOpenTarget(path: path);
        return (await resolvingRepo.persistOpenedProject(target: target, observedAt: 20)).committedProject;
      }

      Future<void> storeUnderLink() => db.projectsDao.recordOpenedProject(
        projectId: link,
        path: link,
        displayName: "Stored name",
        createdAt: 1,
        updatedAt: 1,
      );

      test("opening through the link reuses it and stores the resolved folder", () async {
        await storeUnderLink();

        final opened = await open(path: link);

        expect(opened.id, link);
        expect(opened.name, "Stored name");
        expect(opened.path, folder);
        final rows = await db.projectsDao.getAllProjects();
        expect(rows.map((row) => (row.projectId, row.path)), [(link, folder)]);
      });

      test("opening the resolved folder reuses it", () async {
        await storeUnderLink();

        final opened = await open(path: folder);

        expect(opened.id, link);
        expect((await db.projectsDao.getAllProjects()).map((row) => (row.projectId, row.path)), [(link, folder)]);
      });

      test("with both spellings stored, opening uses the resolved row and leaves the other alone", () async {
        await storeUnderLink();
        await db.projectsDao.recordOpenedProject(
          projectId: folder,
          path: folder,
          displayName: null,
          createdAt: 1,
          updatedAt: 1,
        );
        final linkRow = await db.projectsDao.getProject(projectId: link);

        final opened = await open(path: link);

        expect(opened.id, folder);
        expect(await db.projectsDao.getProject(projectId: link), linkRow);
        expect((await db.projectsDao.getAllProjects()).length, 2);
      });

      test("a row under another folder's link with the same name stays separate", () async {
        final other = p.join(p.dirname(folder), "other", "demo-app");
        Directory(other).createSync(recursive: true);
        await db.projectsDao.recordOpenedProject(
          projectId: other,
          path: other,
          displayName: null,
          createdAt: 1,
          updatedAt: 1,
        );

        final opened = await open(path: folder);

        expect(opened.id, folder);
        expect((await db.projectsDao.getAllProjects()).length, 2);
      });
    });

    test("opening probes same-named stored folders at most eight at a time", () async {
      for (var index = 0; index < 20; index++) {
        await db.projectsDao.recordOpenedProject(
          projectId: "stored-$index",
          path: "/stored/$index/app",
          displayName: null,
          createdAt: 1,
          updatedAt: 1,
        );
      }
      final filesystemApi = _ConcurrencyTrackingFilesystemApi();
      final probingRepo = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: filesystemApi,
      );

      final target = await probingRepo.resolveProjectOpenTarget(path: "/opened/app");

      expect(target.id, "/opened/app");
      expect(filesystemApi.probedPaths, hasLength(20));
      expect(filesystemApi.maxInFlight, lessThanOrEqualTo(8));
    });

    test("opening keeps a folder whose links cannot be resolved as given", () async {
      const missing = "/sesori-test-missing/project";
      final resolvingRepo = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: const FilesystemApi(),
      );

      final target = await resolvingRepo.resolveProjectOpenTarget(path: missing);

      expect(target.id, missing);
      expect(target.path, missing);
    });

    test("openProject atomically rechecks identity after a concurrent catalog import", () async {
      const directory = "/tmp/projects/racing-open";
      const nativeProjectId = "native-project-id";
      const importedProjectId = "catalog-project-id";
      plugin.projectResult = const PluginProject(
        id: nativeProjectId,
        directory: directory,
        name: "Native project",
      );
      final projectsDao = _BlockingSnapshotProjectsDao(database: db);
      final racingRepo = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
      );
      final service = ProjectActivityService(
        projectRepository: racingRepo,
        projectActivityRepository: singlePluginProjectActivityRepository(
          plugin: plugin,
          projectsDao: projectsDao,
          sessionDao: db.sessionDao,
        ),
        now: () => 10,
      );
      addTearDown(service.dispose);
      final changes = <ProjectActivityChange>[];
      final subscription = service.changes.listen(changes.add);
      addTearDown(subscription.cancel);

      final opening = service.openProject(path: directory);
      await projectsDao.snapshotTaken.future;
      await db.projectsDao.recordOpenedProject(
        projectId: importedProjectId,
        path: directory,
        displayName: null,
        createdAt: 1,
        updatedAt: 2,
      );
      projectsDao.releaseSnapshot.complete();

      final opened = await opening;
      await Future<void>.delayed(Duration.zero);
      final rows = await db.projectsDao.getAllProjects();

      expect(rows, hasLength(1));
      expect(rows.single.projectId, importedProjectId);
      expect(rows.single.createdAt, 1, reason: "opening must preserve the imported row's creation time");
      expect(rows.single.updatedAt, 10, reason: "opening must advance activity monotonically to observed now");
      expect(opened.id, importedProjectId);
      expect(opened.time, const ProjectTime(created: 1, updated: 10));
      expect(changes, [const ProjectActivityChange(projectId: importedProjectId, updatedAt: 10)]);
    });

    test("reopening preserves the bridge-owned display name", () async {
      plugin.projectResult = const PluginProject(
        id: "p-renamed",
        directory: "/tmp/p-renamed",
        name: "Backend project name",
      );
      await db.projectsDao.recordOpenedProject(
        projectId: "p-renamed",
        path: "/tmp/p-renamed",
        displayName: null,
        createdAt: 1,
        updatedAt: 1,
      );
      await db.projectsDao.setDisplayName(
        projectId: "p-renamed",
        displayName: "User project name",
        updatedAt: 1,
      );

      final target = await repo.resolveProjectOpenTarget(path: "/tmp/p-renamed");
      await repo.persistOpenedProject(
        target: target,
        observedAt: 2,
      );

      expect((await repo.getProjects()).single.name, "User project name");
      expect(plugin.lastGetProjectId, isNull);
    });

    group("moved project (stable id, new live path)", () {
      test("openProject keys the row on the canonical id and stores the opened path", () async {
        // OpenCode-style backend: the folder moved from /projects/a to
        // /moved/a, and the backend keeps reporting the pinned original
        // worktree as the project id.
        plugin.projectResult = const PluginProject(id: "/projects/a", directory: "/moved/a", name: "A");
        await db.projectsDao.recordOpenedProject(
          projectId: "/projects/a",
          path: "/moved/a",
          displayName: null,
          createdAt: 1,
          updatedAt: 1,
        );
        await db.projectsDao.hideProject(projectId: "/projects/a");
        await db.projectsDao.setBaseBranch(projectId: "/projects/a", baseBranch: "develop");

        final target = await repo.resolveProjectOpenTarget(path: "/moved/a");
        final commit = await repo.persistOpenedProject(
          target: target,
          observedAt: 2,
        );
        final result = await repo.mapOpenedProject(
          project: commit.committedProject,
          committedActivity: commit.committedActivity,
        );

        expect(result.id, equals("/projects/a"));
        expect(result.path, equals("/moved/a"));
        expect(plugin.lastGetProjectId, isNull);
        final row = await db.projectsDao.getProject(projectId: "/projects/a") ?? fail("the canonical row is missing");
        expect(row.path, equals("/moved/a"), reason: "the live path is recorded on the canonical row");
        expect(row.hidden, isFalse, reason: "re-opening unhides the canonical row");
        expect(
          row.baseBranch,
          equals("develop"),
          reason: "durable state survives the move — the row key never changed",
        );
      });

      test("getProjects surfaces a re-opened moved project at its new path", () async {
        // Regression: remapping the id to the opened directory (instead of
        // storing a path) made the next list refresh drop the project — the
        // plugin list still reported the old id, which stayed hidden.
        plugin.projectResult = const PluginProject(id: "/projects/a", directory: "/moved/a", name: "A");
        plugin.projectsResult = const [
          PluginProject(id: "/projects/a", directory: "/projects/a", name: "A"),
        ];
        await db.projectsDao.recordOpenedProject(
          projectId: "/projects/a",
          path: "/moved/a",
          displayName: null,
          createdAt: 0,
          updatedAt: 1,
        );
        await db.projectsDao.hideProject(projectId: "/projects/a");
        final target = await repo.resolveProjectOpenTarget(path: "/moved/a");
        await repo.persistOpenedProject(
          target: target,
          observedAt: 1,
        );

        final result = await repo.getProjects();

        expect(result, hasLength(1));
        expect(result.single.id, equals("/projects/a"));
        expect(result.single.path, equals("/moved/a"));
        expect(plugin.lastGetProjectId, isNull);
      });

      test("getProject and renameProject are catalog-only for a moved aggregate project", () async {
        plugin.projectResult = const PluginProject(id: "/projects/a", directory: "/moved/a", name: "A");
        await db.projectsDao.recordOpenedProject(
          projectId: "/projects/a",
          path: "/moved/a",
          displayName: null,
          createdAt: 0,
          updatedAt: 1,
        );

        final fetched = await repo.getProject(projectId: "/projects/a");
        expect(plugin.lastGetProjectId, isNull);
        expect(fetched.path, equals("/moved/a"));

        final renamed = await repo.renameProject(projectId: "/projects/a", name: "Renamed");
        expect(renamed.name, "Renamed");
        expect(renamed.path, equals("/moved/a"));
      });

      test("rename retains the durable catalog identity and aggregate unseen state", () async {
        const directory = "/moved/shared";
        plugin.projectResult = const PluginProject(
          id: "native-project-id",
          directory: directory,
          name: "Renamed",
        );
        await db.projectsDao.recordOpenedProject(
          projectId: directory,
          path: directory,
          displayName: null,
          createdAt: 1,
          updatedAt: 2,
        );
        await db.sessionDao.insertSession(
          fastMode: false,
          pluginId: plugin.id,
          sessionId: "shared-session",
          backendSessionId: "shared-session",
          projectId: directory,
          isDedicated: false,
          createdAt: 1,
          worktreePath: null,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
        );
        await db.sessionDao.forceUnseen(sessionId: "shared-session", activityAt: 10);

        final renamed = await repo.renameProject(projectId: directory, name: "Renamed");

        expect(renamed.id, directory);
        expect(renamed.hasUnseenChanges, isTrue);
      });
    });

    test("hideProject persists hidden project id", () async {
      await repo.hideProject(projectId: "p-hidden");

      final hiddenIds = await db.projectsDao.getHiddenProjectIds();
      expect(hiddenIds, contains("p-hidden"));
    });

    test("getBaseBranch returns stored branch", () async {
      await db.projectsDao.setBaseBranch(projectId: "p-base", baseBranch: "develop");

      final result = await repo.getBaseBranch(projectId: "p-base");

      expect(result, equals("develop"));
    });

    test("setBaseBranch stores branch", () async {
      await repo.setBaseBranch(projectId: "p-set", baseBranch: "main");

      final stored = await db.projectsDao.getBaseBranch(projectId: "p-set");
      expect(stored, equals("main"));
    });

    test("getProject leaves directoryMissing false without a filesystem probe", () async {
      plugin.projectResult = const PluginProject(id: "/gone", directory: "/gone", name: "Gone");
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["/gone"]);
      final repoWithMissing = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(missingPaths: {"/gone"}),
      );

      final result = await repoWithMissing.getProject(projectId: "/gone");

      expect(result.directoryMissing, isFalse);
      expect(plugin.lastGetProjectId, isNull);
    });

    test("getProject propagates Git capability inspection failures", () async {
      await db.projectsDao.setActivity(projectId: "/broken", createdAt: 1, updatedAt: 2);
      final inspectionError = StateError("Git inspection failed");
      final repoWithFailure = singlePluginProjectRepository(
        gitCliApi: _ThrowingGitCliApi(error: inspectionError),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
      );

      await expectLater(
        repoWithFailure.getProject(projectId: "/broken"),
        throwsA(same(inspectionError)),
      );
    });

    test("resolveProjectOpenTarget recovers Git capability inspection failures", () async {
      final repoWithFailure = singlePluginProjectRepository(
        gitCliApi: _ThrowingGitCliApi(error: StateError("Git inspection failed")),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
      );

      final project = await repoWithFailure.resolveProjectOpenTarget(path: "/new-project");

      expect(project.supportsDedicatedWorktrees, isFalse);
    });

    test("renameProject recovers Git capability inspection failures", () async {
      await db.projectsDao.setActivity(projectId: "/broken", createdAt: 1, updatedAt: 2);
      await db.projectsDao.setDisplayName(
        projectId: "/broken",
        displayName: "Original",
        updatedAt: 2,
      );
      final inspectionError = StateError("Git inspection failed");
      final repoWithFailure = singlePluginProjectRepository(
        gitCliApi: _ThrowingGitCliApi(error: inspectionError),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
      );

      final renamed = await repoWithFailure.renameProject(projectId: "/broken", name: "Renamed");

      expect(renamed.name, "Renamed");
      expect(renamed.supportsDedicatedWorktrees, isFalse);
      expect((await db.projectsDao.getProject(projectId: "/broken"))?.displayName, "Renamed");
    });

    test("project unseen counts only non-archived roots", () async {
      for (final projectId in ["child-only", "archived-only", "unseen-root", "empty"]) {
        await db.projectsDao.recordOpenedProject(
          projectId: projectId,
          path: "/$projectId",
          displayName: null,
          createdAt: 1,
          updatedAt: 2,
        );
      }
      SessionDto row({
        required String sessionId,
        required String projectId,
        String? parentSessionId,
        int? archivedAt,
        required int? activityAt,
      }) => SessionDto(
        accountId: null,
        sessionId: sessionId,
        backendSessionId: sessionId,
        projectId: projectId,
        parentSessionId: parentSessionId,
        directory: "/$projectId",
        worktreePath: null,
        branchName: null,
        isDedicated: false,
        archivedAt: archivedAt,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        fastMode: false,
        createdAt: 1,
        updatedAt: 1,
        projectionUpdatedAt: 1,
        lastActivityAt: activityAt,
        lastSeenAt: 5,
        lastUserMessageAt: 3,
        pluginId: plugin.id,
        title: null,
        catalogTitle: null,
        approvalOverride: null,
        pinOrder: null,
        forkedFromSessionId: null,
        forkedFromTitle: null,
        scheduledTaskId: null,
      );
      await db.sessionDao.upsertSessionRows(
        rows: [
          row(sessionId: "seen-root", projectId: "child-only", activityAt: 4),
          row(sessionId: "unseen-child", projectId: "child-only", parentSessionId: "seen-root", activityAt: 9),
          row(sessionId: "archived-unseen", projectId: "archived-only", archivedAt: 7, activityAt: 9),
          row(sessionId: "never-active", projectId: "archived-only", activityAt: null),
          row(sessionId: "seen-sibling", projectId: "unseen-root", activityAt: 5),
          row(sessionId: "unseen", projectId: "unseen-root", activityAt: 6),
        ],
      );

      final listed = {for (final project in await repo.getProjects()) project.id: project};
      expect(listed["child-only"]?.hasUnseenChanges, isFalse);
      expect(listed["archived-only"]?.hasUnseenChanges, isFalse);
      expect(listed["unseen-root"]?.hasUnseenChanges, isTrue);
      expect(await repo.projectHasUnseenChanges(projectId: "empty"), isFalse);
      expect(await repo.projectHasUnseenChanges(projectId: "unseen-root"), isTrue);

      // The list's count skips the child and the archived session alike.
      expect(listed["child-only"]?.sessionCount, 1);
      expect(listed["archived-only"]?.sessionCount, 1);
      expect(listed["unseen-root"]?.sessionCount, 2);
      expect(await repo.projectHasUnseenChanges(projectId: "child-only"), isFalse);
    });
  });

  group("ProjectRepository (bridge-owned projects with derived activity)", () {
    late AppDatabase db;
    late _FakeDerivedPlugin plugin;
    late ProjectRepository repo;
    late ProjectActivityRepository activityRepo;

    setUp(() {
      db = createTestDatabase();
      plugin = _FakeDerivedPlugin([]);
      repo = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
      );
      activityRepo = singlePluginProjectActivityRepository(
        plugin: plugin,
        projectsDao: db.projectsDao,
        sessionDao: db.sessionDao,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test("getProjects reads imported derived projects without enumerating sessions", () async {
      plugin.sessions = [
        _session("/tmp/proj/alpha", id: "a1", created: 10, updated: 20),
        _session("/tmp/proj/alpha", id: "a2", created: 5, updated: 50),
        _session("/tmp/proj/beta", id: "b1", created: 1, updated: 1),
      ];
      // The derived project time comes from the persisted DTO, so seed the
      // updated timestamps to make the sort order deterministic.
      await db.projectsDao.setActivity(
        projectId: "/tmp/proj/alpha",
        createdAt: 5,
        updatedAt: 50,
      );
      await db.projectsDao.setActivity(
        projectId: "/tmp/proj/beta",
        createdAt: 1,
        updatedAt: 1,
      );

      final result = await repo.getProjects();

      expect(result.map((p) => p.id).toSet(), {"/tmp/proj/alpha", "/tmp/proj/beta"});
      final rows = await db.select(db.projectsTable).get();
      expect(rows.map((r) => r.projectId).toSet(), containsAll({"/tmp/proj/alpha", "/tmp/proj/beta"}));
      // Sorted by persisted updatedAt descending: alpha (50) before beta (1).
      expect(result.first.id, "/tmp/proj/alpha");
      expect(plugin.listAllSessionsCallCount, 0);
    });

    test("normal listing does not seed derived plugin sessions", () async {
      plugin.sessions = [
        _session("/tmp/proj/alpha", id: "a1", created: 20, updated: 30),
        _session("/tmp/proj/alpha", id: "a2", created: 10, updated: 40),
      ];
      final service = ProjectActivityService(
        projectRepository: repo,
        projectActivityRepository: activityRepo,
        now: () => 9999,
      );
      addTearDown(service.dispose);

      final result = await service.getProjects();

      expect(result, isEmpty);
      final row = await db.projectsDao.getProject(projectId: "/tmp/proj/alpha");
      expect(row, isNull);
      expect(plugin.listAllSessionsCallCount, 0);
    });

    test("getProjects omits a project flagged hidden", () async {
      plugin.sessions = [_session("/tmp/proj/alpha", created: 1, updated: 1)];
      await db.projectsDao.hideProject(projectId: "/tmp/proj/alpha");

      expect(await repo.getProjects(), isEmpty);
    });

    test("getProjects retains durable projects regardless of plugin tombstones", () async {
      // The backend has no session deletion, so it keeps enumerating the
      // deleted session — its project must not resurrect from it.
      plugin.sessions = [
        _session("/tmp/proj/alpha", id: "kept", created: 1, updated: 1),
        _session("/tmp/proj/deleted-only", id: "gone", created: 1, updated: 1),
      ];
      await db.sessionDao.insertSessionTombstone(
        backendSessionId: "gone",
        pluginId: "codex",
        deletedAt: 1,
      );
      await db.projectsDao.setActivity(projectId: "/tmp/proj/alpha", createdAt: 1, updatedAt: 2);
      await db.projectsDao.setActivity(projectId: "/tmp/proj/deleted-only", createdAt: 1, updatedAt: 1);

      final result = await repo.getProjects();

      expect(result.map((p) => p.id), contains("/tmp/proj/alpha"));
      expect(result.map((p) => p.id), contains("/tmp/proj/deleted-only"));
      expect(plugin.listAllSessionsCallCount, 0);
    });

    test("project activity evidence ignores tombstoned sessions", () async {
      plugin.sessions = [
        _session("/tmp/proj/deleted-only", id: "gone", created: 10, updated: 20),
      ];
      await db.sessionDao.insertSessionTombstone(
        backendSessionId: "gone",
        pluginId: "codex",
        deletedAt: 1,
      );

      final observation =
          await activityRepo.listProjectActivityEvidence(pluginId: plugin.id) ??
          fail("no project activity was observed");

      expect(observation.evidence.map((e) => e.projectId), isNot(contains("/tmp/proj/deleted-only")));
    });

    test("derived activity uses the stored native project identity for the same directory", () async {
      const directory = "/tmp/proj/shared";
      const nativeProjectId = "native-project-id";
      await db.projectsDao.recordOpenedProject(
        projectId: nativeProjectId,
        path: directory,
        displayName: null,
        createdAt: 1,
        updatedAt: 2,
      );
      plugin.sessions = [_session(directory, id: "derived-session", created: 10, updated: 20)];

      final service = ProjectActivityService(
        projectRepository: repo,
        projectActivityRepository: activityRepo,
        now: () => 9999,
      );
      addTearDown(service.dispose);
      await service.reconcile(pluginId: plugin.id);

      final rows = await db.projectsDao.getAllProjects();
      expect(rows.map((project) => project.projectId), [nativeProjectId]);
      expect(rows.single.updatedAt, 20);
    });

    test("derived activity asks for scratch session folders and credits No project", () async {
      const folder = "/scratch/2026-10-25-abc";
      await db.projectsDao.insertProjectIfMissing(
        projectId: "/scratch",
        path: "/scratch",
        hidden: false,
        displayName: "No project",
      );
      await insertTestSessionInDirectory(
        db: db,
        sessionId: "scratch-session",
        pluginId: plugin.id,
        projectId: "/scratch",
        directory: folder,
      );
      plugin.sessions = [_session(folder, id: "scratch-session", created: 10, updated: 20)];

      final observation =
          await activityRepo.listProjectActivityEvidence(pluginId: plugin.id) ??
          fail("no project activity was observed");

      expect(plugin.receivedKnownDirectories, contains(folder));
      expect(observation.evidence.map((item) => item.projectId), ["/scratch"]);
      expect((await db.projectsDao.getAllProjects()).map((project) => project.projectId), ["/scratch"]);
    });

    test("openProject records an opened folder so an empty project survives the listing", () async {
      final target = await repo.resolveProjectOpenTarget(path: "/tmp/proj/empty");
      final commit = await repo.persistOpenedProject(
        target: target,
        observedAt: 2,
      );
      final opened = await repo.mapOpenedProject(
        project: commit.committedProject,
        committedActivity: commit.committedActivity,
      );

      expect(opened.id, "/tmp/proj/empty");
      expect(opened.name, "empty");
      expect(
        (await repo.getProjects()).map((p) => p.id),
        contains("/tmp/proj/empty"),
      );
      final row = (await db.select(db.projectsTable).get()).firstWhere((r) => r.projectId == "/tmp/proj/empty");
      expect(row.createdAt, equals(2));
      expect(row.updatedAt, equals(2));
      expect(plugin.receivedKnownDirectories, isNull);
    });

    test("bridge-owned open reuses an imported catalog identity for the normalized directory", () async {
      const directory = "/tmp/proj/shared-open";
      const nativeProjectId = "native-project-id";
      await db.projectsDao.recordOpenedProject(
        projectId: nativeProjectId,
        path: "$directory/.",
        displayName: null,
        createdAt: 1,
        updatedAt: 2,
      );

      final target = await repo.resolveProjectOpenTarget(path: directory);
      await repo.persistOpenedProject(
        target: target,
        observedAt: 3,
      );

      expect(target.id, nativeProjectId);
      expect((await db.projectsDao.getAllProjects()).map((project) => project.projectId), [nativeProjectId]);
    });

    test("renameProject persists a display-name override applied on the next listing", () async {
      plugin.sessions = [_session("/tmp/proj/alpha", created: 1, updated: 1)];
      await repo.getProjects();
      await db.projectsDao.setActivity(projectId: "/tmp/proj/alpha", createdAt: 10, updatedAt: 20);

      final renamed = await repo.renameProject(projectId: "/tmp/proj/alpha", name: "Renamed Alpha");

      expect(renamed.name, "Renamed Alpha");
      expect(renamed.time, const ProjectTime(created: 10, updated: 20));
      final listed = (await repo.getProjects()).firstWhere(
        (p) => p.id == "/tmp/proj/alpha",
      );
      expect(listed.name, "Renamed Alpha");
    });

    test("getProject resolves the bridge-owned catalog without calling the plugin", () async {
      plugin.sessions = [_session("/tmp/proj/alpha", id: "a1", created: 10, updated: 20)];
      await repo.getProjects();
      await db.projectsDao.setActivity(projectId: "/tmp/proj/alpha", createdAt: 30, updatedAt: 40);

      // The mixin's getProject throws; routing through the repository must
      // resolve from the derived set instead of surfacing that as an error.
      final project = await repo.getProject(projectId: "/tmp/proj/alpha");

      expect(project.id, "/tmp/proj/alpha");
      expect(project.name, "alpha");
      expect(project.time, const ProjectTime(created: 30, updated: 40));
    });

    test("derived getProject does not reread activity while finding project metadata", () async {
      plugin.sessions = [_session("/tmp/proj/alpha", id: "a1", created: 10, updated: 20)];
      await db.projectsDao.setActivity(projectId: "/tmp/proj/alpha", createdAt: 30, updatedAt: 40);
      final projectsDao = _CountingProjectsDao(database: db);
      final countingRepo = singlePluginProjectRepository(
        gitCliApi: FakeGitCliApi(),
        projectsDao: projectsDao,
        sessionDao: db.sessionDao,
        unseenCalculator: const SessionUnseenCalculator(),
        filesystemApi: FakeFilesystemApi(),
      );

      final project = await countingRepo.getProject(projectId: "/tmp/proj/alpha");

      expect(project.time, const ProjectTime(created: 30, updated: 40));
      expect(projectsDao.getProjectCallCount, 1);
    });

    test("getProject and renameProject reject an unknown aggregate project id", () async {
      await expectLater(
        () => repo.renameProject(projectId: "/tmp/proj/ghost", name: "Ghost Renamed"),
        throwsA(isA<ProjectNotFoundException>()),
      );
      await expectLater(
        () => repo.getProject(projectId: "/tmp/proj/ghost"),
        throwsA(isA<ProjectNotFoundException>()),
      );

      expect(await db.projectsDao.getProject(projectId: "/tmp/proj/ghost"), isNull);
    });

    test("a session in a dedicated worktree folds into its parent project, not its own card", () async {
      const parent = "/tmp/proj/alpha";
      const worktree = "/tmp/proj/alpha/.worktrees/session-001";
      // The bridge recorded this session under its parent project with the
      // worktree path it created — mirroring SessionCreationService.
      await db.projectsDao.insertProjectsIfMissing(projectIds: [parent]);
      final persistedActivity =
          await db.projectsDao.getProject(projectId: parent) ?? fail("the parent project row is missing");
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: "w1",
        backendSessionId: "w1",
        projectId: parent,
        isDedicated: true,
        createdAt: 200,
        worktreePath: worktree,
        baseBranch: "main",
        baseCommit: "abc123",
        lastAgent: null,
        lastAgentModel: null,
        pluginId: "codex",
      );
      // The plugin, however, only knows the session by its worktree cwd.
      plugin.sessions = [
        _session(parent, id: "s1", created: 100, updated: 100),
        _session(worktree, id: "w1", created: 200, updated: 200),
      ];

      final result = await repo.getProjects();

      // One card (the parent), never a card named after the worktree.
      expect(result.map((p) => p.id).toSet(), {parent});
      // Session timestamps remain reconciliation evidence. Listing preserves
      // the existing persisted timestamp.
      expect(result.single.time?.updated, persistedActivity.updatedAt);
    });
  });

  group("ProjectRepository getRemoteIdentity", () {
    late AppDatabase db;

    setUp(() {
      db = createTestDatabase();
    });

    tearDown(() async {
      await db.close();
    });

    ProjectRepository repoWith({required String? remoteUrl}) => singlePluginProjectRepository(
      gitCliApi: FakeGitCliApi(remoteUrl: remoteUrl),
      projectsDao: db.projectsDao,
      sessionDao: db.sessionDao,
      unseenCalculator: const SessionUnseenCalculator(),
      filesystemApi: FakeFilesystemApi(),
    );

    test("returns null for a project with no stored row", () async {
      final repo = repoWith(remoteUrl: "git@github.com:org/repo.git");

      expect(await repo.getRemoteIdentity(projectId: "unknown"), isNull);
    });

    test("returns null when the project has no usable remote", () async {
      await db.projectsDao.recordOpenedProject(
        projectId: "/dev/app",
        path: "/dev/app",
        displayName: null,
        createdAt: 1,
        updatedAt: 1,
      );
      final repo = repoWith(remoteUrl: null);

      expect(await repo.getRemoteIdentity(projectId: "/dev/app"), isNull);
    });

    test("parses the remote URL of the stored project path into host and slug", () async {
      await db.projectsDao.recordOpenedProject(
        projectId: "/dev/app",
        path: "/dev/app",
        displayName: null,
        createdAt: 1,
        updatedAt: 1,
      );
      final repo = repoWith(remoteUrl: "git@github.com:sesori-ai/sesori.git");

      expect(
        await repo.getRemoteIdentity(projectId: "/dev/app"),
        equals((host: "github.com", slug: "sesori-ai/sesori")),
      );
    });

    test("returns null for a local filesystem remote", () async {
      await db.projectsDao.recordOpenedProject(
        projectId: "/dev/app",
        path: "/dev/app",
        displayName: null,
        createdAt: 1,
        updatedAt: 1,
      );
      final repo = repoWith(remoteUrl: "/srv/git/repo.git");

      expect(await repo.getRemoteIdentity(projectId: "/dev/app"), isNull);
    });
  });
}

PluginSession _session(
  String directory, {
  String id = "s",
  required int created,
  required int updated,
}) {
  return PluginSession(
    id: id,
    projectID: directory,
    directory: directory,
    parentID: null,
    title: null,
    time: PluginSessionTime(created: created, updated: updated, archived: null),
  );
}

/// Minimal [BridgePluginApi] fake for plugin activity evidence. Every other
/// member throws so accidental project open delegation is loud.
class _FakeBridgePlugin() implements NativeProjectsPluginApi {
  List<PluginProject> projectsResult = const [];
  Future<List<PluginProject>>? getProjectsFuture;
  Object? getProjectsError;
  PluginProject projectResult = const PluginProject(id: "project-id", directory: "project-id");
  String? lastGetProjectId;
  int getProjectsCallCount = 0;

  @override
  String get id => "fake";

  @override
  Stream<BridgeSseEvent> get events => throw UnimplementedError();

  @override
  Future<List<PluginProject>> getProjects() async {
    getProjectsCallCount++;
    if (getProjectsFuture case final future?) return await future;
    final err = getProjectsError;
    if (err != null) throw err;
    return projectsResult;
  }

  @override
  Future<PluginProject> getProject(String projectId) async {
    lastGetProjectId = projectId;
    return projectResult;
  }

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A derive-style plugin: exposes its sessions through
/// [BridgeDerivedProjectsPluginApi.listAllSessions], mirroring how Codex/ACP
/// plugins are shaped — it has no project members at all, so the bridge
/// derivation path is what's exercised.
class _FakeDerivedPlugin(final List<PluginSession> initialSessions) extends FakeDerivedBridgePlugin {
  this : super(id: "codex", launchDirectory: "/tmp/proj/alpha", allSessions: initialSessions);

  List<PluginSession> get sessions => allSessions;
  set sessions(List<PluginSession> value) => allSessions = value;
}

class _CountingProjectsDao({required AppDatabase database}) extends ProjectsDao {
  this : super(database);

  int getAllProjectsCallCount = 0;
  int getProjectCallCount = 0;
  int getCatalogProjectsCallCount = 0;

  @override
  Future<List<ProjectDto>> getCatalogProjects() {
    getCatalogProjectsCallCount++;
    return super.getCatalogProjects();
  }

  @override
  Future<List<ProjectDto>> getAllProjects() {
    getAllProjectsCallCount++;
    return super.getAllProjects();
  }

  @override
  Future<ProjectDto?> getProject({required String projectId}) {
    getProjectCallCount++;
    return super.getProject(projectId: projectId);
  }
}

/// Resolves every path to itself after a short delay, tracking how many
/// resolutions run at once.
class _ConcurrencyTrackingFilesystemApi() extends FakeFilesystemApi {
  final List<String> probedPaths = [];
  int maxInFlight = 0;
  int _inFlight = 0;

  @override
  Future<String> resolveDirectoryPathAsync({required String path}) async {
    probedPaths.add(path);
    _inFlight++;
    maxInFlight = max(maxInFlight, _inFlight);
    await Future<void>.delayed(const Duration(milliseconds: 1));
    _inFlight--;
    return path;
  }
}

class _RecordingFilesystemApi() extends FakeFilesystemApi {
  int directoryExistsCallCount = 0;

  @override
  bool directoryExists({required String path}) {
    directoryExistsCallCount++;
    return super.directoryExists(path: path);
  }
}

class _BlockingSnapshotProjectsDao({required AppDatabase database}) extends ProjectsDao {
  this : super(database);

  final Completer<void> snapshotTaken = Completer<void>();
  final Completer<void> releaseSnapshot = Completer<void>();

  @override
  Future<List<ProjectDto>> getAllProjects() async {
    final projects = await super.getAllProjects();
    if (!snapshotTaken.isCompleted) {
      snapshotTaken.complete();
      await releaseSnapshot.future;
    }
    return projects;
  }
}

class _RecordingGitCliApi() extends FakeGitCliApi {
  int isGitInitializedCallCount = 0;
  int hasAtLeastOneCommitCallCount = 0;

  @override
  Future<bool> isGitInitialized({required String projectPath}) async {
    isGitInitializedCallCount++;
    return true;
  }

  @override
  Future<bool> hasAtLeastOneCommit({required String projectPath}) async {
    hasAtLeastOneCommitCallCount++;
    return true;
  }
}

class _ThrowingGitCliApi({required final Object error}) extends FakeGitCliApi {
  @override
  Future<bool> isGitInitialized({required String projectPath}) async => throw error;
}
