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
import "package:sesori_dart_core/src/testing/test_helpers.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../helpers/computer_platform_fixture.dart";

class _MockSelectedComputerService() extends Mock implements SelectedComputerService;

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit {
  @override
  VoiceSurface todoVoiceSurface({required String todoId}) =>
      VoiceSurface(item: todoId, take: ({required field, required words}) => false, round: () => null);
}

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit;

const _todo = SesoriInboxTodo(
  id: "dns",
  title: "Add the blog CNAME record",
  details: "Open Cloudflare",
  summary: null,
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  updatedAt: null,
  question: null,
  state: SesoriInboxTodoState.open(),
  kind: SesoriInboxTodoOrdinary(),
  lastReadAt: null,
  readAt: 1,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: null,
  result: null,
);

/// Sesori's home stays the same page when the app moves to another computer,
/// so what is open over it, which belongs to the old one, has to be closed.
void main() {
  late GlobalKey<NavigatorState> shellNavigatorKey;
  late GoRouterRouteDispatcher routes;
  late _MockSelectedComputerService selectedComputer;

  Future<BuildContext> pumpHome(WidgetTester tester) async {
    final rootNavigatorKey = GlobalKey<NavigatorState>();
    shellNavigatorKey = GlobalKey<NavigatorState>();
    final inbox = _MockInboxCubit();
    when(() => inbox.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: const InboxState.loading());
    selectedComputer = _MockSelectedComputerService();
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: const AppRoute.sesori().buildPath(),
      routes: [
        ShellRoute(
          navigatorKey: shellNavigatorKey,
          builder: (_, _, child) => child,
          routes: [
            GoRoute(
              path: AppRouteDef.sesori.path,
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<InboxCubit>.value(value: inbox),
                  computerRunning(platform: BridgePlatform.macos),
                ],
                child: const Scaffold(body: Text("home")),
              ),
            ),
            GoRoute(
              path: "/deeper",
              builder: (_, _) => const Scaffold(body: Text("deeper")),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    routes = GoRouterRouteDispatcher(
      router: router,
      routerReady: Future<void>.value(),
      home: const AppRoute.sesori(),
      signIn: const AppRoute.login(),
      popupNavigatorKeys: [shellNavigatorKey, rootNavigatorKey],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    return tester.element(find.text("home"));
  }

  Future<void> leaveOnItsOwn() async {
    when(() => selectedComputer.goneTargetId).thenReturn("gone");
    when(selectedComputer.leaveGone).thenAnswer((_) async {});
    final bridges = MockRegisteredBridgesService();
    final load = BehaviorSubject<RegisteredBridgesLoad>.seeded(const RegisteredBridgesLoaded(targetBridgeId: "gone"));
    addTearDown(load.close);
    when(() => bridges.load).thenAnswer((_) => load.stream);
    final dispatcher = GoneComputerDispatcher(
      registeredBridgesService: bridges,
      selectedComputerService: selectedComputer,
      routeDispatcher: routes,
    )..start();
    addTearDown(dispatcher.dispose);
  }

  Future<void> switchByHand() async {
    when(
      () => selectedComputer.select(bridgeId: "other", source: ComputerSwitchSource.menu),
    ).thenAnswer((_) async {});
    await ComputerSwitchDispatcher(
      selectedComputerService: selectedComputer,
      routeDispatcher: routes,
    ).switchTo(bridgeId: "other", source: ComputerSwitchSource.menu);
  }

  for (final (way, leave) in [
    ("the move away from a removed computer", leaveOnItsOwn),
    ("a switch to another computer", switchByHand),
  ]) {
    testWidgets("$way closes an open To-do", (tester) async {
      final home = await pumpHome(tester);
      unawaited(
        showSesoriTodo(
          context: home,
          todo: _todo,
          openExternalLink: ({required url, required mode}) async => true,
          createFilePreviewCubit: ({required reference, required computer}) => throw UnimplementedError(),
          knownClosed: false,
          createMcpSignInCubit: ({required inventory, required serverKey}) => throw UnimplementedError(),
          createMcpServerSetupCubit: ({required computer, required todoId}) => throw UnimplementedError(),
          openIssueReportEditor: ({required context, required origin}) async {},
          openSender: ({required agent}) {},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SesoriTodoDetail), findsOneWidget);

      await leave();
      await tester.pumpAndSettle();

      expect(find.byType(SesoriTodoDetail), findsNothing);
      expect(find.text("home"), findsOneWidget);
    });

    testWidgets("$way closes an open question page", (tester) async {
      final home = await pumpHome(tester);
      final page = _MockPendingPageCubit();
      when(() => page.canReject).thenReturn(false);
      when(() => page.takesRejectNote).thenReturn(false);
      whenListen(page, const Stream<PendingPageState>.empty(), initialState: PageLoadFailed(cause: ApiError.generic()));
      unawaited(
        showInboxQuestionPage(
          context: home,
          createCubit: () => page,
          createFilePreviewCubit: ({required reference, required computer}) => throw UnimplementedError(),
          pageId: "p1",
          title: "Release plan",
          source: null,
          openExternalLink: ({required url, required mode}) async => true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(QuestionPageScreen), findsOneWidget);

      await leave();
      await tester.pumpAndSettle();

      expect(find.byType(QuestionPageScreen), findsNothing);
      expect(find.text("home"), findsOneWidget);
    });

    testWidgets("$way closes a page left under a routed one", (tester) async {
      final home = await pumpHome(tester);
      // ignore: no_slop_linter/avoid_navigator_of, no_slop_linter/avoid_raw_go_router, the pages under test have no address
      Navigator.of(home).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text("under"))));
      await tester.pumpAndSettle();
      // ignore: no_slop_linter/avoid_raw_go_router, a page only this test has
      unawaited(GoRouter.of(home).push<void>("/deeper"));
      await tester.pumpAndSettle();
      expect(find.text("deeper"), findsOneWidget);

      await leave();
      await tester.pumpAndSettle();

      expect(find.text("deeper", skipOffstage: false), findsNothing);
      expect(find.text("under", skipOffstage: false), findsNothing);
      expect(find.text("home"), findsOneWidget);
    });

    testWidgets("$way closes a page that asks before it closes, with what it opened", (tester) async {
      final home = await pumpHome(tester);
      final asked = <bool>[];
      // ignore: no_slop_linter/avoid_navigator_of, no_slop_linter/avoid_raw_go_router, the pages under test have no address
      Navigator.of(home).push(
        MaterialPageRoute<void>(
          builder: (_) => PopScope<void>(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) => asked.add(didPop),
            child: const Scaffold(body: Text("editor")),
          ),
        ),
      );
      await tester.pumpAndSettle();
      showDialog<void>(
        context: tester.element(find.text("editor")),
        builder: (_) => const Dialog(child: Text("over the editor")),
      );
      await tester.pumpAndSettle();

      await leave();
      await tester.pumpAndSettle();

      expect(find.text("editor"), findsNothing);
      expect(find.text("over the editor"), findsNothing);
      expect(find.text("home"), findsOneWidget);
      expect(asked, isNot(contains(false)));
    });
  }
}
