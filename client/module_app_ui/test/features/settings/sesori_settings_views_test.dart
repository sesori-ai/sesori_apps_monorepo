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
  sessionId: "s-seo",
  pause: null,
  retiredAt: null,
);
const _support = SesoriAgentSummary(
  id: "support",
  name: "Support",
  label: null,
  pluginId: "claude",
  sessionId: "s-support",
  pause: SesoriAgentPauseSummary(pausedAt: 0, reason: "waiting on your to-do"),
  retiredAt: null,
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

const _loadedAi = SesoriSettingsAi.loaded(
  ai: SesoriOrchestratorAi(
    sessionId: "sesori-session",
    pluginId: "claude",
    model: AgentModel(providerID: "anthropic", modelID: "opus-5.5", variant: "high"),
    accountId: "work",
    accounts: {
      "claude": [HarnessAccountSummary(id: "work", label: "Work", email: null)],
    },
  ),
  harnesses: _harnesses,
);

SesoriSettingsState _open({required SesoriCheckIns checkIns, required SesoriSettingsAi ai}) => SesoriSettingsState.open(
  profileName: "Main",
  pluginId: "claude",
  ai: ai,
  checkIns: checkIns,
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
  });

  Future<void> pump({required WidgetTester tester, required SesoriSettingsState state, required Widget child}) async {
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
        ai: _loadedAi,
      ),
      child: Scaffold(
        body: SesoriSettingsSection(onOpenCheckIns: () => openedCheckIns++, onOpenSkills: () {}),
      ),
    );

    expect(find.text("Sesori · Main"), findsOneWidget);
    expect(find.text("Every 2 hours"), findsOneWidget);
    await tester.tap(find.byKey(const Key("sesori-settings-check-ins")));
    expect(openedCheckIns, 1);
  });

  testWidgets("Sesori's AI row reads what Sesori runs on and opens its AI sheet", (tester) async {
    when(() => cubit.orchestratorBusy()).thenAnswer((_) => BehaviorSubject.seeded(false));
    when(() => cubit.loadModels(pluginId: any(named: "pluginId"))).thenAnswer((_) async => const []);
    await pump(
      tester: tester,
      state: _open(checkIns: const SesoriCheckIns.loading(), ai: _loadedAi),
      child: const Scaffold(body: SesoriSettingsSection(onOpenCheckIns: null, onOpenSkills: null)),
    );

    expect(find.text("Claude Code · opus-5.5 · High · Work"), findsOneWidget);
    // Desktop hosts neither page yet.
    expect(find.byKey(const Key("sesori-settings-check-ins")), findsNothing);
    expect(find.byKey(const Key("sesori-settings-skills")), findsNothing);

    await tester.tap(find.byKey(const Key("sesori-settings-ai")));
    await tester.pumpAndSettle();
    expect(find.text("Codex"), findsOneWidget);
    verify(() => cubit.loadModels(pluginId: "claude")).called(1);
  });

  for (final (ai, says) in [
    (const SesoriSettingsAi.olderBridge(), "Update Sesori on your computer to change this"),
    (const SesoriSettingsAi.loading(), "Loading Sesori's AI…"),
    (const SesoriSettingsAi.loadFailed(), "Could not load Sesori's AI. Trying again."),
  ]) {
    testWidgets("a tap on Sesori's AI row says why it does not open: $says", (tester) async {
      await pump(
        tester: tester,
        state: _open(checkIns: const SesoriCheckIns.loading(), ai: ai),
        child: Scaffold(
          body: SesoriSettingsSection(onOpenCheckIns: () {}, onOpenSkills: () {}),
        ),
      );
      expect(find.text("Claude Code"), findsOneWidget);

      await tester.tap(find.byKey(const Key("sesori-settings-ai")));
      await tester.pumpAndSettle();
      expect(find.text(says), findsOneWidget);
      verifyNever(() => cubit.loadModels(pluginId: any(named: "pluginId")));
    });
  }

  testWidgets("the Sesori section shows nothing while no profile is open", (tester) async {
    await pump(
      tester: tester,
      state: const SesoriSettingsState.closed(),
      child: Scaffold(
        body: SesoriSettingsSection(onOpenCheckIns: () {}, onOpenSkills: () {}),
      ),
    );

    expect(find.byKey(const Key("sesori-settings-check-ins")), findsNothing);
  });

  testWidgets("check-ins step through their intervals and limits, and the window switches off", (tester) async {
    await pump(
      tester: tester,
      state: _open(
        checkIns: const SesoriCheckIns.loaded(settings: CheckInSettings.defaults, problem: null),
        ai: _loadedAi,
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
        ai: _loadedAi,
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
      state: _open(checkIns: const SesoriCheckIns.loadFailed(), ai: _loadedAi),
      child: checkInsView,
    );

    await tester.tap(find.text("Retry"));
    verify(() => cubit.refresh()).called(1);
  });

  testWidgets("skills group by who loads them, each with who learned it, and open the agent", (tester) async {
    final opened = <String>[];
    await pump(
      tester: tester,
      state: _open(checkIns: const SesoriCheckIns.loading(), ai: _loadedAi),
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
