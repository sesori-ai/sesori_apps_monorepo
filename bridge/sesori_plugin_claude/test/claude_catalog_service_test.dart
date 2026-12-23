import "dart:async";
import "dart:io";

import "package:claude_plugin/claude_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/claude_stream_client_test_factory.dart";
import "support/fake_claude_process.dart";
import "support/fake_sesori_mcp_access.dart";
import "support/memory_host_json_store.dart";

void main() {
  group("ClaudeCatalogService", () {
    late Directory temporary;
    late String projectA;
    late String projectB;
    late String missingProject;
    late List<FakeClaudeProcess> spawned;
    late List<ClaudeLaunchSpec> specs;
    late List<String> mirroredProjects;
    var failSpawns = false;
    var listsProjectCommand = true;
    late ClaudeSessionProcessRepository processes;
    late ClaudeCatalogService service;

    setUp(() {
      temporary = Directory.systemTemp.createTempSync("claude-catalog-service-");
      projectA = p.join(temporary.path, "project-a");
      projectB = p.join(temporary.path, "project-b");
      missingProject = p.join(temporary.path, "deleted-project");
      final configDirectory = p.join(temporary.path, "config");
      _writeSkill(root: p.join(projectA, ".claude", "skills"), folder: "deploy", frontmatterName: "ship-it");
      for (final path in [
        p.join("commands", "project-command.md"),
        p.join("commands", "group", "nested.md"),
        // Neither a command nor a skill definition, so the mirror leaves them out.
        p.join("commands", "notes.txt"),
        p.join("skills", "deploy", "run.sh"),
        "settings.json",
      ]) {
        File(p.join(projectA, ".claude", path))
          ..createSync(recursive: true)
          ..writeAsStringSync("fixture");
      }
      _writeSkill(root: p.join(configDirectory, "skills"), folder: "user-skill", frontmatterName: null);
      Directory(projectB).createSync();
      mirroredProjects = [];
      failSpawns = false;
      listsProjectCommand = true;
      spawned = [];
      specs = [];
      processes = ClaudeSessionProcessRepository(
        projectSettings: const ClaudeProjectSettingsApi(),
        accountTokens: ClaudeAccountTokenStorage(store: MemoryHostJsonStore()),
        supportsMcpAuthentication: true,
        processFactory: (spec) async {
          specs.add(spec);
          if (failSpawns) throw const ProcessException("claude", [], "fixture spawn failure");
          final process = FakeClaudeProcess();
          // A project's probe runs in a mirror holding only copies of its
          // command and skill files. The fake lists what Claude would find.
          String? mirrored;
          if (spec.workingDirectory != "/tmp/claude-state") {
            final files = [
              for (final entry in Directory(spec.workingDirectory).listSync(recursive: true))
                if (entry is File) p.relative(entry.path, from: spec.workingDirectory),
            ];
            mirrored = files.isEmpty ? projectB : projectA;
            mirroredProjects.add(mirrored);
            expect(
              files,
              mirrored == projectA ? unorderedEquals(_projectADefinitions) : isEmpty,
              reason: "only command and skill definitions are copied",
            );
          }
          spawned.add(process);
          unawaited(
            _answerCatalogControls(
              process,
              commandNames: [
                "review",
                "user-skill",
                if (mirrored == projectA) ...[if (listsProjectCommand) "project-command", "ship-it"],
              ],
            ),
          );
          return process;
        },
        binaryPath: "claude",
        transcriptsDirectory: "/tmp/sesori/transcripts",
        uploadsDirectory: "/tmp/sesori/uploads",
        sesoriMcp: FakeSesoriMcpAccess(),
        sesoriMcpConfig: ClaudeSesoriMcpConfigApi(directory: "/tmp/sesori/state"),
        environment: const {},
      );
      var probeCount = 0;
      service = ClaudeCatalogService(
        catalog: ClaudeBackendCatalogRepository(
          commandFiles: ClaudeCommandFilesApi(environment: {"CLAUDE_CONFIG_DIR": configDirectory}),
        ),
        processes: processes,
        generateProbeSessionId: () => _probeSessionId(++probeCount),
        discoveryDirectory: "/tmp/claude-state",
      );
    });

    tearDown(() async {
      await processes.dispose();
      for (final process in spawned) {
        await process.close();
      }
      temporary.deleteSync(recursive: true);
    });

    test("discovers in the discovery directory without a project and reaps the probe", () async {
      final catalog = await service.getCatalog(directory: null, refresh: false);

      expect(catalog.providers.providers.single.models, hasLength(2));
      expect(specs.single.workingDirectory, "/tmp/claude-state");
      expect(_controlSubtypes(spawned.single), ["initialize"]);
      expect(spawned.single.killed, isTrue);
    });

    test("starts the probe with hooks and MCP servers off", () async {
      await service.getCatalog(directory: projectA, refresh: false);

      expect(specs.single.purpose, ClaudeProcessPurpose.catalogProbe);
      expect(specs.single.arguments, containsAllInOrder(ClaudeLaunchSpec.catalogProbeIsolationArguments));
    });

    test("probes each project in its own directory and lists only its own entries", () async {
      final first = await service.getCatalog(directory: projectA, refresh: false);
      final second = await service.getCatalog(directory: projectB, refresh: false);

      expect(mirroredProjects, [projectA, projectB]);
      for (final spec in specs) {
        expect(Directory(spec.workingDirectory).existsSync(), isFalse, reason: "the mirror is deleted after the probe");
      }
      expect(File(p.join(projectA, ".claude", "skills", "deploy", "SKILL.md")).existsSync(), isTrue);
      expect(first.commands.map((command) => command.name), containsAll(["project-command", "ship-it"]));
      expect(second.commands.map((command) => command.name), ["review", "user-skill"]);
    });

    test("deletes the mirror when the probe fails", () async {
      failSpawns = true;

      await expectLater(service.getCatalog(directory: projectA, refresh: false), throwsA(anything));

      // Check only this probe's mirror: other test files create mirrors in
      // the shared temp directory at the same time.
      final mirror = specs.single.workingDirectory;
      expect(p.basename(mirror), startsWith("sesori-claude-catalog-"));
      expect(Directory(mirror).existsSync(), isFalse);
    });

    test("lists a deleted project's options from the discovery directory", () async {
      final catalog = await service.getCatalog(directory: missingProject, refresh: false);

      expect(specs.single.workingDirectory, "/tmp/claude-state");
      expect(catalog.commands.map((command) => command.name), ["review", "user-skill"]);
    });

    test("labels the project's and the user's skills as skills", () async {
      final catalog = await service.getCatalog(directory: projectA, refresh: false);

      expect(
        {for (final command in catalog.commands) command.name: command.source},
        {
          "review": PluginCommandSource.command,
          "user-skill": PluginCommandSource.skill,
          "project-command": PluginCommandSource.command,
          "ship-it": PluginCommandSource.skill,
        },
      );
    });

    test("serves each directory's cached catalog without another probe", () async {
      await service.getCatalog(directory: projectA, refresh: false);
      await service.getCatalog(directory: projectB, refresh: false);
      await service.getCatalog(directory: projectA, refresh: false);

      expect(spawned, hasLength(2));
      expect(service.latest?.commands.map((command) => command.name), ["review", "user-skill"]);
    });

    test("misses a command only once every list that had it dropped it", () async {
      bool lacks() => service.lacksCommand(directory: projectB, name: "project-command");
      expect(lacks(), isFalse);

      // As in a worktree of the project: its own list never had the command.
      await service.getCatalog(directory: projectB, refresh: false);
      expect(lacks(), isFalse);

      await service.getCatalog(directory: projectA, refresh: false);
      expect(lacks(), isFalse);

      listsProjectCommand = false;
      await service.getCatalog(directory: projectA, refresh: true);
      expect(lacks(), isTrue);
    });

    test("does not miss a dropped command where the list was not read", () async {
      await service.getCatalog(directory: projectA, refresh: false);
      listsProjectCommand = false;
      await service.getCatalog(directory: projectA, refresh: true);

      expect(service.lacksCommand(directory: projectB, name: "project-command"), isFalse);
    });

    test("refreshes models through a new probe while retaining commands", () async {
      await service.getCatalog(directory: null, refresh: false);
      final refreshed = await service.getCatalog(directory: null, refresh: true);

      expect(spawned, hasLength(2));
      expect(specs.map((spec) => spec.workingDirectory), everyElement("/tmp/claude-state"));
      expect(_controlSubtypes(spawned.last), contains("list_models"));
      expect(refreshed.providers.providers.single.models.single.id, "new");
      expect(service.lacksModel(modelId: "new"), isFalse);
      expect(service.lacksModel(modelId: "sonnet"), isTrue);
      expect(refreshed.commands.first.name, "review");
      expect(spawned.last.killed, isTrue);
    });

    test("coalesces concurrent reads of one directory", () async {
      final first = service.getCatalog(directory: projectA, refresh: false);
      final second = service.getCatalog(directory: projectA, refresh: false);

      expect(await first, same(await second));
      expect(spawned, hasLength(1));
    });

    test("queues an explicit refresh behind an in-flight reuse discovery", () async {
      final reuse = service.getCatalog(directory: null, refresh: false);
      final refresh = service.getCatalog(directory: null, refresh: true);

      await reuse;
      final refreshed = await refresh;
      expect(spawned, hasLength(2));
      expect(_controlSubtypes(spawned.last), contains("list_models"));
      expect(refreshed.providers.providers.single.models.single.id, "new");
      expect(service.lacksModel(modelId: "new"), isFalse);
      expect(service.lacksModel(modelId: "sonnet"), isTrue);
    });
  });

  group("ClaudeCatalogService fast-mode availability", () {
    late FakeClaudeProcess process;
    late ClaudeSessionProcessRepository processes;
    late ClaudeCatalogService service;

    ClaudeCatalogService serviceAnswering({required bool failOptIn}) {
      process = FakeClaudeProcess();
      processes = ClaudeSessionProcessRepository(
        projectSettings: const ClaudeProjectSettingsApi(),
        accountTokens: ClaudeAccountTokenStorage(store: MemoryHostJsonStore()),
        supportsMcpAuthentication: true,
        processFactory: (_) async {
          unawaited(_answerFastModeProbe(process, failOptIn: failOptIn));
          return process;
        },
        binaryPath: "claude",
        transcriptsDirectory: "/tmp/sesori/transcripts",
        uploadsDirectory: "/tmp/sesori/uploads",
        sesoriMcp: FakeSesoriMcpAccess(),
        sesoriMcpConfig: ClaudeSesoriMcpConfigApi(directory: "/tmp/sesori/state"),
        environment: const {},
      );
      return ClaudeCatalogService(
        catalog: ClaudeBackendCatalogRepository(commandFiles: ClaudeCommandFilesApi(environment: const {})),
        processes: processes,
        generateProbeSessionId: () => otherTestSessionId,
        discoveryDirectory: "/tmp/claude-state",
      );
    }

    tearDown(() async {
      await processes.dispose();
      await process.close();
    });

    test("opts the probe in and reports the account reason the SDK opt-in masked", () async {
      service = serviceAnswering(failOptIn: false);

      final catalog = await service.getCatalog(directory: null, refresh: false);

      expect(_controlSubtypes(process), ["initialize", "apply_flag_settings", "initialize"]);
      final optIn = process.written.firstWhere(
        (frame) => frame["type"] == "control_request" && _request(frame)["subtype"] == "apply_flag_settings",
      );
      expect(_request(optIn)["settings"], {"fastMode": true});
      expect(
        catalog.providers.providers.single.models.single.fastMode,
        const PluginFastModeSupport.unavailable(reason: PluginFastModeUnavailableReason.extraUsageDisabled),
      );
      expect(process.killed, isTrue);
    });

    test("keeps fast mode available when the opt-in fails", () async {
      service = serviceAnswering(failOptIn: true);

      final catalog = await service.getCatalog(directory: null, refresh: false);

      expect(_controlSubtypes(process), ["initialize", "apply_flag_settings"]);
      expect(
        catalog.providers.providers.single.models.single.fastMode,
        const PluginFastModeSupport.available(promptCacheTtlSeconds: 3600),
      );
    });
  });
}

/// The files project A's probe mirror holds, relative to the mirror.
final List<String> _projectADefinitions = [
  p.join(".claude", "commands", "project-command.md"),
  p.join(".claude", "commands", "group", "nested.md"),
  p.join(".claude", "skills", "deploy", "SKILL.md"),
];

String _probeSessionId(int index) => "00000000-0000-4000-8000-${index.toString().padLeft(12, "0")}";

void _writeSkill({required String root, required String folder, required String? frontmatterName}) {
  final file = File(p.join(root, folder, "SKILL.md"))..createSync(recursive: true);
  file.writeAsStringSync(
    [
      "---",
      if (frontmatterName case final name?) "name: $name",
      "description: Fixture skill",
      "---",
      "Say hi.",
    ].join("\n"),
  );
}

Future<void> _answerCatalogControls(FakeClaudeProcess process, {required List<String> commandNames}) async {
  final answered = <String>{};
  while (!process.killed) {
    for (final frame in process.written) {
      if (frame["type"] != "control_request") continue;
      final requestId = frame.field<String>("request_id");
      if (!answered.add(requestId)) continue;
      final subtype = _request(frame)["subtype"];
      process.emitControlResponse(
        requestId: requestId,
        payload: switch (subtype) {
          "initialize" => {
            ...sampleHandshake,
            "commands": [
              for (final name in commandNames) {"name": name, "description": "Fixture entry", "argumentHint": "[path]"},
            ],
          },
          "list_models" => {
            "models": [
              {"value": "new", "displayName": "New model"},
            ],
          },
          _ => const {},
        },
      );
    }
    await pump();
  }
}

Future<void> _answerFastModeProbe(FakeClaudeProcess process, {required bool failOptIn}) async {
  final answered = <String>{};
  var optedIn = false;
  while (!process.killed) {
    for (final frame in process.written) {
      if (frame["type"] != "control_request") continue;
      final requestId = frame.field<String>("request_id");
      if (!answered.add(requestId)) continue;
      switch (_request(frame)["subtype"]) {
        case "apply_flag_settings" when failOptIn:
          process.emitControlError(requestId: requestId, error: "rejected");
        case "apply_flag_settings":
          optedIn = true;
          process.emitControlResponse(requestId: requestId, payload: const {});
        case _:
          process.emitControlResponse(
            requestId: requestId,
            payload: {
              "models": [
                {"value": "opus", "supportsFastMode": true},
              ],
              "fast_mode_disabled_reason": optedIn ? "extra_usage_disabled" : "sdk_opt_in_required",
            },
          );
      }
    }
    await pump();
  }
}

Map<String, Object?> _request(Map<String, Object?> frame) => frame.field<Map<String, Object?>>("request");

Iterable<String?> _controlSubtypes(FakeClaudeProcess process) => process.written
    .where((frame) => frame["type"] == "control_request")
    .map((frame) => _request(frame)["subtype"] as String?);
