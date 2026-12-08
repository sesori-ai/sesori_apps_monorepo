import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/gestures.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_list/pinned_row_drag.dart";
import "package:sesori_app_ui/src/features/session_list/session_list_headings.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockAllSessionsCubit() extends MockCubit<AllSessionsState> implements AllSessionsCubit;

class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

class _MockSessionWindowService() extends Mock implements SessionWindowService;

class _MockSessionActionsCubit() extends MockCubit<void> implements SessionActionsCubit;

void main() {
  const project = ProjectSummary(id: "p1", name: "Project One", path: "/p1", time: null);

  AllSessionsState state({
    required String query,
    required RemoteFailureReason? failure,
    SessionWindowLoadMore? loadMore,
    bool awaitingAnswer = false,
    required List<AllSessionsRow> rows,
    required String? scratchProjectId,
    SessionListChipCounts counts = const SessionListChipCounts(all: 0, running: 0, unread: 0),
    bool isLoading = false,
    SessionListQuickFilter quickFilter = SessionListQuickFilter.all,
  }) => AllSessionsState(
    projectId: null,
    query: query,
    quickFilter: quickFilter,
    rows: rows,
    counts: counts,
    loadMore: loadMore,
    awaitingAnswer: awaitingAnswer,
    anySessionAwaitingInput: false,
    failure: failure,
    isLoading: isLoading,
    scratchProjectId: scratchProjectId,
    defaultProjectId: null,
  );

  AllSessionsRow row({
    required String title,
    required DateTime updatedAt,
    required DateTime? archivedAt,
    required bool isRunning,
  }) => AllSessionsRow(
    sending: null,
    scheduledMark: const SessionScheduledMark.none(),
    taskFold: null,
    session: testSession(
      id: title,
      title: title,
      updatedAt: updatedAt.millisecondsSinceEpoch,
      archivedAt: archivedAt,
    ),
    project: project,
    isRunning: isRunning,
    isUnseen: false,
    isAwaitingInput: false,
    isRetrying: false,
    backgroundTaskCount: 0,
    isInterrupted: false,
  );

  late _MockProjectListCubit projects;

  Future<_MockAllSessionsCubit> pumpList(
    WidgetTester tester, {
    required AllSessionsState initial,
    Stream<AllSessionsState> updates = const Stream.empty(),
    AllSessionsMode mode = AllSessionsMode.archived,
    ProjectListState projectList = const ProjectListState.loaded(
      projects: [project],
      folderProjects: [project],
      scratchProject: null,
    ),
    Stream<ProjectListState> projectUpdates = const Stream.empty(),
    AllSessionsDisconnectedBuilder disconnectedBuilder = _offlinePage,
    Widget? header,
    TextDirection textDirection = TextDirection.ltr,
    PregoInteractionMode interaction = PregoInteractionMode.touch,
    // The launches the list's launching rows come from.
    SessionLaunchRepository? launches,
    SessionActionsCubit? actions,
    void Function({required AllSessionsRow row})? onSessionTap,
  }) async {
    final cubit = _MockAllSessionsCubit();
    whenListen(cubit, updates, initialState: initial);
    when(() => cubit.mode).thenReturn(mode);
    when(cubit.retry).thenAnswer((_) async {});
    when(cubit.loadMore).thenAnswer((_) async {});
    when(() => cubit.setHiddenSessionIds(sessionIds: any(named: "sessionIds"))).thenReturn(null);
    projects = _MockProjectListCubit();
    whenListen(projects, projectUpdates, initialState: projectList);
    when(() => projects.retryLoadProjects()).thenAnswer((_) async {});
    final window = _MockSessionWindowService();
    when(() => window.state).thenAnswer(
      (_) => BehaviorSubject.seeded(
        const SessionWindowLoaded(
          sessions: [],
          counts: SessionPageCounts(all: 0, allFolded: null, running: 0, unread: 0),
          nextCursor: null,
          loadMore: SessionWindowLoadMore.idle,
          awaitingAnswer: false,
        ),
      ),
    );
    when(() => window.key).thenReturn((projectId: null, query: null, filter: SessionListQuickFilter.all));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: [
            if (interaction == PregoInteractionMode.pointer)
              PregoDesignSystem.desktopLight
            else
              PregoDesignSystem.light,
          ],
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Directionality(
          textDirection: textDirection,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<AllSessionsCubit>.value(value: cubit),
              BlocProvider<ProjectListCubit>.value(value: projects),
              BlocProvider(
                create: (_) => PendingSessionArchiveCubit(
                  cleanupService: SessionCleanupService(repository: MockSessionRepository()),
                ),
              ),
              RepositoryProvider<SessionWindowService>.value(value: window),
              RepositoryProvider(
                create: (_) => switch (launches) {
                  final launches? => inMemorySessionLaunchService(launchRepository: launches),
                  null => idleSessionLaunchService(),
                },
              ),
            ],
            child: Scaffold(
              body: CustomScrollView(
                slivers: [
                  PregoInteractionScope(
                    mode: interaction,
                    child: AllSessionsList(
                      onSessionTap: onSessionTap ?? ({required row}) {},
                      actionDispatcher: const SessionListActionDispatcher(
                        deleteConfirmation: SessionDeleteConfirmation.sheet,
                        onSessionArchived: null,
                        onSessionDeleted: null,
                        onSessionMarkedUnread: null,
                        openSession: _openNothing,
                        createSessionSearch: _searchNothing,
                        openTaskRuns: _openNoTaskRuns,
                      ),
                      createActions: ({required window}) => actions ?? (throw StateError("no row to act on")),
                      selectedSessionId: null,
                      showsLoadFailure: true,
                      showsSearchField: true,
                      disconnectedBuilder: disconnectedBuilder,
                      emptyState: const Text("Nothing here"),
                      header: header,
                      endClearance: 0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // A running row's loader never settles.
    await tester.pump();
    return cubit;
  }

  /// The opacity [finder] paints at, through every fade above it.
  double paintedOpacity(WidgetTester tester, Finder finder) => tester
      .widgetList(
        find.ancestor(
          of: finder,
          matching: find.byWidgetPredicate(
            (w) => w is FadeTransition || w is SliverFadeTransition || w is Opacity,
            skipOffstage: false,
          ),
        ),
      )
      .fold(
        1.0,
        (painted, widget) =>
            painted *
            switch (widget) {
              FadeTransition(:final opacity) || SliverFadeTransition(:final opacity) => opacity.value,
              Opacity(:final opacity) => opacity,
              _ => 1.0,
            },
      );

  /// The opacity [finder] paints at, or null while it is gone.
  double? shownOpacity(WidgetTester tester, Finder finder) =>
      finder.evaluate().isEmpty ? null : paintedOpacity(tester, finder);

  final runningChip = find.byKey(const Key("session-list-filter-running"));

  /// Whether [chip] shows as the selected filter.
  bool? selected(WidgetTester tester, Finder chip) =>
      tester.widget<Semantics>(find.ancestor(of: chip, matching: find.byType(Semantics)).first).properties.toggled;

  const header = SizedBox(key: Key("header"), height: 36, child: Text("All projects"));
  final headerBox = find.byKey(const Key("header"));

  /// How far anything may move in one 5 ms frame: smooth motion stays well
  /// under it, a one-frame snap of a box's height does not.
  const maxStep = 6.0;

  /// The tops of [finders], each null while it is gone, on the frame before
  /// [update] lands and on every 5 ms frame of the 500 ms after.
  Future<List<List<double?>>> topsAcross(
    WidgetTester tester, {
    required StreamController<AllSessionsState> updates,
    required AllSessionsState update,
    required List<Finder> finders,
  }) async {
    List<double?> tops() => [
      for (final finder in finders) finder.evaluate().isEmpty ? null : tester.getTopLeft(finder).dy,
    ];
    final frames = [tops()];
    updates.add(update);
    for (var elapsed = 0; elapsed < 500; elapsed += 5) {
      await tester.pump(const Duration(milliseconds: 5));
      frames.add(tops());
    }
    return [
      for (var index = 0; index < finders.length; index++) [for (final frame in frames) frame[index]],
    ];
  }

  /// Each one-frame change in [readings], such as a box's top, across the
  /// frames it was shown.
  List<double> steps(List<double?> readings) => [
    for (var frame = 1; frame < readings.length; frame++)
      if ((readings[frame - 1], readings[frame]) case (final from?, final to?)) to - from,
  ];

  /// What [read] sees on the frame [update] lands, and 100, 200 and 300 ms
  /// after it.
  Future<List<T>> framesAcross<T>(
    WidgetTester tester, {
    required StreamController<AllSessionsState> updates,
    required AllSessionsState update,
    required T Function() read,
  }) async {
    updates.add(update);
    // With nothing animating, a bare pump would skip the frame before the update arrives.
    await tester.pump(Duration.zero);
    final frames = [read()];
    for (var frame = 0; frame < 3; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
      frames.add(read());
    }
    return frames;
  }

  /// What [read] sees on the frame [update] lands and on every 10 ms frame of
  /// the 500 ms after, at rest again by then.
  Future<List<T>> everyFrameAcross<T>(
    WidgetTester tester, {
    required StreamController<AllSessionsState> updates,
    required AllSessionsState update,
    required T Function() read,
  }) async {
    updates.add(update);
    await tester.pump(Duration.zero);
    final frames = [read()];
    for (var elapsed = 0; elapsed < 500; elapsed += 10) {
      await tester.pump(const Duration(milliseconds: 10));
      frames.add(read());
    }
    return frames;
  }

  /// The top of [finder], or null while it is gone.
  double? topOf(WidgetTester tester, Finder finder) => finder.evaluate().isEmpty ? null : tester.getTopLeft(finder).dy;

  testWidgets("a project that failed to load gets a retry row instead of the empty state", (tester) async {
    final cubit = await pumpList(
      tester,
      initial: state(
        query: "",
        failure: RemoteFailureReason.networkDown,
        rows: const [],
        scratchProjectId: null,
      ),
    );
    expect(find.text("Couldn’t load sessions"), findsOneWidget);
    expect(find.text("Nothing here"), findsNothing);
    await tester.tap(find.text("Retry"));
    verify(cubit.retry).called(1);
  });

  testWidgets("a query that matches nothing says so instead of the empty state", (tester) async {
    await pumpList(
      tester,
      initial: state(query: "zzz", failure: null, rows: const [], scratchProjectId: null),
    );
    expect(find.text("Nothing here"), findsNothing);
    expect(find.text("No matches"), findsOneWidget);
  });

  testWidgets("archived rows sit under their archive date, as the archived mode sorts", (tester) async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));

    await pumpList(
      tester,
      initial: state(
        query: "",
        failure: null,
        rows: [
          row(title: "Archived today", archivedAt: today, updatedAt: yesterday, isRunning: false),
          // Still running, but an archive lists it by its archive date.
          row(title: "Archived yesterday", archivedAt: yesterday, updatedAt: today, isRunning: true),
        ],
        scratchProjectId: null,
      ),
    );

    double topOf(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(find.text("Today"), findsOneWidget);
    expect(find.text("Yesterday"), findsOneWidget);
    expect(topOf("Today"), lessThan(topOf("Archived today")));
    expect(topOf("Archived today"), lessThan(topOf("Yesterday")));
    expect(topOf("Yesterday"), lessThan(topOf("Archived yesterday")));
    // Archived has no status chips.
    expect(find.byKey(const Key("session-list-filter-all")), findsNothing);
  });

  for (final textDirection in TextDirection.values) {
    testWidgets("a date heading starts at the list's start inset, as its rows do (${textDirection.name})", (
      tester,
    ) async {
      final today = DateTime.now();
      await pumpList(
        tester,
        textDirection: textDirection,
        initial: state(
          query: "",
          failure: null,
          rows: [row(title: "Archived today", archivedAt: today, updatedAt: today, isRunning: false)],
          scratchProjectId: null,
        ),
      );
      final heading = tester.getRect(find.text("Today"));
      switch (textDirection) {
        case TextDirection.ltr:
          expect(heading.left, 16);
        case TextDirection.rtl:
          expect(heading.right, 800 - 16);
      }
    });
  }

  testWidgets("with nothing to show the empty state fills the list", (tester) async {
    await pumpList(
      tester,
      initial: state(query: "", failure: null, rows: const [], scratchProjectId: null),
    );
    expect(find.text("Nothing here"), findsOneWidget);
  });

  testWidgets("Archived shows a failed project list with Retry, not the empty state", (tester) async {
    await pumpList(
      tester,
      initial: state(query: "", failure: null, rows: const [], scratchProjectId: null),
      projectList: const ProjectListState.failed(reason: RemoteFailureReason.networkDown),
    );
    expect(find.text("Failed to load projects"), findsOneWidget);
    expect(find.text("Nothing here"), findsNothing);

    await tester.tap(find.text("Retry"));
    verify(() => projects.retryLoadProjects()).called(1);
  });

  for (final mode in AllSessionsMode.values) {
    testWidgets("${mode.name} shows the disconnected computer, not the empty state", (tester) async {
      await pumpList(
        tester,
        mode: mode,
        initial: state(query: "", failure: null, rows: const [], scratchProjectId: null),
        projectList: const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text("Computer offline"), findsOneWidget);
      expect(find.text("Nothing here"), findsNothing);
      expect(find.byType(SessionListSkeleton), findsNothing);
    });
  }

  testWidgets("the active list adds the status chips over its rows", (tester) async {
    final now = DateTime.now();
    await pumpList(
      tester,
      mode: AllSessionsMode.active,
      initial: state(
        query: "",
        failure: null,
        rows: [row(title: "Fix the parser", updatedAt: now, archivedAt: null, isRunning: false)],
        scratchProjectId: null,
        counts: const SessionListChipCounts(all: 1, running: 0, unread: 0),
      ),
    );
    expect(find.text("All · 1"), findsOneWidget);
    expect(find.byKey(const Key("session-list-filter-running")), findsOneWidget);
    expect(find.text("Fix the parser"), findsOneWidget);
    // Unfiltered, a row names its project.
    expect(find.text("Project One"), findsOneWidget);
  });

  testWidgets("under a pointer a launching, a running and a waiting session sit under their date headings, as on "
      "the phone", (tester) async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final launches = inMemorySessionLaunchRepository();
    await pumpList(
      tester,
      mode: AllSessionsMode.active,
      interaction: PregoInteractionMode.pointer,
      launches: launches,
      initial: state(
        query: "",
        failure: null,
        rows: [
          row(title: "Fix the parser", updatedAt: today, archivedAt: null, isRunning: true),
          row(title: "Tidy the docs", updatedAt: today, archivedAt: null, isRunning: false),
          AllSessionsRow(
            sending: null,
            scheduledMark: const SessionScheduledMark.none(),
            taskFold: null,
            session: testSession(
              id: "answer",
              title: "Answer the question",
              updatedAt: yesterday.millisecondsSinceEpoch,
            ),
            project: project,
            isRunning: false,
            isUnseen: false,
            isAwaitingInput: true,
            isRetrying: false,
            backgroundTaskCount: 0,
            isInterrupted: false,
          ),
          row(title: "Rename the module", updatedAt: yesterday, archivedAt: null, isRunning: false),
        ],
        scratchProjectId: null,
        counts: const SessionListChipCounts(all: 4, running: 1, unread: 0),
      ),
    );
    launches.start(
      launchId: "launch-1",
      projectId: project.id,
      pluginId: "claude",
      startedAt: today,
      projectName: project.name,
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: "Add a test"),
        attachments: const [],
      ),
    );
    // The launch's row opens; a running row's loader never settles.
    for (var elapsed = 0; elapsed < 700; elapsed += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // No section leads the dates: neither "Needs you" nor "Running".
    expect(
      [for (final heading in tester.widgetList<SessionListHeading>(find.byType(SessionListHeading))) heading.heading],
      ["Today", "Yesterday"],
    );
    final order = [
      find.text("Today"),
      find.byType(PendingSessionLaunchTile),
      find.text("Fix the parser"),
      find.text("Tidy the docs"),
      find.text("Yesterday"),
      find.text("Answer the question"),
      find.text("Rename the module"),
    ];
    final tops = [for (final finder in order) tester.getTopLeft(finder).dy];
    for (var index = 1; index < tops.length; index++) {
      expect(tops[index], greaterThan(tops[index - 1]), reason: "${order[index]} below ${order[index - 1]}");
    }
  });

  group("a session with no project", () {
    const scratch = ProjectSummary(id: "scratch", name: null, path: "/scratch", time: null, kind: ProjectKind.scratch);
    final now = DateTime.now();
    final jot = AllSessionsRow(
      sending: null,
      scheduledMark: const SessionScheduledMark.none(),
      taskFold: null,
      session: testSession(id: "jot", title: "Jot down ideas", updatedAt: now.millisecondsSinceEpoch),
      project: scratch,
      isRunning: false,
      isUnseen: false,
      isAwaitingInput: false,
      isRetrying: false,
      backgroundTaskCount: 0,
      isInterrupted: false,
    );
    const projectList = ProjectListState.loaded(
      projects: [project, scratch],
      folderProjects: [project],
      scratchProject: scratch,
    );

    testWidgets("names no project unfiltered, while a project's session names its own", (tester) async {
      await pumpList(
        tester,
        mode: AllSessionsMode.active,
        initial: state(
          query: "",
          failure: null,
          rows: [
            row(title: "Fix the parser", updatedAt: now, archivedAt: null, isRunning: false),
            jot,
          ],
          scratchProjectId: scratch.id,
        ),
        projectList: projectList,
      );
      expect(find.text("Jot down ideas"), findsOneWidget);
      expect(find.text("Project One"), findsOneWidget);
      expect(find.text("No project"), findsNothing);
    });

    testWidgets("names none in a list filtered to No project", (tester) async {
      await pumpList(
        tester,
        mode: AllSessionsMode.active,
        initial: state(
          query: "",
          failure: null,
          rows: [jot],
          scratchProjectId: scratch.id,
        ).copyWith(projectId: scratch.id),
        projectList: projectList,
      );
      expect(find.text("Jot down ideas"), findsOneWidget);
      expect(find.text("No project"), findsNothing);
    });
  });

  group("a change at rest", () {
    final now = DateTime.now();
    const failure = RemoteFailureReason.networkDown;
    final failureRow = find.text("Couldn’t load sessions");
    final sessionRow = find.text("Fix the parser");
    AllSessionsState listing({
      required bool withSession,
      required RemoteFailureReason? failure,
      bool isLoading = false,
    }) => state(
      query: "",
      failure: failure,
      rows: [if (withSession) row(title: "Fix the parser", updatedAt: now, archivedAt: null, isRunning: false)],
      scratchProjectId: null,
      counts: SessionListChipCounts(all: withSession ? 1 : 0, running: 0, unread: 0),
      isLoading: isLoading,
    );

    testWidgets("a last session that leaves folds the search field and chips away as the empty state fades in, "
        "and they open again as it returns", (tester) async {
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: listing(withSession: true, failure: null),
        updates: updates.stream,
        mode: AllSessionsMode.active,
        header: header,
      );
      final headerTop = tester.getTopLeft(headerBox).dy;
      // Under the search field.
      expect(headerTop, greaterThan(20));
      final emptyState = find.text("Nothing here");

      // Archived, as its Undo window opens.
      updates.add(listing(withSession: false, failure: null));
      final headerTops = <double>[headerTop];
      final emptyOpacities = <double>[];
      final shownEmptyTops = <double>[];
      for (var elapsed = 0; elapsed < 500; elapsed += 5) {
        await tester.pump(const Duration(milliseconds: 5));
        headerTops.add(tester.getTopLeft(headerBox).dy);
        if (emptyState.evaluate().isEmpty) continue;
        emptyOpacities.add(paintedOpacity(tester, emptyState));
        // Only seen once the room above it has folded away.
        if (emptyOpacities.last > 0) shownEmptyTops.add(tester.getTopLeft(emptyState).dy);
      }
      expect(steps(headerTops), everyElement(inInclusiveRange(-maxStep, 0)));
      expect(headerTops.last, 0);
      expect(find.byType(TextField), findsNothing);
      expect(find.byKey(const Key("session-list-filter-all")), findsNothing);
      expect(emptyOpacities.first, 0);
      expect(emptyOpacities.last, 1);
      expect(shownEmptyTops.toSet(), {tester.getBottomLeft(headerBox).dy});

      // Its Undo.
      final [returningTops] = await topsAcross(
        tester,
        updates: updates,
        update: listing(withSession: true, failure: null),
        finders: [headerBox],
      );
      expect(steps(returningTops), everyElement(inInclusiveRange(0, maxStep)));
      expect(returningTops.last, headerTop);
    });

    testWidgets("a recurring task's new run takes over its row in place, while a settled older run closes", (
      tester,
    ) async {
      AllSessionsRow taskRow({required String title}) =>
          row(title: title, updatedAt: now, archivedAt: null, isRunning: false).copyWith(
            taskFold: const AllSessionsTaskFold(taskId: "daily", foldedRuns: []),
          );
      AllSessionsState listing({required List<AllSessionsRow> rows}) => state(
        query: "",
        failure: null,
        rows: rows,
        scratchProjectId: null,
        counts: SessionListChipCounts(all: rows.length, running: 0, unread: 0),
      );
      final plain = row(title: "Fix the parser", updatedAt: now, archivedAt: null, isRunning: false);
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: listing(
          rows: [
            taskRow(title: "Run 1"),
            plain,
          ],
        ),
        updates: updates.stream,
        mode: AllSessionsMode.active,
      );

      final [newRunTops, oldRunTops, plainTops] = await topsAcross(
        tester,
        updates: updates,
        update: listing(
          rows: [
            taskRow(title: "Run 2"),
            plain,
          ],
        ),
        finders: [find.text("Run 2"), find.text("Run 1"), sessionRow],
      );
      // The row swaps its run where it stands, without opening or closing.
      expect(newRunTops.skip(1).toSet(), hasLength(1));
      expect(oldRunTops.skip(1), everyElement(isNull));
      expect(plainTops.toSet(), hasLength(1));

      // An older run that kept its row while it worked closes once it settles.
      final olderRun = row(title: "Run 1", updatedAt: now, archivedAt: null, isRunning: true);
      updates.add(
        listing(
          rows: [
            taskRow(title: "Run 2"),
            olderRun,
            plain,
          ],
        ),
      );
      // A running row's loader never settles.
      for (var frame = 0; frame < 50; frame++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      final [closingTops, belowTops] = await topsAcross(
        tester,
        updates: updates,
        update: listing(
          rows: [
            taskRow(title: "Run 2"),
            plain,
          ],
        ),
        finders: [find.text("Run 1"), sessionRow],
      );
      expect(closingTops.where((top) => top != null), hasLength(greaterThan(2)));
      expect(steps(belowTops), everyElement(inInclusiveRange(-maxStep, 0)));
      expect(belowTops.toSet(), hasLength(greaterThan(2)));
    });

    testWidgets("a project that fails opens its Retry row, easing the rows below down", (tester) async {
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: listing(withSession: true, failure: null),
        updates: updates.stream,
        mode: AllSessionsMode.active,
      );
      final rowTop = tester.getTopLeft(sessionRow).dy;

      final [rowTops] = await topsAcross(
        tester,
        updates: updates,
        update: listing(withSession: true, failure: failure),
        finders: [sessionRow],
      );
      expect(steps(rowTops), everyElement(inInclusiveRange(0, maxStep)));
      expect(rowTops.last, greaterThan(rowTop + 20));
      expect(paintedOpacity(tester, failureRow), 1);
    });

    testWidgets("a Retry row whose project loads again folds away, easing the rows below up", (tester) async {
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: listing(withSession: true, failure: failure),
        updates: updates.stream,
        mode: AllSessionsMode.active,
      );
      // It fades in as it first shows.
      await tester.pump(const Duration(milliseconds: 300));
      final rowTop = tester.getTopLeft(sessionRow).dy;

      final [rowTops] = await topsAcross(
        tester,
        updates: updates,
        update: listing(withSession: true, failure: null, isLoading: true),
        finders: [sessionRow],
      );
      expect(steps(rowTops), everyElement(inInclusiveRange(-maxStep, 0)));
      expect(rowTops.last, lessThan(rowTop - 20));
      expect(failureRow, findsNothing);
    });

    // Found while they open from nothing, which takes no room on screen.
    for (final (name, update, opening) in [
      (
        "a session that returns",
        listing(withSession: true, failure: null),
        find.byType(TextField, skipOffstage: false),
      ),
      (
        "a project that fails",
        listing(withSession: false, failure: failure),
        find.text("Couldn’t load sessions", skipOffstage: false),
      ),
    ]) {
      testWidgets("$name fades the empty state out where it stands, then opens what takes its place", (
        tester,
      ) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        // As on a first launch, or before an archive's Undo.
        await pumpList(
          tester,
          initial: listing(withSession: false, failure: null),
          updates: updates.stream,
          mode: AllSessionsMode.active,
          header: header,
        );
        final emptyState = find.text("Nothing here");
        final emptyTop = tester.getTopLeft(emptyState).dy;
        expect(paintedOpacity(tester, emptyState), 1);

        final frames = await everyFrameAcross(
          tester,
          updates: updates,
          update: update,
          read: () => (
            empty: shownOpacity(tester, emptyState),
            top: topOf(tester, emptyState),
            opening: shownOpacity(tester, opening),
            header: tester.getTopLeft(headerBox).dy,
          ),
        );
        final shown = frames.where((frame) => frame.empty != null).toList();
        expect(shown.first.empty, 1);
        expect(steps([for (final frame in shown) frame.empty]), everyElement(lessThanOrEqualTo(0)));
        // Nothing moves under it, as what takes its place waits for it to go.
        for (final frame in shown) {
          expect((frame.top, frame.opening ?? 0, frame.header), (emptyTop, 0, 0));
        }
        expect(frames[25].empty, isNull);
        expect(frames.last.opening, 1);
      });
    }

    for (final (name, update, note) in [
      ("A search", state(query: "zzz", failure: null, rows: const [], scratchProjectId: null), "No matches"),
      (
        "A filter",
        state(
          query: "",
          failure: null,
          rows: const [],
          scratchProjectId: null,
          counts: const SessionListChipCounts(all: 1, running: 0, unread: 0),
          quickFilter: SessionListQuickFilter.running,
        ),
        "No sessions match this filter",
      ),
    ]) {
      testWidgets("$name that leaves no rows fades its note in once they have gone, and out before they return, "
          "where it stands", (tester) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpList(
          tester,
          initial: listing(withSession: true, failure: null),
          updates: updates.stream,
          mode: AllSessionsMode.active,
        );
        final searchField = find.byType(TextField);
        final fieldTop = tester.getTopLeft(searchField).dy;
        final chipTop = tester.getTopLeft(runningChip).dy;
        final noteText = find.text(note);
        ({double? note, double? top, bool row, double field, double chips}) read() => (
          note: shownOpacity(tester, noteText),
          top: topOf(tester, noteText),
          row: sessionRow.evaluate().isNotEmpty,
          field: tester.getTopLeft(searchField).dy,
          chips: tester.getTopLeft(runningChip).dy,
        );

        final arriving = await everyFrameAcross(tester, updates: updates, update: update, read: read);
        final noteTop = arriving.last.top;
        expect(arriving.first.note, 0);
        expect(steps([for (final frame in arriving) frame.note]), everyElement(greaterThanOrEqualTo(0)));
        expect(arriving.last.note, 1);
        final leaving = await everyFrameAcross(
          tester,
          updates: updates,
          update: listing(withSession: true, failure: null),
          read: read,
        );
        expect(leaving.first.note, 1);
        expect(steps([for (final frame in leaving) frame.note]), everyElement(lessThanOrEqualTo(0)));
        expect(leaving.last.note, isNull);
        expect(leaving.last.row, isTrue);
        for (final frame in [...arriving, ...leaving]) {
          // Seen only where it stands, with no rows above it.
          if ((frame.note ?? 0) > 0) expect((frame.top, frame.row), (noteTop, false));
          expect((frame.field, frame.chips), (fieldTop, chipTop));
        }
      });
    }

    testWidgets("a search cleared while the bridge answers keeps the search field and chips in place", (
      tester,
    ) async {
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: state(query: "zzz", failure: null, rows: const [], scratchProjectId: null),
        updates: updates.stream,
        mode: AllSessionsMode.active,
      );
      final searchField = find.byType(TextField);
      final fieldTop = tester.getTopLeft(searchField).dy;
      final chipTop = tester.getTopLeft(runningChip).dy;
      ({double? field, double? chips, double? fieldOpacity}) read() => (
        field: topOf(tester, searchField),
        chips: topOf(tester, runningChip),
        fieldOpacity: shownOpacity(tester, searchField),
      );

      // The window still holds the search's rows and counts until the bridge
      // answers the cleared query.
      final waiting = await everyFrameAcross(
        tester,
        updates: updates,
        update: state(query: "", failure: null, rows: const [], scratchProjectId: null, awaitingAnswer: true),
        read: read,
      );
      final answered = await everyFrameAcross(
        tester,
        updates: updates,
        update: listing(withSession: true, failure: null),
        read: read,
      );
      for (final frame in [...waiting, ...answered]) {
        expect(frame, (field: fieldTop, chips: chipTop, fieldOpacity: 1.0));
      }
      expect(sessionRow, findsOneWidget);
    });

    // Running leaves no rows of a project's sessions, as the project switcher
    // moves to a project with none, or back.
    AllSessionsState running({required int sessions}) => state(
      query: "",
      failure: null,
      rows: const [],
      scratchProjectId: null,
      counts: SessionListChipCounts(all: sessions, running: 0, unread: 0),
      quickFilter: SessionListQuickFilter.running,
    );
    final filterNote = find.text("No sessions match this filter");
    final nothingHere = find.text("Nothing here");
    for (final (name, from, to, leaving, arriving) in [
      ("The note", running(sessions: 1), running(sessions: 0), filterNote, nothingHere),
      ("The empty state", running(sessions: 0), running(sessions: 1), nothingHere, filterNote),
    ]) {
      testWidgets("$name fades out where it stands before what replaces it fades in, which then holds still", (
        tester,
      ) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpList(tester, initial: from, updates: updates.stream, mode: AllSessionsMode.active, header: header);
        final leavingTop = tester.getTopLeft(leaving).dy;
        expect(paintedOpacity(tester, leaving), 1);

        final frames = await everyFrameAcross(
          tester,
          updates: updates,
          update: to,
          read: () => (
            leaving: shownOpacity(tester, leaving),
            leavingTop: topOf(tester, leaving),
            arriving: shownOpacity(tester, arriving),
            arrivingTop: topOf(tester, arriving),
          ),
        );
        expect(steps([for (final frame in frames) frame.leaving]), everyElement(lessThanOrEqualTo(0)));
        expect(frames.last.leaving, isNull);
        // The search field and chips fold or open meanwhile, so what arrives
        // is seen only where it then stands.
        final seen = frames.where((frame) => (frame.arriving ?? 0) > 0).toList();
        expect(seen, isNotEmpty);
        for (final frame in frames) {
          if (frame.leaving != null) expect((frame.leavingTop, frame.arriving ?? 0), (leavingTop, 0));
        }
        expect(seen.map((frame) => frame.arrivingTop).toSet(), {frames.last.arrivingTop});
        expect(steps([for (final frame in seen) frame.arriving]), everyElement(greaterThanOrEqualTo(0)));
        await tester.pump(const Duration(milliseconds: 200));
        expect(paintedOpacity(tester, arriving), 1);
      });
    }

    testWidgets("a note whose text changes cross-fades where it stands, easing the room the new one wraps to", (
      tester,
    ) async {
      // Narrow enough for the filter's note to wrap where "No matches" does not.
      tester.view.physicalSize = const Size(393, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // A query that matches nothing on a Running list with no rows, cleared.
      AllSessionsState running({required String query, required int sessions}) => state(
        query: query,
        failure: null,
        rows: const [],
        scratchProjectId: null,
        counts: SessionListChipCounts(all: sessions, running: 0, unread: 0),
        quickFilter: SessionListQuickFilter.running,
      );
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: running(query: "zzz", sessions: 0),
        updates: updates.stream,
        mode: AllSessionsMode.active,
        header: header,
      );
      final noMatches = find.text("No matches");
      final filterNote = find.text("No sessions match this filter");
      final noteTop = tester.getTopLeft(noMatches).dy;
      // The room the note holds, whichever text it shows.
      double room() => tester
          .getSize(
            find
                .ancestor(
                  of: noMatches.evaluate().isEmpty ? filterNote : noMatches,
                  matching: find.byWidgetPredicate(
                    (widget) => widget is Padding && widget.padding == const EdgeInsets.all(PregoSpacing.x3l),
                  ),
                )
                .first,
          )
          .height;
      final oneLine = room();

      final frames = await everyFrameAcross(
        tester,
        updates: updates,
        update: running(query: "", sessions: 1),
        read: () => (
          leaving: shownOpacity(tester, noMatches),
          leavingTop: topOf(tester, noMatches),
          arriving: shownOpacity(tester, filterNote),
          arrivingTop: topOf(tester, filterNote),
          room: room(),
        ),
      );
      // Both show as one fades into the other.
      expect([frames[1].leaving, frames[1].arriving], everyElement(inExclusiveRange(0, 1)));
      expect(steps([for (final frame in frames) frame.leaving]), everyElement(lessThanOrEqualTo(0)));
      expect(steps([for (final frame in frames) frame.arriving]), everyElement(greaterThanOrEqualTo(0)));
      expect((frames.last.leaving, frames.last.arriving), (null, 1));
      expect(
        {
          for (final frame in frames) ...[frame.leavingTop, frame.arrivingTop],
        }..remove(null),
        {noteTop},
      );
      final rooms = [for (final frame in frames) frame.room];
      expect(steps(rooms), everyElement(inInclusiveRange(0, maxStep)));
      expect(rooms.last, greaterThan(oneLine));
    });

    testWidgets("under reduced motion the empty state, a note and a filter tapped while loading swap at once", (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: listing(withSession: false, failure: null),
        updates: updates.stream,
        mode: AllSessionsMode.active,
      );
      final emptyState = find.text("Nothing here");
      final noMatches = find.text("No matches");
      expect(paintedOpacity(tester, emptyState), 1);

      updates.add(listing(withSession: true, failure: null));
      await tester.pump(Duration.zero);
      expect(emptyState, findsNothing);
      expect(paintedOpacity(tester, find.byType(TextField)), 1);

      updates.add(state(query: "zzz", failure: null, rows: const [], scratchProjectId: null));
      await tester.pump(Duration.zero);
      expect(paintedOpacity(tester, noMatches), 1);

      updates.add(listing(withSession: true, failure: null, isLoading: true));
      await tester.pump(Duration.zero);
      expect(noMatches, findsNothing);

      // Running leaves no rows while another project still loads.
      updates.add(
        state(
          query: "",
          failure: null,
          rows: const [],
          scratchProjectId: null,
          counts: const SessionListChipCounts(all: 1, running: 0, unread: 0),
          quickFilter: SessionListQuickFilter.running,
          isLoading: true,
        ),
      );
      await tester.pump(Duration.zero);
      expect(selected(tester, runningChip), isTrue);
      expect(paintedOpacity(tester, runningChip), 1);
      expect(sessionRow, findsNothing);
      expect(find.byType(SessionListSkeleton), findsOneWidget);
    });

    testWidgets("under reduced motion each change shows at once", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: listing(withSession: true, failure: null),
        updates: updates.stream,
        mode: AllSessionsMode.active,
      );
      final rowTop = tester.getTopLeft(sessionRow).dy;

      updates.add(listing(withSession: true, failure: failure));
      await tester.pump(Duration.zero);
      expect(paintedOpacity(tester, failureRow), 1);
      final failedRowTop = tester.getTopLeft(sessionRow).dy;
      expect(failedRowTop, greaterThan(rowTop + 20));

      updates.add(listing(withSession: false, failure: null));
      await tester.pump(Duration.zero);
      expect(failureRow, findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(paintedOpacity(tester, find.text("Nothing here")), 1);

      updates.add(listing(withSession: true, failure: failure));
      await tester.pump(Duration.zero);
      expect(paintedOpacity(tester, find.byType(TextField)), 1);
      expect(tester.getTopLeft(sessionRow).dy, failedRowTop);
    });
  });

  group("the hand-off from the loading skeleton", () {
    final now = DateTime.now();
    final loading = state(query: "", failure: null, rows: const [], scratchProjectId: null, isLoading: true);
    final empty = state(query: "", failure: null, rows: const [], scratchProjectId: null);
    const failure = RemoteFailureReason.networkDown;
    // Found while it opens from nothing, which takes no room on screen.
    final failureRow = find.text("Couldn’t load sessions", skipOffstage: false);
    AllSessionsState loaded({
      required AllSessionsMode mode,
      required List<String> titles,
      String query = "",
      RemoteFailureReason? failure,
      SessionListChipCounts? counts,
    }) => state(
      query: query,
      failure: failure,
      rows: [
        for (final title in titles)
          row(
            title: title,
            updatedAt: now,
            archivedAt: mode == AllSessionsMode.archived ? now : null,
            isRunning: false,
          ),
      ],
      scratchProjectId: null,
      counts: counts ?? SessionListChipCounts(all: titles.length, running: 0, unread: 0),
    );

    double opacityAbove(WidgetTester tester, Finder finder) => tester
        .widget<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)).first)
        .opacity
        .value;
    double rowsOpacity(WidgetTester tester) => tester
        .widget<SliverFadeTransition>(
          find.ancestor(of: find.text("Fix the parser"), matching: find.byType(SliverFadeTransition)),
        )
        .opacity
        .value;
    final skeleton = find.byType(SessionListSkeleton);
    double skeletonOpacity(WidgetTester tester) =>
        skeleton.evaluate().isEmpty ? 0 : paintedOpacity(tester, find.byType(SessionTileSkeleton).first);
    final searchField = find.byType(TextField);

    /// Pumps a loading list until its skeleton has appeared, and returns
    /// where the skeleton stands.
    Future<double> pumpLoading(
      WidgetTester tester, {
      required Stream<AllSessionsState> updates,
      AllSessionsMode mode = AllSessionsMode.archived,
      Widget? header,
      PregoInteractionMode interaction = PregoInteractionMode.touch,
    }) async {
      await pumpList(tester, initial: loading, updates: updates, mode: mode, header: header, interaction: interaction);
      // Its 300 ms appearance delay, then its 200 ms fade in, timed from the
      // frame after the delay.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(skeletonOpacity(tester), 1);
      expect(paintedOpacity(tester, searchField), 1);
      return tester.getTopLeft(skeleton).dy;
    }

    for (final mode in AllSessionsMode.values) {
      testWidgets("the first rows fade in where the skeleton stood as it fades out over them (${mode.name})", (
        tester,
      ) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        final skeletonTop = await pumpLoading(tester, updates: updates.stream, mode: mode);

        updates.add(loaded(mode: mode, titles: ["Fix the parser"]));
        await tester.pump();
        // The fade's clock starts on the frame after the one mounting the rows.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(skeletonOpacity(tester), inExclusiveRange(0, 1));
        expect(rowsOpacity(tester), inExclusiveRange(0, 1));
        // Shown through the load, the field does not fade in again.
        expect(paintedOpacity(tester, searchField), 1);
        if (mode == AllSessionsMode.active) {
          expect(opacityAbove(tester, find.byKey(const Key("session-list-filter-all"))), rowsOpacity(tester));
        }
        expect(tester.getTopLeft(skeleton).dy, skeletonTop);

        await tester.pump(const Duration(milliseconds: 150));
        expect(skeleton, findsNothing);
        expect(paintedOpacity(tester, searchField), 1);
        expect(rowsOpacity(tester), 1);
      });
    }

    testWidgets("the empty state fades in where the skeleton stood as it fades out over it", (tester) async {
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      final skeletonTop = await pumpLoading(tester, updates: updates.stream);

      updates.add(empty);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(skeletonOpacity(tester), inExclusiveRange(0, 1));
      expect(opacityAbove(tester, find.text("Nothing here")), inExclusiveRange(0, 1));
      // Both rise together as the search field, with nothing to search,
      // folds away above them.
      expect(paintedOpacity(tester, searchField), inExclusiveRange(0, 1));
      expect(tester.getTopLeft(skeleton).dy, inExclusiveRange(0, skeletonTop));
      expect(tester.getTopLeft(find.text("Nothing here")).dy, tester.getTopLeft(skeleton).dy);

      await tester.pump(const Duration(milliseconds: 150));
      expect(skeleton, findsNothing);
      expect(searchField, findsNothing);
      expect(opacityAbove(tester, find.text("Nothing here")), 1);
      expect(tester.getTopLeft(find.text("Nothing here")).dy, 0);
    });

    final failurePadding = find.ancestor(of: failureRow, matching: find.byType(Padding)).first;

    for (final withRows in [true, false]) {
      testWidgets(
        "a project that fails during the load fades in by itself, over the skeleton it stays above "
        "(${withRows ? "with rows" : "alone"})",
        (tester) async {
          final updates = StreamController<AllSessionsState>();
          addTearDown(updates.close);
          await pumpLoading(tester, updates: updates.stream);

          // Another project is still loading.
          updates.add(
            state(query: "", failure: failure, rows: const [], scratchProjectId: null, isLoading: true),
          );
          await tester.pump();
          expect(paintedOpacity(tester, failureRow), 0);
          await tester.pump(const Duration(milliseconds: 100));
          expect(paintedOpacity(tester, failureRow), inExclusiveRange(0, 1));
          expect(skeletonOpacity(tester), 1);
          await tester.pump(const Duration(milliseconds: 150));
          expect(paintedOpacity(tester, failureRow), 1);
          final skeletonTop = tester.getTopLeft(skeleton).dy;
          expect(skeletonTop, tester.getRect(failurePadding).bottom);

          updates.add(
            loaded(mode: AllSessionsMode.archived, titles: [if (withRows) "Fix the parser"], failure: failure),
          );
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          // It fades out where it stood, under the failed project.
          expect(skeletonOpacity(tester), inExclusiveRange(0, 1));
          expect(tester.getTopLeft(skeleton).dy, tester.getRect(failurePadding).bottom);
          // The search field stays, so nothing moves; with nothing to search
          // it folds away, raising both together.
          expect(tester.getTopLeft(skeleton).dy, withRows ? skeletonTop : lessThan(skeletonTop));
          expect(paintedOpacity(tester, failureRow), 1);
          if (withRows) expect(rowsOpacity(tester), inExclusiveRange(0, 1));

          await tester.pump(const Duration(milliseconds: 150));
          expect(skeleton, findsNothing);
          expect(paintedOpacity(tester, failureRow), 1);
        },
      );

      testWidgets(
        "a project that fails as the load ends fades in with the first content (${withRows ? "with rows" : "alone"})",
        (tester) async {
          final updates = StreamController<AllSessionsState>();
          addTearDown(updates.close);
          final skeletonTop = await pumpLoading(tester, updates: updates.stream);

          updates.add(
            loaded(mode: AllSessionsMode.archived, titles: [if (withRows) "Fix the parser"], failure: failure),
          );
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(paintedOpacity(tester, failureRow), inExclusiveRange(0, 1));
          if (withRows) expect(paintedOpacity(tester, failureRow), moreOrLessEquals(rowsOpacity(tester)));
          // It fades out over the failed project, where it stood; alone, the
          // search field folds away, raising both together.
          expect(skeletonOpacity(tester), inExclusiveRange(0, 1));
          expect(tester.getTopLeft(skeleton).dy, tester.getRect(failurePadding).top);
          expect(tester.getTopLeft(skeleton).dy, withRows ? skeletonTop : lessThan(skeletonTop));

          await tester.pump(const Duration(milliseconds: 150));
          expect(skeleton, findsNothing);
          expect(paintedOpacity(tester, failureRow), 1);
        },
      );
    }

    for (final endsAfter in [250, 320, 600]) {
      testWidgets("a load that ends ${endsAfter}ms in fades the skeleton out from there, never brightening", (
        tester,
      ) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpList(tester, initial: loading, updates: updates.stream);
        // Its 300 ms appearance delay, then its 200 ms fade in, timed from the
        // frame after the delay.
        await tester.pump(Duration(milliseconds: endsAfter < 300 ? endsAfter : 300));
        if (endsAfter > 300) await tester.pump(Duration(milliseconds: endsAfter - 300));
        final start = skeletonOpacity(tester);
        expect(start, switch (endsAfter) {
          250 => 0,
          320 => inExclusiveRange(0, 1),
          _ => 1,
        });

        updates.add(loaded(mode: AllSessionsMode.archived, titles: ["Fix the parser"]));
        // With nothing animating yet, a bare pump would skip the frame before the update arrives.
        await tester.pump(Duration.zero);
        var last = start;
        // The fade's clock starts on the frame after the one ending the load.
        for (var elapsed = 0; elapsed <= 200; elapsed += 10) {
          await tester.pump(const Duration(milliseconds: 10));
          final opacity = skeletonOpacity(tester);
          expect(opacity, lessThanOrEqualTo(last), reason: "at ${elapsed}ms");
          last = opacity;
        }
        expect(last, 0);

        await tester.pump(const Duration(milliseconds: 10));
        expect(skeleton, findsNothing);
        expect(rowsOpacity(tester), 1);
      });
    }

    testWidgets("the search field takes focus and a query while the list loads, keeping both as the rows arrive", (
      tester,
    ) async {
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      final cubit = await pumpList(tester, initial: loading, updates: updates.stream);
      bool focused() => tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

      await tester.enterText(searchField, "parser");
      expect(focused(), isTrue);
      verify(() => cubit.setQuery(query: "parser")).called(1);

      // The load ends with what matches the query.
      updates.add(loaded(mode: AllSessionsMode.archived, titles: ["Fix the parser"], query: "parser"));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(rowsOpacity(tester), 1);
      expect(focused(), isTrue);
      expect(find.text("parser"), findsOneWidget);
    });

    testWidgets("under reduced motion the hand-off is instant", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpLoading(tester, updates: updates.stream);

      updates.add(loaded(mode: AllSessionsMode.archived, titles: ["Fix the parser"]));
      // With nothing animating, a bare pump would skip the frame before the update arrives.
      await tester.pump(Duration.zero);

      expect(find.byType(SessionListSkeleton), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(paintedOpacity(tester, searchField), 1);
      expect(rowsOpacity(tester), 1);
    });

    testWidgets("a later refresh or search does not run a fade again", (tester) async {
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpLoading(tester, updates: updates.stream, mode: AllSessionsMode.active);
      updates.add(
        loaded(mode: AllSessionsMode.active, titles: ["Fix the parser", "Write the docs"], failure: failure),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      for (final update in [
        // A refresh that brings another session.
        loaded(
          mode: AllSessionsMode.active,
          titles: ["Fix the parser", "Write the docs", "Ship it"],
          failure: failure,
        ),
        // A search that narrows the list.
        loaded(mode: AllSessionsMode.active, titles: ["Fix the parser"], query: "parser", failure: failure),
      ]) {
        updates.add(update);
        await tester.pump();
        expect(skeleton, findsNothing);
        expect(paintedOpacity(tester, searchField), 1);
        expect(rowsOpacity(tester), 1);
        expect(paintedOpacity(tester, failureRow), 1);
      }
    });

    testWidgets("chips that show their counts through a load hold still as it hands off", (tester) async {
      // Running leaves no rows while another project still loads.
      AllSessionsState running({required bool isLoading}) => state(
        query: "",
        failure: null,
        rows: const [],
        scratchProjectId: null,
        counts: const SessionListChipCounts(all: 2, running: 0, unread: 0),
        quickFilter: SessionListQuickFilter.running,
        isLoading: isLoading,
      );
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(tester, initial: running(isLoading: true), updates: updates.stream, mode: AllSessionsMode.active);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      final runningChip = find.byKey(const Key("session-list-filter-running"));
      expect(skeletonOpacity(tester), 1);
      expect(paintedOpacity(tester, runningChip), 1);

      updates.add(running(isLoading: false));
      await tester.pump(Duration.zero);
      for (var elapsed = 0; elapsed <= 250; elapsed += 10) {
        await tester.pump(const Duration(milliseconds: 10));
        expect(paintedOpacity(tester, runningChip), 1, reason: "at ${elapsed}ms");
      }
      expect(skeleton, findsNothing);
      expect(paintedOpacity(tester, find.text("No sessions match this filter")), 1);
    });

    testWidgets("a filter tapped while a project loads shows at once, holding the chips still as the rows fade out", (
      tester,
    ) async {
      // Another project still loads, and Running leaves no rows.
      AllSessionsState filtered(SessionListQuickFilter filter) => state(
        query: "",
        failure: null,
        rows: [
          if (filter == SessionListQuickFilter.all)
            row(title: "Fix the parser", updatedAt: now, archivedAt: null, isRunning: false),
        ],
        scratchProjectId: null,
        counts: const SessionListChipCounts(all: 1, running: 0, unread: 0),
        quickFilter: filter,
        isLoading: true,
      );
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: filtered(SessionListQuickFilter.all),
        updates: updates.stream,
        mode: AllSessionsMode.active,
      );
      final allChip = find.byKey(const Key("session-list-filter-all"));
      final chipTop = tester.getTopLeft(runningChip).dy;
      final pills = find.byKey(const ValueKey("skeleton"));
      final listRow = find.text("Fix the parser");

      final frames = await framesAcross(
        tester,
        updates: updates,
        update: filtered(SessionListQuickFilter.running),
        read: () => (
          selected: (all: selected(tester, allChip), running: selected(tester, runningChip)),
          chips: paintedOpacity(tester, runningChip),
          top: tester.getTopLeft(runningChip).dy,
          pills: pills.evaluate().length,
          tappable: allChip.hitTestable().evaluate().length,
          row: shownOpacity(tester, listRow),
          skeleton: skeletonOpacity(tester),
        ),
      );
      // The chips show the new selection from the tap on, as they are, and
      // take taps, while the rows fade into the skeleton.
      for (final (index, frame) in frames.indexed) {
        expect(
          (frame.selected, frame.chips, frame.top, frame.pills, frame.tappable),
          ((all: false, running: true), 1, chipTop, 0, 1),
          reason: "at ${index * 100}ms",
        );
      }
      expect(frames[1].row, inExclusiveRange(0, 1));
      expect(frames[1].skeleton, inExclusiveRange(0, 1));
      expect(frames[3].row, isNull);
      expect(frames[3].skeleton, 1);
    });

    testWidgets("a filter tapped as the chips fade in over their pills shows at once, the chips fading on in place", (
      tester,
    ) async {
      // Another project still loads, and Running leaves no rows.
      AllSessionsState filtered(SessionListQuickFilter filter) => state(
        query: "",
        failure: null,
        rows: [
          if (filter == SessionListQuickFilter.all)
            row(title: "Fix the parser", updatedAt: now, archivedAt: null, isRunning: false),
        ],
        scratchProjectId: null,
        counts: const SessionListChipCounts(all: 1, running: 0, unread: 0),
        quickFilter: filter,
        isLoading: true,
      );
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpLoading(tester, updates: updates.stream, mode: AllSessionsMode.active);
      final allChip = find.byKey(const Key("session-list-filter-all"));
      final pills = find.byKey(const ValueKey("skeleton"));
      updates.add(filtered(SessionListQuickFilter.all));
      await tester.pump(Duration.zero);
      // The hand-off starts on the frame after the rows mount.
      await tester.pump(Duration.zero);
      await tester.pump(const Duration(milliseconds: 100));
      final chipsBefore = paintedOpacity(tester, runningChip);
      expect(chipsBefore, inExclusiveRange(0, 1));
      expect(pills, findsOneWidget);
      final chipTop = tester.getTopLeft(runningChip).dy;
      final pillBars = find.descendant(of: pills, matching: find.byType(PregoSkeletonBar));

      final frames = await everyFrameAcross(
        tester,
        updates: updates,
        update: filtered(SessionListQuickFilter.running),
        read: () => (
          selected: (all: selected(tester, allChip), running: selected(tester, runningChip)),
          chips: paintedOpacity(tester, runningChip),
          top: tester.getTopLeft(runningChip).dy,
          pills: pillBars.evaluate().isEmpty ? null : paintedOpacity(tester, pillBars.first),
          tappable: allChip.hitTestable().evaluate().length,
        ),
      );
      // The chips show the tapped filter at once and take taps, fading on in
      // place from where they stood, never brighter by more than a frame's
      // fade, as the pills under them fade on out.
      for (final (index, frame) in frames.indexed) {
        expect(
          (frame.selected, frame.top, frame.tappable),
          ((all: false, running: true), chipTop, 1),
          reason: "at ${index * 10}ms",
        );
      }
      final chips = [chipsBefore, for (final frame in frames) frame.chips];
      expect(steps(chips), everyElement(inInclusiveRange(0, 0.1)));
      expect(chips.last, 1);
      final pillOpacities = [for (final frame in frames) frame.pills];
      expect(pillOpacities.first, inExclusiveRange(0, 1));
      expect(steps(pillOpacities), everyElement(lessThanOrEqualTo(0)));
      expect(pillOpacities.last, isNull);
      expect(skeletonOpacity(tester), 1);
    });

    testWidgets("a filter tapped while a project loads and only a launch is listed shows at once, the chips holding "
        "still", (tester) async {
      final launches = inMemorySessionLaunchRepository();
      // Another project still loads, and has none counted yet.
      AllSessionsState filtered(SessionListQuickFilter filter) => state(
        query: "",
        failure: null,
        rows: const [],
        scratchProjectId: null,
        quickFilter: filter,
        isLoading: true,
      );
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: filtered(SessionListQuickFilter.all),
        updates: updates.stream,
        mode: AllSessionsMode.active,
        launches: launches,
      );
      launches.start(
        launchId: "launch-1",
        projectId: project.id,
        pluginId: "claude",
        startedAt: DateTime.now(),
        projectName: project.name,
        submission: NewSessionSubmissionSnapshot.text(
          draft: ComposerDraft.typed(text: "Fix the parser"),
          attachments: const [],
        ),
      );
      // The launch's row hands off from the skeleton, the chips over their pills.
      for (var elapsed = 0; elapsed < 700; elapsed += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      final allChip = find.byKey(const Key("session-list-filter-all"));
      final launchRow = find.byType(PendingSessionLaunchTile);
      final pills = find.byKey(const ValueKey("skeleton"));
      final chipTop = tester.getTopLeft(runningChip).dy;
      expect(
        (paintedOpacity(tester, runningChip), paintedOpacity(tester, launchRow), pills.evaluate().length),
        (1, 1, 0),
      );

      ({({bool? all, bool? running}) selected, double chips, double top, int pills, int tappable}) chips() => (
        selected: (all: selected(tester, allChip), running: selected(tester, runningChip)),
        chips: paintedOpacity(tester, runningChip),
        top: tester.getTopLeft(runningChip).dy,
        pills: pills.evaluate().length,
        tappable: allChip.hitTestable().evaluate().length,
      );
      final frames = await everyFrameAcross(
        tester,
        updates: updates,
        update: filtered(SessionListQuickFilter.running),
        read: () => (chips: chips(), launch: shownOpacity(tester, launchRow)),
      );
      // The chips show the tapped filter from the tap on, as they are, and
      // take taps, while the launch's row fades into the skeleton.
      for (final (index, frame) in frames.indexed) {
        expect(frame.chips, (
          selected: (all: false, running: true),
          chips: 1,
          top: chipTop,
          pills: 0,
          tappable: 1,
        ), reason: "at ${index * 10}ms");
      }
      expect(frames[10].launch, inExclusiveRange(0, 1));
      expect(frames.last.launch, isNull);
      expect(skeletonOpacity(tester), 1);

      // All again brings the launch's row back, the chips still as they are.
      final back = await everyFrameAcross(
        tester,
        updates: updates,
        update: filtered(SessionListQuickFilter.all),
        read: chips,
      );
      for (final (index, frame) in back.indexed) {
        expect(frame, (
          selected: (all: true, running: false),
          chips: 1,
          top: chipTop,
          pills: 0,
          tappable: 1,
        ), reason: "at ${index * 10}ms");
      }
      expect(paintedOpacity(tester, launchRow), 1);
    });

    for (final arrivesAfter in [100, 300]) {
      testWidgets("counts that arrive ${arrivesAfter}ms into a load that replaced the chips fade them in over their "
          "pills", (tester) async {
        // Running leaves no rows of the next computer's first project while
        // another still loads.
        AllSessionsState running({required List<String> titles, required int sessions, required bool isLoading}) =>
            state(
              query: "",
              failure: null,
              rows: [
                for (final title in titles) row(title: title, updatedAt: now, archivedAt: null, isRunning: true),
              ],
              scratchProjectId: null,
              counts: SessionListChipCounts(all: sessions, running: titles.length, unread: 0),
              quickFilter: SessionListQuickFilter.running,
              isLoading: isLoading,
            );
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpList(
          tester,
          initial: running(titles: ["Fix the parser"], sessions: 1, isLoading: false),
          updates: updates.stream,
          mode: AllSessionsMode.active,
        );
        final pillBars = find.descendant(
          of: find.byKey(const ValueKey("skeleton")),
          matching: find.byType(PregoSkeletonBar),
        );
        final chipTop = tester.getTopLeft(runningChip).dy;

        // A computer switch, then the next computer's counts.
        updates.add(running(titles: const [], sessions: 0, isLoading: true));
        await tester.pump(Duration.zero);
        final frames = <({double chips, double pills})>[];
        for (var elapsed = 0; elapsed < 600; elapsed += 10) {
          if (elapsed == arrivesAfter) updates.add(running(titles: const [], sessions: 2, isLoading: true));
          await tester.pump(const Duration(milliseconds: 10));
          frames.add((
            chips: shownOpacity(tester, runningChip) ?? 0,
            pills: pillBars.evaluate().isEmpty ? 0 : paintedOpacity(tester, pillBars.first),
          ));
          if (runningChip.evaluate().isNotEmpty) expect(tester.getTopLeft(runningChip).dy, chipTop);
        }
        // Out under their pills, then in over them, never at once.
        for (final readings in [
          [for (final frame in frames) frame.chips],
          [for (final frame in frames) frame.pills],
        ]) {
          expect(steps(readings), everyElement(inInclusiveRange(-0.1, 0.1)));
        }
        expect(frames.last, (chips: 1, pills: 0));
        expect(find.text("Running · 0"), findsOneWidget);
        expect(selected(tester, runningChip), isTrue);
        expect(runningChip.hitTestable(), findsOneWidget);
        expect(skeletonOpacity(tester), 1);
      });
    }

    for (final (name, initial, departing, holdsStill) in [
      ("a note", loaded(mode: AllSessionsMode.active, titles: const [], query: "zzz"), find.text("No matches"), true),
      // The load opens the search field and chips over it, as over an empty
      // state at rest, for the skeleton's room.
      ("the empty state", empty, find.text("Nothing here"), false),
    ]) {
      testWidgets("a load that starts as $name fades out fades it out with the list, before any rows show", (
        tester,
      ) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpList(tester, initial: initial, updates: updates.stream, mode: AllSessionsMode.active);
        final top = tester.getTopLeft(departing).dy;
        final sessionRow = find.text("Fix the parser");

        // Its sessions return, and a project switch starts a load as it fades.
        updates.add(loaded(mode: AllSessionsMode.active, titles: const ["Fix the parser"]));
        await tester.pump(Duration.zero);
        await tester.pump(const Duration(milliseconds: 60));
        final frames = await everyFrameAcross(
          tester,
          updates: updates,
          update: loading,
          read: () => (
            opacity: shownOpacity(tester, departing),
            top: topOf(tester, departing),
            row: sessionRow.evaluate().length,
          ),
        );
        expect(frames.first.opacity, inExclusiveRange(0, 1));
        expect(steps([for (final frame in frames) frame.opacity]), everyElement(lessThanOrEqualTo(0)));
        for (final frame in frames) {
          if (holdsStill && frame.opacity != null) expect(frame.top, top);
          expect(frame.row, 0);
        }
        expect(frames.last.opacity, isNull);
        expect(skeletonOpacity(tester), 1);
      });
    }

    final oldRow = find.text("Fix the parser");
    final newRow = find.text("Draft the install guide");

    for (final mode in AllSessionsMode.values) {
      testWidgets(
        "a load that replaces the rows, as a computer switch's, fades them into the skeleton (${mode.name})",
        (
          tester,
        ) async {
          final updates = StreamController<AllSessionsState>();
          addTearDown(updates.close);
          await pumpList(
            tester,
            initial: loaded(mode: mode, titles: ["Fix the parser"], failure: failure),
            updates: updates.stream,
            mode: mode,
          );
          // The Retry row fades in as it first shows.
          await tester.pump(const Duration(milliseconds: 300));

          updates.add(loading);
          // With nothing animating, a bare pump would skip the frame before the update arrives.
          await tester.pump(Duration.zero);
          expect(oldRow, findsOneWidget);
          expect(paintedOpacity(tester, oldRow), 1);

          // The rows stay, fading out and taking no taps, as the skeleton
          // fades in over them without waiting out its delay.
          await tester.pump(const Duration(milliseconds: 33));
          expect(oldRow, findsOneWidget);
          expect(paintedOpacity(tester, oldRow), inExclusiveRange(0, 1));
          expect(oldRow.hitTestable(), findsNothing);
          await tester.pump(const Duration(milliseconds: 67));
          expect(paintedOpacity(tester, oldRow), inExclusiveRange(0, 1));
          expect(paintedOpacity(tester, failureRow), moreOrLessEquals(paintedOpacity(tester, oldRow)));
          expect(find.text("Retry").hitTestable(), findsNothing);
          expect(skeletonOpacity(tester), inExclusiveRange(0, 1));
          expect(paintedOpacity(tester, searchField), 1);
          if (mode == AllSessionsMode.active) {
            final allChip = find.byKey(const Key("session-list-filter-all"));
            expect(paintedOpacity(tester, allChip), moreOrLessEquals(paintedOpacity(tester, oldRow)));
            expect(allChip.hitTestable(), findsNothing);
            final pill = find.descendant(of: find.byType(PregoShimmer).first, matching: find.byType(PregoSkeletonBar));
            expect(paintedOpacity(tester, pill.first), moreOrLessEquals(skeletonOpacity(tester)));
          }

          await tester.pump(const Duration(milliseconds: 150));
          expect(oldRow, findsNothing);
          expect(failureRow, findsNothing);
          expect(skeletonOpacity(tester), 1);
          expect(paintedOpacity(tester, searchField), 1);

          // The next computer's rows hand off from the skeleton as a first load's do.
          updates.add(loaded(mode: mode, titles: ["Draft the install guide"]));
          await tester.pump();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(skeletonOpacity(tester), inExclusiveRange(0, 1));
          expect(paintedOpacity(tester, newRow), inExclusiveRange(0, 1));
          await tester.pump(const Duration(milliseconds: 150));
          expect(skeleton, findsNothing);
          expect(paintedOpacity(tester, newRow), 1);
        },
      );
    }

    testWidgets("a load that ends as the rows it replaces fade out hands off from the skeleton they leave", (
      tester,
    ) async {
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: loaded(mode: AllSessionsMode.active, titles: ["Fix the parser"]),
        updates: updates.stream,
        mode: AllSessionsMode.active,
      );
      updates.add(loading);
      await tester.pump(Duration.zero);
      await tester.pump(const Duration(milliseconds: 100));
      final rowTop = tester.getTopLeft(oldRow).dy;
      var last = skeletonOpacity(tester);
      expect(last, inExclusiveRange(0, 1));

      updates.add(loaded(mode: AllSessionsMode.active, titles: ["Draft the install guide"]));
      var dimming = false;
      for (var elapsed = 0; elapsed <= 400; elapsed += 10) {
        await tester.pump(const Duration(milliseconds: 10));
        final opacity = skeletonOpacity(tester);
        // It brightens until the old rows are gone, then only dims, never
        // snapping either way.
        expect((opacity - last).abs(), lessThan(0.2), reason: "at ${elapsed}ms");
        if (opacity < last) dimming = true;
        if (dimming) expect(opacity, lessThanOrEqualTo(last), reason: "at ${elapsed}ms");
        // The new rows show only once the old ones are gone, in their place.
        expect(oldRow.evaluate().isEmpty || newRow.evaluate().isEmpty, isTrue, reason: "at ${elapsed}ms");
        if (oldRow.evaluate().isNotEmpty) expect(tester.getTopLeft(oldRow).dy, rowTop);
        if (newRow.evaluate().isNotEmpty) expect(tester.getTopLeft(newRow).dy, rowTop);
        last = opacity;
      }
      expect(dimming, isTrue);
      expect(skeleton, findsNothing);
      expect(paintedOpacity(tester, newRow), 1);
    });

    testWidgets("under reduced motion a load that replaces the rows cuts straight to the skeleton", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        initial: loaded(mode: AllSessionsMode.archived, titles: ["Fix the parser"]),
        updates: updates.stream,
      );

      updates.add(loading);
      await tester.pump(Duration.zero);
      expect(oldRow, findsNothing);
      expect(skeletonOpacity(tester), 1);
      expect(paintedOpacity(tester, searchField), 1);
    });

    for (final (name, initial, shown) in [
      ("the empty state", empty, find.text("Nothing here")),
      (
        "Retry rows",
        state(query: "", failure: failure, rows: const [], scratchProjectId: null),
        failureRow,
      ),
    ]) {
      testWidgets("a load that replaces $name fades it into the skeleton as the search field opens", (tester) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpList(tester, initial: initial, updates: updates.stream);
        // A Retry row fades in as it first shows.
        await tester.pump(const Duration(milliseconds: 300));
        expect(searchField, findsNothing);

        updates.add(loading);
        await tester.pump(Duration.zero);
        await tester.pump(const Duration(milliseconds: 100));
        expect(shown, findsOneWidget);
        expect(paintedOpacity(tester, shown), inExclusiveRange(0, 1));
        expect(find.text("Retry").hitTestable(), findsNothing);
        expect(skeletonOpacity(tester), inExclusiveRange(0, 1));
        expect(paintedOpacity(tester, searchField), inExclusiveRange(0, 1));

        await tester.pump(const Duration(milliseconds: 150));
        expect(shown, findsNothing);
        expect(skeletonOpacity(tester), 1);
        expect(paintedOpacity(tester, searchField), 1);
      });
    }

    group("layout across every frame", () {
      for (final interaction in PregoInteractionMode.values) {
        for (final withHeader in [true, false]) {
          testWidgets(
            "a load that ends with sessions moves nothing (${interaction.name}, ${withHeader ? "header" : "no header"})",
            (tester) async {
              final updates = StreamController<AllSessionsState>();
              addTearDown(updates.close);
              final skeletonTop = await pumpLoading(
                tester,
                updates: updates.stream,
                mode: AllSessionsMode.active,
                header: withHeader ? header : null,
                interaction: interaction,
              );
              final headerTop = withHeader ? tester.getTopLeft(headerBox).dy : null;
              final fieldTop = tester.getTopLeft(searchField).dy;
              final heading = find.byType(SessionListHeadingSkeleton).first;
              final headingRect = tester.getRect(heading);
              final headingStart = tester
                  .getTopLeft(find.descendant(of: heading, matching: find.byType(PregoSkeletonBar)))
                  .dx;
              final rowRect = tester.getRect(find.byType(SessionTileSkeleton).first);
              final pillRect = tester.getRect(
                find.descendant(of: find.byType(PregoShimmer).first, matching: find.byType(PregoSkeletonBar)).first,
              );
              // The height the list sizes its placeholder by is the one it draws.
              expect(
                rowRect.height,
                SessionTileSkeleton.heightOf(context: tester.element(find.byType(SessionTileSkeleton).first)),
              );

              final [headerTops, fieldTops, skeletonTops] = await topsAcross(
                tester,
                updates: updates,
                update: loaded(mode: AllSessionsMode.active, titles: ["Fix the parser"]),
                finders: [headerBox, searchField, skeleton],
              );
              expect(headerTops, everyElement(headerTop));
              expect(fieldTops, everyElement(fieldTop));
              expect(skeletonTops.nonNulls, everyElement(skeletonTop));
              expect(skeleton, findsNothing);
              // Each chip, heading and row stands where its placeholder stood.
              expect(tester.getRect(find.byKey(const Key("session-list-filter-all"))), pillRect);
              expect(tester.getRect(find.byType(SessionListHeading)).top, headingRect.top);
              expect(tester.getRect(find.byType(SessionListHeading)).height, headingRect.height);
              expect(tester.getTopLeft(find.text("Today")).dx, headingStart);
              expect(tester.getRect(find.byType(SessionTile)), rowRect);
            },
          );
        }
      }

      testWidgets("a load that replaces the rows moves nothing", (tester) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        final row = find.text("Fix the parser");
        final allChip = find.byKey(const Key("session-list-filter-all"));
        final pills = find.byKey(const ValueKey("skeleton"));
        await pumpList(
          tester,
          initial: loaded(mode: AllSessionsMode.active, titles: ["Fix the parser"]),
          updates: updates.stream,
          mode: AllSessionsMode.active,
          header: header,
        );
        final headerTop = tester.getTopLeft(headerBox).dy;
        final fieldTop = tester.getTopLeft(searchField).dy;
        final chipTop = tester.getTopLeft(allChip).dy;
        final rowTop = tester.getTopLeft(row).dy;

        final [headerTops, fieldTops, chipTops, pillTops, skeletonTops, rowTops] = await topsAcross(
          tester,
          updates: updates,
          update: loading,
          finders: [headerBox, searchField, allChip, pills, skeleton, row],
        );
        expect(headerTops, everyElement(headerTop));
        expect(fieldTops, everyElement(fieldTop));
        // The chips fade out over the pills that hold their places.
        expect(chipTops.nonNulls, everyElement(chipTop));
        expect(pillTops.last, isNotNull);
        expect(pillTops.nonNulls, everyElement(pillTops.last));
        final allPill = find.descendant(of: pills, matching: find.byType(PregoSkeletonBar)).first;
        expect(tester.getTopLeft(allPill).dy, chipTop);
        // The skeleton fades in from where it then stands, over the rows.
        expect(skeletonTops.nonNulls, everyElement(tester.getTopLeft(skeleton).dy));
        expect(skeletonTops.last, lessThanOrEqualTo(rowTop));
        // The rows stay where they are as they fade out, gone once they have.
        expect(rowTops.take(40), everyElement(rowTop));
        expect(rowTops.last, isNull);
      });

      testWidgets("a load that replaces a scrolled list glides it to the top as the rows fade", (tester) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpList(
          tester,
          initial: loaded(mode: AllSessionsMode.active, titles: [for (var i = 0; i < 20; i++) "Session $i"]),
          updates: updates.stream,
          mode: AllSessionsMode.active,
          header: header,
        );
        final headerTop = tester.getTopLeft(headerBox).dy;
        final position = tester
            .state<ScrollableState>(
              find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first,
            )
            .position;
        position.jumpTo(100);
        await tester.pump();

        final [headerTops, skeletonTops] = await topsAcross(
          tester,
          updates: updates,
          update: loading,
          finders: [headerBox, skeleton],
        );
        final skeletonTop = tester.getTopLeft(skeleton).dy;
        for (final tops in [headerTops, skeletonTops]) {
          expect(steps(tops), everyElement(inInclusiveRange(0, maxStep)));
        }
        // From the fade's end, 200 ms after the update's frame, both rest.
        expect(headerTops.skip(41), everyElement(moreOrLessEquals(headerTop, epsilon: 0.5)));
        expect(skeletonTops.skip(41), everyElement(moreOrLessEquals(skeletonTop, epsilon: 0.5)));
        expect(position.pixels, 0);
      });

      testWidgets("a load that replaces the empty state opens the search field and chips smoothly", (tester) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        final skeletonTop = await pumpLoading(
          tester,
          updates: updates.stream,
          mode: AllSessionsMode.active,
          header: header,
        );
        final headerTop = tester.getTopLeft(headerBox).dy;
        updates.add(empty);
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.getTopLeft(headerBox).dy, 0);

        final [headerTops, skeletonTops, emptyTops] = await topsAcross(
          tester,
          updates: updates,
          update: loading,
          finders: [headerBox, skeleton, find.text("Nothing here")],
        );
        for (final tops in [headerTops, skeletonTops, emptyTops]) {
          expect(steps(tops), everyElement(inInclusiveRange(0, maxStep)));
        }
        expect(headerTops.last, headerTop);
        expect(skeletonTops.last, skeletonTop);
        expect(emptyTops.last, isNull);
      });

      testWidgets("counts that wrap the chips onto another line ease the room open", (tester) async {
        // Wide enough for the placeholders' two lines, too narrow for these
        // counts' two.
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(380, 900);
        addTearDown(tester.view.reset);
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpLoading(tester, updates: updates.stream, mode: AllSessionsMode.active);
        // The outermost one: each chip's count slot eases its own width.
        final chipsRoom = find
            .descendant(
              of: find.byKey(const ValueKey("all-sessions-chips")),
              matching: find.byType(AnimatedSize),
            )
            .first;
        final loadingHeight = tester.getSize(chipsRoom).height;
        // Only its placeholder carries no count.
        final lastPill = find.text("Unread · 0");
        final lastPillTop = tester.getTopLeft(lastPill).dy;

        final [skeletonTops, pillTops] = await topsAcross(
          tester,
          updates: updates,
          update: loaded(
            mode: AllSessionsMode.active,
            titles: ["Fix the parser"],
            counts: const SessionListChipCounts(all: 1000, running: 100, unread: 100),
          ),
          finders: [skeleton, lastPill],
        );
        expect(tester.getSize(chipsRoom).height, greaterThan(loadingHeight));
        // The placeholders fade out where they stood, and what is below eases
        // down rather than snapping.
        expect(pillTops.nonNulls, everyElement(lastPillTop));
        expect(steps(skeletonTops), everyElement(lessThan(2)));
      });

      testWidgets("the chips' and the list's placeholders fade in together", (tester) async {
        await pumpList(tester, initial: loading, mode: AllSessionsMode.active, header: header);
        final shimmers = find.byType(PregoShimmer);
        expect(shimmers, findsNWidgets(2));
        final seen = <double>{};
        for (var elapsed = 0; elapsed < 600; elapsed += 5) {
          await tester.pump(const Duration(milliseconds: 5));
          final [chips, list] = [
            for (var index = 0; index < 2; index++)
              paintedOpacity(
                tester,
                find.descendant(of: shimmers.at(index), matching: find.byType(PregoSkeletonBar)).first,
              ),
          ];
          expect(list, chips);
          seen.add(chips);
        }
        // Through the whole fade, from unseen to shown.
        expect(seen, containsAll([0.0, 1.0]));
        expect(seen.length, greaterThan(10));
      });

      testWidgets("the list's placeholder is date groups of 3, 2 and 4 rows", (
        tester,
      ) async {
        await pumpLoading(tester, updates: const Stream.empty());
        final pattern = [
          for (final element
              in find
                  .descendant(
                    of: skeleton,
                    matching: find.byWidgetPredicate(
                      (w) => w is SessionListHeadingSkeleton || w is SessionTileSkeleton,
                    ),
                  )
                  .evaluate())
            element.widget is SessionListHeadingSkeleton ? "heading" : "row",
        ].join(" ");
        expect(pattern, "heading row row row heading row row heading row row row row");
      });

      testWidgets("the list's placeholder fills the room left on screen, leaving nothing to scroll", (tester) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpLoading(tester, updates: updates.stream, mode: AllSessionsMode.active, header: header);
        ScrollPosition position() => tester.state<ScrollableState>(find.byType(Scrollable).first).position;
        Rect shown() => tester.getRect(find.ancestor(of: skeleton, matching: find.byType(ClipRect)).first);
        expect(position().maxScrollExtent, 0);
        expect(shown().bottom, 600);

        // Nor once a Retry row has opened above it.
        updates.add(
          state(query: "", failure: failure, rows: const [], scratchProjectId: null, isLoading: true),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(position().maxScrollExtent, 0);
        expect(shown().bottom, 600);
      });

      testWidgets("a load that ends with no sessions folds the search field and chips away smoothly", (tester) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        final skeletonTop = await pumpLoading(
          tester,
          updates: updates.stream,
          mode: AllSessionsMode.active,
          header: header,
        );
        // The search field and chips above the header.
        final headerTop = tester.getTopLeft(headerBox).dy;
        expect(headerTop, greaterThan(20));

        final [headerTops, skeletonTops, emptyTops] = await topsAcross(
          tester,
          updates: updates,
          update: empty,
          finders: [headerBox, skeleton, find.text("Nothing here")],
        );
        for (final tops in [headerTops, skeletonTops, emptyTops]) {
          expect(steps(tops), everyElement(inInclusiveRange(-maxStep, 0)));
        }
        expect(headerTops.first, headerTop);
        expect(headerTops.last, 0);
        expect(skeletonTops.first, skeletonTop);
        expect(emptyTops.last, tester.getRect(headerBox).bottom);
        expect(find.byType(PregoShimmer), findsNothing);
      });

      for (final withHeader in [true, false]) {
        testWidgets(
          "Retry rows shown while loading stay put as the sessions arrive (${withHeader ? "header" : "no header"})",
          (tester) async {
            final updates = StreamController<AllSessionsState>();
            addTearDown(updates.close);
            await pumpLoading(
              tester,
              updates: updates.stream,
              mode: AllSessionsMode.active,
              header: withHeader ? header : null,
            );
            updates.add(
              state(query: "", failure: failure, rows: const [], scratchProjectId: null, isLoading: true),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 250));
            final failureTop = tester.getTopLeft(failureRow).dy;
            final skeletonTop = tester.getTopLeft(skeleton).dy;

            // The rows arrive under the Retry row without moving it.
            final [failureTops, skeletonTops, rowTops] = await topsAcross(
              tester,
              updates: updates,
              update: loaded(
                mode: AllSessionsMode.active,
                titles: ["Fix the parser"],
                failure: failure,
              ),
              finders: [failureRow, skeleton, find.text("Fix the parser")],
            );
            expect(failureTops, everyElement(failureTop));
            expect(skeletonTops.nonNulls, everyElement(skeletonTop));
            expect(rowTops.nonNulls, isNotEmpty);
            expect(rowTops.nonNulls, everyElement(rowTops.nonNulls.first));
          },
        );
      }

      testWidgets("a Retry row that shows mid-load opens, easing the skeleton down", (tester) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        final skeletonTop = await pumpLoading(
          tester,
          updates: updates.stream,
          mode: AllSessionsMode.active,
          header: header,
        );

        final [skeletonTops] = await topsAcross(
          tester,
          updates: updates,
          update: state(query: "", failure: failure, rows: const [], scratchProjectId: null, isLoading: true),
          finders: [skeleton],
        );
        expect(steps(skeletonTops), everyElement(inInclusiveRange(0, maxStep)));
        expect(skeletonTops.first, skeletonTop);
        expect(skeletonTops.last, skeletonTop + tester.getSize(failurePadding).height);
        expect(paintedOpacity(tester, failureRow), 1);
      });
    });

    /// Whether the skeleton has begun to fade in.
    bool skeletonShown(WidgetTester tester) => !tester
        .widget<FadeTransition>(find.descendant(of: skeleton, matching: find.byType(FadeTransition)))
        .opacity
        .isDismissed;
    for (final mode in AllSessionsMode.values) {
      for (final throughProjectLoad in [true, false]) {
        testWidgets(
          "a computer about to connect is a load whose one skeleton hands off to the rows "
          "(${mode.name}${throughProjectLoad ? ", through the project load" : ""})",
          (tester) async {
            final projectUpdates = StreamController<ProjectListState>();
            final updates = StreamController<AllSessionsState>();
            addTearDown(projectUpdates.close);
            addTearDown(updates.close);
            // Disconnected, the cubit has nothing to load: only the surface knows.
            await pumpList(
              tester,
              mode: mode,
              initial: empty,
              updates: updates.stream,
              projectList: const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true),
              projectUpdates: projectUpdates.stream,
              disconnectedBuilder: _aboutToConnect,
            );
            final first = tester.element(skeleton);
            expect(find.text("Nothing here"), findsNothing);
            await tester.pump(const Duration(milliseconds: 200));
            expect(skeletonShown(tester), isFalse);

            if (throughProjectLoad) {
              projectUpdates.add(const ProjectListState.loading());
              updates.add(loading);
              await tester.pump();
              expect(tester.element(skeleton), same(first));
            }
            // Its appearance delay runs on from the start rather than again.
            await tester.pump(const Duration(milliseconds: 150));
            expect(skeletonShown(tester), isTrue);
            await tester.pump(const Duration(milliseconds: 250));

            projectUpdates.add(
              const ProjectListState.loaded(projects: [project], folderProjects: [project], scratchProject: null),
            );
            updates.add(loaded(mode: mode, titles: ["Fix the parser"]));
            await tester.pump();
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.element(skeleton), same(first));
            expect(skeletonOpacity(tester), inExclusiveRange(0, 1));
            expect(rowsOpacity(tester), inExclusiveRange(0, 1));

            await tester.pump(const Duration(milliseconds: 150));
            expect(skeleton, findsNothing);
            expect(rowsOpacity(tester), 1);
          },
        );
      }
    }
  });

  group("the page after the rows", () {
    final now = DateTime.now();
    List<AllSessionsRow> rows({required int count}) => [
      for (var index = 0; index < count; index++)
        row(
          title: "Session $index",
          updatedAt: now.subtract(Duration(seconds: index)),
          archivedAt: null,
          isRunning: false,
        ),
    ];
    AllSessionsState page({required int count, required SessionWindowLoadMore? loadMore}) => state(
      query: "",
      failure: null,
      rows: rows(count: count),
      scratchProjectId: null,
      loadMore: loadMore,
      counts: SessionListChipCounts(all: count + 50, running: 0, unread: 0),
    );
    final loader = find.byType(PregoAiLoader);
    List<double> topsOf({required WidgetTester tester, required int count}) => [
      for (var index = 0; index < count; index++) tester.getTopLeft(find.text("Session $index")).dy,
    ];

    testWidgets("rows near the end ask for it under a loader row", (tester) async {
      final cubit = await pumpList(
        tester,
        mode: AllSessionsMode.active,
        initial: page(count: 5, loadMore: SessionWindowLoadMore.idle),
      );
      expect(loader, findsOneWidget);
      verify(cubit.loadMore).called(greaterThan(0));
    });

    testWidgets("rows far from the end ask for nothing yet", (tester) async {
      final cubit = await pumpList(
        tester,
        mode: AllSessionsMode.active,
        initial: page(count: 120, loadMore: SessionWindowLoadMore.idle),
      );
      verifyNever(cubit.loadMore);
    });

    testWidgets("a page on its way is not asked for again", (tester) async {
      final cubit = await pumpList(
        tester,
        mode: AllSessionsMode.active,
        initial: page(count: 5, loadMore: SessionWindowLoadMore.loading),
      );
      expect(loader, findsOneWidget);
      verifyNever(cubit.loadMore);
    });

    testWidgets("without a page after the rows there is no loader row", (tester) async {
      final cubit = await pumpList(
        tester,
        mode: AllSessionsMode.active,
        initial: page(count: 5, loadMore: null),
      );
      expect(loader, findsNothing);
      verifyNever(cubit.loadMore);
    });

    testWidgets("a page that failed offers Retry in the loader row", (tester) async {
      final cubit = await pumpList(
        tester,
        mode: AllSessionsMode.active,
        initial: page(count: 5, loadMore: SessionWindowLoadMore.failed),
      );
      verifyNever(cubit.loadMore);
      await tester.tap(find.text("Retry"));
      verify(cubit.loadMore).called(1);
    });

    for (final more in [true, false]) {
      testWidgets("the page arriving moves no row above it (${more ? "another follows" : "the last page"})", (
        tester,
      ) async {
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpList(
          tester,
          mode: AllSessionsMode.active,
          initial: page(count: 3, loadMore: SessionWindowLoadMore.loading),
          updates: updates.stream,
        );
        final before = topsOf(tester: tester, count: 3);
        final frames = await everyFrameAcross(
          tester,
          updates: updates,
          update: page(count: 6, loadMore: more ? SessionWindowLoadMore.idle : null),
          read: () => topsOf(tester: tester, count: 3),
        );
        expect(frames, everyElement(before));
        if (!more) expect(loader, findsNothing);
      });
    }
  });

  for (final pinned in [false, true]) {
    testWidgets(
      "a row ${pinned ? "pinned" : "renamed"} deep in the list moves to the top under a new "
      "${pinned ? "Pinned" : "Today"} heading, moving no row on screen",
      (tester) async {
        final now = DateTime.now();
        // Midday on a day of last month, so the rows' 100 minutes stay on one day
        // under one month heading whatever the clock and time zone.
        final lastMonth = DateTime(now.year, now.month - 1, 15, 12);
        final rows = [
          for (var index = 0; index < 100; index++)
            row(
              title: "Session $index",
              updatedAt: lastMonth.subtract(Duration(minutes: index)),
              archivedAt: null,
              isRunning: false,
            ),
        ];
        AllSessionsState listing(List<AllSessionsRow> rows) => state(
          query: "",
          failure: null,
          rows: rows,
          scratchProjectId: null,
          counts: SessionListChipCounts(all: rows.length, running: 0, unread: 0),
        );
        final updates = StreamController<AllSessionsState>();
        addTearDown(updates.close);
        await pumpList(tester, mode: AllSessionsMode.active, initial: listing(rows), updates: updates.stream);
        final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
        position.jumpTo(3000);
        await tester.pump();

        final onScreen = [
          for (var index = 0; index < rows.length; index++)
            if (find.text("Session $index").evaluate().isNotEmpty) index,
        ];
        expect(onScreen.length, greaterThan(4));
        final renamed = onScreen[onScreen.length ~/ 2];
        final renamedRow = AllSessionsRow(
          sending: null,
          scheduledMark: const SessionScheduledMark.none(),
          taskFold: null,
          // A pin keeps the session's time; a rename makes it the newest.
          session: pinned
              ? testSession(
                  id: "Session $renamed",
                  title: "Renamed",
                  updatedAt: rows[renamed].session.time?.updated,
                ).copyWith(pinOrder: 1)
              : testSession(id: "Session $renamed", title: "Renamed", updatedAt: now.millisecondsSinceEpoch),
          project: project,
          isRunning: false,
          isUnseen: false,
          isAwaitingInput: false,
          isRetrying: false,
          backgroundTaskCount: 0,
          isInterrupted: false,
        );
        final finders = [for (final index in onScreen) find.text("Session $index")];
        List<double?> readTops() => [for (final finder in finders) topOf(tester, finder)];
        final frames = [readTops()];
        updates.add(listing([renamedRow, ...rows.where((row) => row.session.id != "Session $renamed")]));
        await tester.pump(Duration.zero);
        frames.add(readTops());
        // The frame after the update runs long, as a slow device's can; the rows
        // below still close up from there rather than in one step.
        await tester.pump(const Duration(milliseconds: 400));
        frames.add(readTops());
        for (var elapsed = 0; elapsed < 500; elapsed += 5) {
          await tester.pump(const Duration(milliseconds: 5));
          frames.add(readTops());
        }

        for (final (position, index) in onScreen.indexed) {
          final readings = [for (final frame in frames) frame[position]];
          if (index < renamed) {
            // Rows above the renamed one hold still on every frame.
            expect(readings, everyElement(readings.first), reason: "Session $index");
          } else if (index > renamed) {
            // Rows below it close up smoothly as it closes where it stood.
            expect(steps(readings), everyElement(inInclusiveRange(-maxStep, 0)), reason: "Session $index");
            expect(readings.last, frames.first[position - 1], reason: "Session $index");
          }
        }
        final heading = pinned ? "Pinned" : "Today";
        expect(find.text(heading), findsNothing);

        position.jumpTo(0);
        await tester.pumpAndSettle();
        expect(find.text(heading), findsOneWidget);
        expect(tester.getTopLeft(find.text(heading)).dy, lessThan(tester.getTopLeft(find.text("Renamed")).dy));
      },
    );
  }

  testWidgets("pinned rows lead the list under Pinned, a launch leads Today below them, and with no pin "
      "the heading leaves", (tester) async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final launches = inMemorySessionLaunchRepository();
    AllSessionsRow pinnedRow({required String title, required DateTime updatedAt, required bool isRunning}) {
      final listed = row(title: title, updatedAt: updatedAt, archivedAt: null, isRunning: isRunning);
      return AllSessionsRow(
        sending: null,
        scheduledMark: const SessionScheduledMark.none(),
        taskFold: null,
        session: listed.session.copyWith(pinOrder: 1),
        project: project,
        isRunning: isRunning,
        isUnseen: false,
        isAwaitingInput: false,
        isRetrying: false,
        backgroundTaskCount: 0,
        isInterrupted: false,
      );
    }

    final unpinned = [
      row(title: "Tidy the docs", updatedAt: today, archivedAt: null, isRunning: false),
      row(title: "Rename the module", updatedAt: yesterday, archivedAt: null, isRunning: false),
    ];
    AllSessionsState listing(List<AllSessionsRow> rows) => state(
      query: "",
      failure: null,
      rows: rows,
      scratchProjectId: null,
      counts: SessionListChipCounts(all: rows.length, running: 1, unread: 0),
    );
    final updates = StreamController<AllSessionsState>();
    addTearDown(updates.close);
    await pumpList(
      tester,
      mode: AllSessionsMode.active,
      launches: launches,
      updates: updates.stream,
      initial: listing([
        // A running pinned row stays in its place in Pinned.
        pinnedRow(title: "Fix the parser", updatedAt: today, isRunning: true),
        pinnedRow(title: "Plan the release", updatedAt: yesterday, isRunning: false),
        ...unpinned,
      ]),
    );
    launches.start(
      launchId: "launch-1",
      projectId: project.id,
      pluginId: "claude",
      startedAt: today,
      projectName: project.name,
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: "Add a test"),
        attachments: const [],
      ),
    );
    for (var elapsed = 0; elapsed < 700; elapsed += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    List<String> headings() => [
      for (final heading in tester.widgetList<SessionListHeading>(find.byType(SessionListHeading))) heading.heading,
    ];
    expect(headings(), ["Pinned", "Today", "Yesterday"]);
    final order = [
      find.text("Pinned"),
      find.text("Fix the parser"),
      find.text("Plan the release"),
      find.text("Today"),
      find.byType(PendingSessionLaunchTile),
      find.text("Tidy the docs"),
      find.text("Yesterday"),
      find.text("Rename the module"),
    ];
    final tops = [for (final finder in order) tester.getTopLeft(finder).dy];
    for (var index = 1; index < tops.length; index++) {
      expect(tops[index], greaterThan(tops[index - 1]), reason: "${order[index]} below ${order[index - 1]}");
    }
    // Each pinned row carries the pin before its title.
    expect(find.byIcon(TablerRegular.pinned), findsNWidgets(2));

    updates.add(listing(unpinned));
    for (var elapsed = 0; elapsed < 700; elapsed += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(headings(), ["Today", "Yesterday"]);
    expect(find.byIcon(TablerRegular.pinned), findsNothing);
  });

  group("dragging a pinned row", () {
    final today = DateTime.now();
    AllSessionsRow pinnedRow({required String title, required int pinOrder}) {
      final listed = row(title: title, updatedAt: today, archivedAt: null, isRunning: false);
      return AllSessionsRow(
        sending: null,
        scheduledMark: const SessionScheduledMark.none(),
        taskFold: null,
        session: listed.session.copyWith(pinOrder: pinOrder),
        project: project,
        isRunning: false,
        isUnseen: false,
        isAwaitingInput: false,
        isRetrying: false,
        isInterrupted: false,
        backgroundTaskCount: 0,
      );
    }

    AllSessionsState listing(List<AllSessionsRow> rows) => state(
      query: "",
      failure: null,
      rows: rows,
      scratchProjectId: null,
      counts: SessionListChipCounts(all: rows.length, running: 0, unread: 0),
    );
    final first = pinnedRow(title: "First", pinOrder: 30);
    final second = pinnedRow(title: "Second", pinOrder: 20);
    final third = pinnedRow(title: "Third", pinOrder: 10);
    final unpinned = row(title: "Unpinned", updatedAt: today, archivedAt: null, isRunning: false);

    /// The tops of the rows' rooms in the list, which stay empty while lifted.
    List<double> roomTops(WidgetTester tester) => [
      for (final title in ["First", "Second", "Third"])
        tester.getTopLeft(find.ancestor(of: find.text(title).first, matching: find.byType(PinnedRowDrag))).dy,
    ];

    Future<void> settle(WidgetTester tester) async {
      for (var elapsed = 0; elapsed < 400; elapsed += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<(SessionActionsCubit, StreamController<AllSessionsState>, Completer<bool>)> pumpPinned(
      WidgetTester tester, {
      required List<AllSessionsRow> rows,
      PregoInteractionMode interaction = PregoInteractionMode.pointer,
      void Function({required AllSessionsRow row})? onSessionTap,
    }) async {
      final actions = _MockSessionActionsCubit();
      final answer = Completer<bool>();
      when(
        () => actions.movePin(
          sessionId: any(named: "sessionId"),
          afterSessionId: any(named: "afterSessionId"),
        ),
      ).thenAnswer((_) => answer.future);
      final updates = StreamController<AllSessionsState>();
      addTearDown(updates.close);
      await pumpList(
        tester,
        mode: AllSessionsMode.active,
        interaction: interaction,
        actions: actions,
        updates: updates.stream,
        initial: listing(rows),
        onSessionTap: onSessionTap,
      );
      await settle(tester);
      return (actions, updates, answer);
    }

    testWidgets("with a mouse, the row lifts, the others slide out of its way, and it stays where it is dropped", (
      tester,
    ) async {
      final (actions, updates, answer) = await pumpPinned(tester, rows: [first, second, third, unpinned]);
      final rest = roomTops(tester);
      final rowHeight = rest[1] - rest[0];

      final drag = await tester.startGesture(tester.getCenter(find.text("Third")), kind: PointerDeviceKind.mouse);
      await drag.moveBy(const Offset(0, -6));
      await tester.pump();
      // A lifted copy floats over the list while the row's room stays.
      expect(find.text("Third"), findsNWidgets(2));
      await drag.moveBy(Offset(0, -2 * rowHeight));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Mid-slide, First and Second move down, neither jumping.
      final sliding = roomTops(tester);
      expect(sliding[0], inExclusiveRange(rest[0], rest[1]));
      await settle(tester);
      expect(roomTops(tester), [rest[1], rest[2], rest[0]]);

      await drag.up();
      await tester.pump();
      verify(() => actions.movePin(sessionId: "Third", afterSessionId: null)).called(1);
      await settle(tester);
      expect(find.text("Third"), findsOneWidget);
      expect(roomTops(tester), [rest[1], rest[2], rest[0]]);

      // The window's order catches up, then the bridge agrees: nothing moves.
      updates.add(listing([third.copyWith(session: third.session.copyWith(pinOrder: 31)), first, second, unpinned]));
      await tester.pump();
      answer.complete(true);
      await settle(tester);
      expect(roomTops(tester), [rest[1], rest[2], rest[0]]);
    });

    testWidgets("a refused move slides the rows back and says so", (tester) async {
      final (_, _, answer) = await pumpPinned(tester, rows: [first, second, third, unpinned]);
      final rest = roomTops(tester);
      final rowHeight = rest[1] - rest[0];

      final drag = await tester.startGesture(tester.getCenter(find.text("First")), kind: PointerDeviceKind.mouse);
      await drag.moveBy(const Offset(0, 6));
      await drag.moveBy(Offset(0, rowHeight));
      await tester.pump();
      await drag.up();
      await settle(tester);
      expect(roomTops(tester), [rest[1], rest[0], rest[2]]);

      answer.complete(false);
      // The refusal reaches the list a frame after the bridge answers.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(roomTops(tester)[0], inExclusiveRange(rest[0], rest[1]));
      await settle(tester);
      expect(roomTops(tester), rest);
      expect(find.text("Couldn't save the pinned order"), findsOneWidget);
    });

    testWidgets("a cancelled drag puts the row back and moves nothing", (tester) async {
      final (actions, _, _) = await pumpPinned(tester, rows: [first, second, third, unpinned]);
      final rest = roomTops(tester);

      final drag = await tester.startGesture(tester.getCenter(find.text("Third")), kind: PointerDeviceKind.mouse);
      await drag.moveBy(const Offset(0, -6));
      await drag.moveBy(Offset(0, -2 * (rest[1] - rest[0])));
      await tester.pump();
      await settle(tester);
      expect(roomTops(tester), isNot(rest));
      await drag.cancel();
      await settle(tester);
      expect(roomTops(tester), rest);
      expect(find.text("Third"), findsOneWidget);
      verifyNever(
        () => actions.movePin(
          sessionId: any(named: "sessionId"),
          afterSessionId: any(named: "afterSessionId"),
        ),
      );
    });

    testWidgets("a click still opens the row instead of lifting it", (tester) async {
      final (actions, _, _) = await pumpPinned(tester, rows: [first, second, third, unpinned]);

      await tester.tap(find.text("Second"), kind: PointerDeviceKind.mouse);
      await settle(tester);
      expect(find.text("Second"), findsOneWidget);
      verifyNever(
        () => actions.movePin(
          sessionId: any(named: "sessionId"),
          afterSessionId: any(named: "afterSessionId"),
        ),
      );
    });

    group("on a phone", () {
      Finder handleOf(String title) => find.descendant(
        of: find.ancestor(of: find.text(title).first, matching: find.byType(PinnedRowDrag)),
        matching: find.byIcon(TablerRegular.menu_2),
      );

      double handleOpacity(WidgetTester tester, String title) => tester
          .widget<AnimatedOpacity>(find.ancestor(of: handleOf(title), matching: find.byType(AnimatedOpacity)).first)
          .opacity;

      testWidgets("Edit on Pinned fades the handles in, and Done fades them out", (tester) async {
        await pumpPinned(tester, rows: [first, second, third, unpinned], interaction: PregoInteractionMode.touch);
        final rest = roomTops(tester);
        expect(handleOpacity(tester, "First"), 0);

        await tester.tap(find.text("Edit"));
        await settle(tester);
        expect(find.text("Done"), findsOneWidget);
        for (final title in ["First", "Second", "Third"]) {
          expect(handleOpacity(tester, title), 1);
        }
        // The handles cover the rows' ends, moving nothing.
        expect(roomTops(tester), rest);

        await tester.tap(find.text("Done"));
        await settle(tester);
        expect(find.text("Edit"), findsOneWidget);
        expect(handleOpacity(tester, "First"), 0);
      });

      testWidgets("there is no Edit with one pinned row, nor under a mouse", (tester) async {
        await pumpPinned(tester, rows: [first, unpinned], interaction: PregoInteractionMode.touch);
        expect(find.text("Pinned"), findsOneWidget);
        expect(find.text("Edit"), findsNothing);

        await pumpPinned(tester, rows: [first, second, third, unpinned]);
        expect(find.text("Edit"), findsNothing);
      });

      testWidgets("a touch on a handle lifts the row at once with a light tap, and the drag moves it", (tester) async {
        final haptics = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == "HapticFeedback.vibrate") haptics.add(call.arguments as String);
          return null;
        });
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        final (actions, _, _) = await pumpPinned(
          tester,
          rows: [first, second, third, unpinned],
          interaction: PregoInteractionMode.touch,
        );
        final rest = roomTops(tester);
        await tester.tap(find.text("Edit"));
        await settle(tester);

        final drag = await tester.startGesture(tester.getCenter(handleOf("Third")));
        await tester.pump();
        // Lifted with no hold and no movement.
        expect(find.text("Third"), findsNWidgets(2));
        expect(haptics, ["HapticFeedbackType.lightImpact"]);

        await drag.moveBy(Offset(0, -2 * (rest[1] - rest[0])));
        await tester.pump();
        await settle(tester);
        // The finger moved the row, not the list.
        expect(roomTops(tester), [rest[1], rest[2], rest[0]]);
        await drag.up();
        await tester.pump();
        verify(() => actions.movePin(sessionId: "Third", afterSessionId: null)).called(1);
      });

      testWidgets("while editing, a tap on a pinned row does not open it, while an unpinned row still opens", (
        tester,
      ) async {
        final tapped = <String>[];
        await pumpPinned(
          tester,
          rows: [first, second, third, unpinned],
          interaction: PregoInteractionMode.touch,
          onSessionTap: ({required row}) => tapped.add(row.session.id),
        );
        await tester.tap(find.text("Edit"));
        await settle(tester);

        await tester.tap(find.text("Second"));
        await settle(tester);
        expect(tapped, isEmpty);
        expect(find.text("Second"), findsOneWidget);

        await tester.tap(find.text("Unpinned"));
        expect(tapped, ["Unpinned"]);
      });

      testWidgets("while editing, Pinned and Done stay at the top as the pinned rows scroll on, moving nothing", (
        tester,
      ) async {
        final many = [for (var at = 0; at < 20; at++) pinnedRow(title: "Pin $at", pinOrder: 100 - at)];
        await pumpPinned(tester, rows: [...many, unpinned], interaction: PregoInteractionMode.touch);
        final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
        final listTop = tester.getTopLeft(find.byType(Scrollable).first).dy;
        // The held heading paints over the list from its own layer, wherever
        // the list's top has scrolled.
        Finder held(String text) => find.text(text, skipOffstage: false).hitTestable();
        double rowTop() => tester.getTopLeft(find.text("Pin 8")).dy;
        await tester.tap(find.text("Edit"));
        await settle(tester);

        position.jumpTo(400);
        await tester.pump();
        // The heading the list scrolled away is held at its top, over the rows.
        expect(tester.getTopLeft(held("Pinned")).dy, greaterThanOrEqualTo(listTop));
        expect(tester.getTopLeft(held("Pinned")).dy, lessThan(listTop + 40));
        final scrolled = rowTop();

        await tester.tap(held("Done"));
        await settle(tester);
        expect(handleOpacity(tester, "Pin 8"), 0);
        // It fades out where it stood, and nothing in the list moved.
        expect(held("Pinned"), findsNothing);
        expect(position.pixels, 400);
        expect(rowTop(), scrolled);

        // Back at the top, the heading is the list's own again.
        position.jumpTo(0);
        await tester.pump();
        await tester.tap(find.text("Edit"));
        await settle(tester);
        expect(held("Done"), findsOneWidget);
        position.jumpTo(400);
        await tester.pump();
        expect(rowTop(), scrolled);
        expect(held("Done"), findsOneWidget);
      });

      testWidgets("the held heading scrolls the list under a finger, and a tap on it reaches no row beneath", (
        tester,
      ) async {
        final haptics = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == "HapticFeedback.vibrate") haptics.add(call.arguments as String);
          return null;
        });
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        final many = [for (var at = 0; at < 20; at++) pinnedRow(title: "Pin $at", pinOrder: 100 - at)];
        await pumpPinned(tester, rows: [...many, unpinned], interaction: PregoInteractionMode.touch);
        final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
        Finder held(String text) => find.text(text, skipOffstage: false).hitTestable();
        await tester.tap(find.text("Edit"));
        await settle(tester);
        position.jumpTo(400);
        await tester.pump();
        final band = tester.getRect(find.ancestor(of: held("Pinned"), matching: find.byType(ColoredBox)).first);

        // Over a row's handle, left of Done: it neither lifts that row nor
        // ends editing.
        await tester.tapAt(Offset(tester.getCenter(held("Done")).dx - 56, band.center.dy));
        await settle(tester);
        expect(haptics, isEmpty);
        expect(held("Done"), findsOneWidget);
        expect(position.pixels, 400);

        await tester.dragFrom(Offset(band.width / 3, band.center.dy), const Offset(0, 150));
        await tester.pump();
        expect(position.pixels, lessThan(300));
        expect(haptics, isEmpty);
      });
    });

    group("held at the list's edge", () {
      final many = [for (var at = 0; at < 20; at++) pinnedRow(title: "Pin $at", pinOrder: 100 - at)];

      ScrollPosition position(WidgetTester tester) =>
          tester.state<ScrollableState>(find.byType(Scrollable).first).position;

      /// The top of the lifted copy: the one of [title]'s two rows that is not
      /// its room, which stays empty while the row is lifted.
      double copyTop(WidgetTester tester, {required String title}) {
        bool inEmptyRoom(Element element) {
          var empty = false;
          element.visitAncestorElements((ancestor) {
            empty = ancestor.widget is Opacity && (ancestor.widget as Opacity).opacity == 0;
            return !empty;
          });
          return empty;
        }

        final copy = find.text(title).evaluate().singleWhere((element) => !inEmptyRoom(element));
        return tester.getTopLeft(find.byElementPredicate((element) => element == copy)).dy;
      }

      testWidgets("the list scrolls under the held row and stops where the pinned rows end", (tester) async {
        final (actions, _, _) = await pumpPinned(tester, rows: [...many, unpinned]);
        final viewportBottom = tester.getBottomLeft(find.byType(Scrollable).first).dy;

        final start = tester.getCenter(find.text("Pin 1"));
        final drag = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
        await drag.moveBy(const Offset(0, 6));
        await tester.pump();
        // Fully lifted first, so the copy's scale holds still.
        await tester.pump(const Duration(milliseconds: 200));
        await drag.moveTo(Offset(start.dx, viewportBottom - 4));
        await tester.pump();
        final held = copyTop(tester, title: "Pin 1");
        expect(position(tester).pixels, 0);

        // It scrolls smoothly, a little each frame, with the copy still under
        // the pointer.
        final scrolled = <double>[];
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          scrolled.add(position(tester).pixels);
        }
        for (final (at, pixels) in scrolled.indexed.skip(1)) {
          expect(pixels - scrolled[at - 1], inExclusiveRange(0, 40));
        }
        expect(copyTop(tester, title: "Pin 1"), moreOrLessEquals(held));

        // It stops once the last pinned row shows, clear of the edge.
        for (var frame = 0; frame < 300; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        final stopped = position(tester).pixels;
        await tester.pump(const Duration(milliseconds: 100));
        expect(position(tester).pixels, stopped);
        expect(stopped, lessThan(position(tester).maxScrollExtent));
        expect(tester.getBottomLeft(find.text("Pin 19")).dy, lessThan(viewportBottom));

        await drag.up();
        await tester.pump();
        verify(() => actions.movePin(sessionId: "Pin 1", afterSessionId: "Pin 19")).called(1);
        await settle(tester);
      });

      testWidgets("held at the top, it scrolls back through rows built on the way, to the pinned rows' start", (
        tester,
      ) async {
        final (actions, _, _) = await pumpPinned(tester, rows: [...many, unpinned]);
        // The rows above are scrolled away, past being built.
        position(tester).jumpTo(position(tester).maxScrollExtent);
        await tester.pump();
        expect(find.text("Pin 2"), findsNothing);
        final viewportTop = tester.getTopLeft(find.byType(Scrollable).first).dy;

        final start = tester.getCenter(find.text("Pin 14"));
        final drag = await tester.startGesture(start, kind: PointerDeviceKind.mouse);
        await drag.moveBy(const Offset(0, -6));
        await tester.pump();
        await drag.moveTo(Offset(start.dx, viewportTop + 4));
        // It scrolls back steadily: no row it builds or passes on the way
        // makes the list jump.
        var pixels = position(tester).pixels;
        for (var frame = 0; frame < 300; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(pixels - position(tester).pixels, inInclusiveRange(0, 17));
          pixels = position(tester).pixels;
        }
        expect(tester.getTopLeft(find.text("Pin 0")).dy, greaterThan(viewportTop));

        await drag.up();
        await tester.pump();
        verify(() => actions.movePin(sessionId: "Pin 14", afterSessionId: null)).called(1);
        await settle(tester);
      });

      testWidgets("a scroll mid-drag keeps the copy under the pointer and moves its room along", (tester) async {
        final (actions, _, _) = await pumpPinned(tester, rows: [...many, unpinned]);
        final rest = [
          for (final title in ["Pin 0", "Pin 1"]) tester.getTopLeft(find.text(title)).dy,
        ];
        final rowHeight = rest[1] - rest[0];

        final drag = await tester.startGesture(tester.getCenter(find.text("Pin 2")), kind: PointerDeviceKind.mouse);
        await drag.moveBy(const Offset(0, 6));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final held = copyTop(tester, title: "Pin 2");
        position(tester).jumpTo(3 * rowHeight);
        await tester.pump();
        await settle(tester);
        expect(copyTop(tester, title: "Pin 2"), moreOrLessEquals(held));

        await drag.up();
        await tester.pump();
        verify(() => actions.movePin(sessionId: "Pin 2", afterSessionId: "Pin 5")).called(1);
        await settle(tester);
      });
    });
  });
}

Widget _offlinePage({required BuildContext context, required ProjectListBridgeDisconnected state}) =>
    const SliverToBoxAdapter(child: Text("Computer offline"));

/// A surface that knows the computer is about to connect.
Widget? _aboutToConnect({required BuildContext context, required ProjectListBridgeDisconnected state}) => null;

void _openNothing({required String projectId, required String projectName, required Session session}) {}

SessionSearchCubit _searchNothing({
  required SessionWindowService window,
  required ProjectInventoryService projectInventory,
  required String? excludedSessionId,
}) => throw UnimplementedError("These tests do not send sessions");

void _openNoTaskRuns({required BuildContext context, required String taskId}) {}
