import "dart:async";
import "dart:io";

import "package:drift/drift.dart" show Value;
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/projects_dao.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_options_cache_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/tables/catalog_hydrations_table.dart";
import "package:sesori_bridge/src/api/database/tables/projects_table.dart";
import "package:sesori_bridge/src/api/database/tables/session_table.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/repositories/catalog_import_repository.dart";
import "package:sesori_bridge/src/repositories/models/catalog_import_control.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show normalizeProjectDirectory, resolveUserHomeDirectory, sesoriWorktreesDirectory;
import "package:sesori_plugin_interface/plugin_interface_testing.dart" show RecordingIOOverrides;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/fake_filesystem_api.dart";
import "../helpers/fake_git_cli_api.dart";
import "../helpers/fakes/fake_derived_bridge_plugin.dart";
import "../helpers/home_access_test_support.dart";
import "../helpers/log_capture.dart";
import "../helpers/plugin_runtime_test_support.dart";
import "../helpers/test_database.dart";

void main() {
  group("CatalogImportRepository", () {
    late AppDatabase database;
    late Directory directory;

    setUp(() async {
      database = createTestDatabase();
      // Catalog fixtures are metadata-only; ordinary project paths must not live below /tmp.
      directory = Directory(p.join(_userHomeDirectory(), "sesori-catalog-import-test"));
    });

    tearDown(() async {
      await database.close();
    });

    test("native import validates ancestry, preserves bridge state, and is idempotent", () async {
      final projectPath = "${directory.path}/project";
      await database.projectsDao.upsertProjectRows(
        rows: [
          ProjectDto(
            projectId: "stored-project",
            path: projectPath,
            hidden: true,
            baseBranch: "main",
            displayName: "User project name",
            createdAt: 10,
            updatedAt: 20,
            projectionUpdatedAt: 20,
          ),
        ],
      );
      await database.sessionDao.upsertSessionRows(
        rows: [
          _sessionRow(
            sessionId: "ses_existing_root",
            backendSessionId: "root",
            projectId: "stored-project",
            directory: projectPath,
            archivedAt: null,
            title: "User session title",
            catalogTitle: "Old catalog title",
            projectionUpdatedAt: 20,
            pinOrder: 4,
          ),
        ],
      );
      await database.sessionDao.insertSessionTombstone(
        backendSessionId: "deleted",
        pluginId: "native",
        deletedAt: 30,
      );

      final plugin = _NativeImportPlugin(
        projects: [
          PluginProject(
            id: "backend-project",
            directory: "$projectPath/./",
            name: "Backend project name",
            activity: const PluginProjectActivity(createdAt: 1, updatedAt: 100),
          ),
        ],
        rootsByProject: {
          projectPath: [
            _pluginSession(id: "root", directory: projectPath, title: "Fresh catalog title", archivedAt: 99),
            _pluginSession(id: "orphan", parentId: "missing", directory: projectPath),
            _pluginSession(id: "cycle-a", parentId: "cycle-b", directory: projectPath),
            _pluginSession(id: "cycle-b", parentId: "cycle-a", directory: projectPath),
          ],
        },
        childrenByParent: {
          "root": [
            _pluginSession(id: "child", directory: projectPath),
            _pluginSession(id: "deleted", parentId: "root", directory: projectPath),
          ],
          "child": [_pluginSession(id: "grandchild", parentId: "child", directory: projectPath)],
        },
      );
      final repository = _repository(database: database, plugin: plugin);
      final control = CatalogImportControl(
        rescanRequested: false,
        hydrationMarkerRequested: true,
      );

      final statuses = await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: control,
          )
          .toList();

      expect(statuses.last, isA<CatalogImportCompleted>());
      final project = await database.projectsDao.getProject(projectId: "stored-project");
      expect(project?.path, projectPath);
      expect(project?.hidden, isTrue);
      expect(project?.baseBranch, "main");
      expect(project?.displayName, "User project name");

      final root = await database.sessionDao.getSessionByBinding(
        pluginId: "native",
        backendSessionId: "root",
      );
      final child = await database.sessionDao.getSessionByBinding(
        pluginId: "native",
        backendSessionId: "child",
      );
      final grandchild = await database.sessionDao.getSessionByBinding(
        pluginId: "native",
        backendSessionId: "grandchild",
      );
      expect(root?.sessionId, "ses_existing_root");
      expect(root?.title, "User session title");
      expect(root?.catalogTitle, "Fresh catalog title");
      expect(root?.archivedAt, isNull);
      expect(root?.pinOrder, 4);
      expect(child?.sessionId, startsWith("ses_"));
      expect(child?.parentSessionId, root?.sessionId);
      expect(grandchild?.parentSessionId, child?.sessionId);
      for (final omitted in ["deleted", "orphan", "cycle-a", "cycle-b"]) {
        expect(
          await database.sessionDao.getSessionByBinding(pluginId: "native", backendSessionId: omitted),
          isNull,
        );
      }
      expect(await repository.getHydrationCompletion(pluginId: plugin.id), isNotNull);

      await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();
      expect(
        (await database.sessionDao.getSessionByBinding(pluginId: "native", backendSessionId: "child"))?.sessionId,
        child?.sessionId,
      );
    });

    test("pre-start snapshot uses the same atomic publication and tombstones", () async {
      final projectPath = p.join(_userHomeDirectory(), ".sesori-test-snapshot", "project");
      await database.sessionDao.insertSessionTombstone(
        backendSessionId: "deleted",
        pluginId: "snapshot",
        deletedAt: 30,
      );
      final runtime = _SnapshotTestRuntime(
        catalogSnapshot: PluginCatalogSnapshot(
          projects: [
            PluginProjectCatalogSnapshot(
              project: PluginProject(id: "snapshot-project", directory: projectPath),
              sessions: [
                _pluginSession(id: "root", directory: projectPath),
                _pluginSession(id: "child", parentId: "root", directory: projectPath),
                _pluginSession(id: "deleted", directory: projectPath),
              ],
              selections: const {},
            ),
            PluginProjectCatalogSnapshot(
              project: const PluginProject(id: "snapshot-temporary", directory: "/private/tmp/snapshot"),
              sessions: [_pluginSession(id: "temporary-root", directory: "/private/tmp/snapshot")],
              selections: const {},
            ),
          ],
        ),
      );
      addTearDown(runtime.dispose);
      final repository = CatalogImportRepository(
        runtime: runtime,
        projectsDao: database.projectsDao,
        sessionDao: database.sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );

      final statuses = await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: "snapshot",
            control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: true),
          )
          .toList();

      expect(statuses.last, isA<CatalogImportCompleted>());
      final root = await database.sessionDao.getSessionByBinding(pluginId: "snapshot", backendSessionId: "root");
      final child = await database.sessionDao.getSessionByBinding(pluginId: "snapshot", backendSessionId: "child");
      expect(child?.parentSessionId, root?.sessionId);
      expect(await database.sessionDao.getSessionByBinding(pluginId: "snapshot", backendSessionId: "deleted"), isNull);
      expect(await repository.getHydrationCompletion(pluginId: "snapshot"), isNotNull);
      expect((await database.projectsDao.getAllProjects()).map((project) => project.hidden), everyElement(isTrue));
      expect(await database.projectsDao.getCatalogProjects(), isEmpty);
      expect(
        await database.sessionDao.getSessionByBinding(pluginId: "snapshot", backendSessionId: "temporary-root"),
        isNotNull,
      );
    });

    test("rescan hides noisy new projects while preserving existing visibility", () async {
      final visiblePath = "${directory.path}/visible";
      final hiddenPath = "${directory.path}/hidden";
      final importedPath = p.join(_userHomeDirectory(), ".sesori-test-rescan", "project");
      await database.projectsDao.upsertProjectRows(
        rows: [
          _projectRow(id: "visible-project", path: visiblePath),
          _projectRow(id: "hidden-project", path: hiddenPath),
        ],
      );
      await database.projectsDao.hideProject(projectId: "hidden-project");
      final plugin = _NativeImportPlugin(
        projects: [
          PluginProject(id: "visible-project", directory: visiblePath),
          PluginProject(id: "hidden-project", directory: hiddenPath),
          PluginProject(id: "imported-project", directory: importedPath),
        ],
        rootsByProject: {
          importedPath: [_pluginSession(id: "imported-root", directory: importedPath)],
        },
        childrenByParent: const {},
      );

      await _repository(database: database, plugin: plugin)
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();

      expect((await database.projectsDao.getProject(projectId: "visible-project"))?.hidden, isFalse);
      expect((await database.projectsDao.getProject(projectId: "hidden-project"))?.hidden, isTrue);
      expect((await database.projectsDao.getProject(projectId: "imported-project"))?.hidden, isTrue);
      expect(
        (await database.projectsDao.getCatalogProjects()).map((project) => project.projectId),
        ["visible-project"],
      );
      expect(
        (await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "imported-root",
        ))?.projectId,
        "imported-project",
      );
    });

    test("automatic native hydration shows newly discovered projects", () async {
      final importedPath = "${directory.path}/automatic-import";
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "automatic-project", directory: importedPath)],
        rootsByProject: const {},
        childrenByParent: const {},
      );

      await _repository(database: database, plugin: plugin)
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: false,
              hydrationMarkerRequested: true,
            ),
          )
          .drain<void>();

      expect((await database.projectsDao.getProject(projectId: "automatic-project"))?.hidden, isFalse);
    });

    test("automatic native hydration hides only new projects below top-level home dot directories", () async {
      final homeDirectory = _userHomeDirectory();
      final directHiddenPath = p.join(homeDirectory, ".sesori-test-direct-project");
      final nestedHiddenPath = p.join(homeDirectory, ".sesori-test-catalog", "nested", "project");
      final nestedDotPath = p.join(homeDirectory, "sesori-test-projects", ".nested", "project");
      final existingPath = p.join(homeDirectory, ".sesori-test-existing", "project");
      await database.projectsDao.upsertProjectRows(
        rows: [_projectRow(id: "existing-project", path: existingPath)],
      );
      final plugin = _NativeImportPlugin(
        projects: [
          PluginProject(id: "direct-hidden-project", directory: directHiddenPath),
          PluginProject(id: "nested-hidden-project", directory: nestedHiddenPath),
          PluginProject(id: "nested-dot-project", directory: nestedDotPath),
          PluginProject(id: "existing-project", directory: existingPath),
        ],
        rootsByProject: const {},
        childrenByParent: const {},
      );

      await _repository(database: database, plugin: plugin)
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: false,
              hydrationMarkerRequested: true,
            ),
          )
          .drain<void>();

      expect((await database.projectsDao.getProject(projectId: "direct-hidden-project"))?.hidden, isTrue);
      expect((await database.projectsDao.getProject(projectId: "nested-hidden-project"))?.hidden, isTrue);
      expect((await database.projectsDao.getProject(projectId: "nested-dot-project"))?.hidden, isFalse);
      expect((await database.projectsDao.getProject(projectId: "existing-project"))?.hidden, isFalse);
    });

    for (final rescanRequested in [false, true]) {
      test("temporary discovery stays hidden and counted (rescan: $rescanRequested)", () async {
        final temporaryDirectory = normalizeProjectDirectory(directory: Directory.systemTemp.path);
        final visibility = {
          "/tmp": true,
          "/tmp/qa": true,
          "/private/tmp": true,
          "/private/tmp/qa": true,
          "/tmp-project": false,
          "/private/tmp-project": false,
          temporaryDirectory: true,
          p.join(temporaryDirectory, "sesori-catalog-discovery"): true,
        };
        final plugin = _NativeImportPlugin(
          projects: [
            for (final path in visibility.keys) PluginProject(id: path, directory: path),
          ],
          rootsByProject: {
            for (final path in visibility.keys) path: [_pluginSession(id: "root-$path", directory: path)],
          },
          childrenByParent: {
            "root-/tmp/qa": [_pluginSession(id: "temporary-child", directory: "/tmp/qa/child")],
          },
        );
        // These folders exist on the test host, and /tmp is a link on macOS;
        // the rule under test reads paths as reported.
        final repository = singlePluginCatalogImportRepository(
          plugin: plugin,
          projectsDao: database.projectsDao,
          sessionDao: database.sessionDao,
          catalogHydrationsDao: database.catalogHydrationsDao,
          filesystemApi: FakeFilesystemApi(),
        );
        final statuses = await repository
            .importCatalog(
              keepsStoredModel: _keepsNoStoredModel,
              pluginId: plugin.id,
              control: CatalogImportControl(
                rescanRequested: rescanRequested,
                hydrationMarkerRequested: !rescanRequested,
              ),
            )
            .toList();
        final completed = statuses.whereType<CatalogImportCompleted>().single;
        // Later imports read paths as reported too, so a merge of split
        // spellings never folds `/tmp/qa` into `/private/tmp/qa`.
        Future<CatalogImportCompleted> rescan() async =>
            (await repository
                    .importCatalog(
                      keepsStoredModel: _keepsNoStoredModel,
                      pluginId: plugin.id,
                      control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
                    )
                    .toList())
                .whereType<CatalogImportCompleted>()
                .single;

        for (final entry in visibility.entries) {
          expect((await database.projectsDao.getProject(projectId: entry.key))?.hidden, entry.value);
        }
        expect(completed.projectsImported, visibility.length);
        expect(completed.sessionsImported, visibility.length + 1);
        expect(completed.newItems, CatalogImportNewItems(projects: visibility.length, sessions: visibility.length + 1));
        expect(
          (await database.sessionDao.getSessionByBinding(
            pluginId: plugin.id,
            backendSessionId: "temporary-child",
          ))?.projectId,
          "/tmp/qa",
        );

        final repeated = await rescan();
        expect(repeated.newItems, const CatalogImportNewItems(projects: 0, sessions: 0));
        expect((await database.projectsDao.getProject(projectId: "/tmp/qa"))?.hidden, isTrue);

        await database.projectsDao.recordOpenedProject(
          projectId: "/tmp/qa",
          path: "/tmp/qa",
          displayName: null,
          createdAt: 1,
          updatedAt: 100,
        );
        await rescan();
        expect((await database.projectsDao.getProject(projectId: "/tmp/qa"))?.hidden, isFalse);
      });
    }

    test("derived scans hide noisy launch and session projects without dropping history", () async {
      final hiddenHomePath = p.join(_userHomeDirectory(), ".sesori-test-derived", "project");
      final plugin = _DerivedImportPlugin(
        launchDirectory: "/tmp/launch",
        sessions: [
          _pluginSession(id: "temporary-root", directory: "/private/tmp/session"),
          _pluginSession(id: "temporary-child", parentId: "temporary-root", directory: "/private/tmp/child"),
          _pluginSession(id: "hidden-home-root", directory: hiddenHomePath),
        ],
      );

      final completed = await _importCompletion(database: database, plugin: plugin);

      expect(completed.newItems, const CatalogImportNewItems(projects: 3, sessions: 3));
      expect((await database.projectsDao.getAllProjects()).map((project) => project.hidden), everyElement(isTrue));
      expect(await database.projectsDao.getCatalogProjects(), isEmpty);
      expect(
        (await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "temporary-child",
        ))?.projectId,
        "/private/tmp/session",
      );
    });

    test("sessions and projects found in bridge worktrees import hidden", () async {
      final worktreePath = p.join(sesoriWorktreesDirectory(), "project-1234abcd", "blue-otter");
      final derivedPlugin = _DerivedImportPlugin(
        launchDirectory: "/tmp/launch",
        sessions: [_pluginSession(id: "worktree-root", directory: worktreePath)],
      );
      final nativePlugin = _NativeImportPlugin(
        projects: [PluginProject(id: "worktree-project", directory: worktreePath)],
        rootsByProject: const {},
        childrenByParent: const {},
      );

      await _importCompletion(database: database, plugin: derivedPlugin);
      await _importCompletion(database: database, plugin: nativePlugin);

      expect(await database.projectsDao.getAllProjects(), isNotEmpty);
      expect(await database.projectsDao.getCatalogProjects(), isEmpty);
    });

    group("a folder opened through a symbolic link", () {
      late String folder;
      late String link;
      // Missing below a root that is no link, so it resolves as spelled on
      // every host, unlike `/tmp/launch` on macOS.
      const launchOutsideLinks = "/sesori-test-launch";

      setUp(() {
        // Resolved first, so the folder is spelled without links even where
        // the temporary directory itself is one (/var/folders on macOS).
        final root = Directory.systemTemp.createTempSync("sesori-symlink-").resolveSymbolicLinksSync();
        addTearDown(() => Directory(root).deleteSync(recursive: true));
        folder = p.join(root, "project");
        Directory(folder).createSync();
        link = p.join(root, "link");
        Link(link).createSync(folder);
      });

      Future<Project> openThroughLink() async {
        final projects = singlePluginProjectRepository(
          projectsDao: database.projectsDao,
          sessionDao: database.sessionDao,
          unseenCalculator: const SessionUnseenCalculator(),
          filesystemApi: const FilesystemApi(),
          gitCliApi: FakeGitCliApi(),
        );
        final target = await projects.resolveProjectOpenTarget(path: link);
        return (await projects.persistOpenedProject(target: target, observedAt: 20)).committedProject;
      }

      test("stays one project when a native import reports the resolved folder", () async {
        final opened = await openThroughLink();
        await database.sessionDao.upsertSessionRows(
          rows: [
            _sessionRow(
              sessionId: "ses_opened",
              backendSessionId: "root",
              projectId: opened.id,
              directory: opened.path,
              projectionUpdatedAt: 20,
            ),
          ],
        );
        final plugin = _NativeImportPlugin(
          projects: [PluginProject(id: "backend-project", directory: folder)],
          rootsByProject: {
            folder: [_pluginSession(id: "root", directory: folder)],
          },
          childrenByParent: const {},
        );

        await _importCompletion(database: database, plugin: plugin);

        expect((await database.projectsDao.getAllProjects()).map((project) => project.projectId), [opened.id]);
        expect(
          (await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "root"))?.projectId,
          opened.id,
        );
        expect(opened.path, folder);
      });

      test("stays one project when a derived import reports a session in the resolved folder", () async {
        final opened = await openThroughLink();
        final plugin = _DerivedImportPlugin(
          launchDirectory: launchOutsideLinks,
          sessions: [_pluginSession(id: "terminal-root", directory: folder)],
        );

        await _importCompletion(database: database, plugin: plugin);

        expect(
          (await database.projectsDao.getAllProjects()).map((project) => project.projectId),
          unorderedEquals([opened.id, launchOutsideLinks]),
        );
        expect(
          (await database.sessionDao.getSessionByBinding(
            pluginId: plugin.id,
            backendSessionId: "terminal-root",
          ))?.projectId,
          opened.id,
        );
      });

      // Some harnesses (OMP over ACP) report a working directory as spelled
      // rather than resolved: `/tmp/x/demo-app` for `/private/tmp/x/demo-app`.
      test("a derived session reported through the link joins the opened project", () async {
        final opened = await openThroughLink();
        final plugin = _DerivedImportPlugin(
          launchDirectory: launchOutsideLinks,
          sessions: [_pluginSession(id: "linked-root", directory: link)],
        );

        await _importCompletion(database: database, plugin: plugin);

        expect(
          (await database.projectsDao.getAllProjects()).map((project) => project.projectId),
          unorderedEquals([opened.id, launchOutsideLinks]),
        );
        expect((await database.projectsDao.getProject(projectId: opened.id))?.path, folder);
        final row = await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "linked-root");
        expect(row?.projectId, opened.id);
        // The session keeps the working directory its harness reported.
        expect(row?.directory, link);
      });

      test("a native project reported through the link joins the opened project", () async {
        final opened = await openThroughLink();
        final plugin = _NativeImportPlugin(
          projects: [PluginProject(id: "backend-project", directory: link)],
          rootsByProject: {
            link: [_pluginSession(id: "root", directory: link)],
          },
          childrenByParent: const {},
        );

        await _importCompletion(database: database, plugin: plugin);

        expect((await database.projectsDao.getAllProjects()).map((project) => project.projectId), [opened.id]);
        expect((await database.projectsDao.getProject(projectId: opened.id))?.path, folder);
        expect(
          (await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "root"))?.projectId,
          opened.id,
        );
      });

      test("a project stored under the link spelling still receives new sessions", () async {
        // The one-time merge, which gives such a row the folder's spelling, has
        // already run.
        await _recordMergeMarker(database: database);
        await database.projectsDao.upsertProjectRows(
          rows: [_projectRow(id: link, path: link)],
        );
        final plugin = _DerivedImportPlugin(
          launchDirectory: launchOutsideLinks,
          sessions: [_pluginSession(id: "arrived", directory: link)],
        );

        final completed = await _importCompletion(database: database, plugin: plugin);

        expect(completed.newItems, const CatalogImportNewItems(projects: 1, sessions: 1));
        expect(
          (await database.projectsDao.getAllProjects()).map((project) => project.projectId),
          unorderedEquals([link, launchOutsideLinks]),
        );
        // Resolving links alone never moves a stored row.
        expect((await database.projectsDao.getProject(projectId: link))?.path, link);
        expect(
          (await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "arrived"))?.projectId,
          link,
        );
      });

      test("with both spellings stored, new sessions join the resolved one and neither row changes", () async {
        // The one-time merge of split rows has already run.
        await _recordMergeMarker(database: database);
        final opened = await openThroughLink();
        final legacy = _projectRow(id: link, path: link);
        await database.projectsDao.upsertProjectRows(rows: [legacy]);
        final legacyBefore = await database.projectsDao.getProject(projectId: link);
        final plugin = _DerivedImportPlugin(
          launchDirectory: launchOutsideLinks,
          sessions: [_pluginSession(id: "arrived", directory: link, updatedAt: 1)],
        );

        await _importCompletion(database: database, plugin: plugin);

        expect(
          (await database.projectsDao.getAllProjects()).map((project) => project.projectId),
          unorderedEquals([opened.id, link, launchOutsideLinks]),
        );
        expect(await database.projectsDao.getProject(projectId: link), legacyBefore);
        expect(
          (await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "arrived"))?.projectId,
          opened.id,
        );
      });

      test("a reported folder that no longer exists resolves through its surviving parents", () async {
        final gone = p.join(link, "gone", "deeper");
        final plugin = _DerivedImportPlugin(
          launchDirectory: link,
          sessions: [
            _pluginSession(id: "gone-root", directory: gone),
            _pluginSession(id: "gone-child", parentId: "gone-root", directory: gone),
            _pluginSession(id: "linked-root", directory: link),
          ],
        );

        final completed = await _importCompletion(database: database, plugin: plugin);

        final resolvedGone = p.join(folder, "gone", "deeper");
        expect(completed.newItems, const CatalogImportNewItems(projects: 2, sessions: 3));
        expect(
          (await database.projectsDao.getAllProjects()).map((project) => project.path),
          unorderedEquals([resolvedGone, folder]),
        );
        for (final id in ["gone-root", "gone-child"]) {
          final row = await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: id);
          expect(row?.projectId, resolvedGone, reason: id);
          expect(row?.directory, gone, reason: id);
        }
      });

      test("a deleted folder reported through the link joins the project opened before it was deleted", () async {
        final gone = p.join(folder, "gone");
        Directory(gone).createSync();
        final projects = singlePluginProjectRepository(
          projectsDao: database.projectsDao,
          sessionDao: database.sessionDao,
          unseenCalculator: const SessionUnseenCalculator(),
          filesystemApi: const FilesystemApi(),
          gitCliApi: FakeGitCliApi(),
        );
        final opened = (await projects.persistOpenedProject(
          target: await projects.resolveProjectOpenTarget(path: gone),
          observedAt: 20,
        )).committedProject;
        Directory(gone).deleteSync();
        final plugin = _DerivedImportPlugin(
          launchDirectory: link,
          sessions: [_pluginSession(id: "old-root", directory: p.join(link, "gone"))],
        );

        await _importCompletion(database: database, plugin: plugin);

        expect(
          (await database.projectsDao.getAllProjects()).map((project) => project.projectId),
          unorderedEquals([opened.id, folder]),
        );
        expect(
          (await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "old-root"))?.projectId,
          opened.id,
        );
      });

      test("a folder whose links cannot be read still imports and logs the error with its trace", () async {
        final logs = captureLogOutput();
        final plugin = _DerivedImportPlugin(
          launchDirectory: launchOutsideLinks,
          sessions: [_pluginSession(id: "denied-root", directory: link)],
        );
        final repository = CatalogImportRepository(
          runtime: createTestPluginRuntime(plugins: [plugin]),
          projectsDao: database.projectsDao,
          sessionDao: database.sessionDao,
          catalogHydrationsDao: database.catalogHydrationsDao,
          sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
          scheduledTaskDao: ScheduledTaskDao(database: database),
          projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
            scratchRoot: "/scratch",
            scratchRootRealPath: "/scratch",
            pathContext: p.context,
          ),
          filesystemApi: _DeniedFilesystemApi(deniedPath: link),
          homeAccess: openHomeAccess(),
        );

        await repository
            .importCatalog(
              keepsStoredModel: _keepsNoStoredModel,
              pluginId: plugin.id,
              control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
            )
            .drain<void>();

        expect(
          (await database.sessionDao.getSessionByBinding(
            pluginId: plugin.id,
            backendSessionId: "denied-root",
          ))?.projectId,
          link,
        );
        expect(logs.text, contains("could not resolve links in $link"));
        expect(logs.text, contains("-- Error on next line(s)"));
        expect(logs.text, contains("Permission denied"));
        expect(logs.text, contains("_DeniedFilesystemApi.resolveDirectoryPathAsync"));
      });

      group("without Full Disk Access", () {
        late String home;
        late String thesis;
        late String alias;
        var fullDiskAccess = false;

        setUp(() {
          fullDiskAccess = false;
          home = p.dirname(folder);
          thesis = p.join(home, "Documents", "thesis");
          Directory(thesis).createSync(recursive: true);
          // A folder outside Documents that links into it.
          alias = p.join(home, "code", "thesis");
          Directory(p.dirname(alias)).createSync(recursive: true);
          Link(alias).createSync(thesis);
        });

        CatalogImportRepository importer({required BridgePluginApi plugin}) => CatalogImportRepository(
          runtime: createTestPluginRuntime(plugins: [plugin]),
          projectsDao: database.projectsDao,
          sessionDao: database.sessionDao,
          catalogHydrationsDao: database.catalogHydrationsDao,
          sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
          scheduledTaskDao: ScheduledTaskDao(database: database),
          projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
            scratchRoot: "/scratch",
            scratchRootRealPath: "/scratch",
            pathContext: p.context,
          ),
          filesystemApi: const FilesystemApi(),
          homeAccess: macHomeAccess(home: home, fullDiskAccess: () => fullDiskAccess),
        );

        /// Imports [sessions] as a fresh run of the harness would, with every
        /// file system touch recorded; returns the paths touched in Documents.
        Future<List<String>> import({
          required List<PluginSession> sessions,
          bool hydrationMarkerRequested = false,
        }) async {
          final plugin = _DerivedImportPlugin(launchDirectory: launchOutsideLinks, sessions: sessions);
          final touches = RecordingIOOverrides();
          await IOOverrides.runWithIOOverrides(
            () => importer(plugin: plugin)
                .importCatalog(
                  keepsStoredModel: _keepsNoStoredModel,
                  pluginId: plugin.id,
                  control: CatalogImportControl(
                    rescanRequested: !hydrationMarkerRequested,
                    hydrationMarkerRequested: hydrationMarkerRequested,
                  ),
                )
                .drain<void>(),
            touches,
          );
          return touches.touchedUnder(folder: p.join(home, "Documents"));
        }

        Future<String?> projectOf({required String sessionId}) async => (await database.sessionDao.getSessionByBinding(
          pluginId: "derived",
          backendSessionId: sessionId,
        ))?.projectId;

        test(
          "a session in Documents, or behind a link into it, is cataloged as reported and nothing there is touched",
          () async {
            final touched = await import(
              sessions: [
                _pluginSession(id: "in-documents", directory: thesis),
                _pluginSession(id: "through-alias", directory: alias),
                _pluginSession(id: "elsewhere", directory: link),
              ],
            );

            expect(touched, isEmpty);
            expect(await projectOf(sessionId: "in-documents"), thesis);
            expect(await projectOf(sessionId: "through-alias"), alias);
            // A link that stays outside the gated folders still resolves.
            expect(await projectOf(sessionId: "elsewhere"), folder);
          },
        );

        test("with Full Disk Access, a link into Documents resolves as any other", () async {
          fullDiskAccess = true;

          await import(
            sessions: [_pluginSession(id: "through-alias", directory: alias)],
          );

          expect(await projectOf(sessionId: "through-alias"), thesis);
        });

        test("a hydration with no sessions leaves a stored alias untouched, row and all", () async {
          await import(
            sessions: [_pluginSession(id: "through-alias", directory: alias)],
          );
          final before = await database.projectsDao.getAllProjects();

          final touched = await import(sessions: const [], hydrationMarkerRequested: true);

          expect(touched, isEmpty);
          expect(await database.projectsDao.getAllProjects(), before);
          expect(before.map((project) => project.path), contains(alias));
        });

        test("an alias stored while access was denied merges into its folder once access is granted", () async {
          // The automatic hydration runs denied and records its marker.
          await import(
            sessions: [_pluginSession(id: "old", directory: alias)],
            hydrationMarkerRequested: true,
          );
          fullDiskAccess = true;

          for (var rescan = 0; rescan < 2; rescan++) {
            await import(
              sessions: [
                _pluginSession(id: "old", directory: alias),
                _pluginSession(id: "new", directory: thesis),
              ],
            );
          }

          final projects = (await database.projectsDao.getAllProjects()).where(
            (project) => project.path == alias || project.path == thesis,
          );
          expect(projects.map((project) => project.path), [thesis]);
          expect(await projectOf(sessionId: "old"), await projectOf(sessionId: "new"));
        });
      });

      test("a folder deleted since its sessions ran imports without a warning", () async {
        final logs = captureLogOutput();
        final plugin = _DerivedImportPlugin(
          launchDirectory: launchOutsideLinks,
          sessions: [_pluginSession(id: "gone-root", directory: p.join(link, "gone"))],
        );

        await _importCompletion(database: database, plugin: plugin);

        expect(logs.text, isNot(contains("gone")));
      });

      test("each distinct reported folder is resolved once per import", () async {
        final filesystemApi = _CountingFilesystemApi();
        final plugin = _DerivedImportPlugin(
          launchDirectory: link,
          sessions: [
            for (var index = 0; index < 3; index++) _pluginSession(id: "linked-$index", directory: link),
            _pluginSession(id: "linked-child", parentId: "linked-0", directory: link),
            for (var index = 0; index < 2; index++) _pluginSession(id: "resolved-$index", directory: "$folder/"),
          ],
        );
        final repository = CatalogImportRepository(
          runtime: createTestPluginRuntime(plugins: [plugin]),
          projectsDao: database.projectsDao,
          sessionDao: database.sessionDao,
          catalogHydrationsDao: database.catalogHydrationsDao,
          sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
          scheduledTaskDao: ScheduledTaskDao(database: database),
          projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
            scratchRoot: "/scratch",
            scratchRootRealPath: "/scratch",
            pathContext: p.context,
          ),
          filesystemApi: filesystemApi,
          homeAccess: openHomeAccess(),
        );
        Future<void> import() => repository
            .importCatalog(
              keepsStoredModel: _keepsNoStoredModel,
              pluginId: plugin.id,
              control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
            )
            .drain<void>();

        await import();
        expect(filesystemApi.directoryResolutions, {link: 1, folder: 1});
        expect((await database.projectsDao.getAllProjects()).map((project) => project.path), [folder]);

        // The cache lasts one import, so a link retargeted later is followed.
        await import();
        expect(filesystemApi.directoryResolutions, {link: 2, folder: 2});
      });

      test("a scratch root spelled through a link still collects its session folders", () async {
        final scratchFolder = p.join(link, "2026-11-09-a");
        Directory(p.join(folder, "2026-11-09-a")).createSync();
        await database.projectsDao.insertProjectIfMissing(
          projectId: link,
          path: link,
          hidden: false,
          displayName: "No project",
        );
        final plugin = _DerivedImportPlugin(
          launchDirectory: launchOutsideLinks,
          sessions: [_pluginSession(id: "scratch-root", directory: scratchFolder)],
        );
        final repository = CatalogImportRepository(
          runtime: createTestPluginRuntime(plugins: [plugin]),
          projectsDao: database.projectsDao,
          sessionDao: database.sessionDao,
          catalogHydrationsDao: database.catalogHydrationsDao,
          sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
          scheduledTaskDao: ScheduledTaskDao(database: database),
          projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
            scratchRoot: link,
            scratchRootRealPath: link,
            pathContext: p.context,
          ),
          filesystemApi: const FilesystemApi(),
          homeAccess: openHomeAccess(),
        );

        await repository
            .importCatalog(
              keepsStoredModel: _keepsNoStoredModel,
              pluginId: plugin.id,
              control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
            )
            .drain<void>();

        expect(
          (await database.projectsDao.getAllProjects()).map((project) => project.projectId),
          unorderedEquals([link, launchOutsideLinks]),
        );
        expect(
          (await database.sessionDao.getSessionByBinding(
            pluginId: plugin.id,
            backendSessionId: "scratch-root",
          ))?.projectId,
          link,
        );
      });

      test("a new project in the system temporary folder imports hidden under either spelling", () async {
        // [folder] lies in the system temporary folder with its links
        // resolved (/private/var/folders on macOS), the spelling `getcwd`
        // gives a harness.
        final plugin = _DerivedImportPlugin(
          launchDirectory: launchOutsideLinks,
          sessions: [
            _pluginSession(id: "resolved-root", directory: folder),
            _pluginSession(id: "linked-root", directory: link),
          ],
        );

        await _importCompletion(database: database, plugin: plugin);

        final project = (await database.projectsDao.getProjectsByPath(path: folder)).single;
        expect(project.hidden, isTrue);
        for (final id in ["resolved-root", "linked-root"]) {
          expect(
            (await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: id))?.projectId,
            project.projectId,
            reason: id,
          );
        }
      });

      // Imports before links were resolved stored one folder as two projects,
      // one per spelling. The first import at this projection version merges
      // them, once.
      group("projects an older import split by spelling", () {
        late String root;
        late String secondLink;
        // Imports nothing, so every write a test sees is the merge's.
        final idle = _NativeImportPlugin(projects: const [], rootsByProject: const {}, childrenByParent: const {});

        setUp(() {
          root = p.dirname(folder);
          secondLink = p.join(root, "second-link");
          Link(secondLink).createSync(folder);
        });

        Future<List<String>> storedProjectIds() async =>
            (await database.projectsDao.getAllProjects()).map((project) => project.projectId).toList();

        Future<String?> projectOf(String sessionId) async =>
            (await database.sessionDao.getSession(sessionId: sessionId))?.projectId;

        test("moves the link-spelled row's sessions to the resolved row and removes it", () async {
          await database.projectsDao.upsertProjectRows(
            rows: [
              _projectRow(id: folder, path: folder).copyWith(hidden: true, createdAt: 10, updatedAt: 20),
              _projectRow(id: link, path: link).copyWith(
                displayName: "Linked name",
                baseBranch: "develop",
                createdAt: 5,
                updatedAt: 50,
              ),
            ],
          );
          await database.sessionDao.upsertSessionRows(
            rows: [
              _sessionRow(
                sessionId: "ses_resolved",
                backendSessionId: "resolved",
                projectId: folder,
                directory: folder,
                pluginId: "other",
                projectionUpdatedAt: 20,
              ),
              _sessionRow(
                sessionId: "ses_linked",
                backendSessionId: "linked",
                projectId: link,
                directory: link,
                worktreePath: p.join(root, "worktree"),
                pluginId: "other",
                projectionUpdatedAt: 20,
              ),
              _sessionRow(
                sessionId: "ses_linked_child",
                backendSessionId: "linked-child",
                projectId: link,
                directory: link,
                pluginId: "other",
                projectionUpdatedAt: 20,
              ).copyWith(parentSessionId: "ses_linked"),
            ],
          );
          final linkedBefore = await database.sessionDao.getSession(sessionId: "ses_linked");

          final completed = await _importCompletion(database: database, plugin: idle);

          expect(await storedProjectIds(), [folder]);
          final survivor = await database.projectsDao.getProject(projectId: folder);
          expect(survivor?.path, folder);
          // Visible because the removed row was; its name and base branch fill
          // the survivor's empty fields, and activity spans both rows.
          expect(survivor?.hidden, isFalse);
          expect(survivor?.displayName, "Linked name");
          expect(survivor?.baseBranch, "develop");
          expect(survivor?.createdAt, 5);
          expect(survivor?.updatedAt, 50);
          for (final id in ["ses_resolved", "ses_linked", "ses_linked_child"]) {
            expect(await projectOf(id), folder, reason: id);
          }
          // Only the project moves: the session keeps its folder, worktree and
          // parent as stored.
          expect(
            await database.sessionDao.getSession(sessionId: "ses_linked"),
            linkedBefore?.copyWith(projectId: folder),
          );
          expect((await database.sessionDao.getSession(sessionId: "ses_linked_child"))?.parentSessionId, "ses_linked");
          // Rows were written, so the app reloads its lists; nothing is new.
          expect(completed.projectsImported, 1);
          expect(completed.sessionsImported, 2);
          expect(completed.newItems, const CatalogImportNewItems(projects: 0, sessions: 0));
        });

        test("the survivor keeps its own name, base branch and visibility", () async {
          await database.projectsDao.upsertProjectRows(
            rows: [
              _projectRow(id: folder, path: folder).copyWith(displayName: "Own name", baseBranch: "main"),
              _projectRow(
                id: link,
                path: link,
              ).copyWith(displayName: "Linked name", baseBranch: "develop", hidden: true),
            ],
          );

          await _importCompletion(database: database, plugin: idle);

          expect(await storedProjectIds(), [folder]);
          final survivor = await database.projectsDao.getProject(projectId: folder);
          expect(survivor?.displayName, "Own name");
          expect(survivor?.baseBranch, "main");
          expect(survivor?.hidden, isFalse);
        });

        test("three spellings of one folder merge into the resolved row", () async {
          await database.projectsDao.upsertProjectRows(
            rows: [
              _projectRow(id: secondLink, path: secondLink),
              _projectRow(id: folder, path: folder),
              _projectRow(id: link, path: link),
            ],
          );
          await database.sessionDao.upsertSessionRows(
            rows: [
              for (final (index, projectId) in [link, secondLink].indexed)
                _sessionRow(
                  sessionId: "ses_$index",
                  backendSessionId: "backend-$index",
                  projectId: projectId,
                  directory: projectId,
                  pluginId: "other",
                  projectionUpdatedAt: 20,
                ),
            ],
          );

          await _importCompletion(database: database, plugin: idle);

          expect(await storedProjectIds(), [folder]);
          expect([await projectOf("ses_0"), await projectOf("ses_1")], [folder, folder]);
        });

        test(
          "with only link spellings stored, the lowest id keeps the sessions and takes the folder's spelling",
          () async {
            await database.projectsDao.upsertProjectRows(
              rows: [
                _projectRow(id: secondLink, path: secondLink),
                _projectRow(id: link, path: link),
              ],
            );
            await database.sessionDao.upsertSessionRows(
              rows: [
                _sessionRow(
                  sessionId: "ses_second",
                  backendSessionId: "second",
                  projectId: secondLink,
                  directory: secondLink,
                  pluginId: "other",
                  projectionUpdatedAt: 20,
                ),
              ],
            );

            await _importCompletion(database: database, plugin: idle);

            expect(await storedProjectIds(), [link]);
            expect((await database.projectsDao.getProject(projectId: link))?.path, folder);
            expect(await projectOf("ses_second"), link);
          },
        );

        test("a lone link-spelled row takes the folder's spelling, its cached session options with it", () async {
          final row = _projectRow(id: link, path: link).copyWith(displayName: "Linked name");
          await database.projectsDao.upsertProjectRows(rows: [row]);
          final cached = _cachedOptions(pluginId: "a", projectId: link, capturedAt: 10, marker: "a");
          // Captured under a spelling since replaced, so already stale: it stays so.
          final stale = _cachedOptions(
            pluginId: "b",
            projectId: link,
            capturedAt: 10,
            marker: "b",
          ).copyWith(capturedProjectPath: Value(secondLink));
          for (final options in [cached, stale]) {
            await database.into(database.sessionOptionsCacheTable).insert(options);
          }

          final completed = await _importCompletion(database: database, plugin: idle);

          expect(await database.projectsDao.getAllProjects(), [row.copyWith(path: folder)]);
          expect(
            await database.select(database.sessionOptionsCacheTable).get(),
            unorderedEquals([cached.copyWith(capturedProjectPath: Value(folder)), stale]),
          );
          expect(completed.projectsImported, 1);
          expect(completed.newItems, const CatalogImportNewItems(projects: 0, sessions: 0));
        });

        test("a later import reporting the folder joins a lone link-spelled row", () async {
          await database.projectsDao.upsertProjectRows(
            rows: [_projectRow(id: link, path: link)],
          );
          await _importCompletion(database: database, plugin: idle);
          final plugin = _NativeImportPlugin(
            projects: [PluginProject(id: "backend-project", directory: folder)],
            rootsByProject: {
              folder: [_pluginSession(id: "root", directory: folder)],
            },
            childrenByParent: const {},
          );

          await _importCompletion(database: database, plugin: plugin);

          expect(await storedProjectIds(), [link]);
          expect((await database.projectsDao.getProject(projectId: link))?.path, folder);
          expect(
            (await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "root"))?.projectId,
            link,
          );
        });

        // The import that merges publishes right after, and a later one finds
        // only the survivor: either must join it, under the spelling it was
        // given, whichever spelling the harness reports.
        for (final later in [false, true]) {
          for (final reportedThrough in ["the removed spelling", "the resolved folder"]) {
            test(
              "with only link spellings stored, a ${later ? "later " : ""}native import through $reportedThrough "
              "joins the survivor",
              () async {
                final reported = reportedThrough == "the removed spelling" ? secondLink : folder;
                await database.projectsDao.upsertProjectRows(
                  rows: [
                    _projectRow(id: secondLink, path: secondLink),
                    _projectRow(id: link, path: link),
                  ],
                );
                if (later) await _importCompletion(database: database, plugin: idle);
                final plugin = _NativeImportPlugin(
                  projects: [PluginProject(id: "backend-project", directory: reported)],
                  rootsByProject: {
                    reported: [_pluginSession(id: "root", directory: reported)],
                  },
                  childrenByParent: const {},
                );

                await _importCompletion(database: database, plugin: plugin);

                expect(await storedProjectIds(), [link]);
                expect((await database.projectsDao.getProject(projectId: link))?.path, folder);
                expect(
                  (await database.sessionDao.getSessionByBinding(
                    pluginId: plugin.id,
                    backendSessionId: "root",
                  ))?.projectId,
                  link,
                );
              },
            );
          }
        }

        test("a deleted folder stored under both spellings merges through its surviving parents", () async {
          final resolvedGone = p.join(folder, "gone");
          final linkedGone = p.join(link, "gone");
          await database.projectsDao.upsertProjectRows(
            rows: [
              _projectRow(id: resolvedGone, path: resolvedGone),
              _projectRow(id: linkedGone, path: linkedGone),
            ],
          );
          await database.sessionDao.upsertSessionRows(
            rows: [
              _sessionRow(
                sessionId: "ses_gone",
                backendSessionId: "gone",
                projectId: linkedGone,
                directory: linkedGone,
                pluginId: "other",
                projectionUpdatedAt: 20,
              ),
            ],
          );

          await _importCompletion(database: database, plugin: idle);

          expect(await storedProjectIds(), [resolvedGone]);
          expect(await projectOf("ses_gone"), resolvedGone);
        });

        test("runs once: after an import that records the marker, a split is left alone", () async {
          await database.projectsDao.upsertProjectRows(
            rows: [
              _projectRow(id: folder, path: folder),
              _projectRow(id: link, path: link),
            ],
          );
          final filesystemApi = _CountingFilesystemApi();
          final repository = singlePluginCatalogImportRepository(
            plugin: idle,
            projectsDao: database.projectsDao,
            sessionDao: database.sessionDao,
            catalogHydrationsDao: database.catalogHydrationsDao,
            filesystemApi: filesystemApi,
          );
          Future<List<CatalogImportProgress>> hydrate() => repository
              .importCatalog(
                keepsStoredModel: _keepsNoStoredModel,
                pluginId: idle.id,
                control: CatalogImportControl(rescanRequested: false, hydrationMarkerRequested: true),
              )
              .toList();

          await hydrate();
          expect(await storedProjectIds(), [folder]);
          expect(filesystemApi.directoryResolutions, isNotEmpty);

          // A split that appears later is not this merge's to fix.
          await database.projectsDao.upsertProjectRows(
            rows: [_projectRow(id: link, path: link)],
          );
          filesystemApi.directoryResolutions.clear();
          final statuses = await hydrate();

          expect(await storedProjectIds(), unorderedEquals([folder, link]));
          expect(filesystemApi.directoryResolutions, isEmpty);
          final completed = statuses.whereType<CatalogImportCompleted>().single;
          expect([completed.projectsImported, completed.sessionsImported], [0, 0]);
        });

        test("a rescan that records no marker merges, and the next import finds nothing left", () async {
          await database.projectsDao.upsertProjectRows(
            rows: [
              _projectRow(id: folder, path: folder),
              _projectRow(id: link, path: link),
            ],
          );

          await _importCompletion(database: database, plugin: idle);
          final again = await _importCompletion(database: database, plugin: idle);

          expect(await storedProjectIds(), [folder]);
          expect([again.projectsImported, again.sessionsImported], [0, 0]);
        });

        test("a failed import leaves both rows and their sessions as they were", () async {
          final rows = [_projectRow(id: folder, path: folder), _projectRow(id: link, path: link)];
          await database.projectsDao.upsertProjectRows(rows: rows);
          await database.sessionDao.upsertSessionRows(
            rows: [
              _sessionRow(
                sessionId: "ses_linked",
                backendSessionId: "linked",
                projectId: link,
                directory: link,
                pluginId: "other",
                projectionUpdatedAt: 20,
              ),
            ],
          );
          final failing = CatalogImportRepository(
            runtime: createTestPluginRuntime(plugins: [idle]),
            projectsDao: database.projectsDao,
            sessionDao: _RecordingSessionDao(database: database, failOnWriteCall: 1),
            catalogHydrationsDao: database.catalogHydrationsDao,
            sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
            scheduledTaskDao: ScheduledTaskDao(database: database),
            projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
              scratchRoot: "/scratch",
              scratchRootRealPath: "/scratch",
              pathContext: p.context,
            ),
            filesystemApi: const FilesystemApi(),
            homeAccess: openHomeAccess(),
          );

          await expectLater(
            failing
                .importCatalog(
                  keepsStoredModel: _keepsNoStoredModel,
                  pluginId: idle.id,
                  control: CatalogImportControl(rescanRequested: false, hydrationMarkerRequested: true),
                )
                .drain<void>(),
            throwsA(anything),
          );

          expect(await database.projectsDao.getAllProjects(), unorderedEquals(rows));
          expect(await projectOf("ses_linked"), link);
          expect(
            await database.catalogHydrationsDao.getCompletion(
              pluginId: idle.id,
              projectionVersion: CatalogImportRepository.projectionVersion,
            ),
            isNull,
          );

          // The next import merges them.
          await _importCompletion(database: database, plugin: idle);
          expect(await storedProjectIds(), [folder]);
          expect(await projectOf("ses_linked"), folder);
        });

        test("rows whose links no longer resolve are left alone, lone ones too", () async {
          // A link since removed, and one whose target is gone.
          final removedLink = p.join(root, "removed-link");
          final missingTarget = p.join(root, "missing-target");
          final danglingLink = p.join(root, "dangling-link");
          Link(danglingLink).createSync(missingTarget);
          final rows = [
            _projectRow(id: folder, path: folder),
            _projectRow(id: removedLink, path: removedLink),
            _projectRow(id: missingTarget, path: missingTarget),
            _projectRow(id: danglingLink, path: danglingLink),
          ];
          await database.projectsDao.upsertProjectRows(rows: rows);

          await _importCompletion(database: database, plugin: idle);

          expect(await database.projectsDao.getAllProjects(), unorderedEquals(rows));
        });

        test("cached session options carry over when the survivor has none, the most recent first", () async {
          await database.projectsDao.upsertProjectRows(
            rows: [
              _projectRow(id: folder, path: folder),
              _projectRow(id: link, path: link),
              _projectRow(id: secondLink, path: secondLink),
            ],
          );
          final cached = [
            // Plugin "a": the survivor has none, so the newest merged one moves.
            _cachedOptions(pluginId: "a", projectId: link, capturedAt: 10, marker: "a-older"),
            _cachedOptions(pluginId: "a", projectId: secondLink, capturedAt: 30, marker: "a-newest"),
            // Plugin "b": the survivor keeps its own, however old.
            _cachedOptions(pluginId: "b", projectId: folder, capturedAt: 5, marker: "b-own"),
            _cachedOptions(pluginId: "b", projectId: link, capturedAt: 50, marker: "b-merged"),
          ];
          for (final row in cached) {
            await database.into(database.sessionOptionsCacheTable).insert(row);
          }

          await _importCompletion(database: database, plugin: idle);

          final rows = await database.select(database.sessionOptionsCacheTable).get();
          expect(
            rows,
            unorderedEquals([
              cached[1].copyWith(ownerId: folder, projectId: Value(folder), capturedProjectPath: Value(folder)),
              cached[2],
            ]),
          );
        });

        for (final lone in [false, true]) {
          test("a${lone ? " lone" : ""} row whose links cannot be read is left alone", () async {
            final rows = [if (!lone) _projectRow(id: folder, path: folder), _projectRow(id: link, path: link)];
            await database.projectsDao.upsertProjectRows(rows: rows);
            final repository = singlePluginCatalogImportRepository(
              plugin: idle,
              projectsDao: database.projectsDao,
              sessionDao: database.sessionDao,
              catalogHydrationsDao: database.catalogHydrationsDao,
              filesystemApi: _DeniedFilesystemApi(deniedPath: link),
            );

            await repository
                .importCatalog(
                  keepsStoredModel: _keepsNoStoredModel,
                  pluginId: idle.id,
                  control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
                )
                .drain<void>();

            expect(await database.projectsDao.getAllProjects(), unorderedEquals(rows));
          });
        }
      });
    });

    group("scratch folders", () {
      const folderA = "/scratch/2026-10-25-a";
      const folderB = "/scratch/2026-10-25-b";

      Future<void> insertNoProjectRow() => database.projectsDao.insertProjectIfMissing(
        projectId: "/scratch",
        path: "/scratch",
        hidden: false,
        displayName: "No project",
      );

      Future<SessionDto?> binding({required BridgePluginApi plugin, required String backendSessionId}) =>
          database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: backendSessionId);

      test("a native per-folder project is not published and its sessions bind to No project", () async {
        await insertNoProjectRow();
        final plugin = _NativeImportPlugin(
          projects: const [
            PluginProject(id: "native-a", directory: folderA, name: "2026-10-25-a"),
            PluginProject(id: "native-b", directory: folderB, name: "2026-10-25-b"),
          ],
          rootsByProject: {
            folderA: [_pluginSession(id: "root-a", directory: folderA)],
            folderB: [_pluginSession(id: "root-b", directory: folderB)],
          },
          childrenByParent: {
            "root-a": [_pluginSession(id: "child-a", directory: folderA)],
          },
        );

        final completed = await _importCompletion(database: database, plugin: plugin);

        expect(completed.newItems, const CatalogImportNewItems(projects: 0, sessions: 3));
        final projects = await database.projectsDao.getAllProjects();
        expect(projects.map((project) => project.projectId), ["/scratch"]);
        expect(projects.single.path, "/scratch");
        expect(projects.single.hidden, isFalse);
        expect(projects.single.displayName, "No project");
        for (final id in ["root-a", "root-b", "child-a"]) {
          expect(
            (await binding(plugin: plugin, backendSessionId: id))?.projectId,
            "/scratch",
            reason: id,
          );
        }
        expect((await binding(plugin: plugin, backendSessionId: "root-b"))?.directory, folderB);
      });

      test("without the No project row, scratch sessions stay out and the rest imports", () async {
        final projectPath = "${directory.path}/project";
        final plugin = _NativeImportPlugin(
          projects: [
            const PluginProject(id: "native-a", directory: folderA),
            PluginProject(id: "ordinary", directory: projectPath),
          ],
          rootsByProject: {
            folderA: [_pluginSession(id: "root-a", directory: folderA)],
            projectPath: [_pluginSession(id: "ordinary-root", directory: projectPath)],
          },
          childrenByParent: {
            "root-a": [_pluginSession(id: "child-a", directory: folderA)],
          },
        );

        await _importCompletion(database: database, plugin: plugin);

        expect((await database.projectsDao.getAllProjects()).map((project) => project.projectId), ["ordinary"]);
        expect(await binding(plugin: plugin, backendSessionId: "root-a"), isNull);
        expect(await binding(plugin: plugin, backendSessionId: "child-a"), isNull);
        expect((await binding(plugin: plugin, backendSessionId: "ordinary-root"))?.projectId, "ordinary");
      });

      test("a bridge-derived session inside the root binds to No project", () async {
        await insertNoProjectRow();
        final plugin = _DerivedImportPlugin(
          launchDirectory: "${directory.path}/launch",
          sessions: [_pluginSession(id: "derived-root", directory: folderB)],
        );

        await _importCompletion(database: database, plugin: plugin);

        expect(
          (await database.projectsDao.getAllProjects()).map((project) => project.projectId),
          unorderedEquals(["/scratch", "${directory.path}/launch"]),
        );
        expect((await binding(plugin: plugin, backendSessionId: "derived-root"))?.projectId, "/scratch");
      });

      test("a bridge-derived plugin launched from a scratch folder still imports", () async {
        await insertNoProjectRow();
        final projectPath = "${directory.path}/project";
        final plugin = _DerivedImportPlugin(
          launchDirectory: folderA,
          sessions: [
            _pluginSession(id: "scratch-root", directory: folderA),
            _pluginSession(id: "ordinary-root", directory: projectPath),
          ],
        );

        await _importCompletion(database: database, plugin: plugin);

        expect(
          (await database.projectsDao.getAllProjects()).map((project) => project.projectId),
          unorderedEquals(["/scratch", projectPath]),
        );
        expect((await binding(plugin: plugin, backendSessionId: "scratch-root"))?.projectId, "/scratch");
        expect((await binding(plugin: plugin, backendSessionId: "ordinary-root"))?.projectId, projectPath);
      });

      test("a plugin that lists only known directories finds its scratch sessions", () async {
        await insertNoProjectRow();
        await database.sessionDao.upsertSessionRows(
          rows: [
            _sessionRow(
              sessionId: "ses_scratch",
              backendSessionId: "scratch-root",
              projectId: "/scratch",
              directory: folderA,
              pluginId: "derived",
              projectionUpdatedAt: 1,
            ),
          ],
        );
        final plugin = _KnownDirectoriesOnlyPlugin(
          launchDirectory: "${directory.path}/launch",
          sessions: [_pluginSession(id: "scratch-root", directory: folderA, title: "Scratch work")],
        );

        await _importCompletion(database: database, plugin: plugin);

        expect(plugin.knownDirectories, contains(folderA));
        final row = await binding(plugin: plugin, backendSessionId: "scratch-root");
        expect(row?.projectId, "/scratch");
        expect(row?.catalogTitle, "Scratch work");
      });
    });

    test("native import gives an exact project id precedence during a move", () async {
      final oldPath = "${directory.path}/old";
      final movedPath = "${directory.path}/moved";
      await database.projectsDao.upsertProjectRows(
        rows: [
          _projectRow(id: "backend-project", path: oldPath),
          _projectRow(id: "path-owner", path: movedPath),
        ],
      );
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "backend-project", directory: movedPath)],
        rootsByProject: {
          movedPath: [_pluginSession(id: "moved-root", directory: movedPath)],
        },
        childrenByParent: const {},
      );

      await _repository(database: database, plugin: plugin)
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();

      expect((await database.projectsDao.getProject(projectId: "backend-project"))?.path, movedPath);
      expect(
        (await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "moved-root",
        ))?.projectId,
        "backend-project",
      );
    });

    test("native import reuses a derived project in the same directory without duplicates", () async {
      final sharedPath = "${directory.path}/shared";
      final derived = _DerivedImportPlugin(launchDirectory: sharedPath, sessions: const []);
      await _repository(database: database, plugin: derived)
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: derived.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();
      final native = _NativeImportPlugin(
        projects: [PluginProject(id: "native-project", directory: "$sharedPath/.")],
        rootsByProject: {
          sharedPath: [_pluginSession(id: "native-root", directory: sharedPath)],
        },
        childrenByParent: const {},
      );

      await _repository(database: database, plugin: native)
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: native.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();

      final projects = await database.projectsDao.getAllProjects();
      expect(projects, hasLength(1));
      expect(projects.single.projectId, sharedPath);
      expect(
        (await database.sessionDao.getSessionByBinding(
          pluginId: native.id,
          backendSessionId: "native-root",
        ))?.projectId,
        sharedPath,
      );
    });

    test("project identity indexes are reused and updated throughout an import batch", () async {
      final firstPath = "${directory.path}/first";
      final secondPath = "${directory.path}/second";
      final calculator = _TrackingProjectCatalogIdentityCalculator(
        firstProjectId: "first",
        firstPath: firstPath,
      );
      final plugin = _NativeImportPlugin(
        projects: [
          PluginProject(id: "first", directory: firstPath),
          PluginProject(id: "second", directory: secondPath),
        ],
        rootsByProject: const {},
        childrenByParent: const {},
      );
      final repository = CatalogImportRepository(
        runtime: createTestPluginRuntime(plugins: [plugin]),
        projectsDao: database.projectsDao,
        sessionDao: database.sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: calculator,
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );

      await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();

      expect(calculator.callCount, 2);
      expect(calculator.reusedIndexes, isTrue);
      expect(calculator.sawFirstRowOnSecondLookup, isTrue);
    });

    test("publishes the backend's own activity for each imported session", () async {
      final projectPath = "${directory.path}/activity";
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "activity", directory: projectPath)],
        rootsByProject: {
          projectPath: [
            _pluginSession(id: "root-a", directory: projectPath, updatedAt: 4242),
            _pluginSession(id: "root-b", directory: projectPath, updatedAt: 5353),
          ],
        },
        childrenByParent: const {},
      );
      final repository = CatalogImportRepository(
        runtime: createTestPluginRuntime(plugins: [plugin]),
        projectsDao: database.projectsDao,
        sessionDao: database.sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );
      final published = <SessionBackendActivity>[];
      final subscription = repository.backendActivity.listen(published.addAll);
      addTearDown(subscription.cancel);

      await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();

      final bindings = await database.sessionDao.getSessionsForPlugin(pluginId: plugin.id);
      final rootA = bindings["root-a"] ?? fail("missing root-a binding");
      final rootB = bindings["root-b"] ?? fail("missing root-b binding");
      expect(
        published.map((activity) => activity.activityAt).toList()..sort(),
        const [4242, 5353],
        reason: "the backend's reported update time is what staleness compares against",
      );
      expect(
        published.map((activity) => activity.sessionId).toSet(),
        {rootA.sessionId, rootB.sessionId},
      );
    });

    test("publishes projects before ancestry-ordered session batches of at most 512", () async {
      final projectPath = "${directory.path}/batched";
      final roots = [
        for (var index = 0; index < 512; index++)
          _pluginSession(
            id: "root-$index",
            directory: projectPath,
          ),
      ];
      final parentBackendId = roots.last.id;
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "batched", directory: projectPath)],
        rootsByProject: {projectPath: roots},
        childrenByParent: {
          parentBackendId: [
            _pluginSession(
              id: "boundary-child",
              parentId: parentBackendId,
              directory: projectPath,
            ),
          ],
        },
      );
      final sessionDao = _RecordingSessionDao(
        database: database,
        failOnWriteCall: null,
      );
      final repository = CatalogImportRepository(
        runtime: createTestPluginRuntime(plugins: [plugin]),
        projectsDao: database.projectsDao,
        sessionDao: sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );

      await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();

      expect(sessionDao.writeBatchSizes, [512, 1]);
      expect(sessionDao.projectsExistedAtWrite, everyElement(isTrue));
      expect(sessionDao.backendIdsByWrite.last, ["boundary-child"]);
      final parent = await database.sessionDao.getSessionByBinding(
        pluginId: plugin.id,
        backendSessionId: parentBackendId,
      );
      final child = await database.sessionDao.getSessionByBinding(
        pluginId: plugin.id,
        backendSessionId: "boundary-child",
      );
      expect(child?.parentSessionId, parent?.sessionId);
      expect(await database.customSelect("PRAGMA foreign_key_check").get(), isEmpty);
    });

    test("derived import sends complete normalized hints and retains owning-project attribution", () async {
      final projectOne = "${directory.path}/one";
      final projectTwo = "${directory.path}/two";
      final selectedWorktree = "${directory.path}/selected-worktree";
      final otherWorktree = "${directory.path}/other-worktree";
      final launchDirectory = "${directory.path}/launch";
      await database.projectsDao.upsertProjectRows(
        rows: [
          _projectRow(id: "one", path: projectOne, updatedAt: 200),
          _projectRow(id: "two", path: projectTwo),
        ],
      );
      await database.sessionDao.upsertSessionRows(
        rows: [
          _sessionRow(
            sessionId: "ses_selected",
            backendSessionId: "selected",
            projectId: "one",
            directory: selectedWorktree,
            worktreePath: selectedWorktree,
            pluginId: "derived",
            catalogTitle: "Stored catalog title",
            projectionUpdatedAt: 20,
            updatedAt: 200,
          ),
          _sessionRow(
            sessionId: "ses_other",
            backendSessionId: "other",
            projectId: "two",
            directory: otherWorktree,
            worktreePath: otherWorktree,
            pluginId: "other-plugin",
            projectionUpdatedAt: 20,
          ),
        ],
      );
      final plugin = _DerivedImportPlugin(
        launchDirectory: launchDirectory,
        sessions: [
          _pluginSession(
            id: "selected",
            directory: "$selectedWorktree/stale-catalog-path",
            updatedAt: 100,
          ),
          _pluginSession(id: "child", parentId: "selected", directory: selectedWorktree),
          _pluginSession(id: "orphan", parentId: "missing", directory: selectedWorktree),
        ],
      );
      final repository = _repository(database: database, plugin: plugin);

      final statuses = await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .toList();

      expect(
        plugin.knownDirectories,
        containsAll([projectOne, projectTwo, selectedWorktree, launchDirectory]),
      );
      expect(plugin.knownDirectories, isNot(contains(otherWorktree)));
      expect(statuses.whereType<CatalogImportCommitting>().single.projectsSeen, 2);
      final selected = await database.sessionDao.getSession(sessionId: "ses_selected");
      final selectedProject = await database.projectsDao.getProject(projectId: "one");
      final child = await database.sessionDao.getSessionByBinding(pluginId: "derived", backendSessionId: "child");
      expect(selectedProject?.updatedAt, 200);
      expect(selected?.projectId, "one");
      expect(selected?.directory, selectedWorktree);
      expect(selected?.updatedAt, 200);
      expect(selected?.catalogTitle, "Stored catalog title");
      expect(child?.projectId, "one");
      expect(child?.parentSessionId, "ses_selected");
      expect(await database.projectsDao.getProjectsByPath(path: selectedWorktree), isEmpty);
      expect(await database.projectsDao.getProjectsByPath(path: launchDirectory), hasLength(1));
      expect(
        await database.sessionDao.getSessionByBinding(pluginId: "derived", backendSessionId: "orphan"),
        isNull,
      );
    });

    test("a projection changed after enumeration starts wins over the stale import", () async {
      final projectPath = "${directory.path}/stale";
      await database.projectsDao.upsertProjectRows(
        rows: [_projectRow(id: "stale", path: projectPath)],
      );
      await database.sessionDao.upsertSessionRows(
        rows: [
          _sessionRow(
            sessionId: "ses_stale",
            backendSessionId: "stale-root",
            projectId: "stale",
            directory: projectPath,
            catalogTitle: "before",
            projectionUpdatedAt: 20,
          ),
        ],
      );
      final newerRow = _sessionRow(
        sessionId: "ses_stale",
        backendSessionId: "stale-root",
        projectId: "stale",
        directory: "$projectPath/newer",
        title: "Concurrent bridge title",
        catalogTitle: "concurrent catalog title",
        projectionUpdatedAt: DateTime.now().millisecondsSinceEpoch + 100000,
      );
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "stale", directory: projectPath)],
        rootsByProject: {
          projectPath: [
            _pluginSession(
              id: "stale-root",
              directory: "$projectPath/import",
              title: "stale import title",
            ),
          ],
        },
        childrenByParent: const {},
        onGetSessions: (_) => database.sessionDao.upsertSessionRows(rows: [newerRow]),
      );
      final repository = _repository(database: database, plugin: plugin);

      await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();

      expect(await database.sessionDao.getSession(sessionId: "ses_stale"), newerRow);
    });

    test("project activity uses import time only when no real timestamp exists", () async {
      final observedPath = "${directory.path}/observed";
      final persistedPath = "${directory.path}/persisted";
      await database.projectsDao.upsertProjectRows(
        rows: [_projectRow(id: "persisted", path: persistedPath, updatedAt: 200)],
      );
      final repository = _repository(
        database: database,
        plugin: _NativeImportPlugin(
          projects: [
            PluginProject(
              id: "observed",
              directory: observedPath,
              activity: const PluginProjectActivity(createdAt: 50, updatedAt: 100),
            ),
            PluginProject(id: "persisted", directory: persistedPath),
          ],
          rootsByProject: const {},
          childrenByParent: const {},
        ),
      );

      await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: "native",
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .drain<void>();

      expect((await database.projectsDao.getProject(projectId: "observed"))?.updatedAt, 100);
      expect((await database.projectsDao.getProject(projectId: "persisted"))?.updatedAt, 200);
    });

    test("native import reports every published row as new on a first import", () async {
      final projectPath = "${directory.path}/first-run";
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "project", directory: projectPath)],
        rootsByProject: {
          projectPath: [
            _pluginSession(id: "root-a", directory: projectPath),
            _pluginSession(id: "root-b", directory: projectPath),
          ],
        },
        childrenByParent: const {},
      );

      final completed = await _importCompletion(database: database, plugin: plugin);

      expect(completed.projectsImported, 1);
      expect(completed.sessionsImported, 2);
      expect(completed.newItems, const CatalogImportNewItems(projects: 1, sessions: 2));
    });

    test("native re-import of an unchanged catalog writes and reports nothing", () async {
      final projectPath = "${directory.path}/unchanged";
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "project", directory: projectPath)],
        rootsByProject: {
          projectPath: [_pluginSession(id: "root", directory: projectPath)],
        },
        childrenByParent: {
          "root": [_pluginSession(id: "child", parentId: "root", directory: projectPath)],
        },
      );

      await _importCompletion(database: database, plugin: plugin);
      final projectBefore = await database.projectsDao.getProject(projectId: "project");
      final rootBefore = await database.sessionDao.getSessionByBinding(pluginId: "native", backendSessionId: "root");
      final sessionDao = _RecordingSessionDao(database: database, failOnWriteCall: null);
      final projectsDao = _RecordingProjectsDao(database: database);
      final repository = CatalogImportRepository(
        runtime: createTestPluginRuntime(plugins: [plugin]),
        projectsDao: projectsDao,
        sessionDao: sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );
      final activity = <List<SessionBackendActivity>>[];
      final activitySubscription = repository.backendActivity.listen(activity.add);
      addTearDown(activitySubscription.cancel);

      final statuses = await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
          )
          .toList();
      final second = statuses.whereType<CatalogImportCompleted>().single;

      expect(second.projectsImported, 0);
      expect(second.sessionsImported, 0);
      expect(second.newItems, const CatalogImportNewItems(projects: 0, sessions: 0));
      expect(sessionDao.writeBatchSizes.fold<int>(0, (sum, size) => sum + size), 0);
      expect(projectsDao.writtenRows, 0);
      // Skipped rows keep the stamp of the import that last wrote them.
      expect(await database.projectsDao.getProject(projectId: "project"), projectBefore);
      expect(
        await database.sessionDao.getSessionByBinding(pluginId: "native", backendSessionId: "root"),
        rootBefore,
      );
      // Skipped rows still report backend activity.
      expect(activity.single, hasLength(2));
    });

    test("a changed title writes only its own row", () async {
      final projectPath = "${directory.path}/retitled";
      PluginSession root({required String title}) => _pluginSession(id: "root", directory: projectPath, title: title);
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "project", directory: projectPath)],
        rootsByProject: {
          projectPath: [
            root(title: "Before"),
            _pluginSession(id: "other", directory: projectPath, title: "Other"),
          ],
        },
        childrenByParent: const {},
      );
      await _importCompletion(database: database, plugin: plugin);

      final retitled = _NativeImportPlugin(
        projects: [PluginProject(id: "project", directory: projectPath)],
        rootsByProject: {
          projectPath: [
            root(title: "After"),
            _pluginSession(id: "other", directory: projectPath, title: "Other"),
          ],
        },
        childrenByParent: const {},
      );
      final completed = await _importCompletion(database: database, plugin: retitled);

      expect(completed.projectsImported, 0);
      expect(completed.sessionsImported, 1);
      expect(
        (await database.sessionDao.getSessionByBinding(pluginId: "native", backendSessionId: "root"))?.catalogTitle,
        "After",
      );
    });

    test("a skipped row keeps its stamp and a later live write still applies", () async {
      final projectPath = "${directory.path}/live-after-skip";
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "project", directory: projectPath)],
        rootsByProject: {
          projectPath: [_pluginSession(id: "root", directory: projectPath, title: "Catalog")],
        },
        childrenByParent: const {},
      );
      await _importCompletion(database: database, plugin: plugin);
      final first = await database.sessionDao.getSessionByBinding(pluginId: "native", backendSessionId: "root");
      await _importCompletion(database: database, plugin: plugin);
      final skipped = await database.sessionDao.getSessionByBinding(pluginId: "native", backendSessionId: "root");
      if (skipped == null) fail("the imported root is missing");
      expect(skipped.projectionUpdatedAt, first?.projectionUpdatedAt);

      final liveAt = DateTime.now().millisecondsSinceEpoch;
      final applied = await database.sessionDao.updateObservedSessionProjection(
        sessionId: skipped.sessionId,
        directory: projectPath,
        catalogTitle: "Live",
        updateCatalogTitle: true,
        updatedAt: liveAt,
        projectionUpdatedAt: liveAt,
      );

      expect(applied, isTrue);
      final live = await database.sessionDao.getSession(sessionId: skipped.sessionId);
      expect(live?.catalogTitle, "Live");
      expect(live?.projectionUpdatedAt, liveAt);
    });

    test("the native walk sends at most one progress event per 250 ms", () async {
      final projectPath = "${directory.path}/walk";
      final roots = [
        for (var index = 0; index < 200; index++) _pluginSession(id: "root-$index", directory: projectPath),
      ];
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "walk", directory: projectPath)],
        rootsByProject: {projectPath: roots},
        childrenByParent: {
          for (final root in roots)
            root.id: [_pluginSession(id: "${root.id}-child", parentId: root.id, directory: projectPath)],
        },
        getChildSessionsDelay: const Duration(milliseconds: 2),
      );
      final stopwatch = Stopwatch()..start();
      final enumeratedAt = <Duration>[];

      await for (final status in _repository(database: database, plugin: plugin).importCatalog(
        keepsStoredModel: _keepsNoStoredModel,
        pluginId: plugin.id,
        control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
      )) {
        if (status is CatalogImportEnumerating) enumeratedAt.add(stopwatch.elapsed);
      }

      // The start, the project list and the closing count are not throttled;
      // every event between them is at least 250 ms after the one before,
      // less a little delivery jitter.
      final walk = enumeratedAt.sublist(2, enumeratedAt.length - 1);
      final walkStartedAt = enumeratedAt[1];
      expect(walk.length, lessThanOrEqualTo(stopwatch.elapsed.inMilliseconds ~/ 250 + 1));
      for (final (index, at) in walk.indexed) {
        final previous = index == 0 ? walkStartedAt : walk[index - 1];
        expect(at - previous, greaterThanOrEqualTo(const Duration(milliseconds: 240)));
      }
      expect(walk, isNotEmpty, reason: "a walk longer than 250 ms still reports progress");
    });

    group("a live catalog snapshot", () {
      late String projectPath;
      late List<PluginSession> sessions;

      setUp(() {
        projectPath = "${directory.path}/live";
        sessions = [
          for (var index = 0; index < 600; index++) ...[
            _pluginSession(id: "root-$index", directory: projectPath),
            _pluginSession(id: "child-$index", parentId: "root-$index", directory: projectPath),
            _pluginSession(id: "grandchild-$index", parentId: "child-$index", directory: projectPath),
          ],
        ];
      });

      PluginCatalogSnapshotResult snapshot({required Map<String, PluginSessionSelection> selections}) =>
          PluginCatalogSnapshotAvailable(
            snapshot: PluginCatalogSnapshot(
              projects: [
                PluginProjectCatalogSnapshot(
                  project: PluginProject(id: "live", directory: projectPath),
                  sessions: sessions,
                  selections: selections,
                ),
              ],
            ),
          );

      test("imports every session with no per-project, per-parent or per-session call", () async {
        final plugin = _NativeImportPlugin(
          projects: const [],
          rootsByProject: const {},
          childrenByParent: const {},
          onReadCatalogSnapshot: () async => snapshot(selections: const {}),
        );
        final statuses = await _repository(database: database, plugin: plugin)
            .importCatalog(
              keepsStoredModel: _keepsNoStoredModel,
              pluginId: plugin.id,
              control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
            )
            .toList();

        expect(plugin.readCatalogSnapshotCalls, 1);
        expect(plugin.getProjectsCalls, 0);
        expect(plugin.getSessionsCalls, 0);
        expect(plugin.getChildSessionsCalls, 0);
        expect(statuses.whereType<CatalogImportEnumerating>().length, lessThanOrEqualTo(3));
        final completed = statuses.last as CatalogImportCompleted;
        expect(completed.newItems, const CatalogImportNewItems(projects: 1, sessions: 1800));
        final child = await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "child-7");
        final grandchild = await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "grandchild-7",
        );
        expect(child?.sessionId, startsWith("ses_"));
        expect(grandchild?.parentSessionId, child?.sessionId);
      });

      test("takes up the model each session's backend reports, keeping the rest of the stored defaults", () async {
        sessions = [
          _pluginSession(id: "switched", directory: projectPath),
          _pluginSession(id: "unreported", directory: projectPath),
        ];
        var selections = const <String, PluginSessionSelection>{};
        final plugin = _NativeImportPlugin(
          projects: const [],
          rootsByProject: const {},
          childrenByParent: const {},
          onReadCatalogSnapshot: () async => snapshot(selections: selections),
        );
        await _importCompletion(database: database, plugin: plugin);
        const storedModel = AgentModel(providerID: "anthropic", modelID: "claude-opus-5-5", variant: "high");
        for (final backendSessionId in ["switched", "unreported"]) {
          final row = await database.sessionDao.getSessionByBinding(
            pluginId: plugin.id,
            backendSessionId: backendSessionId,
          );
          await database.sessionDao.updatePromptDefaults(
            sessionId: row?.sessionId ?? fail("expected an imported $backendSessionId row"),
            agent: "Plan",
            agentModel: storedModel,
          );
        }

        selections = const {
          "switched": PluginSessionSelection(
            agent: null,
            model: PluginAgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: "max"),
          ),
          // An agent without a model is a selection the harness has not made.
          "unreported": PluginSessionSelection(agent: "Build", model: null),
        };
        await _importCompletion(database: database, plugin: plugin);

        final switched = await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "switched",
        );
        expect(switched?.lastAgent, "Plan");
        expect(
          switched?.lastAgentModel,
          const AgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: "max"),
        );
        final unreported = await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "unreported",
        );
        expect(unreported?.lastAgent, "Plan");
        expect(unreported?.lastAgentModel, storedModel);
      });

      test("keeps the stored agent and model of the orchestrator's and agents' sessions", () async {
        sessions = [
          _pluginSession(id: "agent", directory: projectPath),
          _pluginSession(id: "plain", directory: projectPath),
          // An agent started on the harness's default model stores none yet.
          _pluginSession(id: "unset", directory: projectPath),
        ];
        var selections = const <String, PluginSessionSelection>{};
        final plugin = _NativeImportPlugin(
          projects: const [],
          rootsByProject: const {},
          childrenByParent: const {},
          onReadCatalogSnapshot: () async => snapshot(selections: selections),
        );
        await _importCompletion(database: database, plugin: plugin);
        const storedModel = AgentModel(providerID: "openai", modelID: "gpt-6.3-astra", variant: "high");
        final sessionIds = <String, String>{};
        for (final backendSessionId in ["agent", "plain"]) {
          final row = await database.sessionDao.getSessionByBinding(
            pluginId: plugin.id,
            backendSessionId: backendSessionId,
          );
          final sessionId = row?.sessionId ?? fail("expected an imported $backendSessionId row");
          sessionIds[backendSessionId] = sessionId;
          await database.sessionDao.updatePromptDefaults(sessionId: sessionId, agent: "Plan", agentModel: storedModel);
        }

        const reported = PluginSessionSelection(
          agent: "Build",
          model: PluginAgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: null),
        );
        final unsetRow = await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "unset");
        final unsetId = unsetRow?.sessionId ?? fail("expected an imported unset row");
        selections = const {"agent": reported, "plain": reported, "unset": reported};
        await _repository(database: database, plugin: plugin)
            .importCatalog(
              keepsStoredModel: ({required sessionId}) => sessionId == sessionIds["agent"] || sessionId == unsetId,
              pluginId: plugin.id,
              control: CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false),
            )
            .toList();

        final agent = await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "agent");
        expect(agent?.lastAgent, "Plan");
        expect(agent?.lastAgentModel, storedModel);
        final plain = await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "plain");
        expect(plain?.lastAgent, "Build");
        expect(
          plain?.lastAgentModel,
          const AgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: null),
        );
        final unset = await database.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "unset");
        expect(unset?.lastAgent, "Build");
        expect(
          unset?.lastAgentModel,
          const AgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: null),
        );
      });

      test("Unavailable falls back to the walk", () async {
        final plugin = _NativeImportPlugin(
          projects: [PluginProject(id: "live", directory: projectPath)],
          rootsByProject: {
            projectPath: [_pluginSession(id: "root", directory: projectPath)],
          },
          childrenByParent: {
            "root": [_pluginSession(id: "child", parentId: "root", directory: projectPath)],
          },
          onReadCatalogSnapshot: () async => const PluginCatalogSnapshotUnavailable(),
        );

        final completed = await _importCompletion(database: database, plugin: plugin);

        expect(plugin.readCatalogSnapshotCalls, 1);
        expect(plugin.getProjectsCalls, 1);
        expect(plugin.getChildSessionsCalls, 2);
        expect(completed.newItems, const CatalogImportNewItems(projects: 1, sessions: 2));
      });

      test("a failed snapshot falls back to the walk", () async {
        final plugin = _NativeImportPlugin(
          projects: [PluginProject(id: "live", directory: projectPath)],
          rootsByProject: {
            projectPath: [_pluginSession(id: "root", directory: projectPath)],
          },
          childrenByParent: const {},
          onReadCatalogSnapshot: () => Future.error(StateError("listing failed")),
        );

        final completed = await _importCompletion(database: database, plugin: plugin);

        expect(plugin.getProjectsCalls, 1);
        expect(completed.newItems, const CatalogImportNewItems(projects: 1, sessions: 1));
      });

      test("cancellation during the snapshot publishes nothing and does not walk", () async {
        final gate = Completer<PluginCatalogSnapshotResult>();
        final started = Completer<void>();
        final plugin = _NativeImportPlugin(
          projects: [PluginProject(id: "live", directory: projectPath)],
          rootsByProject: const {},
          childrenByParent: const {},
          onReadCatalogSnapshot: () {
            started.complete();
            return gate.future;
          },
        );
        final control = CatalogImportControl(rescanRequested: true, hydrationMarkerRequested: false);
        final result =
            _repository(
                  database: database,
                  plugin: plugin,
                )
                .importCatalog(
                  keepsStoredModel: _keepsNoStoredModel,
                  pluginId: plugin.id,
                  control: control,
                )
                .toList();
        await started.future;

        control.cancel();
        gate.complete(snapshot(selections: const {}));
        final statuses = await result;

        expect(statuses.whereType<CatalogImportCancelled>(), hasLength(1));
        expect(statuses.last, isA<CatalogImportCancelled>());
        expect(plugin.getProjectsCalls, 0);
        expect(await database.projectsDao.getAllProjects(), isEmpty);
      });
    });

    test("native re-import counts only the rows the catalog did not already hold", () async {
      final firstPath = "${directory.path}/kept";
      final secondPath = "${directory.path}/added";
      final before = _NativeImportPlugin(
        projects: [PluginProject(id: "kept", directory: firstPath)],
        rootsByProject: {
          firstPath: [_pluginSession(id: "kept-root", directory: firstPath)],
        },
        childrenByParent: const {},
      );
      await _importCompletion(database: database, plugin: before);

      final after = _NativeImportPlugin(
        projects: [
          PluginProject(id: "kept", directory: firstPath),
          PluginProject(id: "added", directory: secondPath),
        ],
        rootsByProject: {
          firstPath: [_pluginSession(id: "kept-root", directory: firstPath)],
          secondPath: [_pluginSession(id: "added-root", directory: secondPath)],
        },
        childrenByParent: const {},
      );
      final completed = await _importCompletion(database: database, plugin: after);

      // Only the added rows are written; the kept ones are unchanged.
      expect(completed.projectsImported, 1);
      expect(completed.sessionsImported, 1);
      expect(completed.newItems, const CatalogImportNewItems(projects: 1, sessions: 1));
    });

    test("derived import counts new rows across its own ownership branch", () async {
      final launchDirectory = "${directory.path}/derived";
      final before = _DerivedImportPlugin(
        launchDirectory: launchDirectory,
        sessions: [_pluginSession(id: "existing", directory: launchDirectory)],
      );
      final first = await _importCompletion(database: database, plugin: before);
      expect(first.newItems?.sessions, 1);

      // A second directory arrives, so the bridge derives one more project.
      // Derived ownership builds its projects from session directories rather
      // than from a plugin-supplied list, which is why it needs its own case.
      final addedDirectory = "${directory.path}/derived-added";
      final after = _DerivedImportPlugin(
        launchDirectory: launchDirectory,
        sessions: [
          _pluginSession(id: "existing", directory: launchDirectory),
          _pluginSession(id: "arrived", directory: addedDirectory),
        ],
      );
      final second = await _importCompletion(database: database, plugin: after);

      expect(second.sessionsImported, 1);
      expect(second.newItems, const CatalogImportNewItems(projects: 1, sessions: 1));
      final addedProject = (await database.projectsDao.getProjectsByPath(path: addedDirectory)).single;
      expect(addedProject.hidden, isFalse);
    });

    test("root-only import filters tombstones", () async {
      final projectPath = "${directory.path}/root-only";
      await database.sessionDao.insertSessionTombstone(
        backendSessionId: "deleted-root",
        pluginId: "derived",
        deletedAt: 30,
      );
      final plugin = _DerivedImportPlugin(
        launchDirectory: projectPath,
        sessions: [
          _pluginSession(id: "live-root", directory: projectPath),
          _pluginSession(id: "deleted-root", directory: projectPath),
        ],
      );

      final statuses = await _repository(database: database, plugin: plugin)
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .toList();

      expect(statuses.whereType<CatalogImportCompleted>().single.sessionsImported, 1);
      expect(
        await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "live-root",
        ),
        isNotNull,
      );
      expect(
        await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "deleted-root",
        ),
        isNull,
      );
    });

    test("cancellation after a backend call publishes no rows", () async {
      final gate = Completer<void>();
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "project", directory: "${directory.path}/project")],
        rootsByProject: const {},
        childrenByParent: const {},
        getProjectsGate: gate,
      );
      final repository = _repository(database: database, plugin: plugin);
      final control = CatalogImportControl(
        rescanRequested: true,
        hydrationMarkerRequested: false,
      );
      final result = repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: control,
          )
          .toList();
      await plugin.getProjectsStarted.future;

      control.cancel();
      gate.complete();
      final statuses = await result;

      expect(statuses.last, isA<CatalogImportCancelled>());
      expect(await database.projectsDao.getAllProjects(), isEmpty);
    });

    test("cancellation before enumeration emits exactly one terminal cancelled event", () async {
      final runtime = _PreEnumerationCancellationRuntime();
      final repository = CatalogImportRepository(
        runtime: runtime,
        projectsDao: database.projectsDao,
        sessionDao: database.sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );
      final control = CatalogImportControl(
        rescanRequested: true,
        hydrationMarkerRequested: true,
      );
      final statuses = <CatalogImportProgress>[];
      final completed = Completer<void>();
      final subscription = repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: "snapshot",
            control: control,
          )
          .listen(
            statuses.add,
            onDone: completed.complete,
          );
      addTearDown(subscription.cancel);
      await runtime.descriptorReadStarted.future;

      expect(
        statuses,
        [isA<CatalogImportEnumerating>()],
        reason: "progress must be visible before runtime acquisition finishes",
      );
      control.cancel();
      await completed.future;

      expect(statuses, [isA<CatalogImportEnumerating>(), isA<CatalogImportCancelled>()]);
      expect(await database.projectsDao.getAllProjects(), isEmpty);
      expect(await repository.getHydrationCompletion(pluginId: "snapshot"), isNull);
    });

    test("runtime cancellation before enumeration emits exactly one terminal cancelled event", () async {
      final runtime = _RuntimeCancelledBeforeEnumeration();
      final repository = CatalogImportRepository(
        runtime: runtime,
        projectsDao: database.projectsDao,
        sessionDao: database.sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );

      final statuses = await repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: "snapshot",
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: true,
            ),
          )
          .toList();

      expect(statuses, [isA<CatalogImportEnumerating>(), isA<CatalogImportCancelled>()]);
      expect(await database.projectsDao.getAllProjects(), isEmpty);
      expect(await repository.getHydrationCompletion(pluginId: "snapshot"), isNull);
    });

    test("consumer cancellation at committing releases the import stream without publication", () async {
      final projectPath = "${directory.path}/cancel-committing";
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "cancel-committing", directory: projectPath)],
        rootsByProject: const {},
        childrenByParent: const {},
      );
      final repository = _repository(database: database, plugin: plugin);
      late StreamSubscription<CatalogImportProgress> subscription;
      late Future<void> cancellation;
      final cancellationStarted = Completer<void>();
      subscription = repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .listen((status) {
            if (status is! CatalogImportCommitting) return;
            cancellation = subscription.cancel();
            cancellationStarted.complete();
          });

      await cancellationStarted.future;
      await cancellation.timeout(const Duration(seconds: 1));

      expect(await database.projectsDao.getAllProjects(), isEmpty);
    });

    test("generation replacement at committing prevents stale publication", () async {
      final projectPath = "${directory.path}/stale-generation";
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "stale-generation", directory: projectPath)],
        rootsByProject: const {},
        childrenByParent: const {},
      );
      final runtime = createTestPluginRuntime(plugins: [plugin]);
      final repository = CatalogImportRepository(
        runtime: runtime,
        projectsDao: database.projectsDao,
        sessionDao: database.sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );
      final finished = Completer<void>();
      Object? streamError;
      repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: true,
              hydrationMarkerRequested: false,
            ),
          )
          .listen(
            (status) {
              if (status is CatalogImportCommitting) runtime.generationCurrent = false;
            },
            onError: (Object error) {
              streamError = error;
              if (!finished.isCompleted) finished.complete();
            },
            onDone: () {
              if (!finished.isCompleted) finished.complete();
            },
          );

      await finished.future;

      expect(streamError, isA<PluginOperationException>());
      expect(await database.projectsDao.getAllProjects(), isEmpty);
      await runtime.dispose();
    });

    test("generation replacement inside the transaction rolls back catalog publication", () async {
      final projectPath = "${directory.path}/stale-transaction-generation";
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "stale-transaction-generation", directory: projectPath)],
        rootsByProject: {
          projectPath: [_pluginSession(id: "stale-root", directory: projectPath)],
        },
        childrenByParent: const {},
      );
      final runtime = createTestPluginRuntime(plugins: [plugin]);
      final projectsDao = _BlockingProjectsDao(database: database);
      final repository = CatalogImportRepository(
        runtime: runtime,
        projectsDao: projectsDao,
        sessionDao: database.sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );
      final publication = repository
          .importCatalog(
            keepsStoredModel: _keepsNoStoredModel,
            pluginId: plugin.id,
            control: CatalogImportControl(
              rescanRequested: false,
              hydrationMarkerRequested: true,
            ),
          )
          .drain<void>();
      await projectsDao.readStarted.future;

      runtime.generationCurrent = false;
      projectsDao.release();

      await expectLater(publication, throwsA(isA<PluginOperationException>()));
      expect(await database.projectsDao.getAllProjects(), isEmpty);
      expect(await database.sessionDao.getSessionsForPlugin(pluginId: plugin.id), isEmpty);
      expect(await repository.getHydrationCompletion(pluginId: plugin.id), isNull);
      await runtime.dispose();
    });

    test("a later session batch failure rolls the entire publication back", () async {
      final projectPath = "${directory.path}/rollback";
      final plugin = _NativeImportPlugin(
        projects: [PluginProject(id: "rollback", directory: projectPath)],
        rootsByProject: {
          projectPath: [
            for (var index = 0; index < 513; index++)
              _pluginSession(
                id: "root-$index",
                directory: projectPath,
              ),
          ],
        },
        childrenByParent: const {},
      );
      final sessionDao = _RecordingSessionDao(
        database: database,
        failOnWriteCall: 2,
      );
      final repository = CatalogImportRepository(
        runtime: createTestPluginRuntime(plugins: [plugin]),
        projectsDao: database.projectsDao,
        sessionDao: sessionDao,
        catalogHydrationsDao: database.catalogHydrationsDao,
        sessionOptionsCacheDao: SessionOptionsCacheDao(database: database),
        scheduledTaskDao: ScheduledTaskDao(database: database),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        filesystemApi: const FilesystemApi(),
        homeAccess: openHomeAccess(),
      );

      await expectLater(
        repository
            .importCatalog(
              keepsStoredModel: _keepsNoStoredModel,
              pluginId: plugin.id,
              control: CatalogImportControl(
                rescanRequested: false,
                hydrationMarkerRequested: true,
              ),
            )
            .drain<void>(),
        throwsA(anything),
      );

      expect(sessionDao.writeBatchSizes, [512, 1]);
      expect(await database.projectsDao.getProject(projectId: "rollback"), isNull);
      expect(await database.sessionDao.getSessionsForPlugin(pluginId: plugin.id), isEmpty);
      expect(await repository.getHydrationCompletion(pluginId: plugin.id), isNull);
    });
  });
}

/// The real filesystem, counting how often each directory's links are resolved.
class _CountingFilesystemApi() extends FilesystemApi {
  final Map<String, int> directoryResolutions = {};

  @override
  Future<String> resolveDirectoryPathAsync({required String path}) {
    directoryResolutions.update(path, (count) => count + 1, ifAbsent: () => 1);
    return super.resolveDirectoryPathAsync(path: path);
  }
}

/// The real filesystem, except that reading [deniedPath]'s links is refused.
class _DeniedFilesystemApi({required final String deniedPath}) extends FilesystemApi {
  @override
  Future<String> resolveDirectoryPathAsync({required String path}) async {
    if (path == deniedPath) {
      throw FileSystemException("Cannot resolve symbolic links", path, const OSError("Permission denied", 13));
    }
    return await super.resolveDirectoryPathAsync(path: path);
  }
}

class _RuntimeCancelledBeforeEnumeration() extends TestPluginRuntime {
  this : super(plugins: const {}, eligiblePluginIds: const {"snapshot"});

  @override
  Set<String> get startAllowedPluginIds => const {"snapshot"};

  @override
  Stream<T> useCatalogImportStream<T>({
    required String pluginId,
    required Enum operation,
    required PluginCatalogCancellationSignal cancellation,
    required Stream<T> Function(PluginCatalogImportSource source) body,
  }) async* {}
}

class _PreEnumerationCancellationRuntime() extends TestPluginRuntime {
  this : super(plugins: const {}, eligiblePluginIds: const {"snapshot"});

  final Completer<void> descriptorReadStarted = Completer<void>();

  @override
  Set<String> get startAllowedPluginIds => const {"snapshot"};

  @override
  Stream<T> useCatalogImportStream<T>({
    required String pluginId,
    required Enum operation,
    required PluginCatalogCancellationSignal cancellation,
    required Stream<T> Function(PluginCatalogImportSource source) body,
  }) async* {
    descriptorReadStarted.complete();
    while (!cancellation.isCancelled) {
      await Future<void>.delayed(Duration.zero);
    }
  }
}

class _SnapshotTestRuntime({required final PluginCatalogSnapshot catalogSnapshot}) extends TestPluginRuntime {
  this : super(plugins: const {}, eligiblePluginIds: const {"snapshot"});

  @override
  Set<String> get startAllowedPluginIds => const {"snapshot"};

  @override
  Stream<T> useCatalogImportStream<T>({
    required String pluginId,
    required Enum operation,
    required PluginCatalogCancellationSignal cancellation,
    required Stream<T> Function(PluginCatalogImportSource source) body,
  }) {
    return body(
      PluginCatalogImportSnapshotSource(
        authority: const _SnapshotAuthority(),
        cancellation: cancellation,
        snapshot: catalogSnapshot,
      ),
    );
  }

  @override
  void requireCatalogImportAuthority({
    required PluginCatalogImportAuthority authority,
    required Enum operation,
  }) {}

  @override
  Future<R> commitCatalogImport<R>({
    required PluginCatalogImportAuthority authority,
    required Enum operation,
    required Future<R> Function() commit,
  }) => commit();
}

class const _SnapshotAuthority() implements PluginCatalogImportAuthority;

class _BlockingProjectsDao({required AppDatabase database}) extends ProjectsDao {
  this : super(database);

  final Completer<void> readStarted = Completer<void>();
  final Completer<void> _readGate = Completer<void>();

  void release() => _readGate.complete();

  @override
  Future<List<ProjectDto>> getAllProjects() async {
    readStarted.complete();
    await _readGate.future;
    return await super.getAllProjects();
  }
}

class _RecordingProjectsDao({required AppDatabase database}) extends ProjectsDao {
  this : super(database);

  int writtenRows = 0;

  @override
  Future<void> upsertProjectRows({required List<ProjectDto> rows}) async {
    writtenRows += rows.length;
    await super.upsertProjectRows(rows: rows);
  }
}

class _RecordingSessionDao({
  required AppDatabase database,
  required final int? failOnWriteCall,
}) extends SessionDao {
  this : super(database);

  final List<int> writeBatchSizes = [];
  final List<List<String>> backendIdsByWrite = [];
  final List<bool> projectsExistedAtWrite = [];

  @override
  Future<void> upsertSessionRows({required List<SessionDto> rows}) async {
    writeBatchSizes.add(rows.length);
    backendIdsByWrite.add([
      for (final row in rows) row.backendSessionId,
    ]);
    final projectIds = {
      for (final row in rows) row.projectId,
    };
    final projects = await Future.wait([
      for (final projectId in projectIds) attachedDatabase.projectsDao.getProject(projectId: projectId),
    ]);
    projectsExistedAtWrite.add(projects.every((project) => project != null));
    if (writeBatchSizes.length == failOnWriteCall) {
      throw StateError("injected session batch failure");
    }
    await super.upsertSessionRows(rows: rows);
  }
}

class _TrackingProjectCatalogIdentityCalculator({required final String firstProjectId, required final String firstPath})
    extends ProjectCatalogIdentityCalculator {
  this : super(scratchRoot: "/scratch", scratchRootRealPath: "/scratch", pathContext: p.context);

  Map<String, ProjectDto>? _firstProjectsById;
  Map<String, ProjectDto>? _firstProjectsByNormalizedPath;
  int callCount = 0;
  bool reusedIndexes = false;
  bool sawFirstRowOnSecondLookup = false;

  @override
  ProjectDto? calculate({
    required Map<String, ProjectDto> projectsById,
    required Map<String, ProjectDto> projectsByNormalizedPath,
    required String preferredProjectId,
    required String observedPath,
  }) {
    if (callCount == 0) {
      _firstProjectsById = projectsById;
      _firstProjectsByNormalizedPath = projectsByNormalizedPath;
    } else if (callCount == 1) {
      reusedIndexes =
          identical(_firstProjectsById, projectsById) &&
          identical(_firstProjectsByNormalizedPath, projectsByNormalizedPath);
      sawFirstRowOnSecondLookup =
          projectsById[firstProjectId]?.projectId == firstProjectId &&
          projectsByNormalizedPath[normalizeProjectDirectory(directory: firstPath)]?.projectId == firstProjectId;
    }
    callCount++;
    return super.calculate(
      projectsById: projectsById,
      projectsByNormalizedPath: projectsByNormalizedPath,
      preferredProjectId: preferredProjectId,
      observedPath: observedPath,
    );
  }
}

/// Runs one catalog rescan and returns its completion status.
Future<CatalogImportCompleted> _importCompletion({
  required AppDatabase database,
  required BridgePluginApi plugin,
}) async {
  final statuses = await _repository(database: database, plugin: plugin)
      .importCatalog(
        keepsStoredModel: _keepsNoStoredModel,
        pluginId: plugin.id,
        control: CatalogImportControl(
          rescanRequested: true,
          hydrationMarkerRequested: false,
        ),
      )
      .toList();
  return statuses.whereType<CatalogImportCompleted>().single;
}

/// Records an earlier hydration at the current projection version, after
/// which imports no longer merge projects split by a link's spelling.
Future<void> _recordMergeMarker({required AppDatabase database}) {
  return database.catalogHydrationsDao.recordCompletion(
    completion: const CatalogHydrationDto(
      pluginId: "earlier",
      projectionVersion: CatalogImportRepository.projectionVersion,
      completedAt: 1,
    ),
  );
}

/// A project-scoped session options snapshot whose payloads carry [marker].
SessionOptionsCacheTableData _cachedOptions({
  required String pluginId,
  required String projectId,
  required int capturedAt,
  required String marker,
}) {
  return SessionOptionsCacheTableData(
    pluginId: pluginId,
    scope: PluginSessionOptionsScope.project,
    ownerId: projectId,
    projectId: projectId,
    capturedProjectPath: projectId,
    revision: 2,
    capturedAt: capturedAt,
    agentsJson: '{"marker":"$marker"}',
    providersJson: '{"marker":"$marker"}',
    commandsJson: '{"marker":"$marker"}',
  );
}

String _userHomeDirectory() =>
    resolveUserHomeDirectory(environment: Platform.environment) ??
    (throw StateError("Unable to resolve user home directory for catalog import test"));

CatalogImportRepository _repository({required AppDatabase database, required BridgePluginApi plugin}) {
  return singlePluginCatalogImportRepository(
    plugin: plugin,
    projectsDao: database.projectsDao,
    sessionDao: database.sessionDao,
    catalogHydrationsDao: database.catalogHydrationsDao,
    filesystemApi: const FilesystemApi(),
  );
}

ProjectDto _projectRow({required String id, required String path, int updatedAt = 20}) {
  return ProjectDto(
    projectId: id,
    path: path,
    hidden: false,
    baseBranch: null,
    displayName: null,
    createdAt: 10,
    updatedAt: updatedAt,
    projectionUpdatedAt: 20,
  );
}

SessionDto _sessionRow({
  required String sessionId,
  required String backendSessionId,
  required String projectId,
  required String directory,
  String? worktreePath,
  String pluginId = "native",
  int? archivedAt,
  String? title,
  String? catalogTitle,
  required int projectionUpdatedAt,
  int updatedAt = 20,
  int? pinOrder,
}) {
  return SessionDto(
    accountId: null,
    fastMode: false,
    sessionId: sessionId,
    backendSessionId: backendSessionId,
    projectId: projectId,
    parentSessionId: null,
    directory: directory,
    worktreePath: worktreePath,
    branchName: worktreePath == null ? null : "feature",
    isDedicated: worktreePath != null,
    archivedAt: archivedAt,
    baseBranch: "main",
    baseCommit: "abc123",
    lastAgent: "agent",
    lastAgentModel: null,
    createdAt: 10,
    updatedAt: updatedAt,
    projectionUpdatedAt: projectionUpdatedAt,
    lastActivityAt: 18,
    lastSeenAt: 17,
    lastUserMessageAt: 16,
    pluginId: pluginId,
    title: title,
    catalogTitle: catalogTitle,
    approvalOverride: null,
    pinOrder: pinOrder,
    forkedFromSessionId: null,
    forkedFromTitle: null,
    scheduledTaskId: null,
  );
}

PluginSession _pluginSession({
  required String id,
  required String directory,
  String? parentId,
  String? title,
  int? archivedAt,
  int updatedAt = 100,
}) {
  return PluginSession(
    id: id,
    projectID: directory,
    directory: directory,
    parentID: parentId,
    title: title,
    time: PluginSessionTime(created: 1, updated: updatedAt, archived: archivedAt),
  );
}

class _NativeImportPlugin({
  required final List<PluginProject> projects,
  required final Map<String, List<PluginSession>> rootsByProject,
  required final Map<String, List<PluginSession>> childrenByParent,
  final Completer<void>? getProjectsGate,
  final Future<void> Function(String projectId)? onGetSessions,
  final Duration? getChildSessionsDelay,
  final Future<PluginCatalogSnapshotResult> Function()? onReadCatalogSnapshot,
}) implements NativeProjectsPluginApi {
  final Completer<void> getProjectsStarted = Completer<void>();
  int readCatalogSnapshotCalls = 0;
  int getProjectsCalls = 0;
  int getSessionsCalls = 0;
  int getChildSessionsCalls = 0;

  @override
  String get id => "native";

  @override
  Future<PluginCatalogSnapshotResult> readCatalogSnapshot({
    required PluginCatalogCancellationSignal cancellation,
  }) async {
    readCatalogSnapshotCalls++;
    return await onReadCatalogSnapshot?.call() ?? const PluginCatalogSnapshotUnavailable();
  }

  @override
  Future<List<PluginProject>> getProjects() async {
    getProjectsCalls++;
    if (!getProjectsStarted.isCompleted) getProjectsStarted.complete();
    await getProjectsGate?.future;
    return projects;
  }

  @override
  Future<List<PluginSession>> getSessions({required String projectId}) async {
    getSessionsCalls++;
    await onGetSessions?.call(projectId);
    return rootsByProject[projectId] ?? const [];
  }

  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) async {
    getChildSessionsCalls++;
    if (getChildSessionsDelay case final delay?) await Future<void>.delayed(delay);
    return childrenByParent[sessionId] ?? const [];
  }

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => throw UnimplementedError();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DerivedImportPlugin({
  required super.launchDirectory,
  required final List<PluginSession> sessions,
}) extends FakeDerivedBridgePlugin {
  this : super(id: "derived", allSessions: sessions);

  Set<String>? get knownDirectories => receivedKnownDirectories;
}

/// Lists only sessions in a directory it was told about, as Pi's project-local
/// storage and ACP agents without an unfiltered `session/list` do.
class _KnownDirectoriesOnlyPlugin({required super.launchDirectory, required super.sessions})
    extends _DerivedImportPlugin {
  @override
  Future<List<PluginSession>> listAllSessions({required Set<String> knownDirectories}) async {
    final sessions = await super.listAllSessions(knownDirectories: knownDirectories);
    return [
      for (final session in sessions)
        if (knownDirectories.contains(session.directory)) session,
    ];
  }
}

bool _keepsNoStoredModel({required String sessionId}) => false;
