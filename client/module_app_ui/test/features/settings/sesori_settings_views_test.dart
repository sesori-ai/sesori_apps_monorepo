import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockSesoriSettingsCubit() extends MockCubit<SesoriSettingsState> implements SesoriSettingsCubit;

const _seo = SesoriAgentSummary(
  id: "seo",
  name: "SEO",
  label: null,
  pluginId: "claude",
  sessionNumber: 1,
  sessionId: "s-seo",
  pause: null,
  retiredAt: null,
  outage: null,
);
const _support = SesoriAgentSummary(
  id: "support",
  name: "Support",
  label: null,
  pluginId: "claude",
  sessionNumber: 1,
  sessionId: "s-support",
  pause: SesoriAgentPauseSummary(pausedAt: 0, reason: "waiting on your to-do"),
  retiredAt: null,
  outage: null,
);

SesoriSkill _skill({required String name, required String? learnedBy}) => SesoriSkill(
  id: name,
  name: name,
  description: "",
  audience: const SesoriSkillAudience.sesori(),
  learnedByAgentId: learnedBy,
  createdAt: DateTime(2026, 12, 2).millisecondsSinceEpoch,
  text: "",
);

final _console = _skill(name: "Search Console", learnedBy: "seo");
final _updates = _skill(name: "Weekly updates", learnedBy: null);
final _handOff = _skill(name: "Handing out work", learnedBy: "gone");

const _harnesses = [
  SesoriEligibleHarness(pluginId: "claude", name: "Claude Code", available: true, unavailableReason: null),
  SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null),
];

const _readyAi = SesoriSettingsAi.ready(agentId: "sesori", projectId: "scratch", harnesses: _harnesses);

const _opus = AgentModel(providerID: "anthropic", modelID: "opus-5.5", variant: "high");
const _sonnet = AgentModel(providerID: "anthropic", modelID: "sonnet-5", variant: null);

/// Sesori's AI state and queue, as [SesoriAiWriteService] builds it, reading
/// through [read].
SesoriAiWrites _writes({required Future<SesoriAiRead?> Function() read}) => SesoriAiWrites(
  read: ({required known}) => read(),
  loadModels: ({required projectId, required pluginId}) async => const [
    ProviderInfo(
      id: "anthropic",
      name: "Anthropic",
      defaultModelID: null,
      models: {
        "opus-5.5": ProviderModel(
          id: "opus-5.5",
          providerID: "anthropic",
          name: "Opus 5.5",
          variants: ["high"],
          defaultVariant: null,
          family: null,
          fastMode: null,
          releaseDate: null,
        ),
      },
    ),
  ],
  setModel: ({required model}) async => true,
  setAccount: ({required accountId}) async => AgentAccountSwitchOutcome.done,
  move: ({required pluginId, required model, required accountId}) async => const AgentHarnessSwitchNotDone(
    outcome: AgentHarnessSwitchOutcome.failed,
  ),
);

Future<SesoriAiRead?> _readOpus() async => (
  sessionId: "sesori-session",
  sessionNumber: 1,
  projectId: "scratch",
  pluginId: "claude",
  model: _opus,
  accountId: "work",
);

SesoriSettingsState _open({
  required SesoriCheckIns checkIns,
  required SesoriSettingsAi ai,
  bool supportsAddedMcpServers = true,
}) => SesoriSettingsState.open(
  profileName: "Main",
  pluginId: "claude",
  ai: ai,
  checkIns: checkIns,
  supportsAddedMcpServers: supportsAddedMcpServers,
  agents: SesoriSettingsAgents.loaded(
    skills: SesoriProfileSkills(
      agents: const [_seo, _support],
      everyone: [_updates, _console],
      sesoriOnly: [_handOff],
      byAgent: {
        "seo": [_console],
      },
    ),
  ),
);

void main() {
  late _MockSesoriSettingsCubit cubit;

  setUpAll(() => registerFallbackValue(CheckInSettings.defaults));

  setUp(() {
    cubit = _MockSesoriSettingsCubit();
    when(() => cubit.refresh()).thenAnswer((_) async {});
    when(() => cubit.loadAccounts()).thenAnswer(
      (_) async => {
        "claude": const [HarnessAccountSummary(id: "work", label: "Work", email: null)],
        "codex": const <HarnessAccountSummary>[],
      },
    );
  });

  Future<GoRouter> pump({
    required WidgetTester tester,
    required SesoriSettingsState state,
    required Widget child,
  }) async {
    whenListen(cubit, const Stream<SesoriSettingsState>.empty(), initialState: state);
    final connectionService = MockConnectionService();
    when(() => connectionService.status)
        .thenAnswer((_) => BehaviorSubject.seeded(const ConnectionStatus.disconnected()));
    when(() => connectionService.currentStatus).thenReturn(const ConnectionStatus.disconnected());
    final router = GoRouter(
      routes: [
        GoRoute(
          path: "/",
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<SesoriSettingsCubit>.value(value: cubit),
              RepositoryProvider<ConnectionService>.value(value: connectionService),
            ],
            child: child,
          ),
        ),
        GoRoute(
          path: "/other",
          builder: (_, _) => const Scaffold(body: Text("Other page")),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  final checkInsView = CheckInsSettingsView(
    chrome: SettingsPageOwnBar(title: "Check-ins", connectionBanner: null),
    onOpenAgent: ({required agent}) {},
  );

  testWidgets("the Sesori section names the harness and the check-in rhythm, and opens its pages", (tester) async {
    var openedCheckIns = 0;
    await pump(
      tester: tester,
      state: _open(
        checkIns: const SesoriCheckIns.loaded(settings: CheckInSettings.defaults, problem: null),
        ai: _readyAi,
      ),
      child: Scaffold(
        body: SesoriSettingsSection(
          onOpenCheckIns: () => openedCheckIns++,
          onOpenSkills: () {},
          onOpenMcpServers: () {},
          aiWritesOf: ({required agentId}) => _writes(read: _readOpus),
          loadModels: ({required projectId, required pluginId}) async => const [],
        ),
      ),
    );

    expect(find.text("Sesori · Main"), findsOneWidget);
    expect(find.text("Every 2 hours"), findsOneWidget);
    await tester.tap(find.byKey(const Key("sesori-settings-check-ins")));
    expect(openedCheckIns, 1);
  });

  for (final supported in [true, false]) {
    testWidgets("the MCP servers row ${supported ? "opens its page" : "says to update an older computer"}", (
      tester,
    ) async {
      var opened = 0;
      await pump(
        tester: tester,
        state: _open(
          checkIns: const SesoriCheckIns.loading(),
          ai: _readyAi,
          supportsAddedMcpServers: supported,
        ),
        child: Scaffold(
          body: SesoriSettingsSection(
            onOpenCheckIns: () {},
            onOpenSkills: () {},
            onOpenMcpServers: () => opened++,
            aiWritesOf: ({required agentId}) => _writes(read: _readOpus),
            loadModels: ({required projectId, required pluginId}) async => const [],
          ),
        ),
      );
      const update = "Update Sesori on your computer to use this";
      expect(find.text(update), supported ? findsNothing : findsOneWidget);

      await tester.tap(find.byKey(const Key("sesori-settings-mcp-servers")));
      await tester.pump(const Duration(milliseconds: 500));
      expect(opened, supported ? 1 : 0);
      expect(find.text(update), supported ? findsNothing : findsNWidgets(2));
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });
  }

  group("Sesori's AI row", () {
    late List<({String projectId, String pluginId})> modelLoads;

    setUp(() {
      modelLoads = [];
      when(() => cubit.orchestratorBusy()).thenAnswer((_) => BehaviorSubject.seeded(false));
    });

    Future<GoRouter> pumpRow({
      required WidgetTester tester,
      required SesoriSettingsAi ai,
      required SesoriAiWrites writes,
      List<String>? writesAskedFor,
    }) => pump(
      tester: tester,
      state: _open(checkIns: const SesoriCheckIns.loading(), ai: ai),
      child: Scaffold(
        body: SesoriSettingsSection(
          onOpenCheckIns: () {},
          onOpenSkills: () {},
          onOpenMcpServers: () {},
          aiWritesOf: ({required agentId}) {
            writesAskedFor?.add(agentId);
            return writes;
          },
          loadModels: ({required projectId, required pluginId}) async {
            modelLoads.add((projectId: projectId, pluginId: pluginId));
            return const [];
          },
        ),
      ),
    );

    testWidgets("reads Sesori's queue and opens the AI sheet from it, with models of Sesori's project", (tester) async {
      final asked = <String>[];
      await pumpRow(
        tester: tester,
        ai: _readyAi,
        writes: _writes(read: _readOpus),
        writesAskedFor: asked,
      );

      expect(asked.toSet(), {"sesori"});
      expect(find.text("Claude Code · Opus 5.5 · High · Work"), findsOneWidget);

      await tester.tap(find.byKey(const Key("sesori-settings-ai")));
      await tester.pumpAndSettle();
      expect(find.text("Codex"), findsOneWidget);
      expect(modelLoads, contains((projectId: "scratch", pluginId: "claude")));
    });

    testWidgets("a pick made on Sesori's agent page, through the same queue, shows on the row", (tester) async {
      final writes = _writes(read: _readOpus);
      await pumpRow(tester: tester, ai: _readyAi, writes: writes);

      await writes.writeModel(pluginId: "claude", model: _sonnet);
      await tester.pumpAndSettle();
      expect(find.text("Claude Code · sonnet-5 · Work"), findsOneWidget);
    });

    testWidgets("a second tap while the first one reads opens no second sheet", (tester) async {
      var reads = 0;
      var read = Completer<SesoriAiRead?>();
      final writes = _writes(
        read: () {
          reads++;
          return read.future;
        },
      );
      await pumpRow(tester: tester, ai: _readyAi, writes: writes);
      // The row's own first read fails, so a tap reads again.
      read.complete(null);
      await tester.pumpAndSettle();
      read = Completer();

      await tester.tap(find.byKey(const Key("sesori-settings-ai")));
      await tester.tap(find.byKey(const Key("sesori-settings-ai")));
      await tester.pump();
      expect(reads, 2);
      read.complete(await _readOpus());
      await tester.pumpAndSettle();
      expect(find.text("Codex"), findsOneWidget);
    });

    testWidgets("nothing shows once Settings is no longer on top when the read lands", (tester) async {
      var read = Completer<SesoriAiRead?>();
      final router = await pumpRow(
        tester: tester,
        ai: _readyAi,
        writes: _writes(read: () => read.future),
      );
      read.complete(null);
      await tester.pumpAndSettle();
      read = Completer();

      await tester.tap(find.byKey(const Key("sesori-settings-ai")));
      await tester.pump();
      unawaited(router.push("/other"));
      await tester.pumpAndSettle();
      read.complete(null);
      await tester.pumpAndSettle();

      expect(find.text("Other page"), findsOneWidget);
      expect(find.text("Couldn't load Sesori's AI settings. Try again."), findsNothing);
      expect(find.text("Codex"), findsNothing);
    });

    for (final (ai, says) in [
      (_readyAi, "Couldn't load Sesori's AI settings. Try again."),
      (const SesoriSettingsAi.missing(), "Couldn't load Sesori's AI settings. Try again."),
      (const SesoriSettingsAi.olderBridge(), "Update Sesori on your computer to change this"),
    ]) {
      testWidgets("a tap says why the sheet does not open: ${ai.runtimeType}", (tester) async {
        await pumpRow(
          tester: tester,
          ai: ai,
          writes: _writes(read: () async => null),
        );
        expect(find.text("Claude Code"), findsOneWidget);

        await tester.tap(find.byKey(const Key("sesori-settings-ai")));
        await tester.pumpAndSettle();
        expect(find.text(says), findsOneWidget);
        expect(modelLoads, isEmpty);
      });
    }
  });

  testWidgets("the Sesori section shows nothing while no profile is open", (tester) async {
    await pump(
      tester: tester,
      state: const SesoriSettingsState.closed(),
      child: Scaffold(
        body: SesoriSettingsSection(
          onOpenCheckIns: () {},
          onOpenSkills: () {},
          onOpenMcpServers: () {},
          aiWritesOf: ({required agentId}) => _writes(read: _readOpus),
          loadModels: ({required projectId, required pluginId}) async => const [],
        ),
      ),
    );

    expect(find.byKey(const Key("sesori-settings-check-ins")), findsNothing);
  });

  testWidgets("check-ins step through their intervals and limits, and the window switches off", (tester) async {
    await pump(
      tester: tester,
      state: _open(
        checkIns: const SesoriCheckIns.loaded(settings: CheckInSettings.defaults, problem: null),
        ai: _readyAi,
      ),
      child: checkInsView,
    );

    expect(find.text("2 hours"), findsOneWidget);
    expect(find.text("24 a day"), findsOneWidget);
    expect(find.text("From"), findsOneWidget);
    expect(find.text("Until"), findsOneWidget);

    await tester.tap(find.bySemanticsLabel("Check in less often"));
    verify(
      () => cubit.editCheckIns(settings: CheckInSettings.defaults.copyWith(cadenceMinutes: 240)),
    ).called(1);

    await tester.tap(find.bySemanticsLabel("Lower the daily limit"));
    verify(() => cubit.editCheckIns(settings: CheckInSettings.defaults.copyWith(dailyCheckInCap: 12))).called(1);

    await tester.tap(find.byKey(const Key("check-ins-only-between")));
    verify(() => cubit.editCheckIns(settings: CheckInSettings.defaults.copyWith(quietHours: null))).called(1);

    await tester.ensureVisible(find.byKey(const Key("check-ins-continue-after-limit")));
    await tester.tap(find.byKey(const Key("check-ins-continue-after-limit")));
    verify(
      () => cubit.editCheckIns(settings: CheckInSettings.defaults.copyWith(autoContinueAfterQuota: false)),
    ).called(1);
  });

  testWidgets("check-ins say why a change did not stick, and how each agent runs", (tester) async {
    await pump(
      tester: tester,
      state: _open(
        checkIns: const SesoriCheckIns.loaded(
          settings: CheckInSettings.defaults,
          problem: SesoriCheckInsProblem.saveFailed,
        ),
        ai: _readyAi,
      ),
      child: checkInsView,
    );

    expect(find.text("Couldn't save. Your last saved settings are back."), findsOneWidget);
    expect(find.text("Running"), findsOneWidget);
    expect(find.text("Paused by itself · waiting on your to-do"), findsOneWidget);
  });

  testWidgets("a failed check-in load retries", (tester) async {
    await pump(
      tester: tester,
      state: _open(checkIns: const SesoriCheckIns.loadFailed(), ai: _readyAi),
      child: checkInsView,
    );

    await tester.tap(find.text("Retry"));
    verify(() => cubit.refresh()).called(1);
  });

  testWidgets("skills group by who loads them, each with who learned it, and open the agent", (tester) async {
    final opened = <String>[];
    await pump(
      tester: tester,
      state: _open(checkIns: const SesoriCheckIns.loading(), ai: _readyAi),
      child: SkillsSettingsView(
        chrome: SettingsPageOwnBar(title: "Skills", connectionBanner: null),
        onOpenAgent: ({required agent}) => opened.add(agent.id),
      ),
    );

    expect(find.text("Everyone · Sesori and all agents"), findsOneWidget);
    expect(find.text("Sesori only"), findsOneWidget);
    expect(find.text("Weekly updates"), findsOneWidget);
    expect(find.textContaining("Learned by SEO · "), findsOneWidget);
    expect(find.textContaining("Learned by Sesori · "), findsOneWidget);
    expect(find.textContaining("Learned by a removed agent · "), findsOneWidget);
    expect(find.text("SEO · 1 skill"), findsOneWidget);
    expect(find.textContaining("Newest: Search Console · "), findsOneWidget);
    // An agent with no skills gets no row.
    expect(find.byKey(const ValueKey("skills-agent-support")), findsNothing);

    await tester.tap(find.byKey(const ValueKey("skills-agent-seo")));
    expect(opened, ["seo"]);
  });
}
