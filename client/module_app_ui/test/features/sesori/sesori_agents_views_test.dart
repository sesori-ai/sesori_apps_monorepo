import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockAgentsCubit() extends MockCubit<AgentsState> implements AgentsCubit;

class _MockAgentDetailCubit() extends MockCubit<AgentDetailState> implements AgentDetailCubit;

/// Has [cubit] read [writes] for an AI chip tap when no read landed yet.
void _stubReadAi({required _MockAgentDetailCubit cubit, required SesoriAiWrites writes}) =>
    when(cubit.readAi).thenAnswer((_) async {
      if (writes.shown == null) await writes.reload();
      return writes.shown;
    });

Future<List<ProviderInfo>?> _noModels({required String projectId, required String pluginId}) async => const [];

class _MockCalendarCubit() extends MockCubit<CalendarState> implements CalendarCubit;

Future<bool> _noLink({required Uri url, required UrlLaunchMode mode}) async => false;

Widget _app({required Widget child}) => MaterialApp(
  theme: buildPregoThemeData(brightness: Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

const _seo = SesoriAgentSummary(
  id: "seo",
  name: "SEO",
  label: "Website",
  pluginId: "codex",
  sessionNumber: 1,
  sessionId: "seo-session",
  pause: null,
  retiredAt: null,
  outage: null,
);

const _billing = SesoriAgentSummary(
  id: "billing",
  name: "Billing",
  label: null,
  pluginId: "codex",
  sessionNumber: 1,
  sessionId: "billing-session",
  pause: SesoriAgentPauseSummary(pausedAt: 0, reason: "card expired", pausedBy: SesoriAgentPausedBy.sesori),
  retiredAt: null,
  outage: null,
);

SesoriCalendarDuty _duty({
  required String id,
  required SesoriDutyCadence cadence,
  required String? label,
  List<String> projects = const [],
  bool enabled = true,
}) => SesoriCalendarDuty(
  id: id,
  name: "Duty $id",
  category: label,
  projects: projects,
  ownerAgentId: "seo",
  cadence: cadence,
  itemName: id,
  enabled: enabled,
  nextDueAt: null,
);

final _daily = _duty(
  id: "rankings",
  cadence: const SesoriDutyCadence.scheduled(
    schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
    timeZone: "UTC",
  ),
  label: "Website",
  projects: const ["/work/sesori"],
);
final _uptime = _duty(id: "uptime", cadence: const SesoriDutyCadence.script(everyMinutes: 15), label: "Website");

SesoriWorkItem _item({required String id, required SesoriWorkItemState state}) => SesoriWorkItem(
  id: id,
  name: "Item $id",
  summary: null,
  details: null,
  subtasks: const [
    SesoriWorkSubtask(id: "a", text: "Audit the titles", completedAt: 1),
    SesoriWorkSubtask(id: "b", text: "Fix the sitemap", completedAt: null),
  ],
  createdAt: 0,
  updatedAt: 0,
  state: state,
);

SesoriWorkItem _blocked({required String id, required SesoriWorkUnblock until, required bool waitsOnSesori}) =>
    SesoriWorkItem(
      id: id,
      name: "Item $id",
      summary: null,
      details: null,
      subtasks: const [],
      createdAt: 0,
      updatedAt: 0,
      state: SesoriWorkItemState.blocked(
        reason: "Reason $id",
        blockedAt: 0,
        until: until,
        waitsOnSesori: waitsOnSesori,
      ),
    );

const _answered = SesoriWorkLinkResolution(outcome: SesoriWorkLinkOutcome.answered, resolvedAt: 1, detail: null);

SesoriSkill _skill({required String id, required SesoriSkillAudience audience}) => SesoriSkill(
  id: id,
  name: "Skill $id",
  description: "What $id does",
  audience: audience,
  learnedByAgentId: null,
  createdAt: 0,
  // Far more than the three lines a collapsed fold shows.
  text: [for (var step = 1; step <= 8; step++) "Step $step of $id"].join("\n\n"),
);

const _astra = AgentModel(providerID: "openai", modelID: "gpt-6.3-astra", variant: "high");

/// What the bridge reads [state]'s agent runs on.
SesoriAiRead? _readOf(AgentDetailState state) => switch (state) {
  AgentDetailLoaded(:final agent, ai: final ai?) => (
    sessionId: agent.sessionId,
    sessionNumber: agent.sessionNumber,
    projectId: "project-1",
    pluginId: ai.current.pluginId,
    model: ai.current.model,
    accountId: ai.current.accountId,
  ),
  _ => null,
};

final _page = AgentDetailState.loaded(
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
  harnesses: const [
    SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null),
    SesoriEligibleHarness(pluginId: "claude", name: "Claude Code", available: true, unavailableReason: null),
    SesoriEligibleHarness(
      pluginId: "pi",
      name: "Pi",
      available: false,
      unavailableReason: SesoriHarnessUnavailableReason.signInRequired,
    ),
  ],
  activity: const SesoriAgentActivity.idle(),
  openItems: [_item(id: "open", state: const SesoriWorkItemState.open())],
  blockedItems: [
    _blocked(
      id: "launch",
      until: const SesoriWorkUnblock.links(
        links: [
          SesoriWorkLink.pullRequest(repo: "octo/site", number: 2015, resolution: null),
          SesoriWorkLink.workItem(
            agentId: "orchestrator",
            agentName: "Sesori",
            itemId: "review",
            itemName: "Review the draft",
            resolution: null,
          ),
          SesoriWorkLink.questionPage(pageId: "p1", title: "Pricing tiers", resolution: _answered),
        ],
      ),
      waitsOnSesori: false,
    ),
  ],
  doneItems: [_item(id: "done", state: const SesoriWorkItemState.completed(completedAt: 3, note: null))],
  wakeUps: const [
    SessionWakeUp(id: "report", nextDueAt: 5, label: "Send the weekly report", repeats: true, runsCommand: true),
  ],
  pullRequests: const [],
  recurring: [_daily, _uptime],
  skills: SesoriAgentSkills(
    instructions: "Keep the site fast.",
    own: [
      _skill(
        id: "titles",
        audience: const SesoriSkillAudience.agents(agentIds: ["seo"]),
      ),
    ],
    shared: [
      _skill(
        id: "tone",
        audience: const SesoriSkillAudience.everyone(returnToAgentIds: []),
      ),
    ],
  ),
  worktrees: const [],
);

const _mergedWorktree = SesoriAgentWorktree(
  id: "wt-merged",
  path: "/worktrees/site-1a2b/feat-titles",
  branch: "feat/titles",
  verdict: SesoriAgentWorktreeVerdict.removable,
);

const _dirtyWorktree = SesoriAgentWorktree(
  id: "wt-dirty",
  path: "/worktrees/site-1a2b/feat-sitemap",
  branch: "feat/sitemap",
  verdict: SesoriAgentWorktreeVerdict.uncommittedChanges,
);

final _pageWithWorktrees = (_page as AgentDetailLoaded).copyWith(worktrees: const [_mergedWorktree, _dirtyWorktree]);

void main() {
  testWidgets("Agents lists Sesori and each agent with its state and label", (tester) async {
    final cubit = _MockAgentsCubit();
    when(() => cubit.state).thenReturn(
      const AgentsState.loaded(
        sesori: SesoriAgentActivity.idle(),
        sesoriOutage: null,
        agents: [
          AgentsRow(agent: _seo, activity: SesoriAgentActivity.working(backgroundTasks: 2), nextDueAt: null),
          AgentsRow(agent: _billing, activity: SesoriAgentActivity.idle(), nextDueAt: null),
        ],
        retired: [],
      ),
    );
    final opened = <String>[];
    var openedSesori = 0;
    var openedSesoriWork = 0;
    await tester.pumpWidget(
      _app(
        child: SesoriAgentsView(
          createCubit: () => cubit,
          onOpenAgent: ({required agent}) => opened.add(agent.id),
          onOpenSesori: () => openedSesori++,
          onOpenSesoriWork: () => openedSesoriWork++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Website"), findsOneWidget);
    expect(find.textContaining("paused by Sesori · card expired"), findsOneWidget);
    expect(find.textContaining("working"), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key("sesori-agents-sesori")), matching: find.byType(SesoriLogo)),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key("sesori-agent-billing")));
    await tester.tap(find.byKey(const Key("sesori-agents-sesori")));
    expect(opened, ["billing"]);
    expect(openedSesori, 1);

    // Sesori's own list has its own row, apart from its chat.
    expect(
      find.descendant(
        of: find.byKey(const Key("sesori-agents-sesori-work")),
        matching: find.text("Sesori's work list"),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key("sesori-agents-sesori-work")));
    expect(openedSesori, 1);
    expect(openedSesoriWork, 1);
  });

  testWidgets("each name follows the dot of its state, and the state leads the line under it", (tester) async {
    final cubit = _MockAgentsCubit();
    when(() => cubit.state).thenReturn(
      AgentsState.loaded(
        sesori: null,
        sesoriOutage: null,
        agents: [
          const AgentsRow(agent: _seo, activity: SesoriAgentActivity.working(backgroundTasks: 2), nextDueAt: null),
          AgentsRow(
            agent: _seo.copyWith(id: "docs", name: "Docs"),
            activity: const SesoriAgentActivity.awaitingInput(),
            nextDueAt: null,
          ),
          AgentsRow(
            agent: _seo.copyWith(id: "news", name: "News"),
            activity: const SesoriAgentActivity.idle(),
            nextDueAt: null,
          ),
          const AgentsRow(agent: _billing, activity: SesoriAgentActivity.idle(), nextDueAt: null),
        ],
        retired: [_seo.copyWith(id: "old", name: "Old", retiredAt: 7)],
      ),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentsView(
          createCubit: () => cubit,
          onOpenAgent: ({required agent}) {},
          onOpenSesori: () {},
          onOpenSesoriWork: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final colors = PregoDesignSystem.light.colors;
    Finder inRow(String key, Finder finder) => find.descendant(of: find.byKey(Key(key)), matching: finder);
    for (final (key, color, filled, line) in [
      ("sesori-agents-sesori", colors.fgQuaternary, true, "restarting · Orchestrator"),
      ("sesori-agent-seo", colors.fgSuccessSecondary, true, "working · 2 sub-tasks · Codex"),
      ("sesori-agent-docs", colors.waitingDot, true, "waiting for you · Codex"),
      ("sesori-agent-news", colors.fgQuaternary, true, "idle · Codex"),
      ("sesori-agent-billing", colors.fgQuaternary, false, "paused by Sesori · card expired · Codex"),
    ]) {
      final dot = tester.widget<PregoStatusDot>(inRow(key, find.byType(PregoStatusDot)));
      expect((dot.color, dot.filled), (color, filled), reason: key);
      expect(inRow(key, find.text(line)), findsOneWidget);
    }
    expect(inRow("sesori-agent-old", find.byType(PregoStatusDot)), findsNothing);
    for (final (key, word, color) in [
      ("sesori-agent-seo", "working", colors.textPrimary),
      ("sesori-agent-docs", "waiting for you", colors.textPrimary),
      ("sesori-agent-news", "idle", null),
    ]) {
      final line = tester.widget<Text>(inRow(key, find.textContaining(word))).textSpan;
      TextStyle? wordStyle;
      line?.visitChildren((span) {
        if (span is! TextSpan || span.text != word) return true;
        wordStyle = span.style;
        return false;
      });
      expect(wordStyle?.color, color, reason: key);
    }
  });

  testWidgets("an outage shows in the place of idle only, in words beside its dot, in the list and on the page", (
    tester,
  ) async {
    PregoSystemDatePatterns.debugSetPatterns({"jm": "HH:mm"});
    addTearDown(() => PregoSystemDatePatterns.debugSetPatterns(const {}));
    final resetAt = DateTime.now().copyWith(hour: 18, minute: 30).millisecondsSinceEpoch;
    final usedUp = SesoriAgentOutage.usedUp(resetAt: resetAt, limitedModel: null);
    AgentsRow row({
      required String id,
      required SesoriAgentOutage outage,
      SesoriAgentActivity activity = const SesoriAgentActivity.idle(),
      SesoriAgentPauseSummary? pause,
    }) => AgentsRow(
      agent: _seo.copyWith(id: id, name: id, outage: outage, pause: pause),
      activity: activity,
      nextDueAt: null,
    );
    final cubit = _MockAgentsCubit();
    when(() => cubit.state).thenReturn(
      AgentsState.loaded(
        sesori: const SesoriAgentActivity.idle(),
        sesoriOutage: const SesoriAgentOutage.usedUp(resetAt: null, limitedModel: null),
        agents: [
          row(id: "all", outage: usedUp),
          row(
            id: "model",
            outage: const SesoriAgentOutage.usedUp(resetAt: null, limitedModel: "Opus"),
          ),
          row(id: "failed", outage: const SesoriAgentOutage.failed()),
          row(id: "newer", outage: const SesoriAgentOutage.unknown()),
          row(id: "works", outage: usedUp, activity: const SesoriAgentActivity.working(backgroundTasks: 0)),
          row(id: "paused", outage: usedUp, pause: _billing.pause),
        ],
        retired: [],
      ),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentsView(
          createCubit: () => cubit,
          onOpenAgent: ({required agent}) {},
          onOpenSesori: () {},
          onOpenSesoriWork: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final colors = PregoDesignSystem.light.colors;
    for (final (key, color, filled, line) in [
      ("sesori-agents-sesori", colors.waitingDot, false, "no allowance left · Orchestrator"),
      ("sesori-agent-all", colors.waitingDot, false, "no allowance left · resets 18:30 · Codex"),
      ("sesori-agent-model", colors.waitingDot, false, "no allowance left for Opus · Codex"),
      ("sesori-agent-failed", colors.fgErrorPrimary, true, "in an error · Codex"),
      ("sesori-agent-newer", colors.fgQuaternary, true, "idle · Codex"),
      ("sesori-agent-works", colors.fgSuccessSecondary, true, "working · Codex"),
      ("sesori-agent-paused", colors.fgQuaternary, false, "paused by Sesori · card expired · Codex"),
    ]) {
      Finder inRow(Finder finder) => find.descendant(of: find.byKey(Key(key)), matching: finder);
      final dot = tester.widget<PregoStatusDot>(inRow(find.byType(PregoStatusDot)));
      expect((dot.color, dot.filled), (color, filled), reason: key);
      expect(inRow(find.text(line)), findsOneWidget, reason: key);
    }

    final page = switch (_page) {
      final AgentDetailLoaded loaded => loaded,
      _ => fail("the agent page fixture is loaded"),
    };
    final pageCubit = _MockAgentDetailCubit();
    when(() => pageCubit.state).thenReturn(
      page.copyWith(
        agent: _seo.copyWith(outage: usedUp),
        activity: const SesoriAgentActivity.idle(),
      ),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => pageCubit,
          name: "SEO",
          openExternalLink: _noLink,
          openSession: _noSession,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("no allowance left · resets 18:30"), findsOneWidget);
  });

  testWidgets("Agents lists retired agents under Retired, and each still opens its page", (tester) async {
    final cubit = _MockAgentsCubit();
    when(() => cubit.state).thenReturn(
      AgentsState.loaded(
        sesori: const SesoriAgentActivity.idle(),
        sesoriOutage: null,
        agents: const [AgentsRow(agent: _seo, activity: SesoriAgentActivity.idle(), nextDueAt: null)],
        retired: [_billing.copyWith(retiredAt: 7)],
      ),
    );
    final opened = <String>[];
    await tester.pumpWidget(
      _app(
        child: SesoriAgentsView(
          createCubit: () => cubit,
          onOpenAgent: ({required agent}) => opened.add(agent.id),
          onOpenSesori: () {},
          onOpenSesoriWork: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Retired"), findsOneWidget);
    expect(find.text("retired · Codex"), findsOneWidget);
    await tester.tap(find.byKey(const Key("sesori-agent-billing")));
    expect(opened, ["billing"]);
  });

  // #879: an agent blocked on a request no one granted must not read as
  // working forever.
  testWidgets("an agent waiting on a request reads as waiting for you in the list and on its page", (
    tester,
  ) async {
    final listCubit = _MockAgentsCubit();
    when(() => listCubit.state).thenReturn(
      const AgentsState.loaded(
        sesori: SesoriAgentActivity.idle(),
        sesoriOutage: null,
        agents: [AgentsRow(agent: _seo, activity: SesoriAgentActivity.awaitingInput(), nextDueAt: null)],
        retired: [],
      ),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentsView(
          createCubit: () => listCubit,
          onOpenAgent: ({required agent}) {},
          onOpenSesori: () {},
          onOpenSesoriWork: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("waiting for you"), findsOneWidget);
    expect(find.textContaining("working"), findsNothing);

    final page = switch (_page) {
      final AgentDetailLoaded loaded => loaded,
      _ => fail("the agent page fixture is loaded"),
    };
    final pageCubit = _MockAgentDetailCubit();
    when(() => pageCubit.state).thenReturn(page.copyWith(activity: const SesoriAgentActivity.awaitingInput()));
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => pageCubit,
          name: "SEO",
          openSession: _noSession,

          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("waiting for you · Codex"), findsOneWidget);
    expect(
      tester.widget<PregoStatusDot>(find.byType(PregoStatusDot)).color,
      PregoDesignSystem.light.colors.waitingDot,
    );
  });

  testWidgets("an agent's page opens on its Work tab, beside Skills, with no Messages tab", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_page);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Work"), findsOneWidget);
    expect(find.text("Skills"), findsOneWidget);
    expect(find.text("Messages"), findsNothing);
    expect(find.byKey(const Key("sesori-agent-work-open")), findsOneWidget);
  });

  testWidgets("at large text an agent's page says its state in full in the page, not in the bar", (tester) async {
    const text = "paused by Sesori · card expired";
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(
      (_page as AgentDetailLoaded).copyWith(
        agent: _seo.copyWith(pause: _billing.pause),
        activity: const SesoriAgentActivity.idle(),
      ),
    );
    for (final (scale, inPage) in [(1.0, false), (1.3, false), (2.0, true), (3.12, true)]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(
        _app(
          child: SesoriAgentView(
            aiWrites: testAiWrites(),
            loadModels: _noModels,
            createCubit: () => cubit,
            name: "SEO",
            openSession: _noSession,
            openExternalLink: _noLink,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final inBar = find.descendant(of: find.byType(PregoTopNavigation), matching: find.textContaining(text));
      expect(inBar, inPage ? findsNothing : findsOneWidget, reason: "$scale");
      expect(find.text(text), inPage ? findsOneWidget : findsNothing, reason: "$scale");
      if (inPage) expect(tester.widget<Text>(find.text(text)).maxLines, isNull);
      expect(tester.takeException(), isNull, reason: "$scale");
    }
  });

  for (final (name, agent, activity) in [
    ("idle", _seo.copyWith(pause: null, retiredAt: null), const SesoriAgentActivity.idle()),
    ("working", _seo.copyWith(pause: null, retiredAt: null), const SesoriAgentActivity.working(backgroundTasks: 0)),
    ("paused", _seo.copyWith(pause: _billing.pause, retiredAt: null), const SesoriAgentActivity.idle()),
    ("retired", _seo.copyWith(pause: null, retiredAt: 7), const SesoriAgentActivity.idle()),
  ]) {
    testWidgets("Open chat on the page of an agent that is $name opens its session", (tester) async {
      final cubit = _MockAgentDetailCubit();
      when(() => cubit.state).thenReturn((_page as AgentDetailLoaded).copyWith(agent: agent, activity: activity));
      final opened = <(String, String, String?, bool)>[];
      await tester.pumpWidget(
        _app(
          child: SesoriAgentView(
            aiWrites: testAiWrites(),
            loadModels: _noModels,
            createCubit: () => cubit,
            name: "SEO",
            openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
                opened.add((projectId, sessionId, sessionTitle, readOnly)),
            openExternalLink: _noLink,
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.text("Open chat"));
      await tester.pump(const Duration(seconds: 1));

      expect(opened, [("project-1", agent.sessionId, agent.name, false)]);
    });
  }

  Future<_MockAgentDetailCubit> openAgent(
    WidgetTester tester, {
    required AgentDetailState state,
    SesoriAiWrites? writes,
    Future<List<ProviderInfo>?> Function({required String projectId, required String pluginId}) loadModels = _noModels,
  }) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(state);
    final aiWrites = writes ?? testAiWrites(read: _readOf(state));
    _stubReadAi(cubit: cubit, writes: aiWrites);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: aiWrites,
          loadModels: loadModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  final loaded = switch (_page) {
    final AgentDetailLoaded page => page,
    _ => throw StateError("the agent page fixture is loaded"),
  };
  const work = HarnessAccountSummary(id: "acc-work", label: "Work", email: null);
  const personal = HarnessAccountSummary(id: "acc-personal", label: "Personal", email: null);
  Finder aiChipText(String text) =>
      find.descendant(of: find.byKey(const Key("sesori-agent-ai-chip")), matching: find.text(text));

  testWidgets("the AI chip under an agent's name reads its harness, model, effort and account", (tester) async {
    await openAgent(tester, state: loaded);
    expect(aiChipText("Codex · GPT-6.3 Astra · High"), findsOneWidget);

    // A fresh page, so its BlocProvider takes the new cubit.
    await tester.pumpWidget(const SizedBox());
    await openAgent(
      tester,
      state: loaded.copyWith(
        ai: (
          current: (pluginId: "codex", model: null, accountId: work.id),
          modelName: null,
          accountPending: false,
          moving: false,
        ),
        account: work,
      ),
    );
    expect(aiChipText("Codex · Harness default · Work"), findsOneWidget);
    // The header keeps the harness and state; the account moved to the chip.
    expect(find.textContaining("Codex (Work)"), findsNothing);

    // Until what it runs on, or its model's name, is read, only what stays shows.
    for (final ai in [
      null,
      (
        current: (pluginId: "codex", model: _astra, accountId: null),
        modelName: null,
        accountPending: false,
        moving: false,
      ),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await openAgent(tester, state: loaded.copyWith(ai: ai));
      expect(aiChipText("Codex"), findsOneWidget);
    }
  });

  testWidgets("the reviewer's case: a second chip tap opens no second sheet, and a dismissed one stays closed", (
    tester,
  ) async {
    final cubit = await openAgent(tester, state: loaded);
    final writes = testAiWrites(read: _readOf(loaded));
    await tester.pump();
    final read = Completer<SesoriAiShown?>();
    when(cubit.readAi).thenAnswer((_) => read.future);

    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pump();
    verify(cubit.readAi).called(1);
    read.complete(writes.shown);
    await tester.pumpAndSettle();
    expect(find.text("SEO's AI"), findsOneWidget);

    // A tap reaching the page while its sheet is open opens no second one.
    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")), warnIfMissed: false);
    await tester.pumpAndSettle();
    verifyNever(cubit.readAi);
    expect(find.text("SEO's AI"), findsOneWidget);

    // ignore: no_slop_linter/avoid_navigator_of, dismisses the sheet as a swipe would
    Navigator.of(tester.element(find.text("SEO's AI"))).pop();
    await tester.pumpAndSettle();
    expect(find.text("SEO's AI"), findsNothing);

    // The next tap opens it again.
    when(cubit.readAi).thenAnswer((_) async => writes.shown);
    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pumpAndSettle();
    expect(find.text("SEO's AI"), findsOneWidget);
  });

  testWidgets("the reviewer's case: a read that lands after another page opened over the agent's shows nothing", (
    tester,
  ) async {
    for (final shown in [testAiWrites(read: _readOf(loaded)), null]) {
      final cubit = await openAgent(tester, state: loaded);
      await tester.pump();
      final read = Completer<SesoriAiShown?>();
      when(cubit.readAi).thenAnswer((_) => read.future);
      await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
      await tester.pump();

      // ignore: no_slop_linter/avoid_navigator_of, opens the agent's session over its page as the ⋯ menu does
      Navigator.of(tester.element(find.byKey(const Key("sesori-agent-ai-chip")))).push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text("session"))),
      );
      await tester.pumpAndSettle();
      read.complete(shown?.shown);
      await tester.pumpAndSettle();

      expect(find.text("session"), findsOneWidget);
      expect(find.text("SEO's AI"), findsNothing);
      expect(find.text("Couldn't load this agent's AI settings. Try again."), findsNothing);
      // A fresh page, so its BlocProvider takes the next cubit.
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets("the AI sheet warns that an account pick stops the agent's running turn", (tester) async {
    await openAgent(
      tester,
      state: loaded.copyWith(
        activity: const SesoriAgentActivity.working(backgroundTasks: 0),
        accounts: const {
          "codex": [work],
        },
      ),
    );
    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pumpAndSettle();
    expect(find.text("Picking another account stops its running turn first."), findsOneWidget);
  });

  testWidgets("the AI sheet has no account warning while the agent is idle", (tester) async {
    await openAgent(
      tester,
      state: loaded.copyWith(
        accounts: const {
          "codex": [work],
        },
      ),
    );
    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pumpAndSettle();
    expect(find.text("SEO's AI"), findsOneWidget);
    expect(find.text("Picking another account stops its running turn first."), findsNothing);
  });

  testWidgets("a tap on the AI chip says so when what the agent runs on can't be read", (tester) async {
    var reads = 0;
    await openAgent(
      tester,
      state: loaded,
      writes: SesoriAiWrites(
        loadModels: ({required projectId, required pluginId}) async => const [],
        read: ({required known}) async {
          reads++;
          return null;
        },
        setModel: ({required model}) async => true,
        setAccount: ({required accountId}) async => AgentAccountSwitchOutcome.done,
        move: ({required pluginId, required model, required accountId}) async =>
            const AgentHarnessSwitchNotDone(outcome: AgentHarnessSwitchOutcome.failed),
      ),
    );

    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pumpAndSettle();

    expect(reads, 1, reason: "the tap reads it again");
    expect(find.text("Couldn't load this agent's AI settings. Try again."), findsOneWidget);
    expect(find.text("SEO's AI"), findsNothing);
  });

  testWidgets("the AI chip opens the AI sheet, which sets the model, effort and account on its harness", (
    tester,
  ) async {
    final models = <AgentModel>[];
    final accounts = <String?>[];
    final projects = <String>[];
    await openAgent(
      tester,
      state: loaded.copyWith(
        accounts: const {
          "codex": [work],
        },
      ),
      writes: testAiWrites(
        read: _readOf(loaded),
        setModel: ({required model}) async {
          models.add(model);
          return true;
        },
        setAccount: ({required accountId}) async {
          accounts.add(accountId);
          return AgentAccountSwitchOutcome.done;
        },
      ),
      loadModels: ({required projectId, required pluginId}) async {
        projects.add(projectId);
        return const [
          ProviderInfo(
            id: "openai",
            name: "OpenAI",
            defaultModelID: "gpt-6.3-astra",
            models: {
              "gpt-6.3-astra": ProviderModel(
                id: "gpt-6.3-astra",
                providerID: "openai",
                name: "GPT-6.3 Astra",
                variants: ["low", "high"],
                defaultVariant: "low",
                family: null,
                fastMode: null,
                releaseDate: null,
              ),
            },
          ),
        ];
      },
    );
    const low = AgentModel(providerID: "openai", modelID: "gpt-6.3-astra", variant: "low");

    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pumpAndSettle();
    expect(find.text("SEO's AI"), findsOneWidget);
    expect(projects, ["project-1"], reason: "the sheet lists the models of the agent's project");
    await tester.tap(find.byKey(const Key("sesori-ai-account-acc-work")));
    await tester.pumpAndSettle();
    expect(accounts, ["acc-work"]);
    await tester.tap(find.text("Low"));
    await tester.pumpAndSettle();
    expect(models, [low]);
  });

  testWidgets("the AI sheet moves an agent to another harness and account in one go, saying what that does", (
    tester,
  ) async {
    final accounts = <String?>[];
    final moves = <(String, AgentModel?, String?)>[];
    await openAgent(
      tester,
      state: loaded.copyWith(
        activity: const SesoriAgentActivity.working(backgroundTasks: 0),
        accounts: const {
          "codex": [],
          "claude": [personal],
        },
      ),
      writes: testAiWrites(
        read: _readOf(loaded),
        setAccount: ({required accountId}) async {
          accounts.add(accountId);
          return AgentAccountSwitchOutcome.done;
        },
        move: ({required pluginId, required model, required accountId}) async {
          moves.add((pluginId, model, accountId));
          return AgentHarnessSwitched(agent: loaded.agent.copyWith(pluginId: pluginId));
        },
      ),
    );

    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-ai-account-acc-personal")));
    await tester.pumpAndSettle();
    // A harness that cannot start says why, and keeps the pick.
    await tester.tap(find.byKey(const Key("sesori-ai-harness-pi")));
    await tester.pumpAndSettle();
    expect(find.text("Pi cannot start now. Check it in Settings > Harnesses."), findsOneWidget);
    // Nothing applies until the switch.
    expect(accounts, isEmpty);
    expect(
      find.text(
        "SEO continues in a new conversation on Claude Code, with this one handed over. Its running turn stops.",
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const Key("sesori-ai-switch")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-ai-switch")));
    await tester.pumpAndSettle();

    expect(moves, [("claude", null, "acc-personal")]);
    expect(find.text("SEO moved to Claude Code"), findsOneWidget);
  });

  testWidgets("the AI sheet warns that a switch stops a turn the agent starts while the sheet is open", (
    tester,
  ) async {
    final states = StreamController<AgentDetailState>();
    addTearDown(states.close);
    final cubit = _MockAgentDetailCubit();
    whenListen(cubit, states.stream, initialState: loaded);
    final aiWrites = testAiWrites(read: _readOf(loaded));
    _stubReadAi(cubit: cubit, writes: aiWrites);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: aiWrites,
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();
    const note = "SEO continues in a new conversation on Claude Code, with this one handed over.";
    expect(find.text(note), findsOneWidget);

    states.add(loaded.copyWith(activity: const SesoriAgentActivity.working(backgroundTasks: 0)));
    await tester.pumpAndSettle();
    expect(find.text("$note Its running turn stops."), findsOneWidget);
  });

  testWidgets("a long AI chip label ends in an ellipsis on a narrow phone instead of overflowing", (tester) async {
    final font = FontLoader("packages/theme_prego/Satoshi Prego");
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await tester.runAsync(font.load);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openAgent(
      tester,
      state: loaded.copyWith(
        ai: (
          current: (
            pluginId: "codex",
            model: const AgentModel(providerID: "openai", modelID: "gpt-6.3-astra-preview", variant: "xhigh"),
            accountId: "long",
          ),
          modelName: "GPT-6.3 Astra Preview 2026-12-01",
          accountPending: false,
          moving: false,
        ),
        account: const HarnessAccountSummary(id: "long", label: "Client engagement account", email: null),
      ),
    );

    expect(tester.takeException(), isNull);
    final label = tester.widget<Text>(
      find.descendant(of: find.byKey(const Key("sesori-agent-ai-chip")), matching: find.byType(Text)),
    );
    expect(label.overflow, TextOverflow.ellipsis);
    expect(tester.getSize(find.byKey(const Key("sesori-agent-ai-chip"))).width, lessThanOrEqualTo(320));
  });

  testWidgets("a long agent name keeps clear of the buttons beside it at the desktop panel's width", (tester) async {
    final font = FontLoader("packages/theme_prego/Satoshi Prego");
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await tester.runAsync(font.load);
    // DesktopSidePanelLayout's default width.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (name, isCut) in [
      // Centred, it would end right at the pause button.
      ("Invoice helper", false),
      ("Quarterly invoice reconciliation and reminder helper", true),
    ]) {
      final cubit = _MockAgentDetailCubit();
      when(() => cubit.state).thenReturn(loaded.copyWith(agent: _seo.copyWith(name: name)));
      await tester.pumpWidget(_app(child: const SizedBox.shrink()));
      // Pushed, as the panel does, so the bar has its back button.
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => SesoriAgentView(
                aiWrites: testAiWrites(),
                loadModels: _noModels,
                createCubit: () => cubit,
                name: name,
                openSession: _noSession,
                openExternalLink: _noLink,
              ),
            ),
          );
      await tester.pumpAndSettle();

      final title = tester.getRect(find.byType(PregoNavTitle));
      final back = tester.getRect(find.widgetWithIcon(PregoButtonsIconGlass, TablerRegular.chevron_left));
      final pause = tester.getRect(find.widgetWithIcon(PregoButtonsIconGlass, TablerRegular.player_pause));
      expect(title.left - back.right, greaterThanOrEqualTo(PregoSpacing.xl), reason: name);
      expect(pause.left - title.right, greaterThanOrEqualTo(PregoSpacing.xl), reason: name);
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text(name), matching: find.byType(RichText)),
      );
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.didExceedMaxLines, isCut, reason: name);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets("a retired agent's AI chip still shows what it ran on, and a tap says it is retired", (tester) async {
    final cubit = await openAgent(tester, state: loaded.copyWith(agent: _seo.copyWith(retiredAt: 1)));
    expect(aiChipText("Codex · GPT-6.3 Astra · High"), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pumpAndSettle();
    expect(find.text("This agent is retired"), findsOneWidget);
    expect(find.text("SEO's AI"), findsNothing);
    verifyNever(cubit.readAi);
  });

  testWidgets("on a bridge that cannot set the model, a tap on the AI chip asks to update Sesori", (tester) async {
    final cubit = await openAgent(tester, state: loaded.copyWith(canSetModel: false));
    expect(aiChipText("Codex · GPT-6.3 Astra · High"), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
    await tester.pumpAndSettle();
    expect(find.text("Update Sesori on your computer to change this"), findsOneWidget);
    expect(find.text("SEO's AI"), findsNothing);
    verifyNever(cubit.readAi);
  });

  testWidgets("an agent's Work tab lists open work, its recurring duties and folds what is done", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_page);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("sesori-agent-work-open")), findsOneWidget);
    expect(find.text("Fix the sitemap"), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(
      tester
          .getSemantics(find.ancestor(of: find.text("Fix the sitemap"), matching: find.byType(PregoIconTextLine)))
          .label,
      "Not done\nFix the sitemap",
    );
    semantics.dispose();
    expect(
      find.ancestor(of: find.text("Fix the sitemap"), matching: find.byType(PregoReadableSelectionArea)),
      findsOneWidget,
    );
    final duty = find.byKey(const Key("sesori-agent-duty-rankings"));
    expect(duty, findsOneWidget);
    // A duty tags its projects, never its category.
    expect(find.descendant(of: duty, matching: find.text("Website")), findsNothing);
    expect(find.descendant(of: duty, matching: find.widgetWithText(PregoTag, "sesori")), findsOneWidget);
    expect(find.textContaining("Checks every 15 min"), findsOneWidget);
    expect(find.byKey(const Key("sesori-agent-done-done")).hitTestable(), findsNothing);

    await tester.ensureVisible(find.text("Show"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Show"));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("sesori-agent-done-done")), findsOneWidget);
  });

  testWidgets("finished work shows at once when nothing else is going on, and unfolds when that comes true", (
    tester,
  ) async {
    final busy = (_page as AgentDetailLoaded).copyWith(blockedItems: const [], wakeUps: const [], recurring: const []);
    final finished = busy.copyWith(
      openItems: const [],
      pullRequests: const [
        SesoriPullRequest(
          watch: SessionPullRequestWatch(
            repository: "octo/site",
            number: 7,
            title: "Faster pages",
            url: "https://github.com/octo/site/pull/7",
            autoMerge: false,
            status: PullRequestWatchStatus.merged(mergedAt: 5),
          ),
          owner: SesoriPullRequestOwner.agent(agentId: "seo", name: "SEO"),
          sessionId: "s-seo",
          otherSessionIds: [],
        ),
      ],
    );
    final done = find.byKey(const Key("sesori-agent-done-done"));

    await openAgent(tester, state: finished);
    expect(done, findsOneWidget);
    expect(find.text("Hide"), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    final cubit = _MockAgentDetailCubit();
    final states = StreamController<AgentDetailState>.broadcast();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: busy);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(done, findsNothing);

    states.add(finished);
    await tester.pumpAndSettle();
    expect(done, findsOneWidget);

    states.add(busy);
    await tester.pumpAndSettle();
    expect(done, findsOneWidget);

    // Hide is the user's choice: finishing more work does not undo it.
    await tester.tap(find.text("Hide"));
    await tester.pumpAndSettle();
    expect(done, findsNothing);
    states.add(finished);
    await tester.pumpAndSettle();
    states.add(busy);
    await tester.pumpAndSettle();
    states.add(finished);
    await tester.pumpAndSettle();
    expect(done, findsNothing);
  });

  for (final enabled in [true, false]) {
    testWidgets("finished work ${enabled ? "stays folded beside an active" : "shows beside a switched-off"} duty", (
      tester,
    ) async {
      final duty = _duty(id: "checks", cadence: _daily.cadence, label: null, enabled: enabled);
      await openAgent(
        tester,
        state: (_page as AgentDetailLoaded).copyWith(
          openItems: const [],
          blockedItems: const [],
          wakeUps: const [],
          recurring: [duty],
          pullRequests: const [],
        ),
      );
      expect(find.text("Duty checks"), findsOneWidget);
      expect(find.byKey(const Key("sesori-agent-done-done")), enabled ? findsNothing : findsOneWidget);
    });
  }

  testWidgets("an agent's one-off duty sits under Duties with an alarm and reads its time once", (tester) async {
    final at = DateTime(2027, 1, 2, 9);
    final oneOff = _duty(
      id: "recheck",
      cadence: const SesoriDutyCadence.scheduled(
        schedule: TaskSchedule.once(at: TaskLocalDateTime(year: 2027, month: 1, day: 2, hour: 9, minute: 0)),
        timeZone: "UTC",
      ),
      label: null,
    ).copyWith(nextDueAt: at.millisecondsSinceEpoch);
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(
      (_page as AgentDetailLoaded).copyWith(wakeUps: const [], recurring: [_daily, oneOff]),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();

    expect(find.text("Duties"), findsOneWidget);
    expect(find.text("Wake-ups"), findsNothing);
    final row = find.byKey(const Key("sesori-agent-duty-recheck"));
    expect(find.descendant(of: row, matching: find.byIcon(TablerRegular.alarm)), findsOneWidget);
    expect(find.descendant(of: row, matching: find.textContaining("next")), findsNothing);
    final daily = find.byKey(const Key("sesori-agent-duty-rankings"));
    expect(find.descendant(of: daily, matching: find.byIcon(TablerRegular.repeat)), findsOneWidget);
  });

  testWidgets("a duty from a newer bridge has a neutral icon and no next time", (tester) async {
    final next = DateTime(2027, 1, 2, 9).millisecondsSinceEpoch;
    final unknownCadence = _duty(
      id: "cadence",
      cadence: const SesoriDutyCadence.unknown(),
      label: null,
    ).copyWith(nextDueAt: next);
    final unknownSchedule = _duty(
      id: "schedule",
      cadence: const SesoriDutyCadence.scheduled(schedule: TaskSchedule.unknown(), timeZone: "UTC"),
      label: null,
    ).copyWith(nextDueAt: next);
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(
      (_page as AgentDetailLoaded).copyWith(wakeUps: const [], recurring: [unknownCadence, unknownSchedule]),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();

    for (final id in ["cadence", "schedule"]) {
      final row = find.byKey(Key("sesori-agent-duty-$id"));
      expect(find.descendant(of: row, matching: find.byIcon(TablerRegular.calendar)), findsOneWidget);
      expect(find.descendant(of: row, matching: find.byIcon(TablerRegular.repeat)), findsNothing);
      expect(find.descendant(of: row, matching: find.textContaining("next")), findsNothing);
    }
  });

  testWidgets("an agent's page stops a running turn, pauses and resumes it, and says when that fails", (
    tester,
  ) async {
    final cubit = _MockAgentDetailCubit();
    final running = (_page as AgentDetailLoaded).copyWith(
      activity: const SesoriAgentActivity.working(backgroundTasks: 0),
    );
    when(() => cubit.state).thenReturn(running);
    when(cubit.stop).thenAnswer((_) async => false);
    when(() => cubit.setPaused(paused: true)).thenAnswer((_) async => AgentPauseOutcome.olderBridge);
    when(() => cubit.setPaused(paused: false)).thenAnswer((_) async => AgentPauseOutcome.failed);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel("Resume"), findsNothing);
    await tester.tap(find.bySemanticsLabel("Stop"));
    await tester.pumpAndSettle();
    verify(cubit.stop).called(1);
    expect(find.text("Could not stop the agent. Reconnect and try again."), findsOneWidget);
    await tester.tap(find.bySemanticsLabel("Pause"));
    await tester.pumpAndSettle();
    expect(find.text("Update your bridge to pause and resume agents."), findsOneWidget);

    // A paused agent that does not run offers only Resume, and names who
    // paused it.
    when(() => cubit.state).thenReturn(
      running.copyWith(
        activity: const SesoriAgentActivity.idle(),
        agent: _seo.copyWith(
          pause: const SesoriAgentPauseSummary(
            pausedAt: 0,
            reason: "Paused from the app",
            pausedBy: SesoriAgentPausedBy.user,
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          key: const ValueKey("paused"),
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,

          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("paused by you"), findsOneWidget);
    expect(find.bySemanticsLabel("Stop"), findsNothing);
    expect(find.bySemanticsLabel("Pause"), findsNothing);
    await tester.tap(find.bySemanticsLabel("Resume"));
    await tester.pumpAndSettle();
    verify(() => cubit.setPaused(paused: false)).called(1);
    expect(find.text("Could not resume the agent. Reconnect and try again."), findsOneWidget);
  });

  testWidgets("an agent's Work tab lists its wake-ups, each with a Cancel that says when it fails", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_page);
    when(() => cubit.cancelWakeUp(wakeUpId: "report")).thenAnswer((_) async => false);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();

    final row = find.byKey(const Key("sesori-agent-wake-up-report"));
    expect(find.text("Wake-ups"), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text("Send the weekly report")), findsOneWidget);
    expect(find.descendant(of: row, matching: find.textContaining("Repeats · Runs a command")), findsOneWidget);
    // Wake-ups come after the active work and before the recurring duties.
    expect(
      tester.getTopLeft(row).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key("sesori-agent-duty-rankings"))).dy),
    );

    final cancel = find.byKey(const Key("sesori-agent-wake-up-cancel-report"));
    await tester.ensureVisible(cancel);
    await tester.pumpAndSettle();
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    verify(() => cubit.cancelWakeUp(wakeUpId: "report")).called(1);
    expect(find.text("Could not cancel the wake-up. It may still run. Reconnect and try again."), findsOneWidget);
  });

  testWidgets("the Wake-ups section closes, rather than jumps away, when its last wake-up is cancelled", (
    tester,
  ) async {
    final cubit = _MockAgentDetailCubit();
    final states = StreamController<AgentDetailState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: _page);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();
    final duty = find.byKey(const Key("sesori-agent-duty-rankings"));
    final before = tester.getTopLeft(duty).dy;

    states.add((_page as AgentDetailLoaded).copyWith(wakeUps: const []));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    final midway = tester.getTopLeft(duty).dy;
    expect(midway, lessThan(before));
    await tester.pumpAndSettle();

    expect(find.text("Wake-ups"), findsNothing);
    expect(tester.getTopLeft(duty).dy, lessThan(midway), reason: "the rows below rise over time, not at once");
  });

  testWidgets("an agent's Work tab has no Worktrees section while it has no worktrees", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_page);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Worktrees"), findsNothing);
    expect(find.byKey(const Key("sesori-agent-worktree-wt-merged")), findsNothing);
  });

  testWidgets("an agent's Work tab lists its worktrees last, with branch, verdict and folder", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_pageWithWorktrees);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final merged = find.byKey(const Key("sesori-agent-worktree-wt-merged"));
    final dirty = find.byKey(const Key("sesori-agent-worktree-wt-dirty"));
    await tester.ensureVisible(dirty);
    await tester.pumpAndSettle();
    expect(find.text("Worktrees"), findsOneWidget);
    expect(find.descendant(of: merged, matching: find.text("feat/titles")), findsOneWidget);
    expect(
      find.descendant(of: merged, matching: find.text("Merged, safe to remove\n/worktrees/site-1a2b/feat-titles")),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dirty, matching: find.text("Kept: has local changes\n/worktrees/site-1a2b/feat-sitemap")),
      findsOneWidget,
    );
    expect(tester.getTopLeft(merged).dy, lessThan(tester.getTopLeft(dirty).dy));
  });

  testWidgets("removing a worktree that is not safe to remove says why and keeps its row", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_pageWithWorktrees);
    when(() => cubit.removeWorktree(worktreeId: "wt-dirty")).thenAnswer(
      (_) async => const AgentWorktreeRemoveAnswered(verdict: SesoriAgentWorktreeVerdict.uncommittedChanges),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final remove = find.byKey(const Key("sesori-agent-worktree-remove-wt-dirty"));
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();

    verify(() => cubit.removeWorktree(worktreeId: "wt-dirty")).called(1);
    expect(find.text("Kept the worktree"), findsOneWidget);
    expect(find.text("has local changes"), findsOneWidget);
    expect(find.byKey(const Key("sesori-agent-worktree-wt-dirty")), findsOneWidget);
  });

  testWidgets("a removed worktree's row closes and the removal is confirmed", (tester) async {
    final cubit = _MockAgentDetailCubit();
    final states = StreamController<AgentDetailState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: _pageWithWorktrees);
    when(() => cubit.removeWorktree(worktreeId: "wt-merged")).thenAnswer((_) async {
      states.add(_pageWithWorktrees.copyWith(worktrees: const [_dirtyWorktree]));
      return const AgentWorktreeRemoveAnswered(verdict: SesoriAgentWorktreeVerdict.removable);
    });
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final remove = find.byKey(const Key("sesori-agent-worktree-remove-wt-merged"));
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();

    expect(find.text("Removed the worktree. Its branch stays."), findsOneWidget);
    expect(find.byKey(const Key("sesori-agent-worktree-wt-merged")), findsNothing);
    expect(find.byKey(const Key("sesori-agent-worktree-wt-dirty")), findsOneWidget);
  });

  testWidgets("an agent's Work tab lists blocked work after open work, with what each item waits on", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_page);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();

    expect(find.text("Blocked · 1"), findsOneWidget);
    expect(
      tester.getTopLeft(find.text("Blocked · 1")).dy,
      greaterThan(tester.getTopLeft(find.byKey(const Key("sesori-agent-work-open"))).dy),
    );
    expect(tester.getTopLeft(find.text("Blocked · 1")).dy, lessThan(tester.getTopLeft(find.text("Duties")).dy));
    final card = find.byKey(const Key("sesori-agent-blocked-launch"));
    expect(find.descendant(of: card, matching: find.text("Item launch")), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text("Reason launch")), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text("Waiting on")), findsOneWidget);

    Finder line({required String text}) => find.descendant(
      of: card,
      matching: find.ancestor(of: find.text(text), matching: find.byType(PregoIconTextLine)),
    );
    void expectLine({required String text, required IconData icon}) => expect(
      find.descendant(
        of: line(text: text),
        matching: find.byIcon(icon),
      ),
      findsOneWidget,
      reason: text,
    );
    expectLine(text: "PR #2015", icon: TablerRegular.circle);
    expectLine(text: "“Review the draft” (Sesori)", icon: TablerRegular.circle);
    // An answered page is checked.
    expectLine(text: "Question “Pricing tiers”", icon: TablerRegular.circle_check);
    // A screen reader hears whether each wait ended, not just its name.
    final semantics = tester.ensureSemantics();
    expect(tester.getSemantics(line(text: "PR #2015")).label, "Waiting\nPR #2015");
    expect(tester.getSemantics(line(text: "Question “Pricing tiers”")).label, "Done\nQuestion “Pricing tiers”");
    semantics.dispose();
    expect(find.descendant(of: card, matching: find.text("Sesori decides")), findsNothing);
    expect(
      find.ancestor(of: find.text("Reason launch"), matching: find.byType(PregoReadableSelectionArea)),
      findsOneWidget,
    );
  });

  testWidgets("an item that blocks while the user touches the Work tab keeps its place until they let go", (
    tester,
  ) async {
    final cubit = _MockAgentDetailCubit();
    final states = StreamController<AgentDetailState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: _page);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();
    final opened = find.byKey(const Key("sesori-agent-work-open"));
    final top = tester.getTopLeft(opened).dy;

    final finger = await tester.startGesture(tester.getCenter(opened));
    if (_page case final AgentDetailLoaded page) {
      final blocked = _blocked(id: "open", until: const SesoriWorkUnblock.sesoriDecides(), waitsOnSesori: true);
      states.add(page.copyWith(openItems: const [], blockedItems: [...page.blockedItems, blocked]));
    }
    await tester.pump();
    await tester.pump();
    final held = find.byKey(const Key("sesori-agent-blocked-open"));
    expect(held, findsOneWidget, reason: "the card shows its new state in place");
    expect(tester.getTopLeft(held).dy, top);
    expect(find.text("Blocked · 1"), findsOneWidget);

    await finger.up();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text("Blocked · 2"), findsOneWidget);
    expect(tester.getTopLeft(held).dy, greaterThan(tester.getTopLeft(find.text("Blocked · 2")).dy));
  });

  testWidgets("a blocked item names each kind of wait, and a refusal or no waits leave it to Sesori", (tester) async {
    final cubit = _MockAgentDetailCubit();
    const cantDo = SesoriWorkLinkResolution(outcome: SesoriWorkLinkOutcome.cantDo, resolvedAt: 1, detail: "No access");
    when(() => cubit.state).thenReturn(
      (_page as AgentDetailLoaded).copyWith(
        openItems: const [],
        recurring: const [],
        doneItems: const [],
        blockedItems: [
          _blocked(
            id: "setup",
            until: SesoriWorkUnblock.links(
              links: [
                const SesoriWorkLink.todo(todoId: "t1", title: "Set up the account", resolution: cantDo),
                const SesoriWorkLink.questionPage(
                  pageId: "p2",
                  title: "Launch copy",
                  resolution: SesoriWorkLinkResolution(
                    outcome: SesoriWorkLinkOutcome.rejected,
                    resolvedAt: 1,
                    detail: null,
                  ),
                ),
                SesoriWorkLink.time(at: DateTime(2026, 1, 1, 9).millisecondsSinceEpoch, resolution: null),
                const SesoriWorkLink.workItem(
                  agentId: "gone",
                  agentName: null,
                  itemId: "x",
                  itemName: "Old task",
                  resolution: null,
                ),
                const SesoriWorkLink.unknown(),
              ],
            ),
            waitsOnSesori: true,
          ),
          _blocked(id: "pick", until: const SesoriWorkUnblock.sesoriDecides(), waitsOnSesori: true),
        ],
      ),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();

    final setup = find.byKey(const Key("sesori-agent-blocked-setup"));
    expect(find.descendant(of: setup, matching: find.text("To-do “Set up the account” · can't do")), findsOneWidget);
    expect(find.descendant(of: setup, matching: find.text("Question “Launch copy” · rejected")), findsOneWidget);
    expect(find.descendant(of: setup, matching: find.textContaining("Until ")), findsOneWidget);
    expect(find.descendant(of: setup, matching: find.text("“Old task”")), findsOneWidget);
    expect(find.descendant(of: setup, matching: find.text("Something a newer app shows")), findsOneWidget);
    expect(find.descendant(of: setup, matching: find.byIcon(TablerRegular.circle_x)), findsNWidgets(2));
    expect(find.descendant(of: setup, matching: find.text("Sesori decides")), findsOneWidget);

    final pick = find.byKey(const Key("sesori-agent-blocked-pick"));
    expect(find.descendant(of: pick, matching: find.text("Sesori decides")), findsOneWidget);
    expect(find.text("Blocked · 2"), findsOneWidget);
  });

  testWidgets("a wait that ended without being done never reads as done", (tester) async {
    final cubit = _MockAgentDetailCubit();
    SesoriWorkLink link(SesoriWorkLinkOutcome outcome) => SesoriWorkLink.todo(
      todoId: outcome.name,
      title: outcome.name,
      resolution: SesoriWorkLinkResolution(outcome: outcome, resolvedAt: 1, detail: null),
    );
    when(() => cubit.state).thenReturn(
      (_page as AgentDetailLoaded).copyWith(
        openItems: const [],
        recurring: const [],
        doneItems: const [],
        blockedItems: [
          _blocked(
            id: "setup",
            until: SesoriWorkUnblock.links(
              links: [
                link(SesoriWorkLinkOutcome.done),
                link(SesoriWorkLinkOutcome.closed),
                link(SesoriWorkLinkOutcome.deleted),
                link(SesoriWorkLinkOutcome.unknown),
              ],
            ),
            waitsOnSesori: false,
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();

    IconData iconOf(SesoriWorkLinkOutcome outcome) => tester
        .widget<PregoIconTextLine>(
          find.ancestor(of: find.text("To-do “${outcome.name}”"), matching: find.byType(PregoIconTextLine)),
        )
        .icon;
    expect(iconOf(SesoriWorkLinkOutcome.done), TablerRegular.circle_check);
    expect(iconOf(SesoriWorkLinkOutcome.closed), TablerRegular.circle_x);
    expect(iconOf(SesoriWorkLinkOutcome.deleted), TablerRegular.circle_x);
    expect(iconOf(SesoriWorkLinkOutcome.unknown), TablerRegular.circle);
  });

  testWidgets("an agent's Skills tab shows its instructions, its own skills, then shared ones", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_page);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Skills"));
    await tester.pumpAndSettle();

    final instructions = tester.getTopLeft(find.text("Keep the site fast.")).dy;
    final own = tester.getTopLeft(find.byKey(const Key("sesori-agent-skill-titles"))).dy;
    final shared = tester.getTopLeft(find.byKey(const Key("sesori-agent-skill-tone"))).dy;
    expect(instructions, lessThan(own));
    expect(own, lessThan(shared));
  });

  testWidgets("tapping a skill opens its sheet with the whole skill shown, without a Show all fold", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_page);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: _noModels,
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,
          openExternalLink: _noLink,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Skills"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-agent-skill-tone")));
    await tester.pumpAndSettle();

    final sheet = find.byType(PregoBottomSheet);
    expect(find.descendant(of: sheet, matching: find.text("Show all")), findsNothing);
    expect(find.descendant(of: sheet, matching: find.text("Step 8 of tone")).hitTestable(), findsOneWidget);
  });

  testWidgets("Calendar groups fires by day, lists checks apart, and tags duties with their projects only", (
    tester,
  ) async {
    final cubit = _MockCalendarCubit();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow9 = today.add(const Duration(days: 1, hours: 9));
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(
        days: [
          CalendarDay(
            date: today.add(const Duration(days: 1)),
            fires: [CalendarFire(duty: _daily, at: tomorrow9)],
          ),
        ],
        checks: [_uptime],
        off: const [],
        agentNames: const {"seo": "SEO"},
        owner: null,
      ),
    );
    await tester.pumpWidget(_app(child: SesoriCalendarView(createCubit: () => cubit)));
    await tester.pumpAndSettle();

    expect(find.textContaining("Tomorrow"), findsOneWidget);
    expect(find.byKey(Key("sesori-calendar-fire-rankings-${tomorrow9.millisecondsSinceEpoch}")), findsOneWidget);
    expect(find.byKey(const Key("sesori-calendar-check-uptime")), findsOneWidget);
    // Each duty row tags its projects by folder name, never its category.
    final fire = find.byKey(Key("sesori-calendar-fire-rankings-${tomorrow9.millisecondsSinceEpoch}"));
    expect(find.descendant(of: fire, matching: find.widgetWithText(PregoTag, "sesori")), findsOneWidget);
    expect(find.text("Website"), findsNothing);
  });

  testWidgets("Calendar lists duties that are off below Checks, and says so", (tester) async {
    final cubit = _MockCalendarCubit();
    final cleanup = _duty(
      id: "cleanup",
      cadence: const SesoriDutyCadence.scheduled(
        schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 11, minute: 0)),
        timeZone: "UTC",
      ),
      label: null,
      enabled: false,
    );
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(
        days: const [],
        checks: [_uptime],
        off: [cleanup],
        agentNames: const {"seo": "SEO"},
        owner: null,
      ),
    );
    await tester.pumpWidget(_app(child: SesoriCalendarView(createCubit: () => cubit)));
    await tester.pumpAndSettle();

    final row = find.byKey(const Key("sesori-calendar-off-cleanup"));
    expect(
      find.descendant(of: row, matching: find.textContaining(RegExp(r"^SEO · Every day at .* · off$"))),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.text("Off")).dy,
      greaterThan(tester.getBottomLeft(find.byKey(const Key("sesori-calendar-check-uptime"))).dy),
    );

    // Only a duty that is off: the page is not empty.
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(days: const [], checks: const [], off: [cleanup], agentNames: const {}, owner: null),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriCalendarView(key: UniqueKey(), createCubit: () => cubit),
      ),
    );
    await tester.pumpAndSettle();
    expect(row, findsOneWidget);
    expect(find.text("Nothing is planned for the next two weeks."), findsNothing);
  });

  testWidgets("Calendar offers All, Sesori and a chip per agent, Sesori chosen at first, and filters by owner", (
    tester,
  ) async {
    final cubit = _MockCalendarCubit();
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(
        days: const [],
        checks: [_uptime],
        off: const [],
        agentNames: const {"seo": "SEO", "billing": "Billing"},
        owner: const CalendarOwner.sesori(),
      ),
    );
    await tester.pumpWidget(_app(child: SesoriCalendarView(createCubit: () => cubit)));
    await tester.pumpAndSettle();

    bool? isSelected(String key) => tester
        .widget<Semantics>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Semantics)).first)
        .properties
        .selected;
    expect(
      find.descendant(of: find.byKey(const Key("sesori-calendar-owner-sesori")), matching: find.text("Sesori")),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key("sesori-calendar-owner-seo")), matching: find.text("SEO")),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key("sesori-calendar-owner-billing")), matching: find.text("Billing")),
      findsOneWidget,
    );
    expect(isSelected("sesori-calendar-filter-all"), isFalse);
    expect(isSelected("sesori-calendar-owner-sesori"), isTrue);
    expect(isSelected("sesori-calendar-owner-seo"), isFalse);

    await tester.tap(find.byKey(const Key("sesori-calendar-owner-seo")));
    verify(() => cubit.selectOwner(owner: const CalendarOwner.agent(agentId: "seo"))).called(1);
    await tester.tap(find.byKey(const Key("sesori-calendar-filter-all")));
    verify(() => cubit.selectOwner(owner: null)).called(1);
  });

  testWidgets("a Calendar chip answers a tap 21 pt above or below its centre", (tester) async {
    final cubit = _MockCalendarCubit();
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(
        days: const [],
        checks: [_uptime],
        off: const [],
        agentNames: const {"seo": "SEO"},
        owner: null,
      ),
    );
    await tester.pumpWidget(_app(child: SesoriCalendarView(createCubit: () => cubit)));
    await tester.pumpAndSettle();

    final chip = find.byKey(const Key("sesori-calendar-owner-seo"));
    expect(tester.getSize(chip).height, greaterThanOrEqualTo(44));
    await tester.tapAt(tester.getCenter(chip) + const Offset(0, 21));
    await tester.tapAt(tester.getCenter(chip) - const Offset(0, 21));
    verify(() => cubit.selectOwner(owner: const CalendarOwner.agent(agentId: "seo"))).called(2);
  });

  testWidgets("Calendar shows no owner chips while every duty is Sesori's", (tester) async {
    final cubit = _MockCalendarCubit();
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(days: const [], checks: [_uptime], off: const [], agentNames: const {}, owner: null),
    );
    await tester.pumpWidget(_app(child: SesoriCalendarView(createCubit: () => cubit)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("sesori-calendar-filter-all")), findsNothing);
    expect(find.byKey(const Key("sesori-calendar-owner-sesori")), findsNothing);
  });

  testWidgets("a duty's long project name ends in an ellipsis instead of overflowing its row", (tester) async {
    final cubit = _MockCalendarCubit();
    final long = _duty(
      id: "long",
      cadence: const SesoriDutyCadence.script(everyMinutes: 15),
      label: null,
      projects: ["/work/${"a-very-long-project-folder-name" * 8}"],
    );
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(
        days: const [],
        checks: [long],
        off: const [],
        agentNames: const {"seo": "SEO"},
        owner: null,
      ),
    );
    await tester.pumpWidget(_app(child: SesoriCalendarView(createCubit: () => cubit)));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key("sesori-calendar-check-long")), findsOneWidget);
  });

  testWidgets("tapping the Calendar's chosen owner shows everyone's duties again", (tester) async {
    final cubit = _MockCalendarCubit();
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(
        days: const [],
        checks: [_uptime],
        off: const [],
        agentNames: const {"seo": "SEO"},
        owner: const CalendarOwner.agent(agentId: "seo"),
      ),
    );
    await tester.pumpWidget(_app(child: SesoriCalendarView(createCubit: () => cubit)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("sesori-calendar-owner-seo")));
    verify(() => cubit.selectOwner(owner: null)).called(1);
  });

  testWidgets("on a desktop page the calendar's chips show the hand and still filter, and its duties are selectable", (
    tester,
  ) async {
    final cubit = _MockCalendarCubit();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(
        days: [
          CalendarDay(
            date: today.add(const Duration(days: 1)),
            fires: [CalendarFire(duty: _daily, at: today.add(const Duration(days: 1, hours: 9)))],
          ),
        ],
        checks: [_uptime],
        off: const [],
        agentNames: const {"seo": "SEO", "billing": "Billing"},
        owner: null,
      ),
    );
    // As the desktop shell shows every page: inside one page selection area.
    await tester.pumpWidget(
      _app(
        child: PregoReadableSelectionArea(page: true, child: SesoriCalendarView(createCubit: () => cubit)),
      ),
    );
    await tester.pumpAndSettle();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    final billing = tester.getCenter(find.byKey(const Key("sesori-calendar-owner-billing")));
    await mouse.moveTo(billing);
    await tester.pump();
    expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1), SystemMouseCursors.click);

    await mouse.down(billing);
    await mouse.up();
    await tester.pump();
    verify(() => cubit.selectOwner(owner: const CalendarOwner.agent(agentId: "billing"))).called(1);

    // The duties' text is the page's to select and copy; the chips are not.
    final page = tester.state<PregoReadableSelectionAreaState>(find.byType(PregoReadableSelectionArea));
    page.selectAll();
    await tester.pump();
    final selected = page.selectedText ?? "";
    expect(selected, contains("Duty rankings"));
    expect(selected, contains("Duty uptime"));
    expect(selected, isNot(contains("Billing")));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets("a pull to refresh of the agents that fails while they show says so", (tester) async {
    final cubit = _MockAgentsCubit();
    when(() => cubit.state).thenReturn(
      const AgentsState.loaded(
        sesori: SesoriAgentActivity.idle(),
        sesoriOutage: null,
        agents: [AgentsRow(agent: _seo, activity: SesoriAgentActivity.idle(), nextDueAt: null)],
        retired: [],
      ),
    );
    when(cubit.refresh).thenAnswer((_) async => false);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentsView(
          createCubit: () => cubit,
          onOpenAgent: ({required agent}) {},
          onOpenSesori: () {},
          onOpenSesoriWork: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.fling(find.byType(CustomScrollView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(cubit.refresh).called(1);
    expect(find.text("Couldn't refresh the agents"), findsOneWidget);
    expect(find.text("Your computer didn't answer. Showing what loaded last."), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets("a pull to refresh of the calendar that fails while it shows says so", (tester) async {
    final cubit = _MockCalendarCubit();
    when(() => cubit.state).thenReturn(
      CalendarState.loaded(
        days: const [],
        checks: [_uptime],
        off: const [],
        agentNames: const {"seo": "SEO"},
        owner: null,
      ),
    );
    when(cubit.refresh).thenAnswer((_) async => false);
    await tester.pumpWidget(_app(child: SesoriCalendarView(createCubit: () => cubit)));
    await tester.pumpAndSettle();

    await tester.fling(find.byType(CustomScrollView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(cubit.refresh).called(1);
    expect(find.text("Couldn't refresh the calendar"), findsOneWidget);
    expect(find.text("Your computer didn't answer. Showing what loaded last."), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}

void _noSession({
  required String projectId,
  required String sessionId,
  required String? sessionTitle,
  required bool readOnly,
}) {}
