import "dart:convert";
import "dart:io";

import "package:codex_plugin/codex_plugin.dart";
import "package:codex_plugin/src/repositories/codex_catalog_repository.dart";
import "package:codex_plugin/src/repositories/codex_message_repository.dart";
import "package:codex_plugin/src/repositories/codex_sub_agent_tracker.dart";
import "package:codex_plugin/src/repositories/mappers/codex_image_attachment_mapper.dart";
import "package:codex_plugin/src/repositories/mappers/codex_session_mapper.dart";
import "package:codex_plugin/src/repositories/mappers/codex_user_content_mapper.dart";
import "package:codex_plugin/src/services/codex_session_service.dart";
import "package:path/path.dart" as p;
import "package:test/test.dart";

import "support/codex_account_server_test_support.dart";
import "support/codex_plugin_test_factory.dart";
import "support/fake_sesori_mcp_access.dart";

void main() {
  group("Codex metadata", () {
    late Directory codexHome;
    late Directory launchProject;
    late Directory otherProject;

    setUp(() {
      codexHome = Directory.systemTemp.createTempSync("codex-home-meta-");
      launchProject = Directory.systemTemp.createTempSync("codex-launch-meta-");
      otherProject = Directory.systemTemp.createTempSync("codex-other-meta-");
    });

    tearDown(() {
      for (final dir in [codexHome, launchProject, otherProject]) {
        try {
          dir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    ({CodexMetadataRepository metadata, CodexSessionService sessions}) newRepositories() {
      final rolloutApi = CodexRolloutApi(
        environment: {"CODEX_HOME": codexHome.path},
      );
      final configReader = CodexConfigReader(
        environment: {"CODEX_HOME": codexHome.path},
      );
      final metadata = CodexMetadataRepository(
        configReader: configReader,
      );
      return (
        metadata: metadata,
        sessions: CodexSessionService(
          accountServers: unusedAccountServers(),
          catalogRepository: CodexCatalogRepository(rolloutApi: rolloutApi),
          messageRepository: CodexMessageRepository(
            rolloutApi: rolloutApi,
            rolloutToolMapper: const CodexRolloutToolMapper(
              imageAttachmentMapper: CodexImageAttachmentMapper(),
            ),
            userContentMapper: const CodexUserContentMapper(),
          ),
          metadataRepository: metadata,
          toolOutcomeRepository: createMemoryCodexToolOutcomeRepository(),
          subAgentTracker: CodexSubAgentTracker(),
          sessionMapper: const CodexSessionMapper(),
          sesoriMcp: FakeSesoriMcpAccess(enabled: false),
          launchDirectory: launchProject.path,
        ),
      );
    }

    group("resolveModelDefaults", () {
      test("the selected project's own latest rollout wins over a newer rollout elsewhere", () async {
        _writeRollout(
          codexHome,
          id: "019a0000-1111-2222-3333-aaaaaaaaaaaa",
          timestamp: "2026-06-01T10:00:00Z",
          cwd: launchProject.path,
          modelProvider: "openai",
          model: "gpt-5.4-codex",
        );
        // Newer, but in a different derived project.
        _writeRollout(
          codexHome,
          id: "019a0000-1111-2222-3333-bbbbbbbbbbbb",
          timestamp: "2026-06-02T10:00:00Z",
          cwd: otherProject.path,
          modelProvider: "anthropic",
          model: "claude-x",
        );

        final repository = newRepositories().sessions;
        final launchDefaults = await repository.resolveModelDefaults(projectId: launchProject.path);
        expect(launchDefaults.modelID, equals("gpt-5.4-codex"));
        expect(launchDefaults.providerID, equals("openai"));

        final otherDefaults = await repository.resolveModelDefaults(projectId: otherProject.path);
        expect(otherDefaults.modelID, equals("claude-x"));
        expect(otherDefaults.providerID, equals("anthropic"));
      });

      test("a newer dedicated-worktree session inside the project tree wins the parent project's defaults", () async {
        _writeRollout(
          codexHome,
          id: "019a0000-1111-2222-3333-aaaaaaaaaaaa",
          timestamp: "2026-06-01T10:00:00Z",
          cwd: launchProject.path,
          modelProvider: "openai",
          model: "gpt-5.4-codex",
        );
        // The bridge runs dedicated-worktree sessions in a subdirectory of the
        // project while attributing them to the parent project.
        _writeRollout(
          codexHome,
          id: "019a0000-1111-2222-3333-bbbbbbbbbbbb",
          timestamp: "2026-06-02T10:00:00Z",
          cwd: p.join(launchProject.path, ".worktrees", "feature-x"),
          modelProvider: "openai",
          model: "gpt-5.5",
        );

        final defaults = await newRepositories().sessions.resolveModelDefaults(projectId: launchProject.path);
        expect(defaults.modelID, equals("gpt-5.5"));
      });

      test("a worktree session does not leak into an unrelated project's defaults", () async {
        _writeRollout(
          codexHome,
          id: "019a0000-1111-2222-3333-bbbbbbbbbbbb",
          timestamp: "2026-06-02T10:00:00Z",
          cwd: p.join(launchProject.path, ".worktrees", "feature-x"),
          modelProvider: "openai",
          model: "gpt-5.5",
        );

        final defaults = await newRepositories().sessions.resolveModelDefaults(projectId: otherProject.path);
        expect(defaults.modelID, isNull);
        expect(defaults.providerID, equals("openai"));
      });

      test("a rollout without a cwd groups under the launch directory", () async {
        _writeRollout(
          codexHome,
          id: "019a0000-1111-2222-3333-aaaaaaaaaaaa",
          timestamp: "2026-06-01T10:00:00Z",
          cwd: null,
          modelProvider: "openai",
          model: "gpt-5.4-codex",
        );

        final defaults = await newRepositories().sessions.resolveModelDefaults(projectId: launchProject.path);
        expect(defaults.modelID, equals("gpt-5.4-codex"));
      });

      test("a project with no sessions falls back to config.toml", () async {
        File(p.join(codexHome.path, "config.toml")).writeAsStringSync(
          'model = "gpt-5.5"\nmodel_provider = "azure"\n',
        );
        _writeRollout(
          codexHome,
          id: "019a0000-1111-2222-3333-bbbbbbbbbbbb",
          timestamp: "2026-06-02T10:00:00Z",
          cwd: otherProject.path,
          modelProvider: "anthropic",
          model: "claude-x",
        );

        final defaults = await newRepositories().sessions.resolveModelDefaults(projectId: launchProject.path);
        expect(defaults.modelID, equals("gpt-5.5"));
        expect(defaults.providerID, equals("azure"));
      });

      test("no sessions and no config resolves to a null model and openai", () async {
        final defaults = await newRepositories().sessions.resolveModelDefaults(projectId: launchProject.path);
        expect(defaults.modelID, isNull);
        expect(defaults.providerID, equals("openai"));
      });
    });

    group("selectCatalogDefaultModel", () {
      test("the project-scoped model wins over the catalog default when in the catalog", () {
        final selected = newRepositories().sessions.selectCatalogDefaultModel(
          scopedModelID: "gpt-5.4-mini",
          catalogModelIds: ["gpt-5.5", "gpt-5.4-mini"],
          catalogDefaultId: "gpt-5.5",
        );
        expect(selected, equals("gpt-5.4-mini"));
      });

      test("a scoped model missing from the catalog falls back to the catalog default", () {
        final selected = newRepositories().sessions.selectCatalogDefaultModel(
          scopedModelID: "retired-model",
          catalogModelIds: ["gpt-5.5", "gpt-5.4-mini"],
          catalogDefaultId: "gpt-5.5",
        );
        expect(selected, equals("gpt-5.5"));
      });

      test("no scoped model and no catalog default falls back to the first catalog model", () {
        final selected = newRepositories().sessions.selectCatalogDefaultModel(
          scopedModelID: null,
          catalogModelIds: ["gpt-5.5", "gpt-5.4-mini"],
          catalogDefaultId: null,
        );
        expect(selected, equals("gpt-5.5"));
      });

      test("an empty catalog resolves to null", () {
        final selected = newRepositories().sessions.selectCatalogDefaultModel(
          scopedModelID: "gpt-5.5",
          catalogModelIds: const [],
          catalogDefaultId: null,
        );
        expect(selected, isNull);
      });
    });
  });
}

void _writeRollout(
  Directory codexHome, {
  required String id,
  required String timestamp,
  required String? cwd,
  required String modelProvider,
  required String model,
}) {
  final day = timestamp.substring(0, 10).replaceAll("-", "/");
  final stamp = timestamp.replaceAll(":", "-").substring(0, 19);
  final full = p.join(
    codexHome.path,
    "sessions/$day/rollout-$stamp-$id.jsonl",
  );
  Directory(p.dirname(full)).createSync(recursive: true);
  final file = File(full);
  file.writeAsStringSync(
    "${jsonEncode({
      "type": "session_meta",
      "payload": {
        "id": id,
        "timestamp": timestamp,
        "cwd": ?cwd,
        "model_provider": modelProvider,
      },
    })}\n"
    "${jsonEncode({
      "type": "turn_context",
      "payload": {"model": model},
    })}\n",
  );
  // A real rollout's mtime is its last write. Files written back to back here
  // can share one mtime tick, which would leave the recency order to the
  // directory listing.
  file.setLastModifiedSync(DateTime.parse(timestamp));
}
