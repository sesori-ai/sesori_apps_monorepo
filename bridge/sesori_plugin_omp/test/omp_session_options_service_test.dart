import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:omp_plugin/src/api/omp_acp_api.dart";
import "package:omp_plugin/src/models/omp_catalog_models.dart";
import "package:omp_plugin/src/repositories/omp_catalog_repository.dart";
import "package:omp_plugin/src/services/omp_catalog_service.dart";
import "package:omp_plugin/src/services/omp_session_options_service.dart";
import "package:omp_plugin/src/trackers/omp_catalog_tracker.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late OmpCatalogTracker tracker;
  late OmpSessionOptionsService service;
  late _FakeConfigRepository configRepository;
  late AcpSessionConfigurationTracker configurationTracker;

  setUp(() {
    tracker = OmpCatalogTracker();
    configurationTracker = AcpSessionConfigurationTracker();
    final catalog = OmpProjectCatalog(
      modelConfigId: "model",
      models: const [
        OmpCatalogModel(
          value: "custom/team/model-v2",
          providerId: "custom",
          modelId: "team/model-v2",
          name: "Team Model",
        ),
        OmpCatalogModel(
          value: "other/model",
          providerId: "other",
          modelId: "model",
          name: "Other",
        ),
      ],
      defaultModelValue: "custom/team/model-v2",
      modeConfigId: "mode",
      modes: const [
        OmpCatalogOption(value: "plan", name: "Plan", description: null),
        OmpCatalogOption(value: "default", name: "Default", description: null),
      ],
      defaultModeValue: "default",
      thinkingByModel: {
        "custom/team/model-v2": OmpThinkingOptions(
          configId: "thinking",
          variants: const ["off", "high"],
          currentValue: "high",
        ),
      },
      commands: const [],
      completeness: PluginSessionOptionsCompleteness.complete,
    );
    tracker.replace(projectId: "/repo", catalog: catalog);
    service = OmpSessionOptionsService(
      catalogService: _FakeCatalogService(catalog),
      tracker: tracker,
      repository: OmpCatalogRepository(api: _UnusedAcpApi()),
      configurationTracker: configurationTracker,
      launchDirectory: "/repo",
    );
    configRepository = _FakeConfigRepository();
  });

  test("advertises only the default mode as the agent", () async {
    final agents = await service.listAgents(projectId: "/repo");

    expect(agents.map((agent) => agent.name), ["Default"]);
  });

  test("preserves exact slash-containing model IDs and configured default", () async {
    final providers = await service.listProviders(projectId: "/repo");

    expect(providers.providers.first.id, "custom");
    expect(providers.providers.first.defaultModelID, "custom/team/model-v2");
    expect(providers.providers.first.models.single.id, "custom/team/model-v2");
    expect(providers.providers.first.models.single.variants, ["high", "off"]);
    // The session's selected level, not the first-listed one.
    expect(providers.providers.first.models.single.defaultVariant, "high");
  });

  test("new sessions and reconnect clear stale shared configuration", () {
    configurationTracker.setProcessDefaults(
      modelId: "old/model",
      providerId: "old",
    );
    configurationTracker.setSessionOverride(
      sessionId: "old-session",
      modelId: "old/model",
      providerId: "old",
    );
    service.captureSessionConfig(
      const AcpNewSessionResult(
        sessionId: "new-session",
        modes: [],
        configOptions: [],
        raw: {},
      ),
      sessionId: "new-session",
      fromNewSession: true,
    );

    expect(configurationTracker.processDefaults.modelId, isNull);
    service.resetConnection();
    expect(
      configurationTracker.snapshotForSession(sessionId: "old-session").modelId,
      isNull,
    );
  });

  test("writes model, mode, and model-specific thinking exactly", () async {
    configRepository.results.addAll([
      _result(model: "custom/team/model-v2", mode: "default", thinking: "off"),
      _result(model: "custom/team/model-v2", mode: "plan", thinking: "off"),
      _result(model: "custom/team/model-v2", mode: "plan", thinking: "high"),
    ]);
    service.captureSessionConfig(
      _result(model: "other/model", mode: "default", thinking: "off"),
      sessionId: "session",
      fromNewSession: false,
    );

    await service.applyTurnSelection(
      configRepository: configRepository,
      sessionId: "session",
      projectId: "/repo",
      model: (providerID: "custom", modelID: "custom/team/model-v2"),
      variant: const PluginSessionVariant(id: "high"),
      agent: "Plan",
    );

    expect(configRepository.writes, [
      (configId: "model", value: "custom/team/model-v2"),
      (configId: "mode", value: "plan"),
      (configId: "thinking", value: "high"),
    ]);
  });

  test("partial application throws and cannot fail open", () async {
    configRepository.results.add(
      _result(model: "other/model", mode: "default", thinking: "off"),
    );
    service.captureSessionConfig(
      _result(model: "other/model", mode: "default", thinking: "off"),
      sessionId: "session",
      fromNewSession: false,
    );

    expect(
      service.applyTurnSelection(
        configRepository: configRepository,
        sessionId: "session",
        projectId: "/repo",
        model: (providerID: "custom", modelID: "custom/team/model-v2"),
        variant: null,
        agent: null,
      ),
      throwsA(isA<PluginOperationException>()),
    );
  });

  group("validateTurnSelection", () {
    void validate({
      String sessionId = "session",
      String? projectId = "/repo",
      ({String providerID, String modelID})? model,
      PluginSessionVariant? variant,
      String? agent,
    }) => service.validateTurnSelection(
      operation: "sendPrompt",
      sessionId: sessionId,
      projectId: projectId,
      model: model,
      variant: variant,
      agent: agent,
    );

    final isStale = throwsA(isA<PluginStaleOptionsException>());

    test("refuses a mode, model or thinking level the catalog no longer offers", () {
      expect(() => validate(agent: "build"), isStale);
      expect(() => validate(model: (providerID: "gone", modelID: "gone/model")), isStale);
      expect(
        () => validate(
          model: (providerID: "custom", modelID: "custom/team/model-v2"),
          variant: const PluginSessionVariant(id: "max"),
        ),
        isStale,
      );
    });

    test("accepts what the catalog offers, by mode name or value", () {
      validate(
        model: (providerID: "custom", modelID: "custom/team/model-v2"),
        variant: const PluginSessionVariant(id: "high"),
        agent: "Plan",
      );
      validate(agent: "default");
    });

    test("checks a thinking level against the session's current model", () {
      service.captureSessionConfig(
        _result(model: "custom/team/model-v2", mode: "default", thinking: "off"),
        sessionId: "session",
        fromNewSession: false,
      );

      validate(variant: const PluginSessionVariant(id: "high"));
      expect(() => validate(variant: const PluginSessionVariant(id: "max")), isStale);
    });

    test("leaves the check to the turn when OMP has reported nothing for the session or project", () {
      validate(sessionId: "unknown", projectId: "/elsewhere", agent: "build");
    });

    test("does not check an unloaded session against another project's catalog", () {
      validate(sessionId: "unknown", projectId: null, agent: "build");
    });

    test("names the refused operation", () {
      expect(
        () => validate(agent: "build"),
        throwsA(isA<PluginStaleOptionsException>().having((e) => e.operation, "operation", "sendPrompt")),
      );
    });
  });

  test("thinking mapping prefers the exact config id over another thought-level option", () {
    final result = _result(model: "other/model", mode: "default", thinking: "off");
    final configs = result.configOptions;
    configs.insert(2, {
      "id": "effort",
      "category": "thought_level",
      "currentValue": "medium",
      "options": const [
        {"value": "low", "name": "Low"},
        {"value": "medium", "name": "Medium"},
      ],
    });

    final snapshot = OmpCatalogRepository(api: _UnusedAcpApi()).mapSessionResult(result: result);

    expect(snapshot.thinking?.configId, "thinking");
    expect(snapshot.thinking?.variants, ["off", "high"]);
  });

  test("keeps no-model discovery distinct from generic failure", () async {
    final catalogService = _FakeCatalogService(
      tracker.snapshotFor(projectId: "/repo") ?? fail("expected a seeded catalog snapshot"),
    )..result = const OmpCatalogNoModels();
    final optionsService = OmpSessionOptionsService(
      catalogService: catalogService,
      tracker: tracker,
      repository: OmpCatalogRepository(api: _UnusedAcpApi()),
      configurationTracker: AcpSessionConfigurationTracker(),
      launchDirectory: "/repo",
    );

    expect(
      await optionsService.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      ),
      isA<OmpOptionsNoModels>(),
    );
    catalogService.result = const OmpCatalogDiscoveryFailed();
    expect(
      await optionsService.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      ),
      isA<OmpOptionsDiscoveryFailed>(),
    );
  });

  test("a deleted project folder falls back to the launch directory's options", () async {
    final launch = Directory.systemTemp.createTempSync("omp-launch-");
    final existing = Directory.systemTemp.createTempSync("omp-project-");
    addTearDown(() {
      launch.deleteSync(recursive: true);
      existing.deleteSync(recursive: true);
    });
    final deleted = "${existing.path}-deleted";
    final catalogService = _FakeCatalogService(
      tracker.snapshotFor(projectId: "/repo") ?? fail("expected a seeded catalog snapshot"),
    )..failingProjects.addAll({deleted, existing.path});
    final optionsService = OmpSessionOptionsService(
      catalogService: catalogService,
      tracker: tracker,
      repository: OmpCatalogRepository(api: _UnusedAcpApi()),
      configurationTracker: AcpSessionConfigurationTracker(),
      launchDirectory: launch.path,
    );

    for (final mode in PluginSessionOptionsDiscoveryMode.values) {
      expect(
        await optionsService.getSessionOptions(projectId: deleted, discoveryMode: mode),
        isA<OmpOptionsObserved>(),
      );
    }
    expect(catalogService.probed, [deleted, launch.path, deleted, launch.path]);

    catalogService.probed.clear();
    expect(
      await optionsService.getSessionOptions(
        projectId: existing.path,
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      ),
      isA<OmpOptionsDiscoveryFailed>(),
    );
    expect(catalogService.probed, [existing.path]);
  });
}

AcpNewSessionResult _result({required String model, required String mode, required String thinking}) =>
    AcpNewSessionResult(
      sessionId: "session",
      modes: const [],
      configOptions: [
        {
          "id": "model",
          "category": "model",
          "currentValue": model,
          "options": const [
            {"value": "custom/team/model-v2", "name": "Team Model"},
            {"value": "other/model", "name": "Other"},
          ],
        },
        {
          "id": "mode",
          "category": "mode",
          "currentValue": mode,
          "options": const [
            {"value": "default", "name": "Default"},
            {"value": "plan", "name": "Plan"},
          ],
        },
        {
          "id": "thinking",
          "category": "thought_level",
          "currentValue": thinking,
          "options": const [
            {"value": "off", "name": "Off"},
            {"value": "high", "name": "High"},
          ],
        },
      ],
      raw: const {},
    );

class _FakeConfigRepository() implements AcpSessionConfigRepository {
  final List<AcpNewSessionResult> results = [];
  final List<({String configId, String value})> writes = [];

  @override
  Future<void> setMode({required String sessionId, required String modeId}) =>
      throw UnsupportedError("OMP options must not write ACP session modes");

  @override
  Future<AcpNewSessionResult?> setConfigOption({
    required String sessionId,
    required String configId,
    required String value,
  }) async {
    writes.add((configId: configId, value: value));
    return results.removeAt(0);
  }
}

class _FakeCatalogService(final OmpProjectCatalog catalog) implements OmpCatalogService {
  OmpCatalogDiscoveryResult result = OmpCatalogObserved(catalog: catalog);
  final Set<String> failingProjects = {};
  final List<String> probed = [];

  @override
  Future<OmpCatalogDiscoveryResult> ensureCatalog({required String projectId}) async => _resultFor(projectId);

  @override
  Future<OmpCatalogDiscoveryResult> refreshCatalog({required String projectId}) async => _resultFor(projectId);

  OmpCatalogDiscoveryResult _resultFor(String projectId) {
    probed.add(projectId);
    return failingProjects.contains(projectId) ? const OmpCatalogDiscoveryFailed() : result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedAcpApi() implements OmpAcpApi {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
