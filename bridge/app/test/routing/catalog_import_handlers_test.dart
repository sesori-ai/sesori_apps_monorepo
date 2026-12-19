import "dart:async";
import "dart:convert";

import "package:sesori_bridge/src/api/database/tables/catalog_hydrations_table.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/gated_folders.dart";
import "package:sesori_bridge/src/repositories/catalog_import_repository.dart";
import "package:sesori_bridge/src/repositories/home_folder_access_repository.dart";
import "package:sesori_bridge/src/repositories/models/catalog_import_control.dart";
import "package:sesori_bridge/src/routing/cancel_catalog_import_handler.dart";
import "package:sesori_bridge/src/routing/get_catalog_import_statuses_handler.dart";
import "package:sesori_bridge/src/routing/start_catalog_import_handler.dart";
import "package:sesori_bridge/src/services/catalog_import_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../bridge/routing/routing_test_helpers.dart";
import "../helpers/sesori_roster_test_support.dart";

void main() {
  CatalogImportService createService(CatalogImportRepository repository) {
    return CatalogImportService(
      repository: repository,
      sesoriAgents: const FakeSesoriAgents(),
      homeAccess: HomeFolderAccessRepository(
        platform: PlatformOs.linux,
        filesystem: const FilesystemApi(),
        gated: const GatedFolders(homePath: "/home/user"),
      ),
      orderedPluginIds: const ["selected", "other"],
      emptyHydrationPolicies: const {
        "selected": CatalogEmptyHydrationPolicy.complete,
        "other": CatalogEmptyHydrationPolicy.complete,
      },
    );
  }

  group("catalog import handlers", () {
    test("POST rescans despite a hydration marker and GET returns its latest status", () async {
      final repository = _HandlerCatalogImportRepository();
      final service = createService(repository);
      addTearDown(service.dispose);
      final handler = StartCatalogImportHandler(service: service);
      final completed = service.progress.firstWhere((status) => status is CatalogImportCompleted);

      final response = await handler.routeForTest(
        makeRequest(
          "POST",
          "/plugin/import",
          body: jsonEncode(const CatalogImportRequest(pluginId: "selected").toJson()),
        ),
      );

      expect(response.status, 200);
      await completed;
      final getResponse = await GetCatalogImportStatusesHandler(service: service).routeForTest(
        makeRequest("GET", "/plugin/import"),
      );
      final decoded = CatalogImportStatusesResponse.fromJson(jsonDecodeMap(getResponse.body ?? fail("missing body")));
      expect(decoded.statuses.single, isA<CatalogImportCompleted>());
      expect(repository.importCalls, 1);
      expect(repository.control?.rescanRequested, isTrue);
      expect(repository.control?.hydrationMarkerRequested, isFalse);
    });

    test("POST and DELETE map an unselected plugin to 404", () async {
      final service = createService(_HandlerCatalogImportRepository());
      addTearDown(service.dispose);
      final requestBody = jsonEncode(const CatalogImportRequest(pluginId: "other").toJson());

      final postResponse = await StartCatalogImportHandler(service: service).routeForTest(
        makeRequest("POST", "/plugin/import", body: requestBody),
      );
      final deleteResponse = await CancelCatalogImportHandler(service: service).routeForTest(
        makeRequest("DELETE", "/plugin/import", body: requestBody),
      );

      expect(postResponse.status, 404);
      expect(deleteResponse.status, 404);
    });

    test("DELETE requests cooperative cancellation", () async {
      final release = Completer<void>();
      final repository = _HandlerCatalogImportRepository(release: release);
      final service = createService(repository);
      addTearDown(service.dispose);
      final cancelled = service.progress.firstWhere((status) => status is CatalogImportCancelled);
      service.start(pluginId: "selected", trigger: CatalogImportTrigger.rescan);
      await repository.started.future;

      final response = await CancelCatalogImportHandler(service: service).routeForTest(
        makeRequest(
          "DELETE",
          "/plugin/import",
          body: jsonEncode(const CatalogImportRequest(pluginId: "selected").toJson()),
        ),
      );
      release.complete();

      expect(response.status, 200);
      await cancelled;
      expect(repository.control?.isCancelled, isTrue);
    });
  });
}

class _HandlerCatalogImportRepository({final Completer<void>? release}) implements CatalogImportRepository {
  @override
  Stream<List<SessionBackendActivity>> get backendActivity => const Stream.empty();

  @override
  Future<void> dispose() async {}

  final Completer<void> started = Completer<void>();
  int importCalls = 0;
  CatalogImportControl? control;

  @override
  Set<String> get eligiblePluginIds => const {"selected"};

  @override
  Set<String> get importEligiblePluginIds => const {"selected"};

  @override
  Future<CatalogHydrationDto?> getHydrationCompletion({required String pluginId}) async => CatalogHydrationDto(
    pluginId: pluginId,
    projectionVersion: CatalogImportRepository.projectionVersion,
    completedAt: 1,
  );

  @override
  Stream<CatalogImportProgress> importCatalog({
    required String pluginId,
    required CatalogImportControl control,
    required bool Function({required String sessionId}) keepsStoredModel,
    required GatedFolders? unreadableFolders,
  }) async* {
    importCalls++;
    this.control = control;
    if (!started.isCompleted) started.complete();
    yield const CatalogImportProgress.enumerating(
      pluginId: "selected",
      projectsSeen: 0,
      sessionsSeen: 0,
    );
    await release?.future;
    if (control.isCancelled) {
      yield const CatalogImportProgress.cancelled(pluginId: "selected");
    } else {
      yield const CatalogImportProgress.completed(
        pluginId: "selected",
        projectsImported: 0,
        sessionsImported: 0,
        newItems: CatalogImportNewItems(projects: 0, sessions: 0),
        completedAt: 1,
      );
    }
  }
}
