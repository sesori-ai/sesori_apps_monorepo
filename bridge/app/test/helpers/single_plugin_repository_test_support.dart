import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/accepted_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/daos/catalog_hydrations_dao.dart";
import "package:sesori_bridge/src/api/database/daos/projects_dao.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_options_cache_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/api/git_cli_api.dart";
import "package:sesori_bridge/src/repositories/agent_repository.dart";
import "package:sesori_bridge/src/repositories/catalog_import_repository.dart";
import "package:sesori_bridge/src/repositories/pending_interaction_support.dart";
import "package:sesori_bridge/src/repositories/permission_repository.dart";
import "package:sesori_bridge/src/repositories/project_activity_repository.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/project_repository.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/provider_repository.dart";
import "package:sesori_bridge/src/repositories/question_repository.dart";
import "package:sesori_bridge/src/repositories/scratch_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/worktree_repository.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge/src/services/prompt_part_delivery_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "home_access_test_support.dart";
import "plugin_runtime_test_support.dart";

AgentRepository singlePluginAgentRepository({
  required BridgePluginApi plugin,
  required ProjectsDao projectsDao,
}) {
  return AgentRepository(
    runtime: createTestPluginRuntime(plugins: [plugin]),
    projectsDao: projectsDao,
  );
}

PermissionRepository singlePluginPermissionRepository({
  required BridgePluginApi plugin,
  required SessionDao sessionDao,
}) {
  return PermissionRepository(
    runtime: createTestPluginRuntime(plugins: [plugin]),
    pendingSupport: PendingInteractionSupport(sessionDao: sessionDao),
  );
}

ProjectRepository singlePluginProjectRepository({
  required ProjectsDao projectsDao,
  required SessionDao sessionDao,
  required SessionUnseenCalculator unseenCalculator,
  required FilesystemApi filesystemApi,
  required GitCliApi gitCliApi,
}) {
  return ProjectRepository(
    projectsDao: projectsDao,
    sessionDao: sessionDao,
    unseenCalculator: unseenCalculator,
    filesystemApi: filesystemApi,
    gitCliApi: gitCliApi,
    projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
      scratchRoot: "/scratch",
      scratchRootRealPath: "/scratch",
      pathContext: p.context,
    ),
  );
}

ProjectActivityRepository singlePluginProjectActivityRepository({
  required BridgePluginApi plugin,
  required ProjectsDao projectsDao,
  required SessionDao sessionDao,
}) {
  return ProjectActivityRepository(
    runtime: createTestPluginRuntime(plugins: [plugin]),
    projectsDao: projectsDao,
    sessionDao: sessionDao,
    projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
      scratchRoot: "/scratch",
      scratchRootRealPath: "/scratch",
      pathContext: p.context,
    ),
    aggregateSourceDeadline: const Duration(seconds: 5),
  );
}

ProviderRepository singlePluginProviderRepository({
  required BridgePluginApi plugin,
  required ProjectsDao projectsDao,
}) {
  return ProviderRepository(
    runtime: createTestPluginRuntime(plugins: [plugin]),
    projectsDao: projectsDao,
  );
}

QuestionRepository singlePluginQuestionRepository({
  required BridgePluginApi plugin,
  required SessionDao sessionDao,
}) {
  return QuestionRepository(
    runtime: createTestPluginRuntime(plugins: [plugin]),
    pendingSupport: PendingInteractionSupport(sessionDao: sessionDao),
  );
}

SessionRepository singlePluginSessionRepository({
  required BridgePluginApi plugin,
  required SessionDao sessionDao,
  required ProjectsDao projectsDao,
  required SessionUnseenCalculator unseenCalculator,
  AcceptedPromptsDao? acceptedPromptsDao,
  Set<String>? eligiblePluginIds,
  PluginRuntime? runtime,
}) {
  return SessionRepository(
    runtime:
        runtime ??
        createTestPluginRuntime(
          plugins: [plugin],
          eligiblePluginIds: eligiblePluginIds,
        ),
    sessionDao: sessionDao,
    projectsDao: projectsDao,
    acceptedPromptsDao: acceptedPromptsDao ?? _NoAcceptedPromptsDao(),
    unseenCalculator: unseenCalculator,
    projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
      scratchRoot: "/scratch",
      scratchRootRealPath: "/scratch",
      pathContext: p.context,
    ),
    aggregateSourceDeadline: const Duration(seconds: 5),
  );
}

WorktreeRepository singlePluginWorktreeRepository({
  required ProjectsDao projectsDao,
  required GitCliApi gitApi,
  required BridgePluginApi plugin,
  required String worktreesDirectory,
}) {
  return WorktreeRepository(
    worktreesDirectory: worktreesDirectory,
    projectsDao: projectsDao,
    filesystemApi: const FilesystemApi(),
    gitApi: gitApi,
    runtime: createTestPluginRuntime(plugins: [plugin]),
  );
}

CatalogImportRepository singlePluginCatalogImportRepository({
  required BridgePluginApi plugin,
  required ProjectsDao projectsDao,
  required SessionDao sessionDao,
  required CatalogHydrationsDao catalogHydrationsDao,
  required FilesystemApi filesystemApi,
}) {
  return CatalogImportRepository(
    runtime: createTestPluginRuntime(plugins: [plugin]),
    projectsDao: projectsDao,
    sessionDao: sessionDao,
    catalogHydrationsDao: catalogHydrationsDao,
    sessionOptionsCacheDao: SessionOptionsCacheDao(database: catalogHydrationsDao.attachedDatabase),
    scheduledTaskDao: ScheduledTaskDao(database: catalogHydrationsDao.attachedDatabase),
    projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
      scratchRoot: "/scratch",
      scratchRootRealPath: "/scratch",
      pathContext: p.context,
    ),
    filesystemApi: filesystemApi,
    homeAccess: openHomeAccess(),
  );
}

/// A real [ScratchRepository] over [db] whose scratch root is [scratchRoot],
/// which tests that never create a scratch session can leave as a path that
/// does not exist.
ScratchRepository testScratchRepository({required AppDatabase db, required String scratchRoot}) {
  return ScratchRepository(
    filesystemApi: const FilesystemApi(),
    projectsDao: db.projectsDao,
    sessionDao: db.sessionDao,
    projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
      scratchRoot: scratchRoot,
      scratchRootRealPath: scratchRoot,
      pathContext: p.context,
    ),
  );
}

/// A real [PromptPartDeliveryService] that saves under [uploadsRoot], which
/// tests that never send a file part can leave as a path that does not exist.
PromptPartDeliveryService testPromptPartDeliveryService({required String uploadsRoot}) {
  return PromptPartDeliveryService(
    uploads: PromptUploadRepository(filesystemApi: const FilesystemApi(), uploadsRoot: uploadsRoot),
    clock: const Clock(),
  );
}

class _NoAcceptedPromptsDao() implements AcceptedPromptsDao {
  @override
  Future<List<String>> getPromptIds({required String sessionId}) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
