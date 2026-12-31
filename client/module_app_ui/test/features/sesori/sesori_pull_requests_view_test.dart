import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockSesoriPullRequestsCubit() extends MockCubit<SesoriPullRequestsState> implements SesoriPullRequestsCubit;

class _MockAgentDetailCubit() extends MockCubit<AgentDetailState> implements AgentDetailCubit;

Widget _app({required Widget child}) => MaterialApp.router(
  theme: buildPregoThemeData(brightness: Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  routerConfig: GoRouter(
    routes: [GoRoute(path: "/", builder: (_, _) => child)],
  ),
);

const _seo = SesoriPullRequestOwner.agent(agentId: "seo", name: "SEO");

SesoriPullRequest _pullRequest({
  required int number,
  required PullRequestWatchStatus status,
  required SesoriPullRequestOwner owner,
}) => SesoriPullRequest(
  watch: SessionPullRequestWatch(
    repository: "octo/site",
    number: number,
    title: "PR $number",
    url: "https://github.com/octo/site/pull/$number",
    autoMerge: false,
    status: status,
  ),
  owner: owner,
  sessionId: "session-$number",
  otherSessionIds: const [],
);

final _toMerge = _pullRequest(
  number: 1,
  status: const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]),
  owner: _seo,
);
final _inReview = _pullRequest(
  number: 2,
  status: const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.ciFailing]),
  owner: const SesoriPullRequestOwner.sesori(),
);
final _ready = _pullRequest(number: 3, status: const PullRequestWatchStatus.ready(), owner: _seo);
final _merged = _pullRequest(number: 4, status: const PullRequestWatchStatus.merged(mergedAt: 5), owner: _seo);

AgentDetailState _agentPage({required List<SesoriPullRequest> pullRequests}) => AgentDetailState.loaded(
  agent: const SesoriAgentSummary(
    id: "seo",
    name: "SEO",
    label: null,
    pluginId: "codex",
    sessionNumber: 1,
    sessionId: "seo-session",
    pause: null,
    retiredAt: null,
    outage: null,
  ),
  projectId: "project-1",
  ai: null,
  account: null,
  canSetModel: false,
  accounts: const {},
  harnesses: const [],
  activity: const SesoriAgentActivity.idle(),
  openItems: const [],
  blockedItems: const [],
  doneItems: const [],
  wakeUps: const [],
  pullRequests: pullRequests,
  recurring: const [],
  skills: const SesoriAgentSkills(instructions: null, own: [], shared: []),
  worktrees: const [],
);

void main() {
  setUpAll(() => registerFallbackValue(_toMerge));

  testWidgets("Pull requests groups them, tags each with who watches it, folds Merged and opens a row's card", (
    tester,
  ) async {
    final cubit = _MockSesoriPullRequestsCubit();
    when(
      () => cubit.state,
    ).thenReturn(SesoriPullRequestsState.loaded(pullRequests: [_merged, _ready, _inReview, _toMerge]));
    final opened = <Uri>[];
    await tester.pumpWidget(
      _app(
        child: Scaffold(
          body: BlocProvider<SesoriPullRequestsCubit>.value(
            value: cubit,
            child: SesoriPullRequestsView(
              openExternalLink: ({required url, required mode}) async {
                opened.add(url);
                return true;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top("Needs you"), lessThan(top("PR 1")));
    expect(top("PR 1"), lessThan(top("In review")));
    expect(top("In review"), lessThan(top("PR 2")));
    expect(top("PR 2"), lessThan(top("Ready")));
    expect(top("Ready"), lessThan(top("PR 3")));
    expect(top("PR 3"), lessThan(top("Merged · 1")));
    expect(find.text("Sesori"), findsOneWidget);
    expect(find.text("SEO"), findsNWidgets(2));
    expect(find.text("PR 4").hitTestable(), findsNothing);

    await tester.tap(find.text("Show"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("PR 4"));
    await tester.pumpAndSettle();
    expect(opened, isEmpty, reason: "a tab row opens its card, not GitHub");
    expect(find.byKey(const Key("sesori-pull-request-auto-merge")), findsNothing, reason: "merged has no auto-merge");

    await tester.tap(find.byKey(const Key("sesori-pull-request-open-on-github")));
    expect(opened, [Uri.parse("https://github.com/octo/site/pull/4")]);
  });

  Future<StreamController<SesoriPullRequestsState>> openCard(
    WidgetTester tester, {
    required _MockSesoriPullRequestsCubit cubit,
    required String title,
  }) async {
    final states = StreamController<SesoriPullRequestsState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: SesoriPullRequestsState.loaded(pullRequests: [_toMerge, _inReview]));
    await tester.pumpWidget(
      _app(
        child: Scaffold(
          body: BlocProvider<SesoriPullRequestsCubit>.value(
            value: cubit,
            child: SesoriPullRequestsView(openExternalLink: ({required url, required mode}) async => true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    return states;
  }

  testWidgets("a card whose watch ends shows it no longer watched and answers a tap on auto-merge", (tester) async {
    final cubit = _MockSesoriPullRequestsCubit();
    final states = await openCard(tester, cubit: cubit, title: "PR 1");

    states.add(SesoriPullRequestsState.loaded(pullRequests: [_inReview]));
    await tester.pumpAndSettle();
    expect(find.text("This pull request is no longer watched."), findsOneWidget);
    expect(find.byKey(const Key("sesori-pull-request-stop")), findsNothing);
    expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).onChanged, isNull);

    await tester.tap(find.byKey(const Key("sesori-pull-request-auto-merge")));
    await tester.pumpAndSettle();
    verifyNever(
      () => cubit.setAutoMerge(
        pullRequest: any(named: "pullRequest"),
        enabled: any(named: "enabled"),
      ),
    );
    expect(find.text("This pull request is no longer watched."), findsNWidgets(2), reason: "the card and an alert");
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets("a card closes when another profile opens", (tester) async {
    final cubit = _MockSesoriPullRequestsCubit();
    final states = await openCard(tester, cubit: cubit, title: "PR 1");
    expect(find.byKey(const Key("sesori-pull-request-stop")), findsOneWidget);

    states.add(const SesoriPullRequestsState.loading(showedTab: true));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("sesori-pull-request-stop")), findsNothing);
  });

  testWidgets("Stop watching stops the pull request as the card shows it now", (tester) async {
    final cubit = _MockSesoriPullRequestsCubit();
    when(() => cubit.stop(pullRequest: any(named: "pullRequest"))).thenAnswer((_) async => true);
    final states = await openCard(tester, cubit: cubit, title: "PR 1");
    // Another of the owner's sessions starts watching it while the card shows.
    final joined = _toMerge.copyWith(otherSessionIds: const ["side-chat-session"]);
    states.add(SesoriPullRequestsState.loaded(pullRequests: [joined, _inReview]));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("sesori-pull-request-stop")));
    await tester.pumpAndSettle();
    verify(() => cubit.stop(pullRequest: joined)).called(1);
  });

  testWidgets("an empty list leaves out the footer about opening one", (tester) async {
    final cubit = _MockSesoriPullRequestsCubit();
    when(() => cubit.state).thenReturn(const SesoriPullRequestsState.loaded(pullRequests: []));
    await tester.pumpWidget(
      _app(
        child: Scaffold(
          body: BlocProvider<SesoriPullRequestsCubit>.value(
            value: cubit,
            child: SesoriPullRequestsView(openExternalLink: ({required url, required mode}) async => true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining("Open one"), findsNothing);
  });

  testWidgets("a change a newer one replaced, or a watch that ended, answer as such", (tester) async {
    final cubit = _MockSesoriPullRequestsCubit();
    when(
      () => cubit.setAutoMerge(pullRequest: _toMerge, enabled: true),
    ).thenAnswer((_) async => const SesoriAutoMergeReplaced());
    when(
      () => cubit.setAutoMerge(pullRequest: _inReview, enabled: true),
    ).thenAnswer((_) async => const SesoriAutoMergeNotWatched());
    await openCard(tester, cubit: cubit, title: "PR 1");

    await tester.tap(find.byKey(const Key("sesori-pull-request-auto-merge")));
    await tester.pumpAndSettle();
    expect(find.text("Could not change auto-merge. Reconnect and try again."), findsNothing);
    expect(find.byType(PregoPopupAlertsNotifications), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tester.tap(find.text("PR 2"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-pull-request-auto-merge")));
    await tester.pumpAndSettle();
    expect(find.text("This pull request is no longer watched."), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets("the card's auto-merge and Stop watching say why when they fail", (tester) async {
    final cubit = _MockSesoriPullRequestsCubit();
    when(() => cubit.state).thenReturn(SesoriPullRequestsState.loaded(pullRequests: [_toMerge]));
    when(() => cubit.setAutoMerge(pullRequest: _toMerge, enabled: true)).thenAnswer(
      (_) async => const SesoriAutoMergeNotMerged(
        reason: PullRequestMergeFailureReason.refused,
        detail: "At least 1 approving review is required.",
      ),
    );
    when(() => cubit.stop(pullRequest: _toMerge)).thenAnswer((_) async => false);
    await tester.pumpWidget(
      _app(
        child: Scaffold(
          body: BlocProvider<SesoriPullRequestsCubit>.value(
            value: cubit,
            child: SesoriPullRequestsView(openExternalLink: ({required url, required mode}) async => true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("PR 1"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-pull-request-auto-merge")));
    await tester.pumpAndSettle();
    verify(() => cubit.setAutoMerge(pullRequest: _toMerge, enabled: true)).called(1);
    expect(find.text("Could not merge the pull request"), findsOneWidget);
    expect(find.text("At least 1 approving review is required."), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    await tester.tap(find.byKey(const Key("sesori-pull-request-stop")));
    await tester.pumpAndSettle();
    verify(() => cubit.stop(pullRequest: _toMerge)).called(1);
    expect(find.byKey(const Key("sesori-pull-request-stop")), findsNothing, reason: "the card closes");
    expect(find.text("Could not stop watching the pull request. Reconnect and try again."), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets("a pull request whose group changes waits while the tab is touched, then slides there", (tester) async {
    final cubit = _MockSesoriPullRequestsCubit();
    final states = StreamController<SesoriPullRequestsState>();
    addTearDown(states.close);
    whenListen(
      cubit,
      states.stream,
      initialState: SesoriPullRequestsState.loaded(pullRequests: [_toMerge, _inReview]),
    );
    await tester.pumpWidget(
      _app(
        child: Scaffold(
          body: BlocProvider<SesoriPullRequestsCubit>.value(
            value: cubit,
            child: SesoriPullRequestsView(openExternalLink: ({required url, required mode}) async => true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final firstTop = top("PR 1");
    final shownTop = top("PR 2");

    final finger = await tester.startGesture(tester.getCenter(find.text("PR 1")));
    // A watch change makes #2 ready to merge while the finger is down.
    states.add(
      SesoriPullRequestsState.loaded(
        pullRequests: [
          _toMerge,
          _pullRequest(
            number: 2,
            status: const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]),
            owner: const SesoriPullRequestOwner.sesori(),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(find.text("In review"), findsOneWidget, reason: "rows never move under a finger");
    expect(top("PR 2"), shownTop);
    expect(find.text("octo/site#2 · To merge"), findsOneWidget, reason: "only the row's content changes");

    await finger.cancel();
    await tester.pump(const Duration(milliseconds: 1900));
    expect(find.text("In review"), findsOneWidget);
    expect(top("PR 2"), shownTop);
    await tester.pump(const Duration(milliseconds: 100));
    // Partway through, the row is on its way rather than snapped there.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    final midTop = top("PR 2");
    await tester.pumpAndSettle();
    final settledTop = top("PR 2");
    expect(find.text("In review"), findsNothing);
    expect(top("PR 1"), firstTop);
    expect(settledTop, lessThan(shownTop));
    expect(midTop, allOf(greaterThan(settledTop), lessThan(shownTop)));
  });

  testWidgets("an agent's Work tab lists its open pull requests and folds merged ones", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_agentPage(pullRequests: [_merged, _ready]));
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: ({required projectId, required pluginId}) async => const [],
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,

          openExternalLink: ({required url, required mode}) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();

    expect(find.text("Pull requests"), findsOneWidget);
    expect(find.text("PR 3"), findsOneWidget);
    // The agent's own page does not tag its rows with it.
    expect(find.text("SEO"), findsOneWidget);
    expect(find.text("Merged · 1"), findsOneWidget);
    expect(find.text("PR 4").hitTestable(), findsNothing);
  });

  testWidgets("an agent's Work tab rows open the same detail card as Sesori's PRs tab", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_agentPage(pullRequests: [_merged, _ready]));
    final pullRequests = _MockSesoriPullRequestsCubit();
    when(() => pullRequests.state).thenReturn(SesoriPullRequestsState.loaded(pullRequests: [_merged, _ready]));
    when(() => pullRequests.stop(pullRequest: _ready)).thenAnswer((_) async => true);
    final opened = <Uri>[];
    await tester.pumpWidget(
      _app(
        child: BlocProvider<SesoriPullRequestsCubit>.value(
          value: pullRequests,
          child: SesoriAgentView(
            aiWrites: testAiWrites(),
            loadModels: ({required projectId, required pluginId}) async => const [],
            createCubit: () => cubit,
            name: "SEO",
            openSession: _noSession,

            openExternalLink: ({required url, required mode}) async {
              opened.add(url);
              return true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();

    await tester.tap(find.text("PR 3"));
    await tester.pumpAndSettle();
    expect(opened, isEmpty, reason: "a Work tab row opens its card, not GitHub");
    expect(find.byKey(const Key("sesori-pull-request-auto-merge")), findsOneWidget);
    await tester.tap(find.byKey(const Key("sesori-pull-request-open-on-github")));
    expect(opened, [Uri.parse("https://github.com/octo/site/pull/3")]);
    await tester.tap(find.byKey(const Key("sesori-pull-request-stop")));
    await tester.pumpAndSettle();
    verify(() => pullRequests.stop(pullRequest: _ready)).called(1);

    // A merged one opens its card too.
    await tester.tap(find.text("Show"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("PR 4"));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("sesori-pull-request-open-on-github")), findsOneWidget);
    expect(find.byKey(const Key("sesori-pull-request-auto-merge")), findsNothing);
  });

  testWidgets(
    "a Work tab card on a failed list loads it again, holds auto-merge and Stop until it loads, then follows it",
    (
      tester,
    ) async {
      final cubit = _MockAgentDetailCubit();
      when(() => cubit.state).thenReturn(_agentPage(pullRequests: [_ready]));
      final pullRequests = _MockSesoriPullRequestsCubit();
      final states = StreamController<SesoriPullRequestsState>();
      addTearDown(states.close);
      whenListen(pullRequests, states.stream, initialState: const SesoriPullRequestsState.loadFailed(showedTab: false));
      when(pullRequests.refresh).thenAnswer((_) async => true);
      await tester.pumpWidget(
        _app(
          child: BlocProvider<SesoriPullRequestsCubit>.value(
            value: pullRequests,
            child: SesoriAgentView(
              aiWrites: testAiWrites(),
              loadModels: ({required projectId, required pluginId}) async => const [],
              createCubit: () => cubit,
              name: "SEO",
              openSession: _noSession,

              openExternalLink: ({required url, required mode}) async => true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text("Work"));
      await tester.pumpAndSettle();

      await tester.tap(find.text("PR 3"));
      await tester.pumpAndSettle();
      verify(pullRequests.refresh).called(1);
      expect(find.byKey(const Key("sesori-pull-request-stop")), findsOneWidget);

      // Until a list loads, auto-merge and Stop can't change it, and a tap says why.
      const failed = "Pull requests couldn't load, so this one can't change here. Reconnect and try again.";
      expect(find.text(failed), findsNWidgets(2));
      expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).onChanged, isNull);
      await tester.tap(find.byKey(const Key("sesori-pull-request-auto-merge")));
      await tester.pumpAndSettle();
      verifyNever(
        () => pullRequests.setAutoMerge(
          pullRequest: any(named: "pullRequest"),
          enabled: any(named: "enabled"),
        ),
      );
      expect(find.text(failed), findsNWidgets(3), reason: "both rows and an alert");
      await tester.pumpAndSettle(const Duration(seconds: 5));
      // Stop would reach only the sessions the Work tab knew of.
      await tester.tap(find.byKey(const Key("sesori-pull-request-stop")));
      await tester.pumpAndSettle();
      verifyNever(() => pullRequests.stop(pullRequest: any(named: "pullRequest")));
      expect(find.byKey(const Key("sesori-pull-request-stop")), findsOneWidget, reason: "the card stays open");
      expect(find.text(failed), findsNWidgets(3), reason: "both rows and an alert");
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // The list loads with another of the agent's sessions watching it too.
      final loaded = _ready.copyWith(
        watch: _ready.watch.copyWith(autoMerge: true),
        otherSessionIds: const ["seo-later-session"],
      );
      when(() => pullRequests.stop(pullRequest: loaded)).thenAnswer((_) async => true);
      states.add(SesoriPullRequestsState.loaded(pullRequests: [loaded]));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("sesori-pull-request-stop")), findsOneWidget, reason: "the card stays open");
      expect(find.text("This pull request is no longer watched."), findsNothing);
      expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).value, isTrue);

      await tester.tap(find.byKey(const Key("sesori-pull-request-stop")));
      await tester.pumpAndSettle();
      verify(() => pullRequests.stop(pullRequest: loaded)).called(1);
    },
  );

  testWidgets("a card opened from an agent's Work tab closes when another profile opens", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_agentPage(pullRequests: [_ready]));
    final pullRequests = _MockSesoriPullRequestsCubit();
    final states = StreamController<SesoriPullRequestsState>();
    addTearDown(states.close);
    whenListen(pullRequests, states.stream, initialState: SesoriPullRequestsState.loaded(pullRequests: [_ready]));
    await tester.pumpWidget(
      _app(
        child: BlocProvider<SesoriPullRequestsCubit>.value(
          value: pullRequests,
          child: SesoriAgentView(
            aiWrites: testAiWrites(),
            loadModels: ({required projectId, required pluginId}) async => const [],
            createCubit: () => cubit,
            name: "SEO",
            openSession: _noSession,

            openExternalLink: ({required url, required mode}) async => true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("PR 3"));
    await tester.pumpAndSettle();

    // Its watch ends first: the card says so.
    states.add(const SesoriPullRequestsState.loaded(pullRequests: []));
    await tester.pumpAndSettle();
    expect(find.text("This pull request is no longer watched."), findsOneWidget);

    states.add(const SesoriPullRequestsState.loading(showedTab: true));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("sesori-pull-request-open-on-github")), findsNothing);
  });

  testWidgets("an agent's pull requests that come back after none were left join their groups afresh", (tester) async {
    final cubit = _MockAgentDetailCubit();
    final states = StreamController<AgentDetailState>();
    addTearDown(states.close);
    SesoriPullRequest pullRequest({required int number, required bool toMerge}) => _pullRequest(
      number: number,
      status: toMerge
          ? const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge])
          : const PullRequestWatchStatus.waiting(),
      owner: _seo,
    );
    whenListen(
      cubit,
      states.stream,
      initialState: _agentPage(
        pullRequests: [
          pullRequest(number: 1, toMerge: true),
          pullRequest(number: 2, toMerge: false),
        ],
      ),
    );
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: ({required projectId, required pluginId}) async => const [],
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,

          openExternalLink: ({required url, required mode}) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top("PR 1"), lessThan(top("PR 2")));

    states.add(_agentPage(pullRequests: []));
    await tester.pumpAndSettle();
    expect(find.text("PR 1"), findsNothing);

    // Both come back with their stages swapped while the tab shows none.
    states.add(
      _agentPage(
        pullRequests: [
          pullRequest(number: 1, toMerge: false),
          pullRequest(number: 2, toMerge: true),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(top("PR 2"), lessThan(top("PR 1")), reason: "nothing was shown for them to hold to");
  });

  testWidgets("a pull to refresh that fails while the list shows says so", (tester) async {
    final cubit = _MockSesoriPullRequestsCubit();
    when(() => cubit.state).thenReturn(SesoriPullRequestsState.loaded(pullRequests: [_ready]));
    when(cubit.refresh).thenAnswer((_) async => false);
    await tester.pumpWidget(
      _app(
        child: Scaffold(
          body: BlocProvider<SesoriPullRequestsCubit>.value(
            value: cubit,
            child: SesoriPullRequestsView(openExternalLink: ({required url, required mode}) async => true),
          ),
        ),
      ),
    );

    await tester.fling(find.text("PR 3"), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(cubit.refresh).called(1);
    expect(find.text("Couldn't refresh the pull requests"), findsOneWidget);
    expect(find.text("Your computer didn't answer. Showing what loaded last."), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets("an agent page whose pull requests fail to refresh says so", (tester) async {
    final cubit = _MockAgentDetailCubit();
    when(() => cubit.state).thenReturn(_agentPage(pullRequests: [_ready]));
    when(cubit.refresh).thenAnswer((_) async => AgentDetailRefresh.pullRequestsFailed);
    await tester.pumpWidget(
      _app(
        child: SesoriAgentView(
          aiWrites: testAiWrites(),
          loadModels: ({required projectId, required pluginId}) async => const [],
          createCubit: () => cubit,
          name: "SEO",
          openSession: _noSession,

          openExternalLink: ({required url, required mode}) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.fling(find.text("Work").last, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(cubit.refresh).called(1);
    expect(find.text("Couldn't refresh the pull requests"), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}

void _noSession({
  required String projectId,
  required String sessionId,
  required String? sessionTitle,
  required bool readOnly,
}) {}
