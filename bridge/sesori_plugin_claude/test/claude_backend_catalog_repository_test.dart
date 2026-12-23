import "dart:io";

import "package:claude_plugin/claude_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  group("ClaudeBackendCatalogRepository", () {
    final repository = ClaudeBackendCatalogRepository(commandFiles: ClaudeCommandFilesApi(environment: const {}));

    test("maps models, effort variants, commands, and the default agent", () {
      final catalog = repository.map(
        skillNames: const {},
        handshake: {
          "commands": [
            {"name": "review", "description": "Review changes", "argumentHint": "<scope>"},
          ],
          "agents": [
            {"name": "general-purpose", "description": "Not user-facing"},
          ],
          "models": [
            {
              "value": "default",
              "resolvedModel": "claude-opus-test",
              "displayName": "Default (recommended)",
              "supportsEffort": true,
              "supportedEffortLevels": ["low", "medium", "future", "high", "xhigh", "max"],
            },
            {
              "value": "haiku",
              "resolvedModel": "claude-haiku-test",
              "displayName": "Haiku",
            },
            {
              "value": "opus[1m]",
              "resolvedModel": "claude-opus-test",
              "displayName": "Opus (1M context)",
              "supportsEffort": true,
              "supportedEffortLevels": ["low", "medium", "future", "high", "xhigh", "max"],
              "supportsFastMode": true,
            },
          ],
          "account": {"email": "private@example.com"},
        },
      );

      expect(catalog.agents.map((agent) => agent.name), ["Agent"]);
      expect(catalog.agents.every((agent) => agent.model?.modelID == "opus[1m]"), isTrue);
      expect(catalog.agents.every((agent) => agent.model?.variant == "high"), isTrue);
      final provider = catalog.providers.providers.single;
      expect(provider.id, "anthropic");
      expect(provider.name, "Anthropic");
      expect(provider.authType, PluginProviderAuthType.oauth);
      expect(provider.defaultModelID, "opus[1m]");
      expect(provider.models.map((model) => model.id), ["opus[1m]", "haiku"]);
      expect(provider.models.first.variants, ["max", "xhigh", "high", "medium", "low"]);
      expect(provider.models.first.defaultVariant, "high");
      expect(provider.models.last.variants, isEmpty);
      expect(provider.models.last.defaultVariant, isNull);
      expect(
        provider.models.first.fastMode,
        const PluginFastModeSupport.available(promptCacheTtlSeconds: 3600),
        reason: "a handshake without fast_mode_disabled_reason leaves fast mode available",
      );
      expect(provider.models.last.fastMode, isNull, reason: "the CLI omits supportsFastMode when unsupported");
      expect(
        catalog.commands,
        const [
          PluginCommand(
            name: "review",
            description: "Review changes",
            hints: ["<scope>"],
            provider: null,
            source: PluginCommandSource.command,
          ),
        ],
      );
    });

    group("fast mode availability", () {
      PluginFastModeSupport? fastModeFor({required Object? disabledReason}) => repository
          .map(
            skillNames: const {},
            handshake: {
              "models": [
                {"value": "opus", "supportsFastMode": true},
              ],
              "fast_mode_disabled_reason": disabledReason,
            },
          )
          .providers
          .providers
          .single
          .models
          .single
          .fastMode;

      test("treats a still-masked SDK opt-in requirement as available", () {
        expect(
          fastModeFor(disabledReason: "sdk_opt_in_required"),
          const PluginFastModeSupport.available(promptCacheTtlSeconds: 3600),
        );
      });

      test("treats transient states as available", () {
        for (final raw in ["network_error", "pending"]) {
          expect(
            fastModeFor(disabledReason: raw),
            const PluginFastModeSupport.available(promptCacheTtlSeconds: 3600),
            reason: raw,
          );
        }
      });

      test("maps account reasons to the closed reason set", () {
        const expected = {
          "extra_usage_disabled": PluginFastModeUnavailableReason.extraUsageDisabled,
          "free": PluginFastModeUnavailableReason.notOnPlan,
          "preference": PluginFastModeUnavailableReason.disabledByOrganization,
          "model_not_allowed": PluginFastModeUnavailableReason.disabledByOrganization,
          "not_first_party": PluginFastModeUnavailableReason.unknown,
          "disabled_by_env": PluginFastModeUnavailableReason.unknown,
          "unknown": PluginFastModeUnavailableReason.unknown,
          "a_future_reason": PluginFastModeUnavailableReason.unknown,
        };
        for (final MapEntry(key: raw, value: reason) in expected.entries) {
          expect(
            fastModeFor(disabledReason: raw),
            PluginFastModeSupport.unavailable(reason: reason),
            reason: raw,
          );
        }
      });

      test("sets the prompt-cache lifetime from the account's billing route", () {
        ClaudeBackendCatalog catalogFor({required Object? account}) => repository.map(
          skillNames: const {},
          handshake: {
            "models": [
              {"value": "opus", "supportsFastMode": true},
            ],
            "account": account,
          },
        );
        PluginFastModeSupport? fastModeFor({required Object? account}) =>
            catalogFor(account: account).providers.providers.single.models.single.fastMode;

        // Account shapes captured from CLI 2.1.325, identity fields omitted.
        const expected = <String, (Object?, int)>{
          "subscription": ({"apiProvider": "firstParty", "subscriptionType": "max"}, 3600),
          "API key": ({"apiKeySource": "ANTHROPIC_API_KEY", "apiProvider": "firstParty"}, 300),
          "Bedrock": ({"apiProvider": "bedrock"}, 300),
          "Vertex": ({"apiProvider": "vertex"}, 300),
          "no account": (null, 3600),
          "an account without a route": ({"email": "private@example.com"}, 3600),
        };
        for (final MapEntry(key: route, value: (account, ttl)) in expected.entries) {
          expect(
            fastModeFor(account: account),
            PluginFastModeSupport.available(promptCacheTtlSeconds: ttl),
            reason: route,
          );
          // Auto-compaction's quiet window reads the same lifetime.
          expect(
            catalogFor(account: account).promptCacheLife,
            Duration(seconds: ttl),
            reason: route,
          );
        }
      });

      test("asks for an opt-in only when the opt-in masks a fast-capable model", () {
        Map<String, Object?> handshake({required String? reason, required bool fastCapable}) => {
          "models": [
            {"value": "opus", "supportsFastMode": fastCapable},
          ],
          "fast_mode_disabled_reason": reason,
        };

        expect(
          repository.fastModeNeedsOptIn(handshake: handshake(reason: "sdk_opt_in_required", fastCapable: true)),
          isTrue,
        );
        expect(
          repository.fastModeNeedsOptIn(handshake: handshake(reason: "sdk_opt_in_required", fastCapable: false)),
          isFalse,
        );
        expect(
          repository.fastModeNeedsOptIn(handshake: handshake(reason: "extra_usage_disabled", fastCapable: true)),
          isFalse,
        );
        expect(repository.fastModeNeedsOptIn(handshake: handshake(reason: null, fastCapable: true)), isFalse);
      });
    });

    test("declares no default effort when effort support is off, even with levels listed", () {
      final catalog = repository.map(
        skillNames: const {},
        handshake: {
          "models": [
            {
              "value": "haiku",
              "supportsEffort": false,
              "supportedEffortLevels": ["low", "high"],
            },
          ],
        },
      );

      final model = catalog.providers.providers.single.models.single;
      expect(model.variants, isEmpty);
      expect(model.defaultVariant, isNull);
    });

    test("maps resolved and short API model names back to picker ids", () {
      final catalog = repository.map(
        skillNames: const {},
        handshake: {
          "models": [
            {"value": "default", "resolvedModel": "claude-opus-5[1m]"},
            {"value": "opus[1m]", "resolvedModel": "claude-opus-5[1m]"},
            {"value": "claude-fable-5-1[1m]", "resolvedModel": "claude-fable-5-1"},
            {"value": "haiku"},
          ],
        },
      );

      expect(catalog.providers.providers.single.models.map((model) => model.id), [
        "claude-fable-5-1[1m]",
        "opus[1m]",
        "haiku",
      ]);
      expect(catalog.catalogModelId(apiModel: "claude-fable-5-1"), "claude-fable-5-1[1m]");
      expect(catalog.catalogModelId(apiModel: "fable[1m]"), "claude-fable-5-1[1m]");
      expect(catalog.catalogModelId(apiModel: "claude-opus-5[1m]"), "opus[1m]");
      expect(catalog.catalogModelId(apiModel: "claude-opus-5"), "opus[1m]");
      expect(catalog.catalogModelId(apiModel: "opus[1m]"), "opus[1m]");
      expect(catalog.catalogModelId(apiModel: "claude-haiku-5"), isNull);
    });

    test("offers only each family's newest model, ranked by what it resolves to", () {
      // Claude CLI 2.1.283's catalog: family aliases beside pinned older versions.
      final catalog = repository.map(
        skillNames: const {},
        handshake: {
          "models": [
            {"value": "default", "resolvedModel": "claude-opus-5-5"},
            {"value": "opus", "resolvedModel": "claude-opus-5-5"},
            {"value": "claude-fable-5-1", "resolvedModel": "claude-fable-5-1"},
            {"value": "sonnet", "resolvedModel": "claude-sonnet-5"},
            {"value": "haiku", "resolvedModel": "claude-haiku-4-5-20251001"},
            {"value": "claude-opus-5", "resolvedModel": "claude-opus-5"},
            {"value": "claude-fable-5", "resolvedModel": "claude-fable-5"},
            {"value": "claude-opus-4-8", "resolvedModel": "claude-opus-4-8"},
            {"value": "claude-opus-4-7", "resolvedModel": "claude-opus-4-7"},
            {"value": "claude-sonnet-4-6", "resolvedModel": "claude-sonnet-4-6"},
            {"value": "opus[1m]", "resolvedModel": "claude-opus-5-5[1m]"},
          ],
        },
      );

      final provider = catalog.providers.providers.single;
      expect(provider.models.map((model) => model.id), [
        "claude-fable-5-1",
        "opus",
        "opus[1m]",
        "sonnet",
        "haiku",
      ]);
      expect(provider.defaultModelID, "opus");
      expect(catalog.catalogModelId(apiModel: "claude-opus-5-5"), "opus");
      expect(catalog.catalogModelId(apiModel: "claude-opus-4-8"), isNull, reason: "a hidden model has no picker id");
      expect(catalog.reportedModelsByModelId["opus"], "claude-opus-5-5");
      expect(
        catalog.reportedModelsByModelId["opus[1m]"],
        "claude-opus-5-5",
        reason: "Claude reports a 1M-context turn without the suffix",
      );
      expect(catalog.reportedModelsByModelId["sonnet"], "claude-sonnet-5");
      expect(catalog.reportsAlike(modelId: "opus[1m]", otherModelId: "opus"), isTrue);
      expect(catalog.reportsAlike(modelId: "opus", otherModelId: "sonnet"), isFalse);
      expect(catalog.reportsAlike(modelId: "opus", otherModelId: "unknown"), isFalse);
      for (final listed in ["opus", "opus[1m]", "claude-opus-5-5", "claude-opus-4-8", "claude-haiku-4-5"]) {
        expect(catalog.lacksModel(modelId: listed), isFalse, reason: listed);
      }
      for (final gone in ["claude-fable-4", "claude-opus-4-1", "claude-opus-4"]) {
        expect(catalog.lacksModel(modelId: gone), isTrue, reason: gone);
      }
    });

    test("filters malformed entries and falls back to the first model", () {
      final catalog = repository.map(
        skillNames: const {},
        handshake: {
          "commands": [
            {"description": "missing name"},
            "not an object",
          ],
          "models": [
            {"value": "sonnet", "resolvedModel": "claude-sonnet-test"},
            {"displayName": "missing value"},
          ],
        },
      );

      expect(catalog.commands, isEmpty);
      expect(catalog.providers.providers.single.defaultModelID, "sonnet");
      expect(catalog.providers.providers.single.models.single.name, "claude-sonnet-test");
    });

    test("omits the native /model, /effort and /fast commands the selection owns", () {
      final catalog = repository.map(
        skillNames: const {},
        handshake: {
          "commands": [
            {"name": "model", "description": "Set the AI model for Claude Code", "argumentHint": "[model]"},
            {"name": "effort", "description": "Set effort level for model usage", "argumentHint": "[low|medium|high]"},
            {"name": "fast", "description": "Toggle fast mode", "argumentHint": "[on|off]"},
            {"name": "review", "description": "Review changes"},
          ],
        },
      );

      expect(catalog.commands.map((command) => command.name), ["review"]);
    });

    test("returns agents but no provider for an empty model catalog", () {
      final catalog = repository.map(handshake: const {}, skillNames: const {});

      expect(catalog.agents.map((agent) => agent.name), ["Agent"]);
      expect(catalog.agents.every((agent) => agent.model == null), isTrue);
      expect(catalog.providers.providers, isEmpty);
      expect(catalog.commands, isEmpty);
      expect(catalog.lacksModel(modelId: "opus"), isFalse, reason: "without a list, no model is known to be gone");
    });

    test(
      "an unreadable skill file throws from the API and leaves the list unlabelled",
      () async {
        final project = Directory.systemTemp.createTempSync("claude-skills-");
        addTearDown(() => project.deleteSync(recursive: true));
        final skill = File("${project.path}/.claude/skills/deploy/SKILL.md")
          ..createSync(recursive: true)
          ..writeAsStringSync("---\nname: deploy\n---\n");
        Process.runSync("chmod", ["000", skill.path]);

        final api = ClaudeCommandFilesApi(environment: const {});
        await expectLater(api.readSkillNames(projectDirectory: project.path), throwsA(isA<FileSystemException>()));
        expect(await repository.readSkillNames(directory: project.path), isEmpty);
      },
      testOn: "!windows",
    );
  });
}
