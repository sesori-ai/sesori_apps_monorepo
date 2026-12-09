import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

PullRequestWatchListItem _item({
  required int number,
  required String title,
  required PullRequestWatchStatus status,
  bool autoMerge = false,
}) => PullRequestWatchListItem(
  sessionId: "session-1",
  sessionTitle: "Fixture session",
  projectId: "project-1",
  watch: SessionPullRequestWatch(
    repository: "acme/web",
    number: number,
    title: title,
    url: "https://github.com/acme/web/pull/$number",
    autoMerge: autoMerge,
    status: status,
  ),
);

const _ciFailing = PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.ciFailing]);
const _toMerge = PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]);
const _agentOnIt = PullRequestWatchStatus.needsYou(
  reasons: [PullRequestWatchNeed.readyWithoutAutoMerge, PullRequestWatchNeed.newReviewComments],
);

void main() {
  late MockPullRequestWatchRepository repository;
  late MockSessionRepository sessions;
  late MockConnectionService connection;
  late StreamController<SseEvent> events;

  setUp(() {
    repository = MockPullRequestWatchRepository();
    sessions = MockSessionRepository();
    connection = MockConnectionService();
    events = StreamController<SseEvent>.broadcast();
    final statuses = BehaviorSubject<ConnectionStatus>.seeded(const ConnectionStatus.disconnected());
    when(() => connection.events).thenAnswer((_) => events.stream);
    when(() => connection.status).thenAnswer((_) => statuses);
    when(() => connection.currentStatus).thenAnswer((_) => statuses.value);
    addTearDown(statuses.close);
    addTearDown(events.close);
  });

  void answerList(List<PullRequestWatchListItem> watches) =>
      when(() => repository.listWatches()).thenAnswer((_) async => PullRequestWatchListSuccess(watches: watches));

  Future<void> changeTo(WidgetTester tester, List<PullRequestWatchListItem> watches) async {
    answerList(watches);
    events.add(SseEvent(data: const SesoriSseEvent.pullRequestWatchesChanged()));
    await tester.pumpAndSettle();
  }

  Future<void> pump(WidgetTester tester, Widget child) async {
    final cubit = PullRequestWatchListCubit(
      repository: repository,
      sessionRepository: sessions,
      connectionService: connection,
    );
    addTearDown(cubit.close);
    final projects = _MockProjectListCubit();
    whenListen(
      projects,
      const Stream<ProjectListState>.empty(),
      initialState: const ProjectListState.loaded(projects: [], folderProjects: [], scratchProject: null),
    );
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<PullRequestWatchListCubit>.value(value: cubit),
          BlocProvider<ProjectListCubit>.value(value: projects),
        ],
        child: MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("the home button shows only while pull requests are watched, with a count of those to merge", (
    tester,
  ) async {
    answerList([]);
    await pump(tester, PullRequestWatchesButton(size: PregoButtonsIconGlassSize.lg, onPressed: () {}));
    expect(find.byKey(const Key("home-pull-requests")), findsNothing);

    await changeTo(tester, [_item(number: 1, title: "Bump deps", status: const PullRequestWatchStatus.waiting())]);
    expect(find.byKey(const Key("home-pull-requests")), findsOneWidget);
    expect(find.bySemanticsLabel("Pull requests"), findsOneWidget);

    // The agent handles a failing check; it is not counted.
    await changeTo(tester, [_item(number: 1, title: "Bump deps", status: _ciFailing)]);
    expect(find.bySemanticsLabel("Pull requests"), findsOneWidget);

    await changeTo(tester, [_item(number: 1, title: "Bump deps", status: _toMerge)]);
    expect(find.text("1"), findsOneWidget);
    expect(find.bySemanticsLabel("Pull requests, 1 to merge"), findsOneWidget);
  });

  testWidgets("the home button waits hidden for the first load, then shows after a failure for its Retry", (
    tester,
  ) async {
    final firstLoad = Completer<PullRequestWatchListResult>();
    when(() => repository.listWatches()).thenAnswer((_) => firstLoad.future);
    var opened = 0;
    await pump(tester, PullRequestWatchesButton(size: PregoButtonsIconGlassSize.lg, onPressed: () => opened++));
    // No result yet: nothing flashes in on launch.
    expect(find.byKey(const Key("home-pull-requests")), findsNothing);

    firstLoad.complete(PullRequestWatchListFailure(error: ApiError.generic()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("home-pull-requests")), findsOneWidget);
    await tester.tap(find.byKey(const Key("home-pull-requests")));
    expect(opened, 1);

    // A load that confirms none are watched hides it.
    await changeTo(tester, []);
    expect(find.byKey(const Key("home-pull-requests")), findsNothing);
  });

  testWidgets("a merged row is marked Auto-merged only when the bridge merged it", (tester) async {
    final mergedAt = DateTime.now().millisecondsSinceEpoch;
    answerList([
      _item(
        number: 1,
        title: "Add search",
        status: PullRequestWatchStatus.merged(mergedAt: mergedAt, autoMerged: true),
        autoMerge: true,
      ),
      _item(
        number: 2,
        title: "Bump deps",
        status: PullRequestWatchStatus.merged(mergedAt: mergedAt, autoMerged: false),
        autoMerge: true,
      ),
    ]);
    await pump(
      tester,
      PullRequestWatchesList(
        sessionId: null,
        openExternalLink: ({required url, required mode}) async => true,
        onOpenSession: null,
      ),
    );

    expect(find.text("Merged"), findsOneWidget, reason: "one heading for both");
    expect(find.text("Auto-merged"), findsOneWidget);
    expect(find.text("Auto-merge"), findsNothing);
  });

  testWidgets("rows group by stage and change in place while the list is open", (tester) async {
    answerList([
      _item(number: 2, title: "Bump deps", status: const PullRequestWatchStatus.waiting(), autoMerge: true),
      _item(number: 1, title: "Add search", status: _ciFailing, autoMerge: true),
      _item(number: 3, title: "Fix login", status: _toMerge),
    ]);
    await pump(
      tester,
      PullRequestWatchesList(
        sessionId: null,
        openExternalLink: ({required url, required mode}) async => true,
        onOpenSession: ({
          required projectId,
          required projectName,
          required sessionId,
          required sessionTitle,
        }) {},
      ),
    );

    // The To merge heading and its row's status.
    expect(find.textContaining("To merge"), findsNWidgets(2));
    expect(find.text("Agent on it"), findsOneWidget);
    expect(find.text("Waiting"), findsOneWidget);
    expect(find.text("acme/web#1 · Agent on it · CI failing"), findsOneWidget);
    expect(find.textContaining("Waiting for checks or review, then merges automatically"), findsOneWidget);
    // Only the row the agent is on marks auto-merge; waiting says it in words.
    expect(find.byKey(const Key("pull-request-watch-auto-merge-mark")), findsOneWidget);
    expect(
      tester.getTopLeft(find.text("Fix login")).dy,
      lessThan(tester.getTopLeft(find.text("Add search")).dy),
      reason: "To merge comes first",
    );
    final agentOnItTop = tester.getTopLeft(find.text("Add search")).dy;

    await changeTo(tester, [
      _item(number: 2, title: "Bump deps", status: const PullRequestWatchStatus.waiting(), autoMerge: true),
      _item(number: 1, title: "Add search", status: const PullRequestWatchStatus.ready(), autoMerge: true),
      _item(number: 3, title: "Fix login", status: _toMerge),
    ]);
    // Still under Agent on it, where the user saw it; only its status changed.
    expect(find.text("Agent on it"), findsOneWidget);
    expect(find.text("Merges automatically"), findsNothing);
    expect(find.text("acme/web#1 · Merges automatically"), findsOneWidget);
    expect(tester.getTopLeft(find.text("Add search")).dy, agentOnItTop);
  });

  testWidgets("a fresh open whose reload changes a status moves the row to its group once left alone", (tester) async {
    // The list was last loaded while #2 still had review comments to answer.
    answerList([
      _item(number: 1, title: "Fix login", status: _toMerge),
      _item(number: 2, title: "Add search", status: _agentOnIt),
    ]);
    final open = ValueNotifier(false);
    addTearDown(open.dispose);
    await pump(
      tester,
      ValueListenableBuilder(
        valueListenable: open,
        builder: (context, isOpen, _) => isOpen
            ? PullRequestWatchesList(
                sessionId: null,
                openExternalLink: ({required url, required mode}) async => true,
                onOpenSession: ({
                  required projectId,
                  required projectName,
                  required sessionId,
                  required sessionTitle,
                }) {},
              )
            : const SizedBox.shrink(),
      ),
    );

    // The open's own reload answers after the first frame, built from the
    // cached list.
    answerList([
      _item(number: 1, title: "Fix login", status: _toMerge),
      _item(number: 2, title: "Add search", status: _toMerge),
    ]);
    open.value = true;
    await tester.pumpAndSettle();
    expect(find.text("acme/web#2 · To merge"), findsOneWidget);
    expect(find.text("Agent on it"), findsOneWidget, reason: "nothing moves at once under the user's eyes");

    await tester.pump(const Duration(milliseconds: 1900));
    expect(find.text("Agent on it"), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text("Agent on it"), findsNothing);
    // The one heading and both rows.
    expect(find.textContaining("To merge"), findsNWidgets(3));
    expect(
      tester.getTopLeft(find.text("Add search")).dy,
      greaterThan(tester.getTopLeft(find.text("Fix login")).dy),
    );
  });

  testWidgets("a row waits while the list is touched, then slides to its new group", (tester) async {
    answerList([
      _item(number: 1, title: "Fix login", status: _toMerge),
      _item(number: 2, title: "Add search", status: _ciFailing),
    ]);
    await pump(
      tester,
      PullRequestWatchesList(
        sessionId: null,
        openExternalLink: ({required url, required mode}) async => true,
        onOpenSession: ({
          required projectId,
          required projectName,
          required sessionId,
          required sessionTitle,
        }) {},
      ),
    );
    final fixLoginTop = tester.getTopLeft(find.text("Fix login")).dy;
    final shownTop = tester.getTopLeft(find.text("Add search")).dy;

    final finger = await tester.startGesture(tester.getCenter(find.text("Fix login")));
    await changeTo(tester, [
      _item(number: 1, title: "Fix login", status: _toMerge),
      _item(number: 2, title: "Add search", status: _toMerge),
    ]);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text("Agent on it"), findsOneWidget, reason: "rows never move under a finger");
    expect(tester.getTopLeft(find.text("Add search")).dy, shownTop);

    await finger.cancel();
    await tester.pump(const Duration(milliseconds: 1900));
    expect(find.text("Agent on it"), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    // Partway through, the row is on its way rather than snapped there.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    final midTop = tester.getTopLeft(find.text("Add search")).dy;
    await tester.pumpAndSettle();
    final settledTop = tester.getTopLeft(find.text("Add search")).dy;
    expect(find.text("Agent on it"), findsNothing);
    expect(tester.getTopLeft(find.text("Fix login")).dy, fixLoginTop);
    expect(settledTop, lessThan(shownTop));
    expect(midTop, allOf(greaterThan(settledTop), lessThan(shownTop)));
  });

  testWidgets("a failed stop keeps the row and says why", (tester) async {
    answerList([_item(number: 1, title: "Add search", status: _ciFailing)]);
    when(
      () => sessions.stopPullRequestWatch(
        sessionId: any(named: "sessionId"),
        repository: any(named: "repository"),
        number: any(named: "number"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    await pump(
      tester,
      PullRequestWatchesList(
        sessionId: null,
        openExternalLink: ({required url, required mode}) async => true,
        onOpenSession: ({
          required projectId,
          required projectName,
          required sessionId,
          required sessionTitle,
        }) {},
      ),
    );

    await tester.tap(find.text("Add search"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("pull-request-watch-stop")));
    await tester.pumpAndSettle();

    expect(find.text("Add search"), findsOneWidget);
    expect(find.text("Could not stop watching the pull request. Reconnect and try again."), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets("auto-merge on a ready pull request whose merge fails goes back off and shows GitHub's reason", (
    tester,
  ) async {
    answerList([
      _item(
        number: 1,
        title: "Add search",
        status: const PullRequestWatchStatus.needsYou(reasons: [PullRequestWatchNeed.readyWithoutAutoMerge]),
      ),
    ]);
    when(
      () => sessions.setPullRequestWatchAutoMerge(
        sessionId: any(named: "sessionId"),
        repository: any(named: "repository"),
        number: any(named: "number"),
        enabled: any(named: "enabled"),
      ),
    ).thenAnswer(
      (_) async => const PullRequestWatchAutoMergeNotMerged(
        reason: PullRequestMergeFailureReason.refused,
        detail: "At least 1 approving review is required.",
      ),
    );
    await pump(
      tester,
      PullRequestWatchesList(
        sessionId: null,
        openExternalLink: ({required url, required mode}) async => true,
        onOpenSession: ({
          required projectId,
          required projectName,
          required sessionId,
          required sessionTitle,
        }) {},
      ),
    );

    await tester.tap(find.text("Add search"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("pull-request-watch-auto-merge")));
    await tester.pumpAndSettle();

    expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).value, isFalse);
    expect(find.text("Could not merge the pull request"), findsOneWidget);
    expect(find.text("At least 1 approving review is required."), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets("a tap opens the detail card: every reason in full, GitHub, the session, and auto-merge in place", (
    tester,
  ) async {
    answerList([
      _item(
        number: 1,
        title: "Add search",
        status: const PullRequestWatchStatus.needsYou(
          reasons: [PullRequestWatchNeed.ciFailing, PullRequestWatchNeed.newReviewComments],
        ),
      ),
    ]);
    when(
      () => sessions.setPullRequestWatchAutoMerge(
        sessionId: any(named: "sessionId"),
        repository: any(named: "repository"),
        number: any(named: "number"),
        enabled: any(named: "enabled"),
      ),
    ).thenAnswer(
      (_) async => PullRequestWatchAutoMergeUpdated(
        session: testSession(id: "session-1").copyWith(
          pullRequestWatches: [
            _item(number: 1, title: "Add search", status: _ciFailing, autoMerge: true).watch,
          ],
        ),
      ),
    );
    final opened = <Uri>[];
    final sessionsOpened = <String>[];
    await pump(
      tester,
      PullRequestWatchesList(
        sessionId: null,
        openExternalLink: ({required url, required mode}) async {
          opened.add(url);
          return true;
        },
        onOpenSession: ({required projectId, required projectName, required sessionId, required sessionTitle}) =>
            sessionsOpened.add(sessionId),
      ),
    );

    await tester.tap(find.text("Add search"));
    await tester.pumpAndSettle();
    expect(find.text("CI failing"), findsOneWidget);
    expect(find.text("A check failed on the latest push."), findsOneWidget);
    expect(find.text("Review comments the agent hasn't answered"), findsOneWidget);

    await tester.tap(find.byKey(const Key("pull-request-watch-open-on-github")));
    await tester.pumpAndSettle();
    expect(opened, [Uri.parse("https://github.com/acme/web/pull/1")]);

    // The switch follows the list while the card stays open.
    await tester.tap(find.byKey(const Key("pull-request-watch-auto-merge")));
    await tester.pumpAndSettle();
    expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).value, isTrue);
    expect(find.byKey(const Key("pull-request-watch-auto-merge-mark")), findsOneWidget);

    await tester.tap(find.byKey(const Key("pull-request-watch-go-to-session")));
    await tester.pumpAndSettle();
    expect(sessionsOpened, ["session-1"]);
  });

  testWidgets("inside the session the card has no Go to session", (tester) async {
    answerList([_item(number: 1, title: "Add search", status: _toMerge)]);
    await pump(
      tester,
      PullRequestWatchesList(
        sessionId: "session-1",
        openExternalLink: ({required url, required mode}) async => true,
        onOpenSession: null,
      ),
    );

    await tester.tap(find.text("Add search"));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("pull-request-watch-open-on-github")), findsOneWidget);
    expect(find.byKey(const Key("pull-request-watch-go-to-session")), findsNothing);
  });
}
