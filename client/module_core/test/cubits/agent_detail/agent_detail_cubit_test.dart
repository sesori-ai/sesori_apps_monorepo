import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/foundation/models/session_options/session_options_request_mode.dart";
import "package:sesori_dart_core/src/repositories/models/session_options_repository_result.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../services/session_interaction_calculator_test.dart" show managementFixture;
import "../agents/sesori_agents_fixtures.dart";

final _seo = agentSummary(id: "seo", pause: null);

SesoriWorkItem _item({required String id, required SesoriWorkItemState state}) => SesoriWorkItem(
  id: id,
  name: id,
  summary: null,
  details: null,
  subtasks: const [],
  createdAt: 1,
  updatedAt: 1,
  state: state,
);

final _open = _item(id: "open", state: const SesoriWorkItemState.open());
final _blocked = _item(
  id: "blocked",
  state: const SesoriWorkItemState.blocked(
    reason: "Waiting for the pick",
    blockedAt: 3,
    until: SesoriWorkUnblock.sesoriDecides(),
    waitsOnSesori: true,
  ),
);
final _done = _item(id: "done", state: const SesoriWorkItemState.completed(completedAt: 5, note: null));
final _seoDuty = calendarDuty(id: "monday", owner: "seo", nextDueAt: 10, label: null);

const _seoWatch = SessionPullRequestWatch(
  repository: "octo/site",
  number: 4,
  title: "Add the sitemap",
  url: "https://github.com/octo/site/pull/4",
  autoMerge: false,
  status: PullRequestWatchStatus.waiting(),
);
const _sesoriWatch = SessionPullRequestWatch(
  repository: "octo/site",
  number: 5,
  title: "Bump deps",
  url: "https://github.com/octo/site/pull/5",
  autoMerge: true,
  status: PullRequestWatchStatus.ready(),
);
const _seoPullRequest = SesoriPullRequest(
  watch: _seoWatch,
  owner: SesoriPullRequestOwner.agent(agentId: "seo", name: "SEO"),
  sessionId: "seo-session",
  otherSessionIds: [],
);

PullRequestWatchListItem _listed({required String sessionId, required SessionPullRequestWatch watch}) =>
    PullRequestWatchListItem(sessionId: sessionId, sessionTitle: null, projectId: "scratch", watch: watch);

const _report = SessionWakeUp(
  id: "w1",
  nextDueAt: 20,
  label: "Send the weekly report",
  repeats: true,
  runsCommand: false,
);
const _recheck = SessionWakeUp(id: "w2", nextDueAt: 30, label: "Recheck the crawl", repeats: false, runsCommand: true);

const _astra = AgentModel(providerID: "openai", modelID: "gpt-6.3-astra", variant: "high");

const _codex = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null);
const _claude = SesoriEligibleHarness(pluginId: "claude", name: "Claude", available: true, unavailableReason: null);

const _skills = SesoriAgentSkills(instructions: "Keep reports short.", own: [], shared: []);

const _merged = SesoriAgentWorktree(
  id: "wt-merged",
  path: "/worktrees/repo/merged",
  branch: "feat/merged",
  verdict: SesoriAgentWorktreeVerdict.removable,
);

const _dirty = SesoriAgentWorktree(
  id: "wt-dirty",
  path: "/worktrees/repo/dirty",
  branch: "feat/dirty",
  verdict: SesoriAgentWorktreeVerdict.uncommittedChanges,
);

class _MockSessionAbortService() extends Mock implements SessionAbortService;

void main() {
  late _MockSessionAbortService abortService;
  late ComposerDraftRepository drafts;
  late MockSesoriProfileService profileService;
  late MockAgentsRepository agentsRepository;
  late MockCalendarRepository calendarRepository;
  late MockPullRequestWatchRepository pullRequestWatchRepository;
  late MockSessionRepository sessionRepository;
  late PublishSubject<SseEvent> events;
  late MockSseEventTracker sseEventTracker;
  late MockConnectionService connectionService;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ConnectionStatus> status;
  late MockPluginManagementService pluginManagement;

  /// What the agent runs on and its write queue, shared by every page a test
  /// opens, as the app shares them.
  SesoriAiWriteService? aiWriteService;
  late SesoriAiWrites aiWrites;

  AgentDetailCubit createCubit({PluginManagementService? pluginManagementService}) {
    final agentsService = SesoriAgentsService(
      agentsRepository: agentsRepository,
      calendarRepository: calendarRepository,
      pullRequestWatchRepository: pullRequestWatchRepository,
      sessionRepository: sessionRepository,
      pluginManagementService: pluginManagementService ?? pluginManagement,
      profileService: profileService,
      connectionService: MockConnectionService(),
    );
    final service = aiWriteService ??= SesoriAiWriteService(
      agentsService: agentsService,
      connectionService: connectionService,
    );
    aiWrites = service.of(target: "seo");
    final cubit = AgentDetailCubit(
      agentId: "seo",
      profileService: profileService,
      agentsService: agentsService,
      sseEventTracker: sseEventTracker,
      connectionService: connectionService,
      stopService: AgentStopService(
        abortService: abortService,
        sessionRepository: sessionRepository,
        composerDraftRepository: drafts,
      ),
      aiWriteService: service,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  setUp(() {
    aiWriteService = null;
    abortService = _MockSessionAbortService();
    drafts = inMemoryComposerDraftRepository();
    pluginManagement = stubbedPluginManagementService();
    profileService = MockSesoriProfileService();
    agentsRepository = MockAgentsRepository();
    calendarRepository = MockCalendarRepository();
    pullRequestWatchRepository = MockPullRequestWatchRepository();
    sessionRepository = MockSessionRepository();
    when(() => sessionRepository.getSession(sessionId: "seo-session")).thenAnswer(
      (_) async => ApiResponse.success(
        testSession(id: "seo-session", pluginId: "codex").copyWith(
          wakeUps: const [_report, _recheck],
          promptDefaults: const SessionPromptDefaults(agent: null, model: _astra, fastMode: false),
        ),
      ),
    );
    when(
      () => sessionRepository.loadSessionOptions(
        projectId: any(named: "projectId"),
        pluginId: any(named: "pluginId"),
        mode: SessionOptionsRequestMode.dynamic,
      ),
    ).thenAnswer(
      (_) async => SessionOptionsRepositoryAvailable(
        catalog: SessionOptionsCatalog(
          agents: const <AgentInfo>[],
          providers: [
            for (final (provider, id, name) in [
              ("openai", "gpt-6.3-astra", "GPT-6.3 Astra"),
              ("anthropic", "opus", "Opus 5.6"),
            ])
              ProviderInfo(
                id: provider,
                name: provider,
                defaultModelID: null,
                models: {
                  id: ProviderModel(
                    id: id,
                    providerID: provider,
                    name: name,
                    variants: const [],
                    defaultVariant: null,
                    family: null,
                    fastMode: null,
                    releaseDate: null,
                  ),
                },
              ),
          ],
          providersConnectedOnly: true,
          commands: const <CommandInfo>[],
          lastUsedPromptDefaults: null,
        ),
        isStale: false,
      ),
    );
    events = PublishSubject();
    sseEventTracker = MockSseEventTracker();
    connectionService = MockConnectionService();
    computer = BehaviorSubject.seeded(readyComputer(profile: mainProfile));
    status = BehaviorSubject.seeded(connectedStatus());
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => connectionService.events).thenAnswer((_) => events.stream);
    when(() => pullRequestWatchRepository.listProfileWatches(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success([
        _listed(sessionId: "seo-session", watch: _seoWatch),
        _listed(sessionId: "sesori-session", watch: _sesoriWatch),
      ]),
    );
    when(() => agentsRepository.listAgents(profileId: "main")).thenAnswer((_) async => ApiResponse.success([_seo]));
    when(() => agentsRepository.listAgents(profileId: "work")).thenAnswer((_) async => ApiResponse.success([]));
    when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriAgentList(agents: [_seo], supportsSetModel: true, harnesses: [_codex, _claude], orchestratorOutage: null),
      ),
    );
    when(
      () => agentsRepository.loadAgentList(profileId: "work"),
    ).thenAnswer(
      (_) async =>
          ApiResponse.success(const SesoriAgentList(agents: [], supportsSetModel: true, orchestratorOutage: null)),
    );
    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success([_open, _blocked, _done]));
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success(_skills));
    when(
      () => agentsRepository.loadWorktrees(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success(const [_merged, _dirty]));
    when(() => calendarRepository.loadCalendar(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriCalendar(
          from: 0,
          until: 100,
          duties: [
            calendarDuty(id: "other", owner: "billing", nextDueAt: 10, label: null),
            _seoDuty,
          ],
          occurrences: const [],
        ),
      ),
    );
  });

  tearDown(() async {
    await computer.close();
    await status.close();
    await events.close();
    await sseEventTracker.onDispose();
  });

  test("loads the agent's talk, work split into open, blocked and done, its duties and skills", () async {
    final cubit = createCubit();
    expect(cubit.state, const AgentDetailState.loading());
    await pumpEventQueue();

    expect(
      cubit.state,
      AgentDetailState.loaded(
        agent: _seo,
        projectId: "project-1",
        ai: (
          current: (pluginId: "codex", model: _astra, accountId: null),
          modelName: "GPT-6.3 Astra",
          accountPending: false,
          moving: false,
        ),
        account: null,
        canSetModel: true,
        accounts: const {},
        harnesses: const [_codex, _claude],
        activity: const SesoriAgentActivity.idle(),
        openItems: [_open],
        blockedItems: [_blocked],
        doneItems: [_done],
        wakeUps: const [_report, _recheck],
        pullRequests: const [_seoPullRequest],
        recurring: [_seoDuty],
        skills: _skills,
        worktrees: const [_merged, _dirty],
      ),
    );
  });

  test("labels the session's account once the harness snapshots list it after the page loaded", () async {
    when(() => sessionRepository.getSession(sessionId: "seo-session")).thenAnswer(
      (_) async => ApiResponse.success(testSession(id: "seo-session", pluginId: "codex").copyWith(accountId: "work")),
    );
    final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(const PluginManagementLoadResult.loading());
    addTearDown(snapshots.close);
    final management = MockPluginManagementService();
    when(() => management.snapshots).thenAnswer((_) => snapshots);
    final cubit = createCubit(pluginManagementService: management);
    await pumpEventQueue();
    expect(cubit.state, isA<AgentDetailLoaded>().having((state) => state.account, "account", isNull));

    const work = HarnessAccountSummary(id: "work", label: "Work", email: null);
    snapshots.add(
      managementFixture(
        pluginId: "codex",
        setup: PluginSetupState.ready,
        runtime: PluginRuntimeState.active,
        accounts: const [work],
      ),
    );
    await pumpEventQueue();
    expect(cubit.state, isA<AgentDetailLoaded>().having((state) => state.account, "account", work));
  });

  test("loads the worktrees once when the page opens and again on a pull to refresh, not on every turn", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    verify(
      () => agentsRepository.loadWorktrees(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).called(1);

    await cubit.refresh();
    await pumpEventQueue();
    verify(
      () => agentsRepository.loadWorktrees(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).called(1);
  });

  test("a removed worktree leaves the list, a kept one says why, and a failed remove reloads the list", () async {
    when(
      () => agentsRepository.removeWorktree(
        computer: any(named: "computer"),
        agentId: "seo",
        worktreeId: "wt-dirty",
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        const SesoriAgentWorktreeRemoval(verdict: SesoriAgentWorktreeVerdict.uncommittedChanges),
      ),
    );
    when(
      () => agentsRepository.removeWorktree(
        computer: any(named: "computer"),
        agentId: "seo",
        worktreeId: "wt-merged",
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        const SesoriAgentWorktreeRemoval(verdict: SesoriAgentWorktreeVerdict.removable),
      ),
    );
    final cubit = createCubit();
    await pumpEventQueue();

    expect(
      await cubit.removeWorktree(worktreeId: "wt-dirty"),
      isA<AgentWorktreeRemoveAnswered>().having(
        (outcome) => outcome.verdict,
        "verdict",
        SesoriAgentWorktreeVerdict.uncommittedChanges,
      ),
    );
    expect((cubit.state as AgentDetailLoaded).worktrees, const [_merged, _dirty]);

    expect(
      await cubit.removeWorktree(worktreeId: "wt-merged"),
      isA<AgentWorktreeRemoveAnswered>().having(
        (outcome) => outcome.verdict,
        "verdict",
        SesoriAgentWorktreeVerdict.removable,
      ),
    );
    expect((cubit.state as AgentDetailLoaded).worktrees, const [_dirty]);

    when(
      () => agentsRepository.removeWorktree(
        computer: any(named: "computer"),
        agentId: "seo",
        worktreeId: "wt-dirty",
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    when(
      () => agentsRepository.loadWorktrees(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success(const []));
    expect(await cubit.removeWorktree(worktreeId: "wt-dirty"), isA<AgentWorktreeRemoveFailed>());
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).worktrees, isEmpty);
  });

  test("two removals answered in reverse order leave both rows gone", () async {
    final first = Completer<ApiResponse<SesoriAgentWorktreeRemoval>>();
    when(
      () => agentsRepository.removeWorktree(
        computer: any(named: "computer"),
        agentId: "seo",
        worktreeId: "wt-merged",
      ),
    ).thenAnswer((_) => first.future);
    when(
      () => agentsRepository.removeWorktree(
        computer: any(named: "computer"),
        agentId: "seo",
        worktreeId: "wt-dirty",
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(const SesoriAgentWorktreeRemoval(verdict: SesoriAgentWorktreeVerdict.removable)),
    );
    final cubit = createCubit();
    await pumpEventQueue();

    final slow = cubit.removeWorktree(worktreeId: "wt-merged");
    await cubit.removeWorktree(worktreeId: "wt-dirty");
    expect((cubit.state as AgentDetailLoaded).worktrees, const [_merged]);
    first.complete(
      ApiResponse.success(const SesoriAgentWorktreeRemoval(verdict: SesoriAgentWorktreeVerdict.removable)),
    );
    await slow;

    expect((cubit.state as AgentDetailLoaded).worktrees, isEmpty);
  });

  test("sets the agent's model and shows it, or says it could not", () async {
    const low = AgentModel(providerID: "openai", modelID: "gpt-6.3-astra", variant: "low");
    when(
      () => agentsRepository.setModel(
        computer: any(named: "computer"),
        agentId: "seo",
        model: low,
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(const SessionPromptDefaults(agent: null, model: low, fastMode: false)),
    );
    final cubit = createCubit();
    await pumpEventQueue();

    expect(await aiWrites.writeModel(pluginId: "codex", model: low), isTrue);
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).ai?.current.model, low);

    when(
      () => agentsRepository.setModel(
        computer: any(named: "computer"),
        agentId: "seo",
        model: _astra,
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    expect(await aiWrites.writeModel(pluginId: "codex", model: _astra), isFalse);
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).ai?.current.model, low);
  });

  test("moves the agent to another harness and shows its new session, or says why it could not", () async {
    final moved = _seo.copyWith(pluginId: "claude", sessionId: "seo-moved", sessionNumber: 2);
    when(
      () => agentsRepository.setHarness(
        computer: any(named: "computer"),
        agentId: "seo",
        pluginId: "claude",
        model: null,
        accountId: "work",
      ),
    ).thenAnswer((_) async {
      when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
        (_) async => ApiResponse.success(
          SesoriAgentList(
            agents: [moved],
            supportsSetModel: true,
            harnesses: [_codex, _claude],
            orchestratorOutage: null,
          ),
        ),
      );
      return AgentHarnessSwitched(agent: moved);
    });
    when(() => sessionRepository.getSession(sessionId: "seo-moved")).thenAnswer(
      (_) async => ApiResponse.success(testSession(id: "seo-moved", pluginId: "claude").copyWith(accountId: "work")),
    );
    final cubit = createCubit();
    await pumpEventQueue();

    expect(
      await aiWrites.writeMove(pluginId: "codex", to: (pluginId: "claude", model: null, accountId: "work")),
      AgentHarnessSwitchOutcome.done,
    );
    await pumpEventQueue();
    final loaded = cubit.state as AgentDetailLoaded;
    expect(loaded.agent, moved);
    // Its new session has no wake-ups and runs the harness's default model.
    expect(loaded.wakeUps, isEmpty);
    expect(loaded.ai?.current, (pluginId: "claude", model: null, accountId: "work"));

    when(
      () => agentsRepository.setHarness(
        computer: any(named: "computer"),
        agentId: "seo",
        pluginId: "codex",
        model: _astra,
        accountId: null,
      ),
    ).thenAnswer((_) async => const AgentHarnessSwitchNotDone(outcome: AgentHarnessSwitchOutcome.refused));
    expect(
      await aiWrites.writeMove(pluginId: "claude", to: (pluginId: "codex", model: _astra, accountId: null)),
      AgentHarnessSwitchOutcome.refused,
    );
    expect((cubit.state as AgentDetailLoaded).agent, moved);
  });

  group("the reviewer's case: a move's result doesn't hang on the page loading again", () {
    const opus = AgentModel(providerID: "anthropic", modelID: "opus", variant: null);
    const claudeWork = HarnessAccountSummary(id: "claude-work", label: "Work", email: null);
    final moved = _seo.copyWith(pluginId: "claude", sessionId: "seo-moved", sessionNumber: 2);
    const to = (pluginId: "claude", model: opus, accountId: "claude-work");

    void moveThen({required void Function() pageFails}) {
      pluginManagement = pluginManagementServiceWithAccounts(pluginId: "claude", accounts: const [claudeWork]);
      when(
        () => agentsRepository.setHarness(
          computer: any(named: "computer"),
          agentId: "seo",
          pluginId: "claude",
          model: opus,
          accountId: "claude-work",
        ),
      ).thenAnswer((_) async {
        // The bridge now lists the agent on its new session.
        when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
          (_) async => ApiResponse.success(
            SesoriAgentList(
              agents: [moved],
              supportsSetModel: true,
              harnesses: [_codex, _claude],
              orchestratorOutage: null,
            ),
          ),
        );
        when(() => sessionRepository.getSession(sessionId: "seo-moved")).thenAnswer(
          (_) async => ApiResponse.success(
            testSession(id: "seo-moved", pluginId: "claude").copyWith(
              accountId: "claude-work",
              promptDefaults: const SessionPromptDefaults(agent: null, model: opus, fastMode: false),
            ),
          ),
        );
        pageFails();
        return AgentHarnessSwitched(agent: moved);
      });
    }

    test("the work failing to load leaves the page on the move's harness, model and account", () async {
      moveThen(
        pageFails: () => when(
          () => agentsRepository.loadWork(
            computer: any(named: "computer"),
            agentId: "seo",
          ),
        ).thenAnswer((_) async => ApiResponse.error(GenericError())),
      );
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await aiWrites.writeMove(pluginId: "codex", to: to), AgentHarnessSwitchOutcome.done);
      await pumpEventQueue();

      // What a sheet opened from the page now starts on.
      final page = cubit.state as AgentDetailLoaded;
      expect((page.agent.pluginId, page.ai?.current, page.account?.id), ("claude", to, "claude-work"));
    });

    test("the page load throwing still answers the move and frees the queue", () async {
      moveThen(
        pageFails: () => when(() => agentsRepository.loadAgentList(profileId: "main")).thenThrow(StateError("gone")),
      );
      final cubit = createCubit();
      await pumpEventQueue();
      final shown = <SesoriAiShown>[];
      aiWrites.changes.listen(shown.add);

      expect(await aiWrites.writeMove(pluginId: "codex", to: to), AgentHarnessSwitchOutcome.done);
      await pumpEventQueue();

      expect(shown.last.moving, isFalse);
      expect((cubit.state as AgentDetailLoaded).agent, moved);
      when(
        () => agentsRepository.setModel(
          computer: any(named: "computer"),
          agentId: "seo",
          model: opus,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(const SessionPromptDefaults(agent: null, model: opus, fastMode: false)),
      );
      expect(
        await aiWrites.writeModel(pluginId: "claude", model: opus),
        isTrue,
        reason: "the queue still runs",
      );
    });
  });

  group("the reviewer's case: a page load that lands late never brings back what the agent ran on", () {
    const claudeWork = HarnessAccountSummary(id: "claude-work", label: "Work", email: null);
    final moved = _seo.copyWith(pluginId: "claude", sessionId: "seo-moved", sessionNumber: 2);
    const toClaudeWork = (pluginId: "claude", model: null, accountId: "claude-work");

    /// The bridge, once [switched] lets the move answer, lists the agent on
    /// Claude in the session [claudeAccount] runs on.
    void moveToClaude({required Future<void> switched, required String? Function() claudeAccount}) {
      pluginManagement = pluginManagementServiceWithAccounts(pluginId: "claude", accounts: const [claudeWork]);
      when(
        () => agentsRepository.setHarness(
          computer: any(named: "computer"),
          agentId: "seo",
          pluginId: "claude",
          model: null,
          accountId: "claude-work",
        ),
      ).thenAnswer((_) async {
        await switched;
        when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
          (_) async => ApiResponse.success(
            SesoriAgentList(
              agents: [moved],
              supportsSetModel: true,
              harnesses: [_codex, _claude],
              orchestratorOutage: null,
            ),
          ),
        );
        when(() => sessionRepository.getSession(sessionId: "seo-moved")).thenAnswer(
          (_) async => ApiResponse.success(
            testSession(id: "seo-moved", pluginId: "claude").copyWith(accountId: claudeAccount()),
          ),
        );
        return AgentHarnessSwitched(agent: moved);
      });
    }

    test("a page opened again while a move runs shows where it moved, though its load read the old harness", () async {
      when(() => sessionRepository.getSession(sessionId: "seo-session")).thenAnswer(
        (_) async => ApiResponse.success(testSession(id: "seo-session", pluginId: "codex").copyWith(accountId: "work")),
      );
      final switched = Completer<void>();
      moveToClaude(switched: switched.future, claudeAccount: () => "claude-work");
      final first = createCubit();
      await pumpEventQueue();
      final move = aiWrites.writeMove(pluginId: "codex", to: toClaudeWork);
      await pumpEventQueue();
      await first.close();

      // Opened again: its load reads Codex Work, and its skills hang.
      final skills = Completer<ApiResponse<SesoriAgentSkills>>();
      when(
        () => agentsRepository.loadSkills(
          computer: any(named: "computer"),
          agentId: "seo",
        ),
      ).thenAnswer((_) => skills.future);
      final reopened = createCubit();
      await pumpEventQueue();
      switched.complete();
      expect(await move, AgentHarnessSwitchOutcome.done);
      await pumpEventQueue();
      skills.complete(ApiResponse.success(_skills));
      await pumpEventQueue();

      final page = reopened.state as AgentDetailLoaded;
      expect((page.ai?.current, page.account?.id), (toClaudeWork, "claude-work"));
      expect(aiWrites.shown?.current, toClaudeWork, reason: "what a sheet opened now starts on");
    });

    test("a reload held past a newer account pick doesn't bring the old account back", () async {
      String? claudeAccount = "claude-work";
      moveToClaude(switched: Future.value(), claudeAccount: () => claudeAccount);
      final cubit = createCubit();
      await pumpEventQueue();

      // The reload after the move reads Claude Work, then its skills hang.
      final skills = Completer<ApiResponse<SesoriAgentSkills>>();
      when(
        () => agentsRepository.loadSkills(
          computer: any(named: "computer"),
          agentId: "seo",
        ),
      ).thenAnswer((_) => skills.future);
      expect(await aiWrites.writeMove(pluginId: "codex", to: toClaudeWork), AgentHarnessSwitchOutcome.done);
      await pumpEventQueue();

      // Back to the computer's login on Claude.
      when(
        () => agentsRepository.setAccount(
          computer: any(named: "computer"),
          agentId: "seo",
          accountId: null,
        ),
      ).thenAnswer((_) async {
        claudeAccount = null;
        return AgentAccountSwitched(
          session: testSession(id: "seo-moved", pluginId: "claude"),
        );
      });
      expect(await aiWrites.writeAccount(pluginId: "claude", accountId: null), AgentAccountSwitchOutcome.done);
      skills.complete(ApiResponse.success(_skills));
      await pumpEventQueue();

      final page = cubit.state as AgentDetailLoaded;
      expect((page.ai?.current.accountId, page.account), (null, null));
      expect(aiWrites.shown?.current.accountId, isNull, reason: "what a sheet opened now starts on");
    });
  });

  test("shows that the agent ran out of allowance once the bridge says its agents changed", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    const outage = SesoriAgentOutage.usedUp(resetAt: 5, limitedModel: null);
    when(() => agentsRepository.loadAgentList(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriAgentList(agents: [_seo.copyWith(outage: outage)], supportsSetModel: true, orchestratorOutage: null),
      ),
    );
    events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).agent.outage, outage);
  });

  test("shows a model Sesori sets for the agent while its page is open", () async {
    const flash = AgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: null);
    final cubit = createCubit();
    await pumpEventQueue();

    events.add(
      SseEvent(
        data: const SesoriSseEvent.sessionPromptDefaultsChanged(
          sessionID: "other-session",
          promptDefaults: SessionPromptDefaults(agent: null, model: flash, fastMode: false),
        ),
      ),
    );
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).ai?.current.model, _astra);

    events.add(
      SseEvent(
        data: const SesoriSseEvent.sessionPromptDefaultsChanged(
          sessionID: "seo-session",
          promptDefaults: SessionPromptDefaults(agent: null, model: flash, fastMode: false),
        ),
      ),
    );
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).ai?.current.model, flash);
    expect(
      (cubit.state as AgentDetailLoaded).ai?.modelName,
      "deepseek-flash",
      reason: "the catalog has no name for it",
    );

    events.add(
      SseEvent(
        data: const SesoriSseEvent.sessionPromptDefaultsChanged(
          sessionID: "seo-session",
          promptDefaults: SessionPromptDefaults(
            agent: null,
            model: AgentModel(providerID: "anthropic", modelID: "opus", variant: "high"),
            fastMode: false,
          ),
        ),
      ),
    );
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).ai?.modelName, "Opus 5.6", reason: "the catalog's name, not the id");
  });

  test("the agent's models load the way the composer's picker lists them", () async {
    const providers = [ProviderInfo(id: "openai", name: "OpenAI", defaultModelID: null, models: {})];
    when(
      () => sessionRepository.loadSessionOptions(
        projectId: "project-1",
        pluginId: _seo.pluginId,
        mode: SessionOptionsRequestMode.dynamic,
      ),
    ).thenAnswer(
      (_) async => SessionOptionsRepositoryAvailable(
        catalog: SessionOptionsCatalog(
          agents: const <AgentInfo>[],
          providers: providers,
          providersConnectedOnly: true,
          commands: const <CommandInfo>[],
          lastUsedPromptDefaults: null,
        ),
        isStale: false,
      ),
    );
    final agentsService = SesoriAgentsService(
      agentsRepository: agentsRepository,
      calendarRepository: calendarRepository,
      pullRequestWatchRepository: pullRequestWatchRepository,
      sessionRepository: sessionRepository,
      pluginManagementService: pluginManagement,
      profileService: profileService,
      connectionService: MockConnectionService(),
    );

    expect(await agentsService.loadModels(projectId: "project-1", pluginId: _seo.pluginId), providers);
  });

  group("an AI chip tap's read of what the agent runs on", () {
    late Completer<ApiResponse<Session>> tapRead;
    late int reads;
    final session = ApiResponse.success(
      testSession(id: "seo-session", pluginId: "codex").copyWith(
        wakeUps: const [_report, _recheck],
        promptDefaults: const SessionPromptDefaults(agent: null, model: _astra, fastMode: false),
      ),
    );

    setUp(() {
      tapRead = Completer();
      reads = 0;
      // The page's own read of what the agent runs on fails, its page loads
      // and names the agent's chat, and the tap's read of that chat waits for
      // the test.
      var lists = 0;
      when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
        (_) async => ++lists == 1
            ? ApiResponse<SesoriAgentList>.error(GenericError())
            : ApiResponse.success(
                SesoriAgentList(
                  agents: [_seo],
                  supportsSetModel: true,
                  harnesses: [_codex, _claude],
                  orchestratorOutage: null,
                ),
              ),
      );
      when(() => sessionRepository.getSession(sessionId: "seo-session")).thenAnswer((_) {
        reads++;
        return reads == 2 ? tapRead.future : Future.value(session);
      });
    });

    test("reads it when no read landed yet, and not again once one did", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      expect(cubit.state, isA<AgentDetailLoaded>());
      expect(aiWrites.shown, isNull);

      final read = cubit.readAi();
      tapRead.complete(session);
      expect((await read)?.current, (pluginId: "codex", model: _astra, accountId: null));
      expect(reads, 2);

      expect((await cubit.readAi())?.current.pluginId, "codex");
      expect(reads, 2, reason: "a landed read answers the next tap");
    });

    test("a failed read answers null, and the next tap reads again", () async {
      final cubit = createCubit();
      await pumpEventQueue();

      final read = cubit.readAi();
      tapRead.complete(ApiResponse.error(GenericError()));
      expect(await read, isNull);
      expect(await cubit.readAi(), isNotNull);
      expect(reads, 3);
    });

    test("a page closed while the read runs answers null", () async {
      final cubit = createCubit();
      await pumpEventQueue();

      final read = cubit.readAi();
      await cubit.close();
      tapRead.complete(session);
      expect(await read, isNull);
    });
  });

  test("cancels a wake-up and shows the ones the bridge has left, or says it could not", () async {
    when(
      () => sessionRepository.cancelWakeUp(
        computer: any(named: "computer"),
        sessionId: "seo-session",
        wakeUpId: "w1",
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(testSession(id: "seo-session").copyWith(wakeUps: const [_recheck])),
    );
    final cubit = createCubit();
    await pumpEventQueue();

    expect(await cubit.cancelWakeUp(wakeUpId: "w1"), isTrue);
    expect((cubit.state as AgentDetailLoaded).wakeUps, const [_recheck]);

    when(
      () => sessionRepository.cancelWakeUp(
        computer: any(named: "computer"),
        sessionId: "seo-session",
        wakeUpId: "w2",
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    expect(await cubit.cancelWakeUp(wakeUpId: "w2"), isFalse);
    expect((cubit.state as AgentDetailLoaded).wakeUps, const [_recheck]);
  });

  test("stops the agent's turn with its sub-agents, or says it could not", () async {
    when(
      () => sessionRepository.getQueuedPrompts(sessionId: "seo-session"),
    ).thenAnswer((_) async => ApiResponse.success(const QueuedPromptResponse(data: [])));
    when(
      () => abortService.abortSession(
        computer: any(named: "computer"),
        sessionId: "seo-session",
        subAgents: SessionAbortSubAgentPolicy.stop,
      ),
    ).thenAnswer((_) async {});
    final cubit = createCubit();
    await pumpEventQueue();

    expect(await cubit.stop(), isTrue);
    when(
      () => abortService.abortSession(
        computer: any(named: "computer"),
        sessionId: "seo-session",
        subAgents: SessionAbortSubAgentPolicy.stop,
      ),
    ).thenThrow(GenericError());
    expect(await cubit.stop(), isFalse);
  });

  test("a stop puts the message that waited into the agent's field, above what was typed there", () async {
    await drafts.saveForSession(
      sessionId: "seo-session",
      draft: ComposerDraft.typed(text: "half typed"),
    );
    when(() => sessionRepository.getQueuedPrompts(sessionId: "seo-session")).thenAnswer(
      (_) async => ApiResponse.success(
        const QueuedPromptResponse(
          data: [
            QueuedSessionPrompt(
              commandSource: null,
              handoff: null,
              id: "prm_1",
              dispatchState: QueuedPromptDispatchState.dispatched,
              text: "and check the links",
              command: null,
              createdAt: 1,
            ),
          ],
        ),
      ),
    );
    when(
      () => abortService.abortSession(
        computer: any(named: "computer"),
        sessionId: "seo-session",
        subAgents: SessionAbortSubAgentPolicy.stop,
      ),
    ).thenAnswer((_) async {});
    final cubit = createCubit();
    await pumpEventQueue();

    expect(await cubit.stop(), isTrue);

    expect(drafts.readForSession(sessionId: "seo-session").text, "and check the links\n\nhalf typed");
  });

  test("pauses and resumes the agent, and tells an older bridge apart", () async {
    const pause = SesoriAgentPauseSummary(
      pausedAt: 4,
      reason: "Paused from the app",
      pausedBy: SesoriAgentPausedBy.user,
    );
    final paused = agentSummary(id: "seo", pause: pause);
    when(
      () => agentsRepository.setPaused(
        computer: any(named: "computer"),
        agentId: "seo",
        paused: true,
      ),
    ).thenAnswer((_) async => ApiResponse.success(paused));
    when(
      () => agentsRepository.setPaused(
        computer: any(named: "computer"),
        agentId: "seo",
        paused: false,
      ),
    ).thenAnswer((_) async => ApiResponse.success(_seo));
    final cubit = createCubit();
    await pumpEventQueue();

    expect(await cubit.setPaused(paused: true), AgentPauseOutcome.done);
    expect((cubit.state as AgentDetailLoaded).agent, paused);
    expect(await cubit.setPaused(paused: false), AgentPauseOutcome.done);
    expect((cubit.state as AgentDetailLoaded).agent, _seo);

    when(
      () => agentsRepository.setPaused(
        computer: any(named: "computer"),
        agentId: "seo",
        paused: true,
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    expect(await cubit.setPaused(paused: true), AgentPauseOutcome.failed);
    when(
      () => agentsRepository.setPaused(
        computer: any(named: "computer"),
        agentId: "seo",
        paused: true,
      ),
    ).thenThrow(SesoriAgentPauseUnavailableException(innerError: GenericError()));
    expect(await cubit.setPaused(paused: true), AgentPauseOutcome.olderBridge);
    expect((cubit.state as AgentDetailLoaded).agent, _seo);
  });

  test("a refresh that read the wake-ups before a cancel does not bring the cancelled one back", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    // The refresh reads the old wake-ups, then waits on its skills.
    final skills = Completer<ApiResponse<SesoriAgentSkills>>();
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) => skills.future);
    final refreshed = cubit.refresh();
    await pumpEventQueue();

    when(
      () => sessionRepository.cancelWakeUp(
        computer: any(named: "computer"),
        sessionId: "seo-session",
        wakeUpId: "w1",
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(testSession(id: "seo-session").copyWith(wakeUps: const [_recheck])),
    );
    expect(await cubit.cancelWakeUp(wakeUpId: "w1"), isTrue);
    skills.complete(ApiResponse.success(_skills));
    await refreshed;

    expect((cubit.state as AgentDetailLoaded).wakeUps, const [_recheck]);
  });

  test("a refresh that read the agent before a pause does not undo it", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    // The refresh reads the running agent, then waits on its skills.
    final skills = Completer<ApiResponse<SesoriAgentSkills>>();
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) => skills.future);
    final refreshed = cubit.refresh();
    await pumpEventQueue();

    const pause = SesoriAgentPauseSummary(
      pausedAt: 4,
      reason: "Paused from the app",
      pausedBy: SesoriAgentPausedBy.user,
    );
    final paused = agentSummary(id: "seo", pause: pause);
    when(
      () => agentsRepository.setPaused(
        computer: any(named: "computer"),
        agentId: "seo",
        paused: true,
      ),
    ).thenAnswer((_) async => ApiResponse.success(paused));
    expect(await cubit.setPaused(paused: true), AgentPauseOutcome.done);
    skills.complete(ApiResponse.success(_skills));
    await refreshed;

    expect((cubit.state as AgentDetailLoaded).agent, paused);
  });

  test("a page whose session cannot load fails like its other parts", () async {
    when(
      () => sessionRepository.getSession(sessionId: "seo-session"),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();

    expect(cubit.state, const AgentDetailState.loadFailed());
  });

  test("follows its session and loads again when a turn ends", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    clearInteractions(agentsRepository);

    sseEventTracker.emitSessionActivity(runningSessions(["seo-session"], backgroundTasks: 1));
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).activity, const SesoriAgentActivity.working(backgroundTasks: 1));
    verifyNever(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    );

    sseEventTracker.emitSessionActivity(const {});
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).activity, const SesoriAgentActivity.idle());
    verify(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).called(1);
  });

  test("loads again when a turn of Sesori ends, which changes a paused agent's work", () async {
    createCubit();
    await pumpEventQueue();
    clearInteractions(agentsRepository);

    sseEventTracker.emitSessionActivity(runningSessions(["sesori-session"]));
    await pumpEventQueue();
    verifyNever(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    );

    sseEventTracker.emitSessionActivity(const {});
    await pumpEventQueue();
    verify(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).called(1);
  });

  group("the computer an open agent is on", () {
    const low = AgentModel(providerID: "openai", modelID: "gpt-6.3-astra", variant: "low");

    ConnectionStatus connectedTo({required String bridgeId}) => ConnectionStatus.connected(
      config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: bridgeId),
      health: const HealthResponse(
        healthy: true,
        version: "2.0.0",
        filesystemAccessDegraded: false,
        bridgeKind: BridgeKind.cli,
      ),
    );

    Future<List<String?>> actedOn({required AgentDetailCubit cubit}) async {
      clearInteractions(agentsRepository);
      await cubit.setPaused(paused: true);
      await aiWrites.writeModel(
        pluginId: "codex",
        model: low,
      );
      return [
        verify(
          () => agentsRepository.setPaused(
            computer: captureAny(named: "computer"),
            agentId: "seo",
            paused: true,
          ),
        ).captured.single,
        verify(
          () => agentsRepository.setModel(
            computer: captureAny(named: "computer"),
            agentId: "seo",
            model: low,
          ),
        ).captured.single,
      ].whereType<OnlyComputer>().map((computer) => computer.bridgeId).toList();
    }

    setUp(() {
      when(() => connectionService.currentStatus).thenReturn(connectedTo(bridgeId: "bridge-a"));
      when(
        () => agentsRepository.setPaused(
          computer: any(named: "computer"),
          agentId: "seo",
          paused: true,
        ),
      ).thenAnswer((_) async => ApiResponse.error(GenericError()));
      when(
        () => agentsRepository.setModel(
          computer: any(named: "computer"),
          agentId: "seo",
          model: low,
        ),
      ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    });

    test("stays the one it was found on, and another one not knowing it changes nothing", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final shown = cubit.state;

      when(() => connectionService.currentStatus).thenReturn(connectedTo(bridgeId: "bridge-b"));
      when(
        () => sessionRepository.getSession(sessionId: "seo-session"),
      ).thenAnswer((_) async => ApiResponse.error(GenericError()));
      when(() => agentsRepository.listAgents(profileId: "main")).thenAnswer((_) async => ApiResponse.success([]));
      when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
        (_) async =>
            ApiResponse.success(const SesoriAgentList(agents: [], supportsSetModel: true, orchestratorOutage: null)),
      );
      expect(await cubit.refresh(), AgentDetailRefresh.failed);

      expect(cubit.state, shown);
      expect(await actedOn(cubit: cubit), ["bridge-a", "bridge-a"]);

      computer.add(const SesoriComputerState.pending());
      computer.add(readyComputer(profile: mainProfile));
      await pumpEventQueue();
      expect(cubit.state, const AgentDetailState.loadFailed());
    });

    test("follows its computer when that registers under a new id", () async {
      final cubit = createCubit();
      await pumpEventQueue();

      when(() => connectionService.currentStatus).thenReturn(connectedTo(bridgeId: "bridge-a2"));
      await cubit.refresh();
      await pumpEventQueue();

      expect(await actedOn(cubit: cubit), ["bridge-a2", "bridge-a2"]);
    });
  });

  test("is missing once another profile without the agent opens", () async {
    final cubit = createCubit();
    await pumpEventQueue();

    // The agent's own routes answer 404 once it is gone.
    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    computer.add(readyComputer(profile: workProfile));
    await pumpEventQueue();

    expect(cubit.state, const AgentDetailState.missing());
  });

  test("shows a failed first load, and keeps a shown page through later failures", () async {
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();
    expect(cubit.state, const AgentDetailState.loadFailed());

    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success(_skills));
    await cubit.refresh();
    expect(cubit.state, isA<AgentDetailLoaded>());

    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    status.add(connectedStatus());
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).openItems, [_open]);
  });

  test("loads only the pull requests again when a watch changes, keeping them when that fails", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    clearInteractions(agentsRepository);

    when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success([
        _listed(
          sessionId: "seo-session",
          watch: _seoWatch.copyWith(status: const PullRequestWatchStatus.ready()),
        ),
      ]),
    );
    events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
    await pumpEventQueue();

    verifyNever(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    );
    expect((cubit.state as AgentDetailLoaded).pullRequests.single.watch.status, const PullRequestWatchStatus.ready());

    when(
      () => pullRequestWatchRepository.listProfileWatches(profileId: "main"),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).pullRequests, hasLength(1));

    // A pull to refresh keeps them too, and says they did not refresh.
    expect(await cubit.refresh(), AgentDetailRefresh.pullRequestsFailed);
    expect((cubit.state as AgentDetailLoaded).pullRequests, hasLength(1));

    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    expect(await cubit.refresh(), AgentDetailRefresh.failed);
  });

  test("a first load without its pull requests shows the page without them", () async {
    when(
      () => pullRequestWatchRepository.listProfileWatches(profileId: "main"),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();

    expect((cubit.state as AgentDetailLoaded).pullRequests, isEmpty);
    // Once the page shows, an empty list that cannot refresh says so too.
    expect(await cubit.refresh(), AgentDetailRefresh.pullRequestsFailed);
  });

  test("a full load keeps the newer pull requests a watch change loaded while it ran", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    final skills = Completer<ApiResponse<SesoriAgentSkills>>();
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) => skills.future);
    final refreshed = cubit.refresh();
    await pumpEventQueue();

    when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success([
        _listed(
          sessionId: "seo-session",
          watch: _seoWatch.copyWith(status: const PullRequestWatchStatus.ready()),
        ),
      ]),
    );
    events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
    await pumpEventQueue();
    skills.complete(ApiResponse.success(_skills));
    await refreshed;

    expect((cubit.state as AgentDetailLoaded).pullRequests.single.watch.status, const PullRequestWatchStatus.ready());
  });

  test("loads only the work again when the bridge says this agent's list changed", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    clearInteractions(agentsRepository);

    events.add(SseEvent(data: const SesoriSseEvent.workListChanged(agentId: "billing")));
    await pumpEventQueue();
    verifyNever(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: any(named: "agentId"),
      ),
    );

    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success([_done]));
    events.add(SseEvent(data: const SesoriSseEvent.workListChanged(agentId: "seo")));
    await pumpEventQueue();

    verify(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).called(1);
    verifyNever(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    );
    final loaded = cubit.state as AgentDetailLoaded;
    expect(loaded.openItems, isEmpty);
    expect(loaded.blockedItems, isEmpty);
    expect(loaded.doneItems, [_done]);
  });

  test("a full load keeps the newer work a list change loaded while it ran", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    final skills = Completer<ApiResponse<SesoriAgentSkills>>();
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) => skills.future);
    final refreshed = cubit.refresh();
    await pumpEventQueue();

    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success([_done]));
    events.add(SseEvent(data: const SesoriSseEvent.workListChanged(agentId: "seo")));
    await pumpEventQueue();
    skills.complete(ApiResponse.success(_skills));
    await refreshed;

    expect((cubit.state as AgentDetailLoaded).doneItems, [_done]);
    expect((cubit.state as AgentDetailLoaded).openItems, isEmpty);
  });

  test("a list change during the first load loads the work again once the page shows", () async {
    final skills = Completer<ApiResponse<SesoriAgentSkills>>();
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) => skills.future);
    final cubit = createCubit();
    // The first load has read the old work and waits on the skills.
    await pumpEventQueue();
    expect(cubit.state, const AgentDetailState.loading());

    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success([_done]));
    events.add(SseEvent(data: const SesoriSseEvent.workListChanged(agentId: "seo")));
    await pumpEventQueue();
    skills.complete(ApiResponse.success(_skills));
    await pumpEventQueue();

    final loaded = cubit.state as AgentDetailLoaded;
    expect(loaded.openItems, isEmpty);
    expect(loaded.doneItems, [_done]);
  });

  test("a watch change during the first load loads the pull requests again once the page shows", () async {
    final skills = Completer<ApiResponse<SesoriAgentSkills>>();
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) => skills.future);
    final cubit = createCubit();
    await pumpEventQueue();

    when(() => pullRequestWatchRepository.listProfileWatches(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success([
        _listed(
          sessionId: "seo-session",
          watch: _seoWatch.copyWith(status: const PullRequestWatchStatus.ready()),
        ),
      ]),
    );
    events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
    await pumpEventQueue();
    skills.complete(ApiResponse.success(_skills));
    await pumpEventQueue();

    expect((cubit.state as AgentDetailLoaded).pullRequests.single.watch.status, const PullRequestWatchStatus.ready());
  });

  test("a failed reload of work that changed during the first load runs again after the next full load", () async {
    final skills = Completer<ApiResponse<SesoriAgentSkills>>();
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) => skills.future);
    final cubit = createCubit();
    await pumpEventQueue();

    events.add(SseEvent(data: const SesoriSseEvent.workListChanged(agentId: "seo")));
    await pumpEventQueue();
    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    skills.complete(ApiResponse.success(_skills));
    await pumpEventQueue();
    expect((cubit.state as AgentDetailLoaded).openItems, [_open]);

    // The next full load reads old work, then the pending reload reads the new.
    var calls = 0;
    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(++calls == 1 ? [_open, _blocked, _done] : [_done]),
    );
    when(
      () => agentsRepository.loadSkills(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success(_skills));
    await cubit.refresh();
    await pumpEventQueue();
    expect(calls, 2);
    expect((cubit.state as AgentDetailLoaded).doneItems, [_done]);
    expect((cubit.state as AgentDetailLoaded).openItems, isEmpty);

    // Once it landed, a full load runs no extra reload.
    clearInteractions(agentsRepository);
    await cubit.refresh();
    await pumpEventQueue();
    verify(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).called(1);
  });

  group("account switch", () {
    const work = HarnessAccountSummary(id: "work", label: "Work", email: null);

    void bridgeSwitchesAccounts({required bool supported}) {
      when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
        (_) async => ApiResponse.success(
          SesoriAgentList(
            agents: [_seo],
            supportsSetModel: true,
            harnesses: const [_codex, _claude],
            supportsSetAccount: supported,
            orchestratorOutage: null,
          ),
        ),
      );
      pluginManagement = pluginManagementServiceWithAccounts(pluginId: "codex", accounts: const [work]);
    }

    test("lists each harness's added accounts and shows the one a switch set", () async {
      bridgeSwitchesAccounts(supported: true);
      when(
        () => agentsRepository.setAccount(
          computer: any(named: "computer"),
          agentId: "seo",
          accountId: "work",
        ),
      ).thenAnswer(
        (_) async => AgentAccountSwitched(
          session: testSession(id: "seo-session", pluginId: "codex").copyWith(accountId: "work"),
        ),
      );
      final cubit = createCubit();
      await pumpEventQueue();
      expect(
        cubit.state,
        isA<AgentDetailLoaded>().having((s) => s.accounts, "accounts", const {
          "codex": [work],
          "claude": <HarnessAccountSummary>[],
        }),
      );

      expect(await aiWrites.writeAccount(pluginId: "codex", accountId: "work"), AgentAccountSwitchOutcome.done);
      await pumpEventQueue();
      expect(cubit.state, isA<AgentDetailLoaded>().having((s) => s.account, "account", work));
    });

    test("a bridge without the account route offers no accounts", () async {
      bridgeSwitchesAccounts(supported: false);
      final cubit = createCubit();
      await pumpEventQueue();
      expect(cubit.state, isA<AgentDetailLoaded>().having((s) => s.accounts, "accounts", isEmpty));
    });

    test("a refused switch says why and keeps the account shown", () async {
      bridgeSwitchesAccounts(supported: true);
      when(
        () => agentsRepository.setAccount(
          computer: any(named: "computer"),
          agentId: "seo",
          accountId: "work",
        ),
      ).thenAnswer(
        (_) async => const AgentAccountSwitchNotDone(outcome: AgentAccountSwitchOutcome.processKept),
      );
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await aiWrites.writeAccount(pluginId: "codex", accountId: "work"), AgentAccountSwitchOutcome.processKept);
      await pumpEventQueue();
      expect(cubit.state, isA<AgentDetailLoaded>().having((s) => s.account, "account", isNull));
    });
  });
}
