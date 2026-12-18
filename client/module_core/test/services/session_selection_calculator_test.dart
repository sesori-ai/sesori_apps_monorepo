import "package:sesori_dart_core/src/services/session_selection_calculator.dart";
import "package:sesori_dart_core/src/testing/test_helpers.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _calculator = SessionSelectionCalculator();

ProviderInfo _provider({
  required String id,
  required Map<String, ProviderModel> models,
  String? defaultModelID,
}) => ProviderInfo(id: id, name: id, models: models, defaultModelID: defaultModelID);

ProviderModel _model({
  required String id,
  required String providerID,
  List<String> variants = const [],
  String? defaultVariant,
  bool isAvailable = true,
  FastModeSupport? fastMode,
}) => ProviderModel(
  fastMode: fastMode,
  id: id,
  providerID: providerID,
  name: id,
  variants: variants,
  defaultVariant: defaultVariant,
  family: null,
  isAvailable: isAvailable,
  releaseDate: null,
);

AgentInfo _agent({
  required String name,
  AgentModel? model,
  AgentMode mode = AgentMode.primary,
  bool hidden = false,
}) => AgentInfo(name: name, description: name, model: model, mode: mode, hidden: hidden);

void main() {
  group("SessionSelectionCalculator fast mode", () {
    final providers = [
      _provider(
        id: "anthropic",
        models: {
          "fast": _model(
            id: "fast",
            providerID: "anthropic",
            fastMode: const FastModeSupport.available(promptCacheTtlSeconds: 3600),
          ),
          "blocked": _model(
            id: "blocked",
            providerID: "anthropic",
            fastMode: const FastModeSupport.unavailable(reason: FastModeUnavailableReason.notOnPlan),
          ),
          "future": _model(id: "future", providerID: "anthropic", fastMode: const FastModeSupport.unknown()),
          "plain": _model(id: "plain", providerID: "anthropic"),
          "retired": _model(
            id: "retired",
            providerID: "anthropic",
            isAvailable: false,
            fastMode: const FastModeSupport.available(promptCacheTtlSeconds: 3600),
          ),
        },
      ),
    ];

    bool resolved(String modelID, {required bool requested}) => _calculator.resolvedFastMode(
      providers: providers,
      model: AgentModel(providerID: "anthropic", modelID: modelID, variant: null),
      requested: requested,
    );

    test("keeps the choice only while the model's fast mode is available", () {
      expect(resolved("fast", requested: true), isTrue);
      expect(resolved("fast", requested: false), isFalse);
    });

    test("forces fast mode off for models without available fast mode", () {
      expect(resolved("blocked", requested: true), isFalse);
      expect(resolved("future", requested: true), isFalse);
      expect(resolved("plain", requested: true), isFalse);
      expect(resolved("retired", requested: true), isFalse);
      expect(resolved("missing", requested: true), isFalse);
      expect(_calculator.resolvedFastMode(providers: providers, model: null, requested: true), isFalse);
    });

    test("a model the catalog no longer offers has no fast mode", () {
      expect(
        _calculator.fastModeSupport(
          providers: providers,
          model: const AgentModel(providerID: "anthropic", modelID: "retired", variant: null),
        ),
        isNull,
      );
    });
  });

  group("SessionSelectionCalculator selectable agents", () {
    test("hidden agents and sub-agents are not picker entries", () {
      final agents = [
        _agent(name: "build"),
        _agent(name: "secret", hidden: true),
        _agent(name: "helper", mode: AgentMode.subagent),
      ];

      expect(
        _calculator.selectableAgents(agents: agents).map((agent) => agent.name),
        ["build"],
      );
    });
  });

  group("SessionSelectionCalculator availability", () {
    final providers = [
      _provider(
        id: "anthropic",
        models: {
          "opus": _model(id: "opus", providerID: "anthropic", variants: ["high", "low"]),
          "retired": _model(id: "retired", providerID: "anthropic", variants: ["high"], isAvailable: false),
        },
      ),
    ];

    test("a model the backend marks unavailable is treated as absent", () {
      const retired = AgentModel(providerID: "anthropic", modelID: "retired", variant: null);

      expect(_calculator.isModelAvailable(providers: providers, model: retired), isFalse);
      expect(_calculator.availableVariants(providers: providers, model: retired), isEmpty);
    });

    test("an unknown model offers no variants", () {
      const unknown = AgentModel(providerID: "openai", modelID: "gpt", variant: null);

      expect(_calculator.availableVariants(providers: providers, model: unknown), isEmpty);
    });

    test("the backend's no-variant spelling is not a picker entry", () {
      final withNone = [
        _provider(
          id: "anthropic",
          models: {
            "opus": _model(id: "opus", providerID: "anthropic", variants: ["none", "high"]),
          },
        ),
      ];

      expect(
        _calculator
            .availableVariants(
              providers: withNone,
              model: const AgentModel(providerID: "anthropic", modelID: "opus", variant: null),
            )
            .map((variant) => variant.id),
        ["high"],
      );
    });
  });

  group("SessionSelectionCalculator catalog default", () {
    final providers = [
      _provider(id: "empty", models: const {}),
      _provider(
        id: "anthropic",
        defaultModelID: "opus",
        models: {
          "opus": _model(id: "opus", providerID: "anthropic", variants: ["high", "low"], defaultVariant: "low"),
        },
      ),
    ];

    test("takes the reported default, at the first variant candidate it offers", () {
      expect(
        _calculator.catalogDefault(providers: providers, variantCandidates: ["xhigh", "high"]),
        const AgentModel(providerID: "anthropic", modelID: "opus", variant: "high"),
      );
    });

    test("falls back to the model's default variant", () {
      expect(
        _calculator.catalogDefault(providers: providers, variantCandidates: [null]),
        const AgentModel(providerID: "anthropic", modelID: "opus", variant: "low"),
      );
    });

    test("is null when no provider has a model", () {
      expect(_calculator.catalogDefault(providers: [providers.first], variantCandidates: const []), isNull);
    });

    final hosted = _provider(
      id: "opencode",
      models: {"free": _model(id: "free", providerID: "opencode")},
    );

    test("a configured default on a later provider wins over the first provider's model", () {
      final configured = _provider(
        id: "router",
        defaultModelID: "test-oai",
        models: {
          "other": _model(id: "other", providerID: "router"),
          "test-oai": _model(id: "test-oai", providerID: "router"),
        },
      );
      expect(
        _calculator.catalogDefault(providers: [hosted, configured], variantCandidates: const []),
        const AgentModel(providerID: "router", modelID: "test-oai", variant: null),
      );
    });

    test("with no default reported, the first provider's model is used", () {
      final unflagged = _provider(
        id: "router",
        models: {"test-oai": _model(id: "test-oai", providerID: "router")},
      );
      expect(
        _calculator.catalogDefault(providers: [hosted, unflagged], variantCandidates: const []),
        const AgentModel(providerID: "opencode", modelID: "free", variant: null),
      );
    });

    test("an unavailable reported default does not win", () {
      final retired = _provider(
        id: "router",
        defaultModelID: "test-oai",
        models: {"test-oai": _model(id: "test-oai", providerID: "router", isAvailable: false)},
      );
      expect(
        _calculator.catalogDefault(providers: [hosted, retired], variantCandidates: const []),
        const AgentModel(providerID: "opencode", modelID: "free", variant: null),
      );
    });
  });

  group("SessionSelectionCalculator staged command", () {
    test("a command the backend stopped offering is dropped", () {
      expect(
        _calculator.resolveStagedCommand(
          commands: const [],
          staged: testCommandInfo(name: "review"),
        ),
        isNull,
      );
    });

    test("a staged command is re-read from the current catalog", () {
      final current = testCommandInfo(name: "review", template: "/review new");

      final resolved = _calculator.resolveStagedCommand(
        commands: [current],
        staged: testCommandInfo(name: "review", template: "/review old"),
      );

      expect(resolved?.template, "/review new");
    });

    test("nothing staged stays nothing", () {
      expect(
        _calculator.resolveStagedCommand(commands: [testCommandInfo(name: "review")], staged: null),
        isNull,
      );
    });
  });

  group("SessionSelectionCalculator reconcile", () {
    final providers = [
      _provider(
        id: "anthropic",
        models: {
          "opus": _model(id: "opus", providerID: "anthropic", variants: ["high", "low"]),
          "retired": _model(id: "retired", providerID: "anthropic", variants: ["high"], isAvailable: false),
        },
        defaultModelID: "opus",
      ),
    ];
    final agents = [_agent(name: "build"), _agent(name: "plan")];

    test("the first candidate the catalog still offers wins, and nulls are skipped", () {
      final resolved = _calculator.reconcile(
        agents: agents,
        providers: providers,
        agentNameCandidates: [null, "plan"],
        modelCandidates: [
          null,
          const AgentModel(providerID: "anthropic", modelID: "opus", variant: "low"),
        ],
        retainedModel: null,
      );

      expect(resolved.agentName, "plan");
      expect(resolved.model?.modelID, "opus");
      expect(resolved.model?.variant, "low");
    });

    test("an unset variant resolves to the model's declared default, not the first listed", () {
      final ranked = [
        _provider(
          id: "anthropic",
          models: {
            "opus": _model(
              id: "opus",
              providerID: "anthropic",
              variants: ["max", "high", "low"],
              defaultVariant: "high",
            ),
          },
          defaultModelID: "opus",
        ),
      ];

      final resolved = _calculator.reconcile(
        agents: agents,
        providers: ranked,
        agentNameCandidates: const [],
        modelCandidates: const [AgentModel(providerID: "anthropic", modelID: "opus", variant: null)],
        retainedModel: null,
      );

      expect(resolved.model?.variant, "high");
      expect(_calculator.defaultVariant(providers: ranked, model: resolved.model), "high");
    });

    test("a declared default the model does not offer falls back to the first listed", () {
      final stale = [
        _provider(
          id: "anthropic",
          models: {
            "opus": _model(id: "opus", providerID: "anthropic", variants: ["max", "low"], defaultVariant: "high"),
          },
        ),
      ];

      expect(
        _calculator.defaultVariant(
          providers: stale,
          model: const AgentModel(providerID: "anthropic", modelID: "opus", variant: null),
        ),
        "max",
      );
    });

    test("a withdrawn agent falls back to the first selectable one", () {
      final resolved = _calculator.reconcile(
        agents: agents,
        providers: providers,
        agentNameCandidates: ["deleted"],
        modelCandidates: const [],
        retainedModel: null,
      );

      expect(resolved.agentName, "build");
    });

    test("no selectable agent resolves to null rather than inventing one", () {
      final resolved = _calculator.reconcile(
        agents: [_agent(name: "helper", mode: AgentMode.subagent)],
        providers: providers,
        agentNameCandidates: ["helper"],
        modelCandidates: const [],
        retainedModel: null,
      );

      expect(resolved.agentName, isNull);
    });

    test("an unavailable candidate falls through to the catalog default", () {
      final resolved = _calculator.reconcile(
        agents: agents,
        providers: providers,
        agentNameCandidates: ["build"],
        modelCandidates: [const AgentModel(providerID: "anthropic", modelID: "retired", variant: null)],
        retainedModel: null,
      );

      expect(resolved.model?.modelID, "opus");
    });

    test("a retained model is adopted without catalog validation", () {
      const transcriptModel = AgentModel(providerID: "openai", modelID: "gpt-4.1", variant: null);

      final resolved = _calculator.reconcile(
        agents: agents,
        providers: providers,
        agentNameCandidates: ["build"],
        modelCandidates: const [],
        retainedModel: transcriptModel,
      );

      // A session imported from a terminal keeps running on what it ran on,
      // even when a retained provider cache does not list it.
      expect(resolved.model?.providerID, "openai");
      expect(resolved.model?.modelID, "gpt-4.1");
      expect(_calculator.availableVariants(providers: providers, model: resolved.model), isEmpty);
    });

    test("an unlisted retained model keeps the variant it carries as its only one", () {
      const sessionModel = AgentModel(providerID: "anthropic", modelID: "proxy-alias", variant: "high");

      final resolved = _calculator.reconcile(
        agents: agents,
        providers: providers,
        agentNameCandidates: ["build"],
        modelCandidates: const [],
        retainedModel: sessionModel,
      );

      expect(resolved.model, sessionModel);
      expect(_calculator.availableVariants(providers: providers, model: resolved.model).map((variant) => variant.id), [
        "high",
      ]);
    });

    test("a surviving candidate outranks the retained model", () {
      final resolved = _calculator.reconcile(
        agents: agents,
        providers: providers,
        agentNameCandidates: ["build"],
        modelCandidates: [const AgentModel(providerID: "anthropic", modelID: "opus", variant: null)],
        retainedModel: const AgentModel(providerID: "openai", modelID: "gpt-4.1", variant: null),
      );

      expect(resolved.model?.modelID, "opus");
    });

    test("the chosen agent's declared model is validated before it is adopted", () {
      final resolved = _calculator.reconcile(
        agents: [
          _agent(
            name: "build",
            model: const AgentModel(providerID: "anthropic", modelID: "retired", variant: null),
          ),
        ],
        providers: providers,
        agentNameCandidates: ["build"],
        modelCandidates: const [],
        retainedModel: null,
      );

      expect(resolved.model?.modelID, "opus");
    });

    test("a withdrawn variant resolves to the model's first, never to unset", () {
      final resolved = _calculator.reconcile(
        agents: agents,
        providers: providers,
        agentNameCandidates: ["build"],
        modelCandidates: [const AgentModel(providerID: "anthropic", modelID: "opus", variant: "gone")],
        retainedModel: null,
      );

      expect(resolved.model?.variant, "high");
    });
  });
}
