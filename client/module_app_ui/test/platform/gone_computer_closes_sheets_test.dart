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

/// Sesori's home stays the same page when the app leaves a removed computer,
/// so a sheet open over it has to be closed.
void main() {
  late GoRouterRouteDispatcher routes;
  late _MockSelectedComputerService selectedComputer;

  Future<BuildContext> pumpHome(WidgetTester tester) async {
    final rootNavigatorKey = GlobalKey<NavigatorState>();
    final shellNavigatorKey = GlobalKey<NavigatorState>();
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

  void leaveGone() {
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

  testWidgets("the move away from a removed computer closes an open To-do", (tester) async {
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

    leaveGone();
    await tester.pumpAndSettle();

    expect(find.byType(SesoriTodoDetail), findsNothing);
    expect(find.text("home"), findsOneWidget);
  });
}
