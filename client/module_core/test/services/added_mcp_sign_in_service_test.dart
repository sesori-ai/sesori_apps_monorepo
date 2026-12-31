import "dart:async";
import "dart:io";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../cubits/agents/sesori_agents_fixtures.dart" show connectedStatus;

class _MockProfiles() extends Mock implements SesoriProfileService;

class _MockApi() extends Mock implements AddedMcpServersApi;

class _MockBrowser() extends Mock implements PluginAuthenticationBrowserService;

const _target = AddedMcpSignInTarget.addedServer(serverId: "posts");
final _returned = Uri.parse("http://127.0.0.1:20001/callback?code=c&state=s");

void main() {
  late _MockApi api;
  late _MockBrowser browser;
  late MockConnectionService connection;
  late BehaviorSubject<ConnectionStatus> status;
  late OnlyComputer computer;
  late AddedMcpSignInService signIns;
  late List<AddedMcpSignInPhase> phases;

  /// How the browser ends each opened page, in order.
  late List<Future<PluginAuthenticationBrowserFlowResult>> pages;

  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(const StartAddedMcpSignInRequest(attemptId: "", target: _target));
    registerFallbackValue(const FinishAddedMcpSignInRequest(attemptId: "", callbackUrl: ""));
    registerFallbackValue(const CancelAddedMcpSignInRequest(attemptId: ""));
    registerFallbackValue(
      PluginAuthenticationBrowserOwner(
        bridgeId: "",
        connectionEpoch: 0,
        purpose: PluginAuthenticationBrowserPurpose.mcp,
      ),
    );
    registerFallbackValue(PluginAuthenticationBrowserChallenge(authorizationUri: Uri(), expectedCallbackUri: Uri()));
  });

  void starts({required String page}) =>
      when(
        () => api.startSignIn(
          computer: any(named: "computer"),
          request: any(named: "request"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(
          StartAddedMcpSignInResult.started(
            serverHost: "a.example",
            authorizationUrl: page,
            expectedCallbackUrl: "http://127.0.0.1:20001/callback",
          ),
        ),
      );

  setUp(() {
    api = _MockApi();
    browser = _MockBrowser();
    connection = MockConnectionService();
    status = BehaviorSubject.seeded(connectedStatus());
    addTearDown(status.close);
    computer = OnlyComputer(bridgeId: connectedStatus().targetBridgeId);
    phases = [];
    pages = [Future.value(PluginAuthenticationBrowserCaptured(callbackUri: _returned))];
    when(() => connection.status).thenAnswer((_) => status.stream);
    when(
      () => browser.authenticate(
        owner: any(named: "owner"),
        challenge: any(named: "challenge"),
        isLocalBridge: false,
        reuseActiveListener: false,
        onPhase: any(named: "onPhase"),
        onDetachedFailure: any(named: "onDetachedFailure"),
      ),
    ).thenAnswer((call) {
      (call.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase phase))(
        PluginAuthenticationBrowserPhase.waiting,
      );
      return pages.removeAt(0);
    });
    when(() => browser.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
    starts(page: "https://a.example/authorize");
    when(
      () => api.finishSignIn(
        computer: any(named: "computer"),
        request: any(named: "request"),
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        const FinishAddedMcpSignInResult.signedIn(
          server: AddedMcpServerSummary(
            id: "posts",
            name: "Posts",
            signIn: AddedMcpServerSignIn.browser,
            status: AddedMcpServerStatus.ready,
            users: AddedMcpServerUsers.all,
            toolCount: 2,
          ),
        ),
      ),
    );
    when(
      () => api.cancelSignIn(
        computer: any(named: "computer"),
        request: any(named: "request"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    signIns = AddedMcpSignInService(
      repository: AddedMcpServersRepository(api: api),
      browser: browser,
      connection: connection,
    );
  });

  Future<AddedMcpSignInOutcome> signIn() => signIns.signIn(
    computer: computer,
    attemptId: "try",
    target: _target,
    onPhase: ({required phase}) => phases.add(phase),
  );

  List<Object?> finished() => verify(
    () => api.finishSignIn(
      computer: computer,
      request: captureAny(named: "request"),
    ),
  ).captured;

  void neverFinished() => verifyNever(
    () => api.finishSignIn(
      computer: any(named: "computer"),
      request: any(named: "request"),
    ),
  );

  void toldToStop() => verify(
    () => api.cancelSignIn(
      computer: computer,
      request: const CancelAddedMcpSignInRequest(attemptId: "try"),
    ),
  ).called(1);

  test("opens the page and hands its return to the computer once", () async {
    expect(await signIn(), isA<AddedMcpSignInDone>());
    expect(phases, [const AddedMcpSignInInBrowser(), const AddedMcpSignInFinishing()]);
    expect(finished(), [FinishAddedMcpSignInRequest(attemptId: "try", callbackUrl: "$_returned")]);
  });

  test("keeps the return until the computer is connected again", () async {
    status.add(const ConnectionStatus.disconnected());
    final signing = signIn();
    await pumpEventQueue();
    neverFinished();
    status.add(connectedStatus());
    expect(await signing, isA<AddedMcpSignInDone>());
    expect(finished(), hasLength(1));
  });

  test("asks for another page when a program has the return port, but not forever", () async {
    PluginAuthenticationBrowserFlowFailed taken() => const PluginAuthenticationBrowserFlowFailed(
      innerError: SocketException("in use"),
      stackTrace: StackTrace.empty,
      retryableWithActiveListener: false,
    );
    pages.insert(0, Future.value(taken()));
    expect(await signIn(), isA<AddedMcpSignInDone>());

    pages = [for (var i = 0; i < 3; i++) Future.value(taken())];
    expect(await signIn(), isA<AddedMcpSignInRefused>());
    expect(pages, isEmpty);
    toldToStop();
  });

  test("closing the page, or stopping, tells the computer and returns nothing", () async {
    pages = [Future.value(const PluginAuthenticationBrowserFlowCancelled())];
    expect(await signIn(), isA<AddedMcpSignInCancelled>());
    toldToStop();

    final page = Completer<PluginAuthenticationBrowserFlowResult>();
    pages = [page.future];
    final signing = signIn();
    await pumpEventQueue();
    await signIns.cancel(attemptId: "try");
    expect(await signing, isA<AddedMcpSignInCancelled>());
    page.complete(PluginAuthenticationBrowserCaptured(callbackUri: _returned));
    await pumpEventQueue();
    toldToStop();
    neverFinished();
  });

  test("a page on another host opens only once the user saw where it is, in its real form", () async {
    starts(page: "https://xn--4ca.example/authorize");
    final signing = signIn();
    await pumpEventQueue();
    expect(pages, hasLength(1));
    expect(
      phases.single,
      isA<AddedMcpSignInElsewhere>()
          .having((phase) => phase.signInHost, "signInHost", "xn--4ca.example")
          .having((phase) => phase.serverHost, "serverHost", "a.example"),
    );
    await signIns.openPage(attemptId: "try");
    expect(await signing, isA<AddedMcpSignInDone>());
    expect(phases.skip(1), [const AddedMcpSignInInBrowser(), const AddedMcpSignInFinishing()]);
  });

  test("stopped before a page on another host opened, never opens it", () async {
    starts(page: "https://auth.example/authorize");
    final signing = signIn();
    await pumpEventQueue();
    await signIns.cancel(attemptId: "try");
    expect(await signing, isA<AddedMcpSignInCancelled>());
    expect(pages, hasLength(1));
    toldToStop();
  });

  group("a setup request whose app moves to another computer", () {
    late TwoComputers computers;
    late McpServerSetupCubit setup;
    late Completer<PluginAuthenticationBrowserFlowResult> page;

    setUp(() async {
      computers = TwoComputers();
      addTearDown(computers.dispose);
      computers.answers["POST /added-mcp-servers/sign-in/start"] = () => (
        status: 200,
        body: const StartAddedMcpSignInResult.started(
          serverHost: "a.example",
          authorizationUrl: "https://a.example/authorize",
          expectedCallbackUrl: "http://127.0.0.1:20001/callback",
        ).toJson(),
      );
      computers.answers["POST /added-mcp-servers/sign-in/finish"] = () => (
        status: 200,
        body: const FinishAddedMcpSignInResult.notSignedIn(problem: AddedMcpServerProblem.setupClosed).toJson(),
      );
      page = Completer();
      pages = [page.future];
      final servers = AddedMcpServersRepository(api: AddedMcpServersApi(client: computers.client));
      setup = McpServerSetupCubit(
        inbox: InboxRepository(
          api: InboxApi(client: computers.client),
          connectionService: computers.connection,
        ),
        servers: servers,
        signIns: AddedMcpSignInService(repository: servers, browser: browser, connection: computers.connection),
        profiles: _MockProfiles(),
        computer: const OnlyComputer(bridgeId: "a"),
        todoId: "setup",
      );
      addTearDown(setup.close);
      unawaited(setup.signIn(note: null));
      await pumpEventQueue();
      computers.switchToB();
    });

    test("finishes on the request's own computer, once that is back", () async {
      page.complete(PluginAuthenticationBrowserCaptured(callbackUri: _returned));
      await pumpEventQueue();
      expect(computers.changes, {
        "a": ["POST /added-mcp-servers/sign-in/start"],
        "b": isEmpty,
      });

      computers.switchToA();
      await pumpEventQueue();
      expect(computers.changes, {
        "a": ["POST /added-mcp-servers/sign-in/start", "POST /added-mcp-servers/sign-in/finish"],
        "b": isEmpty,
      });
      expect(setup.state, isA<McpServerSetupClosed>());
    });

    test("stopped there, tells the other computer nothing and never finishes", () async {
      setup.cancel();
      page.complete(PluginAuthenticationBrowserCaptured(callbackUri: _returned));
      await pumpEventQueue();
      computers.switchToA();
      await pumpEventQueue();
      expect(computers.changes, {
        "a": ["POST /added-mcp-servers/sign-in/start"],
        "b": isEmpty,
      });
      expect(setup.state, isA<McpServerSetupEditing>());
    });
  });

  for (final page in [
    "http://a.example/authorize",
    "file:///etc/hosts",
    "https://me@a.example/",
    "sesori://a",
    "https://ä.example/",
  ]) {
    test("never opens $page", () async {
      starts(page: page);
      expect(await signIn(), isA<AddedMcpSignInRefused>());
      expect(phases, isEmpty);
    });
  }
}
