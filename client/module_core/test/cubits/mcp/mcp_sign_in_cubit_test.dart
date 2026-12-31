import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockAuthentication() extends Mock implements McpAuthenticationService;

class _MockSessions() extends Mock implements SessionRepository;

const _scope = McpSessionScope(sessionId: "session-1");
const _inventory = McpInventoryRequest(pluginId: "claude", scope: _scope);
const _target = McpServerTarget(scope: _scope, serverKey: "acme-issues");

McpAuthenticationAttempt _attempt({
  String id = "attempt-1",
  McpServerTarget target = _target,
  McpAuthenticationCancellation cancellation = McpAuthenticationCancellation.cancelable,
}) => McpAuthenticationAttempt(attemptId: id, pluginId: "claude", target: target, cancellation: cancellation);

McpAuthenticationClientState _client({
  required McpAuthenticationObservation observation,
  McpAuthenticationRequestState request = const McpAuthenticationRequestIdle(),
  McpAuthenticationBrowserState browser = const McpAuthenticationBrowserIdle(),
}) => McpAuthenticationClientState(observation: observation, request: request, browser: browser);

McpAuthenticationClientState _observed(McpAuthenticationState state, {McpAuthenticationBrowserState? browser}) =>
    _client(
      observation: McpAuthenticationObserved(state: state, refreshFailure: null),
      browser: browser ?? const McpAuthenticationBrowserIdle(),
    );

McpAuthenticationState _challenge({McpAuthenticationAttempt? attempt}) => McpAuthenticationCallbackChallenge(
  attempt: attempt ?? _attempt(),
  authorizationUrl: "https://auth.example.test/authorize",
  expectedCallbackUrl: "http://localhost/callback",
);

ConnectionStatus _connectedTo({required String bridgeId}) => ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: bridgeId),
  health: const HealthResponse(
    healthy: true,
    version: "2.0.0",
    filesystemAccessDegraded: false,
    bridgeKind: BridgeKind.cli,
  ),
);

Future<void> _pump() => Future<void>.delayed(Duration.zero);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockAuthentication authentication;
  late _MockSessions sessions;
  late MockConnectionService connection;
  late BehaviorSubject<McpAuthenticationClientState> states;
  late SessionProcessStartResult sessionResult;
  late McpAuthenticationClientState Function() afterStart;
  late List<McpSignInCubit> cubits;

  setUpAll(() {
    registerFallbackValue(const McpAuthenticationStartRequest(pluginId: "claude", target: _target));
  });

  setUp(() {
    authentication = _MockAuthentication();
    sessions = _MockSessions();
    connection = MockConnectionService();
    when(() => connection.currentStatus).thenReturn(_connectedTo(bridgeId: "bridge-a"));
    states = BehaviorSubject.seeded(_observed(const McpAuthenticationIdle()));
    sessionResult = const SessionProcessStartReady();
    afterStart = () => _observed(McpAuthenticationStarting(attempt: _attempt()));
    cubits = [];
    when(() => authentication.states).thenAnswer((_) => states.stream);
    when(() => authentication.currentState).thenAnswer((_) => states.value);
    when(() => authentication.start(request: any(named: "request"))).thenAnswer((_) async {
      states.add(afterStart());
    });
    when(() => authentication.openBrowser()).thenAnswer((_) async {});
    when(() => authentication.cancel()).thenAnswer((_) async {});
    when(
      () => sessions.startSessionProcess(
        computer: any(named: "computer"),
        sessionId: any(named: "sessionId"),
      ),
    ).thenAnswer((_) async => sessionResult);
  });

  tearDown(() async {
    for (final cubit in cubits) {
      await cubit.close();
    }
    await states.close();
  });

  Future<McpSignInCubit> build() async {
    final cubit = McpSignInCubit(
      authentication: authentication,
      signIns: McpSignInService(
        connectionService: connection,
        authentication: authentication,
        sessions: sessions,
      ),
      inventory: _inventory,
      serverKey: "acme-issues",
    );
    cubits.add(cubit);
    await _pump();
    return cubit;
  }

  test("starts the session, then the sign-in of this server", () async {
    final cubit = await build();
    verify(
      () => sessions.startSessionProcess(
        computer: any(named: "computer"),
        sessionId: "session-1",
      ),
    ).called(1);
    final request =
        verify(() => authentication.start(request: captureAny(named: "request"))).captured.single
            as McpAuthenticationStartRequest;
    expect(request.target, _target);
    expect(cubit.state, isA<McpSignInPreparing>());
  });

  test("tells while its sheet is open", () async {
    final cubit = await build();
    verify(() => authentication.sheetOpened()).called(1);
    verifyNever(() => authentication.sheetClosed());
    await cubit.close();
    verify(() => authentication.sheetClosed()).called(1);
  });

  test("opens the sign-in page by itself once, at the first challenge", () async {
    final cubit = await build();
    states.add(_observed(_challenge()));
    await _pump();
    expect(cubit.state, isA<McpSignInApproving>().having((s) => s.browser, "browser", McpSignInBrowser.closed));
    states.add(_observed(_challenge(), browser: const McpAuthenticationBrowserWaiting()));
    states.add(_observed(_challenge()));
    await _pump();
    verify(() => authentication.openBrowser()).called(1);
  });

  test("follows settling to connected", () async {
    final cubit = await build();
    states.add(_observed(McpAuthenticationSettling(attempt: _attempt())));
    await _pump();
    expect(cubit.state, isA<McpSignInFinishing>());
    states.add(_observed(McpAuthenticationCompleted(attempt: _attempt())));
    await _pump();
    expect(cubit.state, isA<McpSignInConnected>());
  });

  for (final (name, handedOver) in [
    ("before the computer took the address", _challenge()),
    ("while the computer finishes", McpAuthenticationSettling(attempt: _attempt())),
  ]) {
    test("a drop $name says so, and a lost address ends in Try again", () async {
      final cubit = await build();
      states.add(_observed(handedOver, browser: const McpAuthenticationBrowserReturned(computerAway: true)));
      await _pump();
      expect(cubit.state, isA<McpSignInFinishing>().having((s) => s.computerAway, "computerAway", isTrue));
      states.add(_observed(_challenge(), browser: const McpAuthenticationBrowserReturnLost()));
      states.add(_observed(McpAuthenticationCancelled(attempt: _attempt())));
      await _pump();
      expect(
        cubit.state,
        isA<McpSignInFailed>().having((s) => s.problem, "problem", McpSignInProblem.failedOnComputer),
      );
    });
  }

  test("names a page that can no longer return apart from one that didn't open", () async {
    final cubit = await build();
    for (final (error, browser) in [
      (const PluginAuthenticationListenerLostException(innerError: "in use"), McpSignInBrowser.lost),
      (StateError("no browser"), McpSignInBrowser.failed),
    ]) {
      states.add(
        _observed(
          _challenge(),
          browser: McpAuthenticationBrowserFailed(
            failure: PluginAuthenticationBrowserFlowFailed(
              innerError: error,
              stackTrace: StackTrace.empty,
              retryableWithActiveListener: false,
            ),
          ),
        ),
      );
      await _pump();
      expect(cubit.state, isA<McpSignInApproving>().having((state) => state.browser, "browser", browser));
    }
  });

  test("a page that returned finishes on the computer, also while the connection is away", () async {
    final cubit = await build();
    states.add(_observed(_challenge(), browser: const McpAuthenticationBrowserReturned(computerAway: true)));
    await _pump();
    expect(cubit.state, isA<McpSignInFinishing>().having((state) => state.computerAway, "computerAway", isTrue));
  });

  test("a computer that forgot the sign-in it waited for ends it with Try again", () async {
    final cubit = await build();
    states.add(_observed(_challenge(), browser: const McpAuthenticationBrowserWaiting()));
    await _pump();
    states.add(_observed(const McpAuthenticationIdle()));
    await _pump();
    expect(
      cubit.state,
      isA<McpSignInFailed>().having((state) => state.problem, "problem", McpSignInProblem.failedOnComputer),
    );
  });

  test("a sign-in the computer still prepares is not ended for taking long", () {
    fakeAsync((async) {
      unawaited(build());
      async.elapse(const Duration(minutes: 2));
      expect(cubits.single.state, isA<McpSignInPreparing>());
      states.add(_observed(_challenge()));
      async.flushMicrotasks();
      expect(cubits.single.state, isA<McpSignInApproving>());
      unawaited(cubits.removeLast().close());
      async.flushMicrotasks();
    });
  });

  test("a second try gets the whole wait for its sign-in to show", () {
    afterStart = () => _observed(const McpAuthenticationIdle());
    fakeAsync((async) {
      unawaited(build());
      async.elapse(const Duration(seconds: 31));
      final sheet = cubits.single;
      expect(sheet.state, isA<McpSignInFailed>());
      unawaited(sheet.retry());
      async.elapse(const Duration(seconds: 29));
      expect(sheet.state, isA<McpSignInPreparing>());
      async.elapse(const Duration(seconds: 2));
      expect(sheet.state, isA<McpSignInFailed>());
      unawaited(cubits.removeLast().close());
      async.flushMicrotasks();
    });
  });

  test("ignores an attempt on this server that ended before", () async {
    states.add(_observed(McpAuthenticationCompleted(attempt: _attempt(id: "old"))));
    afterStart = () => _observed(McpAuthenticationCompleted(attempt: _attempt(id: "old")));
    final cubit = await build();
    expect(cubit.state, isA<McpSignInPreparing>());
  });

  test("takes over a running sign-in of this server without starting another", () async {
    states.add(_observed(_challenge(), browser: const McpAuthenticationBrowserWaiting()));
    final cubit = await build();
    verifyNever(
      () => sessions.startSessionProcess(
        computer: any(named: "computer"),
        sessionId: any(named: "sessionId"),
      ),
    );
    verifyNever(() => authentication.start(request: any(named: "request")));
    expect(cubit.state, isA<McpSignInApproving>().having((s) => s.browser, "browser", McpSignInBrowser.open));
  });

  test("a session start refused with a reason shows it and starts no sign-in", () async {
    sessionResult = const SessionProcessStartRefused(message: " The agent is paused. ");
    final cubit = await build();
    expect(cubit.state, isA<McpSignInSessionRefused>().having((s) => s.message, "message", "The agent is paused."));
    verifyNever(() => authentication.start(request: any(named: "request")));
  });

  test("the app moving to another computer meanwhile starts no sign-in there and says so", () async {
    when(
      () => sessions.startSessionProcess(
        computer: any(named: "computer"),
        sessionId: any(named: "sessionId"),
      ),
    ).thenAnswer((_) async {
      when(() => connection.currentStatus).thenReturn(_connectedTo(bridgeId: "bridge-b"));
      return const SessionProcessStartReady();
    });

    final cubit = await build();

    expect(cubit.state, const McpSignInFailed(problem: McpSignInProblem.computerLeft));
    verifyNever(() => authentication.start(request: any(named: "request")));
  });

  test("a busy answer names another sign-in running", () async {
    afterStart = () => _client(
      observation: const McpAuthenticationObserved(state: McpAuthenticationIdle(), refreshFailure: null),
      request: const McpAuthenticationRequestRejected(
        response: McpAuthenticationReceived(result: McpAuthenticationBusy()),
      ),
    );
    final cubit = await build();
    expect(
      cubit.state,
      isA<McpSignInFailed>().having((s) => s.problem, "problem", McpSignInProblem.otherSignInRunning),
    );
  });

  test("a declined sign-in stops, and trying again starts a new one", () async {
    final cubit = await build();
    states.add(
      _observed(McpAuthenticationFailed(attempt: _attempt(), reason: McpAuthenticationFailureReason.declined)),
    );
    await _pump();
    expect(cubit.state, isA<McpSignInStopped>().having((s) => s.reason, "reason", McpSignInStopReason.declined));
    afterStart = () => _observed(McpAuthenticationStarting(attempt: _attempt(id: "attempt-2")));
    await cubit.retry();
    verify(() => authentication.start(request: any(named: "request"))).called(2);
    expect(cubit.state, isA<McpSignInPreparing>());
  });

  test("Cancel before the start answered stops the sign-in it started, and only that one", () async {
    final session = Completer<SessionProcessStartResult>();
    when(
      () => sessions.startSessionProcess(
        computer: any(named: "computer"),
        sessionId: any(named: "sessionId"),
      ),
    ).thenAnswer((_) => session.future);
    final cubit = await build();
    await cubit.cancel();
    verifyNever(() => authentication.cancel());
    session.complete(const SessionProcessStartReady());
    await _pump();
    verify(() => authentication.cancel()).called(1);
  });

  test("Cancel leaves another server's sign-in running", () async {
    afterStart = () => _observed(
      _challenge(
        attempt: _attempt(
          target: const McpServerTarget(scope: _scope, serverKey: "other"),
        ),
      ),
    );
    final cubit = await build();
    await cubit.cancel();
    verifyNever(() => authentication.cancel());
  });

  test("an uncertain start that a newer read doesn't show fails with Try again", () async {
    McpAuthenticationClientState uncertain() => _client(
      // Each read observes anew, as the service does.
      // ignore: prefer_const_constructors
      observation: McpAuthenticationObserved(state: const McpAuthenticationIdle(), refreshFailure: null),
      request: McpAuthenticationRequestUncertain(cause: ApiError.generic()),
    );
    afterStart = uncertain;
    final cubit = await build();
    expect(cubit.state, isA<McpSignInPreparing>());
    states.add(uncertain());
    await _pump();
    expect(cubit.state, isA<McpSignInFailed>().having((s) => s.problem, "problem", McpSignInProblem.offline));
  });

  test("a sign-in the harness only ends on its own can't be cancelled", () async {
    afterStart = () => _observed(
      _challenge(attempt: _attempt(cancellation: McpAuthenticationCancellation.nativeSettlement)),
    );
    final cubit = await build();
    expect(cubit.canCancel, isFalse);
    states.add(_observed(_challenge()));
    await _pump();
    expect(cubit.canCancel, isTrue);
  });
}
