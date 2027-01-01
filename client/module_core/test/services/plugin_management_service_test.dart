import "dart:async";
import "dart:collection";
import "dart:io";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/connection_service.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/sse_event.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/cubits/plugin_management/plugin_management_cubit.dart";
import "package:sesori_dart_core/src/cubits/plugin_management/plugin_management_state.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/product_analytics_event.dart";
import "package:sesori_dart_core/src/foundation/platform/active_bridge_locality.dart";
import "package:sesori_dart_core/src/foundation/platform/plugin_authentication_browser.dart";
import "package:sesori_dart_core/src/platform/url_launcher.dart";
import "package:sesori_dart_core/src/repositories/models/analytics_delivery_result.dart";
import "package:sesori_dart_core/src/repositories/models/plugin_management_result.dart";
import "package:sesori_dart_core/src/repositories/plugin_repository.dart";
import "package:sesori_dart_core/src/services/models/plugin_install_state.dart";
import "package:sesori_dart_core/src/services/plugin_authentication_browser_service.dart";
import "package:sesori_dart_core/src/services/plugin_management_service.dart";
import "package:sesori_dart_core/src/services/product_analytics_service.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

enum _ReconciliationInvalidation() {
  disconnect,
  reconnect,
  bridgeReplacement,
  disposal,
  unsupported,
}

class _MockUrlLauncher() extends Mock implements UrlLauncher;

class _MockProductAnalyticsService() extends Mock implements ProductAnalyticsService;

class _MockPluginAuthenticationBrowserService() extends Mock implements PluginAuthenticationBrowserService;

class const _RemoteBridgeLocality() implements ActiveBridgeLocality {
  @override
  bool isLocalBridge({required String bridgeId}) => false;

  @override
  String? get localBridgeId => null;

  @override
  Stream<String?> get localBridgeIdStream => const Stream.empty();
}

PluginManagementService _pluginManagementService({
  required PluginRepository pluginRepository,
  required ConnectionService connectionService,
  required ProductAnalyticsService productAnalyticsService,
}) {
  final browserService = _MockPluginAuthenticationBrowserService();
  when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
  when(
    () => browserService.authenticate(
      owner: any(named: "owner"),
      challenge: any(named: "challenge"),
      isLocalBridge: any(named: "isLocalBridge"),
      reuseActiveListener: any(named: "reuseActiveListener"),
      onPhase: any(named: "onPhase"),
      onDetachedFailure: any(named: "onDetachedFailure"),
    ),
  ).thenAnswer((invocation) {
    (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
      PluginAuthenticationBrowserPhase.opening,
    );
    return Completer<PluginAuthenticationBrowserFlowResult>().future;
  });
  return PluginManagementService(
    pluginRepository: pluginRepository,
    connectionService: connectionService,
    productAnalyticsService: productAnalyticsService,
    authenticationBrowserService: browserService,
    activeBridgeLocality: const _RemoteBridgeLocality(),
  );
}

void main() {
  late _MockProductAnalyticsService analytics;
  late List<ProductAnalyticsEvent> reportedEvents;

  setUpAll(() {
    registerFallbackValue(
      PluginAuthenticationBrowserOwner(
        bridgeId: "fixture",
        connectionEpoch: 1,
        purpose: PluginAuthenticationBrowserPurpose.provider,
      ),
    );
    registerFallbackValue(const ProductAnalyticsEvent.sessionAbortSucceeded());
    registerFallbackValue(
      PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      ),
    );
  });

  setUp(() {
    analytics = _MockProductAnalyticsService();
    reportedEvents = [];
    when(
      () => analytics.logEvent(
        event: any(named: "event"),
        occurredAtUtc: any(named: "occurredAtUtc"),
      ),
    ).thenAnswer((invocation) async {
      reportedEvents.add(invocation.namedArguments[#event] as ProductAnalyticsEvent);
      return AnalyticsDeliveryResult.acceptedBySdk;
    });
  });

  group("authentication orchestration", () {
    test("disposal waits for browser cleanup already started by terminal progress", () async {
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueLoad(_supported(_response(token: "terminal")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      final cleanup = Completer<PluginAuthenticationBrowserFlowFailed?>();
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) => cleanup.future);
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) {
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return Completer<PluginAuthenticationBrowserFlowResult>().future;
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      connection.emitAuthenticationProgress(pluginId: "one", progress: const PluginAuthenticationProgress.completed());
      await _pump();
      var disposed = false;
      final disposal = service.onDispose().then((_) => disposed = true);
      await _pump();
      try {
        expect(disposed, isFalse);
      } finally {
        cleanup.complete(null);
        await disposal;
        await connection.dispose();
      }
    });

    test("busy browser retains the new challenge and leaves the first callback owner intact", () async {
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationContinuation(const PluginAuthenticationContinuationResult.applied());
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      final firstReturn = Completer<PluginAuthenticationBrowserFlowResult>();
      final acceptedOwners = <PluginAuthenticationBrowserOwner>[];
      final retryModes = <bool>[];
      final cancelledOwners = <PluginAuthenticationBrowserOwner>[];
      var starts = 0;
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((invocation) async {
        cancelledOwners.add(invocation.namedArguments[#owner] as PluginAuthenticationBrowserOwner);
        return null;
      });
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) {
        if (++starts == 2) return Future.value(const PluginAuthenticationBrowserBusy());
        acceptedOwners.add(invocation.namedArguments[#owner] as PluginAuthenticationBrowserOwner);
        retryModes.add(invocation.namedArguments[#reuseActiveListener] as bool);
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return starts == 1 ? firstReturn.future : Future.value(const PluginAuthenticationBrowserDirect());
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(service.signsInComputer(pluginId: "two"), isFalse);
      await service.startAuthentication(
        pluginId: "two",
        target: const PluginAuthenticationTarget.newAccount(label: null),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(service.signsInComputer(pluginId: "one"), isTrue);
      expect(service.signsInComputer(pluginId: "two"), isFalse);
      await _waitFor(() => service.authenticationBrowserStates.value["two"] is PluginAuthenticationBrowserBlocked);
      expect(service.authenticationChallenges.value["two"], same(challenge));
      expect(service.authenticationBrowserStates.value["one"], isA<PluginAuthenticationBrowserOpening>());
      expect(repository.authenticationCancelCalls, 0);
      expect(cancelledOwners, isEmpty);
      firstReturn.complete(
        PluginAuthenticationBrowserCaptured(
          callbackUri: challenge.expectedCallbackUri.replace(queryParameters: {"code": "fixture", "state": "fixture"}),
        ),
      );
      await _waitFor(() => repository.authenticationRedirects.length == 1);
      expect(service.authenticationBrowserStates.value["one"], isA<PluginAuthenticationBrowserFinalizing>());
      await service.retryBrowserAuthentication(pluginId: "two");
      expect(service.authenticationBrowserStates.value["two"], isA<PluginAuthenticationBrowserWaiting>());
      expect(retryModes, [false, false]);
      expect(acceptedOwners[1], isNot(same(acceptedOwners[0])));
      expect(acceptedOwners[1].bridgeId, "br_a");
      expect(acceptedOwners[1].purpose, PluginAuthenticationBrowserPurpose.provider);
      await service.onDispose();
      expect(cancelledOwners, [acceptedOwners[1]]);
    });

    test("terminal progress for an unrelated plugin does not cancel the owned browser", () async {
      final browserResult = Completer<PluginAuthenticationBrowserFlowResult>();
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueLoad(_supported(_response(token: "after-unrelated-terminal")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) {
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return browserResult.future;
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      connection.emitAuthenticationProgress(
        pluginId: "two",
        progress: const PluginAuthenticationProgress.completed(),
      );
      await _pump();

      verifyNever(() => browserService.cancel(owner: any(named: "owner")));
      expect(service.authenticationChallenges.value["one"], same(challenge));
      expect(service.authenticationChallenges.value, isNot(contains("two")));
    });

    test("service launches browser after caller cubit closes during slow preparation", () async {
      final startResult = Completer<PluginAuthenticationStartResult>();
      final browserResult = Completer<PluginAuthenticationBrowserFlowResult>();
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(startResult.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) {
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return browserResult.future;
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      final cubit = PluginManagementCubit(
        service: service,
        urlLauncher: _MockUrlLauncher(),
        textDrafts: textDraftsForTest(),
      );
      addTearDown(() async {
        await service.onDispose();
      });
      await _waitFor(() => cubit.state is PluginManagementReady);

      final start = cubit.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await cubit.close();
      startResult.complete(PluginAuthenticationStartResult.challenge(challenge: challenge));
      await start;

      verify(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: challenge,
          isLocalBridge: false,
          reuseActiveListener: false,
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).called(1);
    });

    test("only retained-listener launch failure retries the issued challenge", () async {
      final failure = PluginAuthenticationBrowserFlowFailed(
        innerError: StateError("synthetic launch failure"),
        stackTrace: StackTrace.current,
        retryableWithActiveListener: true,
      );
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
      var calls = 0;
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) async {
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return calls++ == 0 ? failure : const PluginAuthenticationBrowserDirect();
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);

      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await _waitFor(
        () => service.authenticationBrowserStates.value["one"] is PluginAuthenticationBrowserRetryableFailure,
      );
      final browserState = service.authenticationBrowserStates.value["one"];
      if (browserState case PluginAuthenticationBrowserRetryableFailure(failure: final retainedFailure)) {
        expect(retainedFailure, same(failure));
      }
      await service.retryBrowserAuthentication(pluginId: "one");

      verify(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: challenge,
          isLocalBridge: false,
          reuseActiveListener: false,
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).called(1);
      verify(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: challenge,
          isLocalBridge: false,
          reuseActiveListener: true,
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).called(1);
      expect(service.authenticationBrowserStates.value["one"], isA<PluginAuthenticationBrowserWaiting>());
    });

    group("a browser sign-in that can't go on", () {
      final browserChallenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:1455/auth/callback"),
      );
      final codeChallenge = PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://provider.example/device"),
        userCode: "ABCD-EFGH",
      );
      late _FakePluginRepository repository;
      late _FakeConnectionService connection;
      late PluginManagementService service;
      late List<PluginAuthenticationTerminalUpdate> terminals;

      setUp(() async {
        repository = _FakePluginRepository()
          ..queueLoad(_supported(_response(token: "initial")))
          ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: browserChallenge))
          ..queueAuthenticationCancel(const PluginAuthenticationCancelResult.success());
        connection = _FakeConnectionService(initialStatus: _connected);
        final browserService = _MockPluginAuthenticationBrowserService();
        when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
        when(
          () => browserService.authenticate(
            owner: any(named: "owner"),
            challenge: any(named: "challenge"),
            isLocalBridge: any(named: "isLocalBridge"),
            reuseActiveListener: any(named: "reuseActiveListener"),
            onPhase: any(named: "onPhase"),
            onDetachedFailure: any(named: "onDetachedFailure"),
          ),
        ).thenAnswer((invocation) async {
          (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
            PluginAuthenticationBrowserPhase.opening,
          );
          return PluginAuthenticationBrowserFlowFailed(
            innerError: const SocketException("port in use"),
            stackTrace: StackTrace.current,
            retryableWithActiveListener: false,
          );
        });
        service = PluginManagementService(
          pluginRepository: repository,
          connectionService: connection,
          productAnalyticsService: analytics,
          authenticationBrowserService: browserService,
          activeBridgeLocality: const _RemoteBridgeLocality(),
        );
        addTearDown(service.onDispose);
        terminals = [];
        service.authenticationTerminal.listen(terminals.add);
        await _waitFor(() => service.snapshots.hasValue);
      });

      Future<void> start() => service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      test("goes on with a code by itself", () async {
        repository.useCodeResult = Future.value(PluginAuthenticationStartResult.challenge(challenge: codeChallenge));

        await start();
        await _waitFor(
          () => service.authenticationBrowserStates.value["one"] is PluginAuthenticationBrowserReplacedByCode,
        );

        expect(service.authenticationChallenges.value["one"], codeChallenge);
        expect(service.signsInComputer(pluginId: "one"), isTrue);
        expect(repository.useCodeCalls, 1);
        expect(repository.authenticationCancelCalls, isZero);
        expect(terminals, isEmpty);
      });

      test("a cancellation meanwhile ends it instead", () async {
        final code = Completer<PluginAuthenticationStartResult>();
        repository.useCodeResult = code.future;

        await start();
        await _waitFor(
          () => service.authenticationBrowserStates.value["one"] is PluginAuthenticationBrowserSwitchingToCode,
        );
        await _waitFor(() => repository.useCodeCalls == 1);
        await service.cancelAuthentication(pluginId: "one");
        code.complete(PluginAuthenticationStartResult.challenge(challenge: codeChallenge));
        await _pump();

        expect(repository.authenticationCancelCalls, 1);
        expect(service.authenticationChallenges.value["one"], browserChallenge);
        expect(service.authenticationBrowserStates.value["one"], isA<PluginAuthenticationBrowserCancelling>());
      });

      test("a second browser answer isn't tried again", () async {
        repository.useCodeResult = Future.value(PluginAuthenticationStartResult.challenge(challenge: browserChallenge));

        await start();
        await _waitFor(() => repository.authenticationCancelCalls == 1);

        expect(repository.useCodeCalls, 1);
        expect(service.authenticationBrowserStates.value["one"], isA<PluginAuthenticationBrowserFatalFailure>());
      });
    });

    group("an open browser sign-in", () {
      final browserChallenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:1455/auth/callback"),
      );
      late _FakePluginRepository repository;
      late _MockPluginAuthenticationBrowserService browserService;
      late PluginManagementService service;
      late List<Completer<PluginAuthenticationBrowserFlowResult>> pages;
      late List<PluginAuthenticationTerminalUpdate> terminals;

      setUp(() async {
        repository = _FakePluginRepository()
          ..queueLoad(_supported(_response(token: "initial")))
          ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: browserChallenge));
        pages = [];
        browserService = _MockPluginAuthenticationBrowserService();
        when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
        when(() => browserService.reopen(owner: any(named: "owner"))).thenAnswer((_) async {});
        when(
          () => browserService.authenticate(
            owner: any(named: "owner"),
            challenge: any(named: "challenge"),
            isLocalBridge: any(named: "isLocalBridge"),
            reuseActiveListener: false,
            onPhase: any(named: "onPhase"),
            onDetachedFailure: any(named: "onDetachedFailure"),
          ),
        ).thenAnswer((invocation) {
          (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
            PluginAuthenticationBrowserPhase.waiting,
          );
          final page = Completer<PluginAuthenticationBrowserFlowResult>();
          pages.add(page);
          return page.future;
        });
        service = PluginManagementService(
          pluginRepository: repository,
          connectionService: _FakeConnectionService(initialStatus: _connected),
          productAnalyticsService: analytics,
          authenticationBrowserService: browserService,
          activeBridgeLocality: const _RemoteBridgeLocality(),
        );
        addTearDown(service.onDispose);
        terminals = [];
        service.authenticationTerminal.listen(terminals.add);
        await _waitFor(() => service.snapshots.hasValue);
        await service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
      });

      test("stays open when the page is closed, and opens it again", () async {
        pages.single.complete(const PluginAuthenticationBrowserFlowCancelled());
        await _waitFor(
          () => service.authenticationBrowserStates.value["one"] is PluginAuthenticationBrowserPageClosed,
        );
        expect(repository.authenticationCancelCalls, isZero);
        expect(terminals, isEmpty);

        unawaited(service.retryBrowserAuthentication(pluginId: "one"));
        await _pump();

        expect(pages, hasLength(2));
        expect(service.authenticationBrowserStates.value["one"], isA<PluginAuthenticationBrowserWaiting>());
      });

      test("shows a page that got lost again without starting over", () async {
        await service.retryBrowserAuthentication(pluginId: "one");

        verify(() => browserService.reopen(owner: any(named: "owner"))).called(1);
        expect(pages, hasLength(1));
      });

      test("goes on with a code when the user asks for it", () async {
        final codeChallenge = PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://provider.example/device"),
          userCode: "ABCD-EFGH",
        );
        repository.useCodeResult = Future.value(PluginAuthenticationStartResult.challenge(challenge: codeChallenge));

        await service.useAuthenticationCode(pluginId: "one");
        // The page left behind says nothing any more.
        pages.single.complete(const PluginAuthenticationBrowserFlowCancelled());
        await _pump();

        expect(service.authenticationChallenges.value["one"], codeChallenge);
        expect(
          service.authenticationBrowserStates.value["one"],
          isA<PluginAuthenticationBrowserReplacedByCode>(),
        );
        expect(repository.authenticationCancelCalls, isZero);
        expect(terminals, isEmpty);
      });
    });

    test("fatal browser failure is retained diagnostically and cancels before a fresh challenge", () async {
      final failure = PluginAuthenticationBrowserFlowFailed(
        innerError: TimeoutException("synthetic native browser timeout"),
        stackTrace: StackTrace.current,
        retryableWithActiveListener: false,
      );
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationCancel(const PluginAuthenticationCancelResult.success());
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) async {
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return failure;
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);

      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await _waitFor(() => repository.authenticationCancelCalls == 1);

      final browserState = service.authenticationBrowserStates.value["one"];
      expect(browserState, isA<PluginAuthenticationBrowserFatalFailure>());
      if (browserState case PluginAuthenticationBrowserFatalFailure(failure: final retainedFailure)) {
        expect(retainedFailure, same(failure));
      }
      expect(
        await service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartFailed>(),
      );
      await service.retryBrowserAuthentication(pluginId: "one");
      verify(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: challenge,
          isLocalBridge: false,
          reuseActiveListener: false,
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).called(1);
      verifyNever(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: true,
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      );
    });

    for (final diagnostic in [
      (
        name: "closed safe reason",
        failure: PluginAuthenticationBrowserFlowFailed(
          innerError: PluginAuthenticationBrowserFailureReason.callbackListenerUnavailable,
          stackTrace: StackTrace.current,
          retryableWithActiveListener: false,
        ),
        expected: "Authentication callback listener is unavailable",
        forbidden: const <String>[],
      ),
      (
        name: "opaque unknown error",
        failure: PluginAuthenticationBrowserFlowFailed(
          innerError: const FormatException(
            "private-code must stay hidden",
            "https://provider.example/callback?state=private-state",
          ),
          stackTrace: StackTrace.current,
          retryableWithActiveListener: false,
        ),
        expected: "Authentication browser failure (FormatException)",
        forbidden: const ["private-code", "private-state", "provider.example"],
      ),
    ]) {
      test("browser diagnostics retain ${diagnostic.name}", () async {
        final challenge = PluginAuthenticationBrowserChallenge(
          authorizationUri: Uri.parse("https://provider.example/authorize"),
          expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
        );
        final repository = _FakePluginRepository()
          ..queueLoad(_supported(_response(token: "initial")))
          ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
          ..queueAuthenticationCancel(const PluginAuthenticationCancelResult.success());
        final connection = _FakeConnectionService(initialStatus: _connected);
        final browserService = _MockPluginAuthenticationBrowserService();
        when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
        when(
          () => browserService.authenticate(
            owner: any(named: "owner"),
            challenge: any(named: "challenge"),
            isLocalBridge: any(named: "isLocalBridge"),
            reuseActiveListener: any(named: "reuseActiveListener"),
            onPhase: any(named: "onPhase"),
            onDetachedFailure: any(named: "onDetachedFailure"),
          ),
        ).thenAnswer((invocation) async {
          (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
            PluginAuthenticationBrowserPhase.opening,
          );
          return diagnostic.failure;
        });
        final service = PluginManagementService(
          pluginRepository: repository,
          connectionService: connection,
          productAnalyticsService: analytics,
          authenticationBrowserService: browserService,
          activeBridgeLocality: const _RemoteBridgeLocality(),
        );
        addTearDown(service.onDispose);
        final logs = <String>[];

        await runZoned(
          () async {
            await _waitFor(() => service.snapshots.hasValue);
            await service.startAuthentication(
              pluginId: "one",
              target: const PluginAuthenticationTarget.computer(),
              computer: const OnlyComputer(bridgeId: "bridge"),
            );
            await _waitFor(() => repository.authenticationCancelCalls == 1);
          },
          zoneSpecification: ZoneSpecification(print: (_, _, _, line) => logs.add(line)),
        );

        final output = logs.join("\n");
        expect(output, contains(diagnostic.expected));
        for (final forbidden in diagnostic.forbidden) {
          expect(output, isNot(contains(forbidden)));
        }
      });
    }

    test("cancel cleanup bridge replacement fences DELETE from the replacement attempt", () async {
      final cleanup = Completer<PluginAuthenticationBrowserFlowFailed?>();
      final browserResult = Completer<PluginAuthenticationBrowserFlowResult>();
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final replacementChallenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/replacement"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43121/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial", bridgeId: "br_a")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: replacementChallenge));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) => cleanup.future);
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) {
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return browserResult.future;
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);

      final cancellation = service.cancelAuthentication(pluginId: "one");
      await _pump();
      connection.emitStatus(const ConnectionDisconnected());
      repository.queueLoad(_supported(_response(token: "replacement", bridgeId: "br_b")));
      connection.emitStatus(_connected);
      await _waitFor(() => service.authenticationChallenges.value.isEmpty);
      expect(terminals.single.progress, isA<PluginAuthenticationUnknownProgress>());
      expect(
        await service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>(),
      );
      expect(service.authenticationChallenges.value["one"], same(replacementChallenge));
      cleanup.complete(null);

      expect(await cancellation, isA<PluginAuthenticationCancelFailed>());
      expect(repository.authenticationCancelCalls, isZero);
      expect(service.authenticationChallenges.value["one"], same(replacementChallenge));
      expect(terminals, hasLength(1));
    });

    test("late cancellation response cannot settle a replacement bridge attempt", () async {
      final cancellationResponse = Completer<PluginAuthenticationCancelResult>();
      const challenge = PluginAuthenticationUnsupportedChallenge();
      final replacementChallenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/replacement"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43121/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial", bridgeId: "br_a")))
        ..queueAuthenticationStart(const PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: replacementChallenge))
        ..queueAuthenticationCancel(cancellationResponse.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);

      final cancellation = service.cancelAuthentication(pluginId: "one");
      await _waitFor(() => repository.authenticationCancelCalls == 1);
      connection.emitStatus(const ConnectionDisconnected());
      repository.queueLoad(_supported(_response(token: "replacement", bridgeId: "br_b")));
      connection.emitStatus(_connected);
      await _waitFor(() => service.authenticationChallenges.value.isEmpty);
      expect(terminals.single.progress, isA<PluginAuthenticationUnknownProgress>());
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(service.authenticationChallenges.value["one"], same(replacementChallenge));

      cancellationResponse.complete(const PluginAuthenticationCancelResult.success());

      expect(await cancellation, isA<PluginAuthenticationCancelFailed>());
      expect(service.authenticationChallenges.value["one"], same(replacementChallenge));
      expect(terminals, hasLength(1));
    });

    test("a fatal browser failure reissues cancellation only after same-bridge reconnect verification", () async {
      final browser = Completer<PluginAuthenticationBrowserFlowResult>();
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationCancel(const PluginAuthenticationCancelResult.success());
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) {
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return browser.future;
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      connection.emitStatus(const ConnectionDisconnected());
      browser.complete(
        PluginAuthenticationBrowserFlowFailed(
          innerError: TimeoutException("synthetic timeout"),
          stackTrace: StackTrace.current,
          retryableWithActiveListener: false,
        ),
      );
      await _pump();
      expect(repository.authenticationCancelCalls, isZero);

      repository.queueLoad(
        _supported(
          _response(token: "reconnected").copyWith(
            plugins: [
              _conflict([]).current.copyWith(authenticationState: PluginAuthenticationState.inProgress),
            ],
          ),
        ),
      );
      connection.emitStatus(_connected);
      await _waitFor(() => repository.authenticationCancelCalls == 1);

      expect(service.authenticationChallenges.value["one"], same(challenge));
      expect(
        service.authenticationBrowserStates.value["one"],
        isA<PluginAuthenticationBrowserFatalFailure>(),
      );
    });

    for (final cancelResult in <PluginAuthenticationCancelResult>[
      PluginAuthenticationCancelResult.failed(
        failure: PluginAuthenticationFailure.request(error: ApiError.generic()),
      ),
      const PluginAuthenticationCancelResult.failed(failure: PluginAuthenticationFailure.uncertain()),
    ]) {
      test("native cancellation maps $cancelResult without leaving ambiguous cancelling state", () async {
        final challenge = PluginAuthenticationBrowserChallenge(
          authorizationUri: Uri.parse("https://provider.example/authorize"),
          expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
        );
        final repository = _FakePluginRepository()
          ..queueLoad(_supported(_response(token: "initial")))
          ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
          ..queueAuthenticationCancel(cancelResult);
        final connection = _FakeConnectionService(initialStatus: _connected);
        final browserService = _MockPluginAuthenticationBrowserService();
        when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
        when(
          () => browserService.authenticate(
            owner: any(named: "owner"),
            challenge: any(named: "challenge"),
            isLocalBridge: any(named: "isLocalBridge"),
            reuseActiveListener: any(named: "reuseActiveListener"),
            onPhase: any(named: "onPhase"),
            onDetachedFailure: any(named: "onDetachedFailure"),
          ),
        ).thenAnswer((invocation) async {
          (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
            PluginAuthenticationBrowserPhase.opening,
          );
          return const PluginAuthenticationBrowserFlowCancelled();
        });
        final service = PluginManagementService(
          pluginRepository: repository,
          connectionService: connection,
          productAnalyticsService: analytics,
          authenticationBrowserService: browserService,
          activeBridgeLocality: const _RemoteBridgeLocality(),
        );
        addTearDown(service.onDispose);
        await _waitFor(() => service.snapshots.hasValue);
        final terminals = <PluginAuthenticationTerminalUpdate>[];
        service.authenticationTerminal.listen(terminals.add);

        await service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        await _waitFor(
          () => service.authenticationBrowserStates.value["one"] is PluginAuthenticationBrowserPageClosed,
        );
        await service.useAuthenticationCode(pluginId: "one");
        await _waitFor(() => repository.authenticationCancelCalls == 1);
        await _pump();

        if (cancelResult case PluginAuthenticationCancelFailed(failure: PluginAuthenticationFailureUncertain())) {
          expect(terminals, isEmpty);
          expect(
            service.authenticationBrowserStates.value["one"],
            isA<PluginAuthenticationBrowserCancellingUncertain>(),
          );
          expect(service.authenticationChallenges.value["one"], same(challenge));
        } else {
          expect(terminals.single.progress, isA<PluginAuthenticationFailedProgress>());
          expect(service.authenticationChallenges.value, isEmpty);
        }
      });
    }

    test("serializes browser redirects and preserves a response across terminal progress", () async {
      final continuation = Completer<PluginAuthenticationContinuationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(
          PluginAuthenticationStartResult.challenge(
            challenge: PluginAuthenticationBrowserChallenge(
              authorizationUri: Uri.parse("https://accounts.example/authorize"),
              expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
            ),
          ),
        )
        ..queueAuthenticationContinuation(continuation.future)
        ..queueLoad(_supported(_response(token: "terminal")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);

      final result = await service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(result, isA<PluginAuthenticationStartChallenge>());
      expect(service.authenticationChallenges.value["codex"], isA<PluginAuthenticationBrowserChallenge>());
      expect(
        await service.submitAuthenticationRedirect(
          pluginId: "codex",
          capturedRedirectUri: Uri.parse("http://localhost:43120/callback?code=wrong-host"),
        ),
        isA<PluginAuthenticationContinuationInvalidInput>(),
      );
      const redirect = "http://127.0.0.1:43120/callback?code=opaque";
      Future<PluginAuthenticationContinuationResult> submit() => service.submitAuthenticationRedirect(
        pluginId: "codex",
        capturedRedirectUri: Uri.parse(redirect),
      );
      final first = submit();
      expect(
        (await submit() as PluginAuthenticationContinuationRejected).reason,
        PluginAuthenticationContinuationRejection.alreadySubmitted,
      );
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);
      connection.emitAuthenticationProgress(
        pluginId: "codex",
        progress: const PluginAuthenticationProgress.completed(),
      );
      await _waitFor(() => repository.loadCalls == 2);
      continuation.complete(const PluginAuthenticationContinuationResult.applied());
      expect(await first, isA<PluginAuthenticationContinuationApplied>());
      expect(repository.authenticationRedirects, [Uri.parse(redirect)]);
      expect(service.authenticationChallenges.value, isEmpty);
      expect(terminals.single.progress, const PluginAuthenticationProgress.completed());
    });

    test("pasted codes follow the neutral rule and responses stay fenced", () async {
      final challenge = PluginAuthenticationPastedCodeChallenge(
        authorizationUri: Uri.parse("https://accounts.example/oauth"),
      );
      final lateContinuation = Completer<PluginAuthenticationContinuationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationContinuation(const PluginAuthenticationContinuationResult.applied())
        ..queueAuthenticationContinuation(lateContinuation.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);

      expect(
        await service.submitAuthenticationCode(pluginId: "claude", code: "opaque#state"),
        isA<PluginAuthenticationContinuationUncertain>(),
      );
      expect(
        await service.startAuthentication(
          pluginId: "claude",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>(),
      );
      expect(service.authenticationChallenges.value["claude"], same(challenge));
      expect(
        await service.submitAuthenticationRedirect(
          pluginId: "claude",
          capturedRedirectUri: Uri.parse("http://127.0.0.1:43120/callback?code=opaque"),
        ),
        isA<PluginAuthenticationContinuationRejected>().having(
          (result) => result.reason,
          "reason",
          PluginAuthenticationContinuationRejection.wrongKind,
        ),
      );
      for (final invalid in ["", "   ", "opaque state", "a" * (PluginAuthenticationCodeRequest.maxCodeLength + 1)]) {
        expect(
          await service.submitAuthenticationCode(pluginId: "claude", code: invalid),
          isA<PluginAuthenticationContinuationInvalidInput>(),
        );
      }
      expect(repository.authenticationCodes, isEmpty);

      expect(
        await service.submitAuthenticationCode(pluginId: "claude", code: "  opaque#state\n"),
        isA<PluginAuthenticationContinuationApplied>(),
      );
      expect(repository.authenticationCodes, ["opaque#state"]);

      final lateSubmission = service.submitAuthenticationCode(pluginId: "claude", code: "opaque#state");
      await _pump();
      connection.emitStatus(const ConnectionDisconnected());
      lateContinuation.complete(const PluginAuthenticationContinuationResult.applied());
      expect(await lateSubmission, isA<PluginAuthenticationContinuationUncertain>());
    });

    test("a start retry is refused only while a start is in flight or a challenge is retained", () async {
      final firstStart = Completer<PluginAuthenticationStartResult>();
      final challenge = PluginAuthenticationPastedCodeChallenge(
        authorizationUri: Uri.parse("https://accounts.example/oauth"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(firstStart.future)
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationContinuation(
          const PluginAuthenticationContinuationResult.rejected(
            reason: PluginAuthenticationContinuationRejection.noActive,
          ),
        )
        ..queueLoad(_supported(_response(token: "settled")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationContinuation(const PluginAuthenticationContinuationResult.notFound())
        ..queueLoad(_supported(_response(token: "not-found")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      final refused = isA<PluginAuthenticationStartFailed>().having(
        (result) => result.failure,
        "failure",
        isA<PluginAuthenticationFailureRequest>(),
      );

      final uncertain = service.startAuthentication(
        pluginId: "claude",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(
        await service.startAuthentication(
          pluginId: "claude",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        refused,
      );
      firstStart.complete(
        const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.uncertain()),
      );
      expect(
        await uncertain,
        isA<PluginAuthenticationStartFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureUncertain>(),
        ),
      );

      expect(
        await service.startAuthentication(
          pluginId: "claude",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>(),
      );
      expect(service.authenticationChallenges.value["claude"], same(challenge));
      expect(
        await service.startAuthentication(
          pluginId: "claude",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        refused,
      );
      expect(repository.authenticationStartCalls, 2);

      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);
      expect(
        await service.submitAuthenticationCode(pluginId: "claude", code: "opaque#state"),
        isA<PluginAuthenticationContinuationRejected>(),
      );
      expect(service.authenticationChallenges.value, isEmpty);
      expect(terminals.single.progress, const PluginAuthenticationProgress.unknown());
      await _waitFor(() => repository.loadCalls == 2);
      expect(
        await service.startAuthentication(
          pluginId: "claude",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>(),
      );

      expect(
        await service.submitAuthenticationCode(pluginId: "claude", code: "opaque#state"),
        isA<PluginAuthenticationContinuationNotFound>(),
      );
      expect(service.authenticationChallenges.value, isEmpty);
      expect(terminals.last.progress, const PluginAuthenticationProgress.unknown());
      await _waitFor(() => repository.loadCalls == 3);
      expect(
        await service.startAuthentication(
          pluginId: "claude",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>(),
      );
    });

    test("long-background same-bridge reconnect holds and forwards one captured callback", () async {
      final callback = Completer<PluginAuthenticationBrowserFlowResult>();
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge))
        ..queueAuthenticationContinuation(Future.value(const PluginAuthenticationContinuationResult.applied()));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) {
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return callback.future;
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);

      // Models lifecycle resume after ConnectionService's >20 second threshold forced a reconnect.
      connection.emitStatus(const ConnectionDisconnected());
      callback.complete(
        PluginAuthenticationBrowserCaptured(
          callbackUri: Uri.parse("http://127.0.0.1:43120/callback?state=state&code=code"),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(repository.authenticationRedirects, isEmpty);
      expect(service.authenticationChallenges.value["one"], same(challenge));

      repository.queueLoad(
        _supported(
          _response(token: "reconnected").copyWith(
            plugins: [
              _conflict([]).current.copyWith(authenticationState: PluginAuthenticationState.inProgress),
            ],
          ),
        ),
      );
      connection.emitStatus(_connected);
      await _waitFor(() => repository.authenticationRedirects.isNotEmpty);

      expect(repository.authenticationRedirects, [
        Uri.parse("http://127.0.0.1:43120/callback?state=state&code=code"),
      ]);
      expect(terminals, isEmpty);

      repository.queueLoad(_supported(_response(token: "terminal")));
      connection.emitAuthenticationProgress(
        pluginId: "one",
        progress: const PluginAuthenticationProgress.completed(),
      );
      await _waitFor(() => terminals.isNotEmpty);
      expect(terminals.single.progress, const PluginAuthenticationProgress.completed());
    });

    test("reconnect to different bridge discards captured callback without forwarding", () async {
      final callback = Completer<PluginAuthenticationBrowserFlowResult>();
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://provider.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: challenge));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final browserService = _MockPluginAuthenticationBrowserService();
      when(() => browserService.cancel(owner: any(named: "owner"))).thenAnswer((_) async => null);
      when(
        () => browserService.authenticate(
          owner: any(named: "owner"),
          challenge: any(named: "challenge"),
          isLocalBridge: any(named: "isLocalBridge"),
          reuseActiveListener: any(named: "reuseActiveListener"),
          onPhase: any(named: "onPhase"),
          onDetachedFailure: any(named: "onDetachedFailure"),
        ),
      ).thenAnswer((invocation) {
        (invocation.namedArguments[#onPhase] as void Function(PluginAuthenticationBrowserPhase))(
          PluginAuthenticationBrowserPhase.opening,
        );
        return callback.future;
      });
      final service = PluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
        authenticationBrowserService: browserService,
        activeBridgeLocality: const _RemoteBridgeLocality(),
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);

      connection.emitStatus(const ConnectionDisconnected());
      callback.complete(
        PluginAuthenticationBrowserCaptured(
          callbackUri: Uri.parse("http://127.0.0.1:43120/callback?state=state&code=code"),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      final replacement = Completer<PluginManagementLoadResult>();
      repository
        ..queueLoad(replacement.future)
        ..queueLoad(_supported(_response(token: "replacement-final", bridgeId: "br_other")));
      connection.emitStatus(_connected);
      connection.emitAuthenticationProgress(
        pluginId: "one",
        progress: const PluginAuthenticationProgress.completed(),
      );
      await Future<void>.delayed(Duration.zero);
      expect(terminals, isEmpty);
      replacement.complete(_supported(_response(token: "replacement", bridgeId: "br_other")));
      await _waitFor(() => terminals.isNotEmpty);

      expect(repository.authenticationRedirects, isEmpty);
      expect(terminals.single.progress, const PluginAuthenticationProgress.unknown());
    });

    test("terminal progress waits for same-bridge identity after reconnect", () async {
      final refresh = Completer<PluginManagementLoadResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(
          PluginAuthenticationStartResult.challenge(
            challenge: PluginAuthenticationDeviceCodeChallenge(
              verificationUri: Uri.parse("https://auth.example/device"),
              userCode: "ABCD-EFGH",
            ),
          ),
        );
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);

      connection.emitStatus(const ConnectionDisconnected());
      repository.queueLoad(refresh.future);
      connection.emitStatus(_connected);
      connection.emitAuthenticationProgress(
        pluginId: "one",
        progress: const PluginAuthenticationProgress.completed(),
      );
      await Future<void>.delayed(Duration.zero);
      expect(terminals, isEmpty);
      expect(service.authenticationChallenges.value, contains("one"));

      refresh.complete(_supported(_response(token: "reconnected")));
      await _waitFor(() => terminals.isNotEmpty);
      expect(terminals.single.progress, const PluginAuthenticationProgress.completed());
      expect(service.authenticationChallenges.value, isEmpty);
    });

    test("retains authentication through disconnect and clears it after same-bridge inactive refresh", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(
          const PluginAuthenticationStartResult.challenge(
            challenge: PluginAuthenticationUnsupportedChallenge(),
          ),
        )
        ..queueAuthenticationCancel(const PluginAuthenticationCancelResult.success());
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);

      expect(
        await service.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>(),
      );
      expect(service.authenticationChallenges.value["codex"], isA<PluginAuthenticationUnsupportedChallenge>());
      expect(await service.cancelAuthentication(pluginId: "codex"), isA<PluginAuthenticationCancelSuccess>());
      connection.emitStatus(const ConnectionDisconnected());
      await Future<void>.delayed(Duration.zero);
      expect(service.authenticationChallenges.value["codex"], isA<PluginAuthenticationUnsupportedChallenge>());

      repository.queueLoad(_supported(_response(token: "reconnected")));
      connection.emitStatus(_connected);
      await _waitFor(() => service.authenticationChallenges.value.isEmpty);
    });

    test("late old-bridge start challenge cannot replace an active replacement challenge", () async {
      final oldStart = Completer<PluginAuthenticationStartResult>();
      final replacementChallenge = PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/replacement"),
        userCode: "B-CHALLENGE",
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial", bridgeId: "br_a")))
        ..queueAuthenticationStart(oldStart.future)
        ..queueAuthenticationStart(PluginAuthenticationStartResult.challenge(challenge: replacementChallenge));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);

      final oldResult = service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      connection.emitStatus(const ConnectionDisconnected());
      repository.queueLoad(_supported(_response(token: "replacement", bridgeId: "br_b")));
      connection.emitStatus(_connected);
      await _waitFor(() => terminals.isNotEmpty);
      expect(terminals.single.progress, isA<PluginAuthenticationUnknownProgress>());
      expect(
        await service.startAuthentication(
          pluginId: "one",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginAuthenticationStartChallenge>(),
      );
      expect(service.authenticationChallenges.value["one"], same(replacementChallenge));

      oldStart.complete(
        const PluginAuthenticationStartResult.challenge(
          challenge: PluginAuthenticationUnsupportedChallenge(),
        ),
      );

      expect(
        await oldResult,
        isA<PluginAuthenticationStartFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureUncertain>(),
        ),
      );
      expect(service.authenticationChallenges.value["one"], same(replacementChallenge));
      expect(terminals, hasLength(1));
    });

    test("late old-bridge start failure cannot steal pending replacement terminal coordination", () async {
      final oldStart = Completer<PluginAuthenticationStartResult>();
      final replacementStart = Completer<PluginAuthenticationStartResult>();
      final replacementChallenge = PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/replacement"),
        userCode: "B-CHALLENGE",
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial", bridgeId: "br_a")))
        ..queueAuthenticationStart(oldStart.future)
        ..queueAuthenticationStart(replacementStart.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);

      final oldResult = service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      connection.emitStatus(const ConnectionDisconnected());
      repository.queueLoad(_supported(_response(token: "replacement", bridgeId: "br_b")));
      connection.emitStatus(_connected);
      await _waitFor(() => terminals.isNotEmpty);
      final replacementResult = service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      oldStart.complete(
        PluginAuthenticationStartResult.failed(
          failure: PluginAuthenticationFailure.request(error: ApiError.generic()),
        ),
      );
      expect(
        await oldResult,
        isA<PluginAuthenticationStartFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureUncertain>(),
        ),
      );

      repository.queueLoad(_supported(_response(token: "replacement-terminal", bridgeId: "br_b")));
      connection.emitAuthenticationProgress(
        pluginId: "one",
        progress: const PluginAuthenticationProgress.completed(),
      );
      await _pump();
      replacementStart.complete(PluginAuthenticationStartResult.challenge(challenge: replacementChallenge));

      expect(await replacementResult, isA<PluginAuthenticationStartChallenge>());
      await _waitFor(() => terminals.length == 2);
      expect(terminals.last.progress, const PluginAuthenticationProgress.completed());
      expect(service.authenticationChallenges.value, isEmpty);
    });

    test("reconnect blocks lifecycle and timeout mutations until same-bridge identity is verified", () async {
      final refresh = Completer<PluginManagementLoadResult>();
      final active = _conflict([]).current.copyWith(authenticationState: PluginAuthenticationState.inProgress);
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial").copyWith(plugins: [active])))
        ..queueAuthenticationStart(
          const PluginAuthenticationStartResult.challenge(
            challenge: PluginAuthenticationUnsupportedChallenge(),
          ),
        );
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "one",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      connection.emitStatus(const ConnectionDisconnected());
      repository.queueLoad(refresh.future);
      connection.emitStatus(_connected);
      await _waitFor(() => repository.loadCalls == 2);

      expect(
        await service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.refresh(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginManagementMutationResultFailure>(),
      );
      expect(
        await service.updateIdleTimeout(
          request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 20),
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        isA<PluginManagementMutationResultFailure>(),
      );
      expect(repository.mutationCalls, isZero);

      refresh.complete(
        _supported(_response(token: "verified").copyWith(plugins: [active])),
      );
      await _waitFor(() => _supportedResponse(service).snapshotToken == "verified");
      repository
        ..queueMutation(PluginManagementMutationResult.failure(error: ApiError.generic()))
        ..queueMutation(PluginManagementMutationResult.failure(error: ApiError.generic()));

      await service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.refresh(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 20),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(repository.mutationCalls, 2);
    });

    test("fast terminal settles authorship before the start response returns", () async {
      final start = Completer<PluginAuthenticationStartResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(start.future)
        ..queueLoad(_supported(_response(token: "terminal")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);
      final result = service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      connection.emitAuthenticationProgress(
        pluginId: "codex",
        progress: const PluginAuthenticationProgress.cancelled(),
      );
      start.complete(
        PluginAuthenticationStartResult.challenge(
          challenge: PluginAuthenticationDeviceCodeChallenge(
            verificationUri: Uri.parse("https://auth.example/device"),
            userCode: "ABCD-EFGH",
          ),
        ),
      );
      await result;

      expect(terminals.single.progress, const PluginAuthenticationProgress.cancelled());
      expect(service.authenticationChallenges.value, isEmpty);
    });

    test("fast terminal settles an uncertain start response", () async {
      final start = Completer<PluginAuthenticationStartResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(start.future)
        ..queueLoad(_supported(_response(token: "terminal")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);
      final result = service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      connection.emitAuthenticationProgress(
        pluginId: "codex",
        progress: const PluginAuthenticationProgress.completed(),
      );
      start.complete(const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.uncertain()));

      expect(
        await result,
        isA<PluginAuthenticationStartFailed>().having(
          (result) => result.failure,
          "failure",
          isA<PluginAuthenticationFailureUncertain>(),
        ),
      );
      expect(terminals.single.progress, const PluginAuthenticationProgress.completed());
    });

    test("fast terminal settles before the cancellation response returns", () async {
      final cancel = Completer<PluginAuthenticationCancelResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueAuthenticationStart(
          PluginAuthenticationStartResult.challenge(
            challenge: PluginAuthenticationDeviceCodeChallenge(
              verificationUri: Uri.parse("https://auth.example/device"),
              userCode: "ABCD-EFGH",
            ),
          ),
        )
        ..queueAuthenticationCancel(cancel.future)
        ..queueLoad(_supported(_response(token: "terminal")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(service.onDispose);
      await _waitFor(() => service.snapshots.hasValue);
      await service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      final terminals = <PluginAuthenticationTerminalUpdate>[];
      service.authenticationTerminal.listen(terminals.add);
      final result = service.cancelAuthentication(pluginId: "codex");
      connection.emitAuthenticationProgress(
        pluginId: "codex",
        progress: const PluginAuthenticationProgress.cancelled(),
      );
      cancel.complete(const PluginAuthenticationCancelResult.success());

      expect(await result, isA<PluginAuthenticationCancelSuccess>());
      expect(terminals.single.progress, const PluginAuthenticationProgress.cancelled());
    });
  });

  group("refresh synchronization", () {
    test("already-connected construction performs exactly one replay-triggered load", () async {
      final repository = _FakePluginRepository()..queueLoad(_supported(_response(token: "one")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });

      await _waitFor(() => repository.loadCalls == 1);
      await _waitFor(() => service.snapshots.hasValue);

      expect(repository.loadCalls, 1);
      expect(_supportedResponse(service).snapshotToken, "one");
    });

    test("disconnected construction defers its first load until connected", () async {
      final repository = _FakePluginRepository()..queueLoad(_supported(_response(token: "connected")));
      final connection = _FakeConnectionService(initialStatus: const ConnectionStatus.disconnected());
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });

      await _pump();
      expect(repository.loadCalls, isZero);

      connection.emitStatus(_connected);
      await _waitFor(() => service.snapshots.hasValue);
      expect(repository.loadCalls, 1);
    });

    test("triggers during an active load coalesce into one trailing load", () async {
      final first = Completer<PluginManagementLoadResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(first.future)
        ..queueLoad(_supported(_response(token: "trailing")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => repository.loadCalls == 1);

      connection
        ..emitStale()
        ..emitStale();
      await _pump();
      first.complete(_supported(_response(token: "first")));
      await _waitFor(() => repository.loadCalls == 2);
      await _waitFor(() => service.snapshots.hasValue && _supportedResponse(service).snapshotToken == "trailing");

      expect(repository.loadCalls, 2);
      expect(_supportedResponse(service).snapshotToken, "trailing");
    });

    test("management SSE suppresses equal tokens while replay loss always refreshes", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "same")))
        ..queueLoad(_supported(_response(token: "changed")))
        ..queueLoad(_supported(_response(token: "replay")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      connection.emitManagementChanged(snapshotToken: "same");
      await _pump();
      expect(repository.loadCalls, 1);

      connection.emitManagementChanged(snapshotToken: "different");
      await _waitFor(() => repository.loadCalls == 2);
      connection.emitStale();
      await _waitFor(() => repository.loadCalls == 3);

      expect(_supportedResponse(service).snapshotToken, "replay");
    });

    test("failed refresh retains same-bridge data and retries only after another trigger", () async {
      final error = ApiError.generic();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial", bridgeId: "br_a")))
        ..queueLoad(PluginManagementLoadResult.failure(error: error))
        ..queueLoad(_supported(_response(token: "recovered", bridgeId: "br_a")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      await service.refresh();
      final failedRefresh = service.snapshots.value as PluginManagementLoadResultSupported;
      expect(failedRefresh.response.snapshotToken, "initial");
      expect(failedRefresh.refreshError, same(error));
      await _pump();
      expect(repository.loadCalls, 2);

      connection.emitStale();
      await _waitFor(() => repository.loadCalls == 3);
      expect(_supportedResponse(service).snapshotToken, "recovered");
    });

    test("first failed load after reconnect never replays the previous bridge snapshot", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "a", bridgeId: "br_a")))
        ..queueLoad(PluginManagementLoadResult.failure(error: ApiError.generic()))
        ..queueLoad(_supported(_response(token: "b", bridgeId: "br_b")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      connection
        ..emitStatus(const ConnectionStatus.connectionLost(config: _config))
        ..emitStatus(_connected);
      await _waitFor(() => repository.loadCalls == 2);

      expect(service.snapshots.value, isA<PluginManagementLoadResultFailure>());
      await service.refresh();
      expect(_supportedResponse(service).bridgeId, "br_b");
    });

    test("reconnect invalidates the replayed snapshot until the new bridge responds", () async {
      final newBridgeLoad = Completer<PluginManagementLoadResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "a", bridgeId: "br_a")))
        ..queueLoad(newBridgeLoad.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue && _supportedResponse(service).bridgeId == "br_a");

      connection
        ..emitStatus(const ConnectionStatus.connectionLost(config: _config))
        ..emitStatus(_connected);
      await _waitFor(() => repository.loadCalls == 2);

      expect(service.snapshots.value, isA<PluginManagementLoadResultLoading>());
      expect(await service.snapshots.first, isA<PluginManagementLoadResultLoading>());

      newBridgeLoad.complete(_supported(_response(token: "b", bridgeId: "br_b")));
      await _waitFor(() => service.snapshots.value is PluginManagementLoadResultSupported);
      expect(_supportedResponse(service).bridgeId, "br_b");
    });

    test("an unexpected bridge identity change is confirmed by one clean load", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "a", bridgeId: "br_a")))
        ..queueLoad(_supported(_response(token: "b1", bridgeId: "br_b")))
        ..queueLoad(_supported(_response(token: "b2", bridgeId: "br_b")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      connection.emitManagementChanged(snapshotToken: "b1");
      await _waitFor(() => repository.loadCalls == 3);

      expect(_supportedResponse(service).bridgeId, "br_b");
      expect(_supportedResponse(service).snapshotToken, "b2");
    });

    test("unsupported management replaces retained supported state", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueLoad(const PluginManagementLoadResult.unsupported());
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      await service.refresh();

      expect(service.snapshots.value, isA<PluginManagementLoadResultUnsupported>());
    });
  });

  group("publication fencing", () {
    for (final request in [
      const PluginLifecycleCommandRequest.enable(),
      const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
    ]) {
      test("management SSE before ${request.runtimeType} response preserves its acknowledgment", () async {
        final mutation = Completer<PluginManagementMutationResult>();
        final authoritativeLoad = Completer<PluginManagementLoadResult>();
        final repository = _FakePluginRepository()
          ..queueLoad(_supported(_response(token: "initial")))
          ..queueLoad(_supported(_response(token: "starting")))
          ..queueLoad(authoritativeLoad.future)
          ..queueMutation(mutation.future);
        final connection = _FakeConnectionService(initialStatus: _connected);
        final service = _pluginManagementService(
          pluginRepository: repository,
          connectionService: connection,
          productAnalyticsService: analytics,
        );
        addTearDown(() async {
          await service.onDispose();
          await connection.dispose();
        });
        await _waitFor(() => service.snapshots.hasValue);
        final publishedTokens = <String>[];
        final subscription = service.snapshots.listen((snapshot) {
          if (snapshot case PluginManagementLoadResultSupported(:final response)) {
            publishedTokens.add(response.snapshotToken);
          }
        });
        addTearDown(subscription.cancel);

        final command = service.command(
          pluginId: "one",
          request: request,
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        // The bridge publishes a starting transition before start/restart
        // completes. Its event-triggered GET can beat the command response.
        connection.emitManagementChanged(snapshotToken: "starting");
        await _waitFor(() => _supportedResponse(service).snapshotToken == "starting");
        final acknowledgment = _success(_response(token: "command-result"));
        mutation.complete(acknowledgment);
        await _waitFor(() => repository.loadCalls == 3);
        expect(_supportedResponse(service).snapshotToken, "starting");
        authoritativeLoad.complete(_supported(_response(token: "authoritative")));
        final result = await command;
        await _pump();

        expect(publishedTokens, isNot(contains("command-result")));
        expect(_supportedResponse(service).snapshotToken, "authoritative");
        expect(repository.mutationCalls, 1);
        // Success is proved by this request's response, never by GET metadata.
        expect(result, same(acknowledgment));
      });
    }

    test("a mutation publication supersedes an older refresh and forces a clean GET", () async {
      final oldRefresh = Completer<PluginManagementLoadResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueLoad(oldRefresh.future)
        ..queueLoad(_supported(_response(token: "authoritative")))
        ..queueMutation(_success(_response(token: "mutation")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final refresh = service.refresh();
      await _waitFor(() => repository.loadCalls == 2);
      final mutation = await service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.refresh(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(mutation, isA<PluginManagementMutationResultSuccess>());
      oldRefresh.complete(_supported(_response(token: "old")));
      await refresh;
      await _waitFor(() => repository.loadCalls == 3);

      expect(_supportedResponse(service).snapshotToken, "authoritative");
    });

    test("an intervening refresh preserves the acknowledgment and triggers an authoritative GET", () async {
      final mutation = Completer<PluginManagementMutationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueLoad(_supported(_response(token: "refresh")))
        ..queueLoad(_supported(_response(token: "authoritative")))
        ..queueMutation(mutation.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final mutationFuture = service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.refresh(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await service.refresh();
      mutation.complete(_success(_response(token: "mutation")));
      final result = await mutationFuture;

      expect(result, isA<PluginManagementMutationResultSuccess>());
      expect(repository.loadCalls, 3);
      expect(_supportedResponse(service).snapshotToken, "authoritative");
    });

    for (final failed in [false, true]) {
      test("Check setup ${failed ? "falls back to a status read" : "publishes the inspection"}", () async {
        final repository = _FakePluginRepository()
          ..queueLoad(_supported(_response(token: "initial")))
          ..queueMutation(
            failed
                ? PluginManagementMutationResult.failure(error: ApiError.generic())
                : _success(_response(token: "inspected")),
          )
          ..queueLoad(_supported(_response(token: "status read")));
        final connection = _FakeConnectionService(initialStatus: _connected);
        final service = _pluginManagementService(
          pluginRepository: repository,
          connectionService: connection,
          productAnalyticsService: analytics,
        );
        addTearDown(() async {
          await service.onDispose();
          await connection.dispose();
        });
        await _waitFor(() => service.snapshots.hasValue);

        await service.checkSetup(pluginId: "one");

        expect(repository.mutationCalls, 1);
        expect(repository.loadCalls, failed ? 2 : 1);
        expect(_supportedResponse(service).snapshotToken, failed ? "status read" : "inspected");
      });
    }

    for (final completionOrder in [false, true]) {
      test("overlapping command acknowledgments survive publication order reversed=$completionOrder", () async {
        final firstResponse = Completer<PluginManagementMutationResult>();
        final secondResponse = Completer<PluginManagementMutationResult>();
        final repository = _FakePluginRepository()
          ..queueLoad(_supported(_response(token: "initial")))
          ..queueLoad(_supported(_response(token: "authoritative")))
          ..queueMutation(firstResponse.future)
          ..queueMutation(secondResponse.future);
        final connection = _FakeConnectionService(initialStatus: _connected);
        final service = _pluginManagementService(
          pluginRepository: repository,
          connectionService: connection,
          productAnalyticsService: analytics,
        );
        addTearDown(() async {
          await service.onDispose();
          await connection.dispose();
        });
        await _waitFor(() => service.snapshots.hasValue);
        final first = service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.enable(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        final second = service.command(
          pluginId: "two",
          request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        final early = _success(_response(token: "early"));
        final late = _success(_response(token: "late"));
        (completionOrder ? secondResponse : firstResponse).complete(early);
        expect(await (completionOrder ? second : first), same(early));
        (completionOrder ? firstResponse : secondResponse).complete(late);
        expect(await (completionOrder ? first : second), same(late));
        expect(repository.mutationCalls, 2);
        expect(repository.loadCalls, 2);
        expect(_supportedResponse(service).snapshotToken, "authoritative");
      });
    }

    test("cubit overlaps through the real service without losing either acknowledgment", () async {
      final one = Completer<PluginManagementMutationResult>();
      final two = Completer<PluginManagementMutationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueLoad(_supported(_response(token: "authoritative")))
        ..queueMutation(one.future)
        ..queueMutation(two.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      final cubit = PluginManagementCubit(
        service: service,
        urlLauncher: _MockUrlLauncher(),
        textDrafts: textDraftsForTest(),
      );
      addTearDown(() async {
        await cubit.close();
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => cubit.state is PluginManagementReady);
      final first = cubit.enable(pluginId: "one");
      final second = cubit.enable(pluginId: "two");
      expect(repository.mutationCalls, 2);
      two.complete(_success(_response(token: "second-command")));
      await second;
      expect((cubit.state as PluginManagementReady).harnessActions.keys, ["one"]);
      one.complete(_success(_response(token: "stale-first-command")));
      await first;
      await _pump();
      final ready = cubit.state as PluginManagementReady;
      expect(ready.harnessActions, isEmpty);
      expect(ready.response.snapshotToken, "authoritative");
      expect(repository.loadCalls, 2);
    });

    test("a failed reconciliation retains its typed error without losing the acknowledgment", () async {
      final mutation = Completer<PluginManagementMutationResult>();
      final error = ApiError.dartHttpClient(TimeoutException("management refresh"));
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueLoad(_supported(_response(token: "intervening")))
        ..queueLoad(PluginManagementLoadResult.failure(error: error))
        ..queueLoad(_supported(_response(token: "recovered")))
        ..queueMutation(mutation.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);
      final command = service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.enable(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await service.refresh();
      final acknowledgment = _success(_response(token: "command-result"));
      mutation.complete(acknowledgment);
      expect(await command, same(acknowledgment));
      final retained = service.snapshots.value as PluginManagementLoadResultSupported;
      expect(retained.response.snapshotToken, "intervening");
      expect(retained.refreshError, same(error));
      await _pump();
      expect(repository.loadCalls, 3);
      connection.emitStale();
      await _waitFor(() => _supportedResponse(service).snapshotToken == "recovered");
      expect(repository.loadCalls, 4);
      expect(repository.mutationCalls, 1);
    });

    for (final invalidation in _ReconciliationInvalidation.values) {
      test("${invalidation.name} during reconciliation cannot release an old acknowledgment", () async {
        final mutation = Completer<PluginManagementMutationResult>();
        final reconciliation = Completer<PluginManagementLoadResult>();
        final repository = _FakePluginRepository()
          ..queueLoad(_supported(_response(token: "initial")))
          ..queueLoad(_supported(_response(token: "intervening")))
          ..queueLoad(reconciliation.future)
          ..queueMutation(mutation.future);
        final connection = _FakeConnectionService(initialStatus: _connected);
        final service = _pluginManagementService(
          pluginRepository: repository,
          connectionService: connection,
          productAnalyticsService: analytics,
        );
        addTearDown(() async {
          await service.onDispose();
          await connection.dispose();
        });
        await _waitFor(() => service.snapshots.hasValue);
        final command = service.command(
          pluginId: "one",
          request: const PluginLifecycleCommandRequest.enable(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        await service.refresh();
        mutation.complete(_success(_response(token: "command-result")));
        await _waitFor(() => repository.loadCalls == 3);

        switch (invalidation) {
          case _ReconciliationInvalidation.disconnect:
            connection.emitStatus(const ConnectionStatus.disconnected());
          case _ReconciliationInvalidation.reconnect:
            repository.queueLoad(_supported(_response(token: "reconnected")));
            connection
              ..emitStatus(const ConnectionStatus.disconnected())
              ..emitStatus(_connected);
          case _ReconciliationInvalidation.bridgeReplacement:
            repository.queueLoad(_supported(_response(token: "confirmed", bridgeId: "br_b")));
          case _ReconciliationInvalidation.disposal:
            unawaited(service.onDispose());
          case _ReconciliationInvalidation.unsupported:
            break;
        }
        await _pump();
        reconciliation.complete(switch (invalidation) {
          _ReconciliationInvalidation.bridgeReplacement => _supported(
            _response(token: "replacement", bridgeId: "br_b"),
          ),
          _ReconciliationInvalidation.unsupported => const PluginManagementLoadResult.unsupported(),
          _ => _supported(_response(token: "reconciled")),
        });
        expect(await command, isA<PluginManagementMutationResultUncertain>());
        expect(repository.mutationCalls, 1);
        switch (invalidation) {
          case _ReconciliationInvalidation.disconnect:
            expect(service.snapshots.value, isA<PluginManagementLoadResultLoading>());
          case _ReconciliationInvalidation.reconnect:
            await _waitFor(() => service.snapshots.value is PluginManagementLoadResultSupported);
            expect(_supportedResponse(service).snapshotToken, "reconnected");
          case _ReconciliationInvalidation.bridgeReplacement:
            expect(_supportedResponse(service).snapshotToken, "confirmed");
          case _ReconciliationInvalidation.disposal:
            expect(_supportedResponse(service).snapshotToken, "intervening");
          case _ReconciliationInvalidation.unsupported:
            expect(service.snapshots.value, isA<PluginManagementLoadResultUnsupported>());
        }
      });
    }

    test("disconnect during a mutation returns uncertain without publishing its response", () async {
      final mutation = Completer<PluginManagementMutationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueMutation(mutation.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final mutationFuture = service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.refresh(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      connection.emitStatus(const ConnectionStatus.connectionLost(config: _config));
      mutation.complete(_success(_response(token: "mutation")));

      expect(await mutationFuture, isA<PluginManagementMutationResultUncertain>());
      expect(service.snapshots.value, isA<PluginManagementLoadResultLoading>());
    });

    test("a stale rejection after reconnect becomes uncertain and awaits the authoritative refresh", () async {
      final mutation = Completer<PluginManagementMutationResult>();
      final reconnectRefresh = Completer<PluginManagementLoadResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial", bridgeId: "br_a")))
        ..queueLoad(reconnectRefresh.future)
        ..queueLoad(_supported(_response(token: "authoritative", bridgeId: "br_b")))
        ..queueMutation(mutation.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final mutationFuture = service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      connection
        ..emitStatus(const ConnectionStatus.connectionLost(config: _config))
        ..emitStatus(_connected);
      await _waitFor(() => repository.loadCalls == 2);
      mutation.complete(
        PluginManagementMutationResult.conflict(conflict: _conflict(const [PluginLifecycleConflictReason.busy])),
      );
      await _pump();
      reconnectRefresh.complete(_supported(_response(token: "reconnected", bridgeId: "br_b")));

      expect(await mutationFuture, isA<PluginManagementMutationResultUncertain>());
      expect(_supportedResponse(service).bridgeId, "br_b");
      expect(_supportedResponse(service).snapshotToken, "authoritative");
    });

    test("disconnect during a refresh fences its response", () async {
      final refresh = Completer<PluginManagementLoadResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueLoad(refresh.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final refreshFuture = service.refresh();
      await _waitFor(() => repository.loadCalls == 2);
      connection.emitStatus(const ConnectionStatus.connectionLost(config: _config));
      await _pump();
      refresh.complete(_supported(_response(token: "late")));
      await refreshFuture;

      expect(service.snapshots.value, isA<PluginManagementLoadResultLoading>());
    });

    test("repository uncertainty survives an active idle enabled snapshot", () async {
      final active = _response(token: "authoritative").copyWith(
        plugins: [_conflict(const []).current.copyWith(runtimeState: PluginRuntimeState.active)],
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueLoad(_supported(active))
        ..queueMutation(const PluginManagementMutationResult.uncertain());
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final result = await service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 20),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(result, isA<PluginManagementMutationResultUncertain>());
      expect(repository.loadCalls, 2);
      expect(_supportedResponse(service).snapshotToken, "authoritative");
    });

    test("a response for a different known bridge is fenced and refreshed", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "a", bridgeId: "br_a")))
        ..queueLoad(_supported(_response(token: "a2", bridgeId: "br_a")))
        ..queueMutation(_success(_response(token: "b", bridgeId: "br_b")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final result = await service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.refresh(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(result, isA<PluginManagementMutationResultUncertain>());
      expect(_supportedResponse(service).bridgeId, "br_a");
      expect(_supportedResponse(service).snapshotToken, "a2");
    });

    test("identity supersession fences every concurrently captured old-bridge mutation", () async {
      final firstMutation = Completer<PluginManagementMutationResult>();
      final secondMutation = Completer<PluginManagementMutationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "a", bridgeId: "br_a")))
        ..queueLoad(_supported(_response(token: "b1", bridgeId: "br_b")))
        ..queueLoad(_supported(_response(token: "b2", bridgeId: "br_b")))
        ..queueMutation(firstMutation.future)
        ..queueMutation(secondMutation.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final first = service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      final second = service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      firstMutation.complete(_success(_response(token: "unexpected-b", bridgeId: "br_b")));
      expect(await first, isA<PluginManagementMutationResultUncertain>());
      secondMutation.complete(_success(_response(token: "late-a", bridgeId: "br_a")));
      expect(await second, isA<PluginManagementMutationResultUncertain>());

      expect(repository.loadCalls, 3);
      expect(_supportedResponse(service).bridgeId, "br_b");
      expect(_supportedResponse(service).snapshotToken, "b2");
    });

    test("identity mismatch after an intervening GET still fences all captured responses", () async {
      final firstResponse = Completer<PluginManagementMutationResult>();
      final lateResponse = Completer<PluginManagementMutationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "initial")))
        ..queueLoad(_supported(_response(token: "intervening")))
        ..queueLoad(_supported(_response(token: "confirmed")))
        ..queueLoad(_supported(_response(token: "after-late")))
        ..queueMutation(firstResponse.future)
        ..queueMutation(lateResponse.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);
      final first = service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.enable(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      final late = service.command(
        pluginId: "two",
        request: const PluginLifecycleCommandRequest.enable(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await service.refresh();
      firstResponse.complete(_success(_response(token: "wrong-bridge", bridgeId: "br_b")));
      expect(await first, isA<PluginManagementMutationResultUncertain>());
      expect(_supportedResponse(service).snapshotToken, "confirmed");
      // Even when the clean GET restores br_a, this request's epoch is gone.
      lateResponse.complete(_success(_response(token: "old-br-a")));
      expect(await late, isA<PluginManagementMutationResultUncertain>());
      expect(_supportedResponse(service).snapshotToken, "after-late");
      expect(repository.loadCalls, 4);
      expect(repository.mutationCalls, 2);
    });

    test("offline mutations fail without dispatch", () async {
      final repository = _FakePluginRepository();
      final connection = _FakeConnectionService(initialStatus: const ConnectionStatus.disconnected());
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });

      final result = await service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.enable(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      expect(result, isA<PluginManagementMutationResultFailure>());
      expect(repository.mutationCalls, isZero);
    });
  });

  group("domain planning", () {
    late PluginManagementService service;
    late _FakeConnectionService connection;

    setUp(() {
      connection = _FakeConnectionService(initialStatus: const ConnectionStatus.disconnected());
      service = _pluginManagementService(
        pluginRepository: _FakePluginRepository(),
        connectionService: connection,
        productAnalyticsService: analytics,
      );
    });

    tearDown(() async {
      await service.onDispose();
      await connection.dispose();
    });

    test("no-timeout intent maps to canonical zero", () {
      const input = PluginManagementIdleTimeoutInput.noTimeout();

      expect(
        service.planApplyAllIdleTimeout(input: input),
        isA<PluginManagementCommandPlanRequest>().having(
          (plan) => plan.request,
          "request",
          const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0),
        ),
      );
      expect(
        service.planSetIdleTimeoutOverride(pluginId: "one", input: input),
        isA<PluginManagementCommandPlanRequest>().having(
          (plan) => plan.request,
          "request",
          const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 0),
        ),
      );
    });

    test("custom timeout accepts only trimmed strictly positive integers", () {
      expect(
        service.planApplyAllIdleTimeout(
          input: const PluginManagementIdleTimeoutInput.custom(input: " 15 "),
        ),
        isA<PluginManagementCommandPlanRequest>().having(
          (plan) => plan.request,
          "request",
          const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 15),
        ),
      );
      expect(
        service.planSetIdleTimeoutOverride(
          pluginId: "one",
          input: const PluginManagementIdleTimeoutInput.custom(input: "\t20\n"),
        ),
        isA<PluginManagementCommandPlanRequest>().having(
          (plan) => plan.request,
          "request",
          const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 20),
        ),
      );

      for (final value in ["", " ", "not a number", "1.5", "0", " 0 ", "-5", " -5 "]) {
        final input = PluginManagementIdleTimeoutInput.custom(input: value);
        expect(
          service.planApplyAllIdleTimeout(input: input),
          isA<PluginManagementCommandPlanInvalidInput>(),
          reason: "apply-all should reject '$value'",
        );
        expect(
          service.planSetIdleTimeoutOverride(pluginId: "one", input: input),
          isA<PluginManagementCommandPlanInvalidInput>(),
          reason: "override should reject '$value'",
        );
      }
    });

    test("clear override remains a distinct inheritance request", () {
      expect(
        service.planClearIdleTimeoutOverride(pluginId: "one"),
        isA<PluginManagementCommandPlanRequest>().having(
          (plan) => plan.request,
          "request",
          const PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "one"),
        ),
      );
    });

    test("force assessment requires a non-empty set of only forceable reasons", () {
      final forceable = service.assessForce(
        conflict: _conflict(const [
          PluginLifecycleConflictReason.inFlight,
          PluginLifecycleConflictReason.busy,
          PluginLifecycleConflictReason.workStateUnknown,
        ]),
        action: PluginManagementForceAction.restart,
      );
      expect(
        forceable,
        isA<PluginManagementForceAssessmentRequiresConfirmation>().having(
          (assessment) => assessment.request,
          "request",
          const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.force),
        ),
      );

      for (final reasons in <List<PluginLifecycleConflictReason>>[
        const [],
        const [PluginLifecycleConflictReason.transitioning],
        const [PluginLifecycleConflictReason.notEnabled],
        const [PluginLifecycleConflictReason.unsupported],
        const [PluginLifecycleConflictReason.unknown],
        const [PluginLifecycleConflictReason.busy, PluginLifecycleConflictReason.unknown],
      ]) {
        expect(
          service.assessForce(
            conflict: _conflict(reasons),
            action: PluginManagementForceAction.disable,
          ),
          isA<PluginManagementForceAssessmentNotForceable>(),
        );
      }
    });
  });

  test("disposal cancels triggers and fences an active load", () async {
    final activeLoad = Completer<PluginManagementLoadResult>();
    final repository = _FakePluginRepository()..queueLoad(activeLoad.future);
    final connection = _FakeConnectionService(initialStatus: _connected);
    final service = _pluginManagementService(
      pluginRepository: repository,
      connectionService: connection,
      productAnalyticsService: analytics,
    );
    await _waitFor(() => repository.loadCalls == 1);

    final snapshotsDone = expectLater(service.snapshots, emitsDone);
    final disposal = service.onDispose();
    activeLoad.complete(_supported(_response(token: "late")));
    await disposal;
    connection
      ..emitStale()
      ..emitManagementChanged(snapshotToken: "other")
      ..emitStatus(_connected);
    await _pump();

    await snapshotsDone;
    expect(repository.loadCalls, 1);
    await connection.dispose();
  });

  group("install progress", () {
    test("tracks phases per plugin and drops the entry on a terminal event", () async {
      final repository = _FakePluginRepository()..queueLoad(_supported(_response(token: "one")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.downloading, percent: 30);
      await _pump();
      expect(
        service.installStates.value,
        const {
          "codex": PluginInstallState.inProgress(
            progress: PluginInstallProgress.downloading(
              percent: 30,
              receivedBytes: null,
              totalBytes: null,
            ),
          ),
        },
      );

      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.extracting);
      await _pump();
      expect(
        service.installStates.value,
        const {
          "codex": PluginInstallState.inProgress(
            progress: PluginInstallProgress.extracting(),
          ),
        },
      );

      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.completed);
      await _pump();
      expect(service.installStates.value, isEmpty);
      // The terminal outcome does not itself refresh; the bridge's snapshot
      // invalidation does, exactly as for any other management change.
      expect(repository.loadCalls, 1);
      // This surface only watched the install, so it is not its outcome to
      // report — otherwise the metric would count surfaces, not installs.
      expect(reportedEvents, isEmpty);
    });

    test("authentication-required setup clears a stale install failure without starting login", () async {
      final missing = _conflict([]).current
          .copyWith(setup: _conflict([]).current.setup.copyWith(state: PluginSetupState.runtimeMissing));
      final loginRequired = missing.copyWith(
        setup: missing.setup.copyWith(state: PluginSetupState.authenticationRequired),
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one").copyWith(plugins: [missing])))
        ..queueLoad(_supported(_response(token: "two").copyWith(plugins: [loginRequired])));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);
      connection.emitInstallProgress(pluginId: "one", phase: PluginInstallPhase.failed);
      await _pump();
      expect(service.installStates.value["one"], const PluginInstallState.failed());

      await service.refresh();
      await _pump();
      expect(service.installStates.value, isEmpty);
      expect(service.authenticationChallenges.value, isEmpty);
      expect(reportedEvents, isEmpty);
    });

    test("an install the bridge reports running shows in progress until a snapshot reports it idle", () async {
      final missing = _conflict([]).current
          .copyWith(setup: _conflict([]).current.setup.copyWith(state: PluginSetupState.runtimeMissing));
      final installing = missing.copyWith(installActivity: PluginInstallActivity.inProgress);
      final ready = missing.copyWith(setup: missing.setup.copyWith(state: PluginSetupState.ready));
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one").copyWith(plugins: [installing])))
        ..queueLoad(_supported(_response(token: "two").copyWith(plugins: [installing])))
        ..queueLoad(_supported(_response(token: "three").copyWith(plugins: [ready])));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);
      await _pump();
      // A startup upgrade that began before this app connected: no progress
      // event arrived, only the management row says so.
      expect(
        service.installStates.value["one"],
        const PluginInstallState.inProgress(
          progress: PluginInstallProgress.unknown(),
        ),
      );

      connection.emitInstallProgress(pluginId: "one", phase: PluginInstallPhase.extracting);
      await _pump();
      await service.refresh();
      await _pump();
      expect(
        service.installStates.value["one"],
        const PluginInstallState.inProgress(
          progress: PluginInstallProgress.extracting(),
        ),
        reason: "the row never replaces progress this connection saw",
      );

      // The terminal event was missed; the idle row still ends the install.
      await service.refresh();
      await _pump();
      expect(service.installStates.value, isEmpty);
      expect(reportedEvents, isEmpty);
    });

    test("a client that joined mid-download takes the bytes from the snapshot", () async {
      const snapshotProgress = PluginInstallProgress.downloading(
        percent: 12,
        receivedBytes: 20000000,
        totalBytes: 164000000,
      );
      final missing = _conflict([]).current
          .copyWith(setup: _conflict([]).current.setup.copyWith(state: PluginSetupState.runtimeMissing));
      final installing = missing.copyWith(
        installActivity: PluginInstallActivity.inProgress,
        installProgress: snapshotProgress,
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one").copyWith(plugins: [installing])))
        ..queueLoad(_supported(_response(token: "two").copyWith(plugins: [installing])));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);
      await _pump();
      expect(
        service.installStates.value["one"],
        const PluginInstallState.inProgress(progress: snapshotProgress),
      );

      connection.emitInstallProgress(pluginId: "one", phase: PluginInstallPhase.verifying);
      await _pump();
      await service.refresh();
      await _pump();
      expect(
        service.installStates.value["one"],
        const PluginInstallState.inProgress(
          progress: PluginInstallProgress.verifying(),
        ),
        reason: "the snapshot never replaces a progress event",
      );
    });

    test("an install this app started ends on an idle row when its terminal event is missed", () async {
      final missing = _conflict([]).current
          .copyWith(setup: _conflict([]).current.setup.copyWith(state: PluginSetupState.runtimeMissing));
      final installing = missing.copyWith(installActivity: PluginInstallActivity.inProgress);
      final ready = missing.copyWith(setup: missing.setup.copyWith(state: PluginSetupState.ready));
      final mutation = Completer<PluginManagementMutationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one").copyWith(plugins: [missing])))
        ..queueMutation(mutation.future)
        ..queueLoad(_supported(_response(token: "two").copyWith(plugins: [missing])))
        ..queueLoad(_supported(_response(token: "three").copyWith(plugins: [installing])))
        ..queueLoad(_supported(_response(token: "four").copyWith(plugins: [ready])));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final command = service.command(
        pluginId: "one",
        request: const PluginLifecycleCommandRequest.install(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await _pump();
      // An idle row read before the bridge admitted the install keeps the tap's busy row.
      await service.refresh();
      await _pump();
      expect(service.installStates.value["one"], isA<PluginInstallInProgress>());
      mutation.complete(_success(_response(token: "accepted").copyWith(plugins: [installing])));
      await command;
      await _pump();
      expect(service.installStates.value["one"], isA<PluginInstallInProgress>());

      // The terminal event never arrives; the idle row ends the install.
      await service.refresh();
      await _pump();
      expect(service.installStates.value, isEmpty);
    });

    test("rows from an older bridge without install activity leave a tracked install alone", () async {
      final missing = _conflict([]).current.copyWith(
        setup: _conflict([]).current.setup.copyWith(state: PluginSetupState.runtimeMissing),
        installActivity: null,
      );
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one").copyWith(plugins: [missing])))
        ..queueLoad(_supported(_response(token: "two").copyWith(plugins: [missing])));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);
      await _pump();
      connection.emitInstallProgress(pluginId: "one", phase: PluginInstallPhase.extracting);
      await _pump();
      await service.refresh();
      await _pump();
      expect(
        service.installStates.value["one"],
        const PluginInstallState.inProgress(
          progress: PluginInstallProgress.extracting(),
        ),
      );
    });

    test("failed installs replay, survive missing snapshots, recover, and reset on disconnect", () async {
      final missing = _conflict([]).current
          .copyWith(setup: _conflict([]).current.setup.copyWith(state: PluginSetupState.runtimeMissing));
      final ready = missing.copyWith(setup: missing.setup.copyWith(state: PluginSetupState.ready));
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one").copyWith(plugins: [missing])))
        ..queueLoad(_supported(_response(token: "two").copyWith(plugins: [missing])))
        ..queueLoad(_supported(_response(token: "three").copyWith(plugins: [ready])));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);
      connection.emitInstallProgress(pluginId: "one", phase: PluginInstallPhase.failed);
      await _pump();
      expect((await service.installStates.first)["one"], const PluginInstallState.failed());
      final emittedStates = <Map<String, PluginInstallState>>[];
      final subscription = service.installStates.listen(emittedStates.add);
      addTearDown(subscription.cancel);
      await _pump();
      emittedStates.clear();

      await service.refresh();
      await _pump();
      expect(service.installStates.value["one"], const PluginInstallState.failed());
      expect(emittedStates, isEmpty, reason: "An unchanged snapshot is not an install-state update.");
      await service.refresh();
      await _pump();
      expect(service.installStates.value, isEmpty);
      expect(emittedStates, [<String, PluginInstallState>{}], reason: "Ready recovery publishes the cleared failure.");
      connection.emitInstallProgress(pluginId: "one", phase: PluginInstallPhase.failed);
      await _pump();
      connection.emitInstallProgress(pluginId: "one", phase: PluginInstallPhase.downloading, percent: 10);
      await _pump();
      expect(service.installStates.value["one"], isA<PluginInstallInProgress>());
      connection.emitInstallProgress(pluginId: "one", phase: PluginInstallPhase.failed);
      await _pump();
      connection.emitStatus(const ConnectionStatus.disconnected());
      await _pump();
      expect(service.installStates.value, isEmpty);
      expect(reportedEvents, isEmpty);
    });

    for (final response in [
      _success(_response(token: "accepted")),
      const PluginManagementMutationResult.uncertain(),
      PluginManagementMutationResult.failure(error: ApiError.generic()),
    ]) {
      for (final terminal in [PluginInstallPhase.failed, PluginInstallPhase.completed]) {
        test("early $terminal survives ${response.runtimeType} and retry clears failure", () async {
          final mutation = Completer<PluginManagementMutationResult>();
          final repository = _FakePluginRepository()
            ..queueLoad(_supported(_response(token: "one")))
            ..queueMutation(mutation.future)
            ..queueMutation(const PluginManagementMutationResult.uncertain())
            ..queueLoad(_supported(_response(token: "two")))
            ..queueLoad(_supported(_response(token: "three")));
          final connection = _FakeConnectionService(initialStatus: _connected);
          final service = _pluginManagementService(
            pluginRepository: repository,
            connectionService: connection,
            productAnalyticsService: analytics,
          );
          addTearDown(() async {
            await service.onDispose();
            await connection.dispose();
          });
          await _waitFor(() => service.snapshots.hasValue);
          final command = service.command(
            pluginId: "codex",
            request: const PluginLifecycleCommandRequest.install(),
            computer: const OnlyComputer(bridgeId: "bridge"),
          );
          connection.emitInstallProgress(pluginId: "codex", phase: terminal);
          await _pump();
          if (terminal == PluginInstallPhase.failed) {
            expect(service.installStates.value["codex"], const PluginInstallState.failed());
          }
          mutation.complete(response);
          await command;
          await _pump();
          expect(
            service.installStates.value["codex"],
            terminal == PluginInstallPhase.failed ? const PluginInstallState.failed() : null,
          );
          expect(reportedEvents.single.parameters, {"outcome": terminal.name});
          if (terminal == PluginInstallPhase.failed) {
            final retry = service.command(
              pluginId: "codex",
              request: const PluginLifecycleCommandRequest.install(),
              computer: const OnlyComputer(bridgeId: "bridge"),
            );
            expect(service.installStates.value["codex"], isA<PluginInstallInProgress>());
            await retry;
            expect(reportedEvents, hasLength(1));
          }
        });
      }
    }

    test("reports the outcome only for an install this app started", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one")))
        ..queueMutation(_success(_response(token: "one")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      // An install another surface started is watched but never reported.
      connection.emitInstallProgress(pluginId: "opencode", phase: PluginInstallPhase.downloading, percent: 5);
      await _pump();
      connection.emitInstallProgress(pluginId: "opencode", phase: PluginInstallPhase.failed);
      await _pump();
      expect(reportedEvents, isEmpty);

      await service.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.install(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.downloading, percent: 5);
      await _pump();
      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.failed);
      await _pump();

      // Bounded and identity-free: only the outcome crosses the wire.
      expect(reportedEvents.single, isA<HarnessInstallFinishedEvent>());
      expect(reportedEvents.single.parameters, {"outcome": "failed"});
      expect(reportedEvents.single.wireName, "harness_install_finished");
    });

    test("an install that settles before its command returns still reports once", () async {
      final mutation = Completer<PluginManagementMutationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one")))
        ..queueMutation(mutation.future);
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final command = service.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.install(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      // The row is busy from the tap, before any progress event arrives.
      await _pump();
      expect(service.installStates.value.containsKey("codex"), isTrue);

      // A cached install can finish inside the request round trip.
      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.completed);
      await _pump();
      expect(reportedEvents, isEmpty);

      mutation.complete(_success(_response(token: "one")));
      await command;
      await _pump();

      expect(reportedEvents.single.parameters, {"outcome": "completed"});
      expect(service.installStates.value, isEmpty);
    });

    test("the row stays busy from acceptance until the first progress event", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one")))
        ..queueMutation(_success(_response(token: "one")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      await service.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.install(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await _pump();

      // Accepted, but the bridge has not reported a phase yet: the harness must
      // still read as installing so the row cannot be tapped again.
      expect(service.installStates.value.containsKey("codex"), isTrue);

      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.downloading, percent: 5);
      await _pump();
      expect(
        service.installStates.value["codex"],
        const PluginInstallState.inProgress(
          progress: PluginInstallProgress.downloading(
            percent: 5,
            receivedBytes: null,
            totalBytes: null,
          ),
        ),
      );

      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.completed);
      await _pump();
      expect(service.installStates.value, isEmpty);
    });

    test("a reconnect during an unresolved install command leaves no busy row", () async {
      final mutation = Completer<PluginManagementMutationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one")))
        ..queueMutation(mutation.future)
        ..queueLoad(_supported(_response(token: "two")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final command = service.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.install(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await _pump();
      expect(service.installStates.value.containsKey("codex"), isTrue);

      connection.emitStatus(const ConnectionStatus.disconnected());
      await _pump();
      expect(service.installStates.value, isEmpty);

      // The orphaned command resolving later must not resurrect the row.
      mutation.complete(_success(_response(token: "one")));
      await command;
      await _pump();

      expect(service.installStates.value, isEmpty);
      expect(reportedEvents, isEmpty);
    });

    test("an uncertain install keeps the busy row and still reports its outcome", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one")))
        ..queueMutation(const PluginManagementMutationResult.uncertain())
        ..queueLoad(_supported(_response(token: "two")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      await service.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.install(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await _pump();

      // The command may still have reached the bridge, so Install must not
      // become tappable and start a second download.
      expect(service.installStates.value.containsKey("codex"), isTrue);

      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.completed);
      await _pump();

      expect(service.installStates.value, isEmpty);
      expect(reportedEvents.single.parameters, {"outcome": "completed"});
    });

    test("an uncertain response still settles an install that finished during the request", () async {
      final mutation = Completer<PluginManagementMutationResult>();
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one")))
        ..queueMutation(mutation.future)
        ..queueLoad(_supported(_response(token: "two")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      final command = service.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.install(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      // The install completes while the response is still in flight, and the
      // response then comes back uncertain: the terminal event is proof the
      // bridge ran it, so the row must not stay blocked until a reconnect.
      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.completed);
      await _pump();
      mutation.complete(const PluginManagementMutationResult.uncertain());
      await command;
      await _pump();

      expect(service.installStates.value, isEmpty);
      expect(reportedEvents.single.parameters, {"outcome": "completed"});
    });

    test("a rejected install command never claims a later install", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one")))
        ..queueMutation(PluginManagementMutationResult.failure(error: ApiError.generic()));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);

      await service.command(
        pluginId: "codex",
        request: const PluginLifecycleCommandRequest.install(),
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await _pump();

      // A rejected command must also release the busy row, or Install could
      // never be retried.
      expect(service.installStates.value, isEmpty);

      // The bridge never accepted it, so a later install of the same harness
      // (started elsewhere) is not this app's outcome.
      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.downloading, percent: 5);
      await _pump();
      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.completed);
      await _pump();

      expect(reportedEvents, isEmpty);
    });

    test("a reconnect clears progress that belonged to the previous connection", () async {
      final repository = _FakePluginRepository()
        ..queueLoad(_supported(_response(token: "one")))
        ..queueLoad(_supported(_response(token: "two")));
      final connection = _FakeConnectionService(initialStatus: _connected);
      final service = _pluginManagementService(
        pluginRepository: repository,
        connectionService: connection,
        productAnalyticsService: analytics,
      );
      addTearDown(() async {
        await service.onDispose();
        await connection.dispose();
      });
      await _waitFor(() => service.snapshots.hasValue);
      connection.emitInstallProgress(pluginId: "codex", phase: PluginInstallPhase.downloading, percent: 10);
      await _pump();
      expect(service.installStates.value, isNotEmpty);

      connection.emitStatus(const ConnectionStatus.disconnected());
      await _pump();

      expect(service.installStates.value, isEmpty);
    });
  });
}

const _config = ServerConnectionConfig(relayUrl: "relay.example.com", authToken: null, bridgeId: null);
const _health = HealthResponse(healthy: true, version: "test", filesystemAccessDegraded: false);
const _connected = ConnectionStatus.connected(config: _config, health: _health);

PluginManagementResponse _response({
  required String token,
  String bridgeId = "br_a",
  int timeout = 10,
}) {
  return PluginManagementResponse(
    snapshotToken: token,
    bridgeId: bridgeId,
    defaultPluginId: "one",
    defaultIdleTimeoutMins: timeout,
    plugins: const [],
  );
}

PluginManagementLoadResult _supported(PluginManagementResponse response) {
  return PluginManagementLoadResult.supported(response: response, refreshError: null);
}

PluginManagementMutationResult _success(PluginManagementResponse response) {
  return PluginManagementMutationResult.success(response: response);
}

PluginLifecycleConflict _conflict(List<PluginLifecycleConflictReason> reasons) {
  return PluginLifecycleConflict(
    pluginId: "one",
    reasons: reasons,
    current: const PluginManagementMetadata(
      setup: PluginSetupMetadata(
        id: "one",
        displayName: "One",
        state: PluginSetupState.ready,
        runtimeVersion: null,
        newerRuntimeVersion: null,
        actionHint: null,
      ),
      runtimeState: PluginRuntimeState.dormant,
      workState: PluginManagementWorkState.idle,
      installActivity: PluginInstallActivity.idle,
      installProgress: null,
      idleTimeoutMins: 10,
      hasIdleTimeoutOverride: false,
      managementCapabilities: {
        PluginManagementCapability.lifecycle,
        PluginManagementCapability.setupRefresh,
        PluginManagementCapability.idleTimeout,
      },
      mcpScopes: null,
      actionHint: null,
      failureReason: null,
      accountsSupport: null,
      accountDefaultName: null,
      accountRemovalNotice: null,
      computerAccountEmail: null,
    ),
  );
}

PluginManagementResponse _supportedResponse(PluginManagementService service) {
  return (service.snapshots.value as PluginManagementLoadResultSupported).response;
}

Future<void> _pump() => Future<void>.delayed(Duration.zero);

Future<void> _waitFor(bool Function() predicate) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (predicate()) return;
    await _pump();
  }
  throw StateError("condition was not reached");
}

class _FakePluginRepository() implements PluginRepository {
  final Queue<Future<PluginManagementLoadResult>> _loads = Queue();
  final Queue<Future<PluginManagementMutationResult>> _mutations = Queue();
  final Queue<Future<PluginAuthenticationStartResult>> _authenticationStarts = Queue();
  final Queue<Future<PluginAuthenticationCancelResult>> _authenticationCancels = Queue();
  final Queue<Future<PluginAuthenticationContinuationResult>> _authenticationContinuations = Queue();
  final List<Uri> authenticationRedirects = [];
  final List<String> authenticationCodes = [];
  int authenticationStartCalls = 0;
  int useCodeCalls = 0;

  /// What the bridge answers a switch to a code; one from before it has no such route.
  Future<PluginAuthenticationStartResult> useCodeResult = Future.value(
    const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.notFound()),
  );
  int loadCalls = 0;
  int mutationCalls = 0;
  int authenticationCancelCalls = 0;

  void queueLoad(FutureOr<PluginManagementLoadResult> result) {
    _loads.add(Future<PluginManagementLoadResult>.value(result));
  }

  void queueMutation(FutureOr<PluginManagementMutationResult> result) {
    _mutations.add(Future<PluginManagementMutationResult>.value(result));
  }

  void queueAuthenticationStart(FutureOr<PluginAuthenticationStartResult> result) {
    _authenticationStarts.add(Future<PluginAuthenticationStartResult>.value(result));
  }

  void queueAuthenticationCancel(FutureOr<PluginAuthenticationCancelResult> result) {
    _authenticationCancels.add(Future<PluginAuthenticationCancelResult>.value(result));
  }

  void queueAuthenticationContinuation(FutureOr<PluginAuthenticationContinuationResult> result) {
    _authenticationContinuations.add(Future<PluginAuthenticationContinuationResult>.value(result));
  }

  @override
  Future<PluginAuthenticationContinuationResult> submitAuthenticationRedirect({
    required OnlyComputer computer,
    required String pluginId,
    required Uri redirectUri,
  }) {
    authenticationRedirects.add(redirectUri);
    return _authenticationContinuations.removeFirst();
  }

  @override
  Future<PluginAuthenticationContinuationResult> submitAuthenticationCode({
    required OnlyComputer computer,
    required String pluginId,
    required String code,
  }) {
    authenticationCodes.add(code);
    return _authenticationContinuations.removeFirst();
  }

  @override
  Future<PluginAuthenticationStartResult> startAuthentication({
    required OnlyComputer computer,
    required String pluginId,
    required PluginAuthenticationTarget target,
  }) {
    authenticationStartCalls++;
    return _authenticationStarts.removeFirst();
  }

  @override
  Future<PluginAuthenticationStartResult> useAuthenticationCode({
    required OnlyComputer computer,
    required String pluginId,
  }) {
    useCodeCalls++;
    return useCodeResult;
  }

  @override
  Future<PluginAuthenticationCancelResult> cancelAuthentication({
    required OnlyComputer computer,
    required String pluginId,
  }) {
    authenticationCancelCalls++;
    return _authenticationCancels.removeFirst();
  }

  @override
  Future<PluginManagementLoadResult> getManagement() {
    loadCalls++;
    if (_loads.isEmpty) throw StateError("No queued management load");
    return _loads.removeFirst();
  }

  @override
  Future<PluginManagementMutationResult> command({
    required OnlyComputer computer,
    required String pluginId,
    required PluginLifecycleCommandRequest request,
  }) {
    return _nextMutation();
  }

  @override
  Future<PluginManagementMutationResult> updateIdleTimeout({
    required OnlyComputer computer,
    required PluginIdleTimeoutUpdateRequest request,
  }) {
    return _nextMutation();
  }

  Future<PluginManagementMutationResult> _nextMutation() {
    mutationCalls++;
    if (_mutations.isEmpty) throw StateError("No queued management mutation");
    return _mutations.removeFirst();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeConnectionService({required ConnectionStatus initialStatus}) implements ConnectionService {
  final BehaviorSubject<ConnectionStatus> _statuses = BehaviorSubject.seeded(initialStatus);
  final StreamController<SseEvent> _events = StreamController.broadcast();
  final StreamController<void> _stale = StreamController.broadcast();

  @override
  ConnectionStatus get currentStatus => _statuses.value;

  @override
  ValueStream<ConnectionStatus> get status => _statuses.stream;

  @override
  Stream<SseEvent> get events => _events.stream;

  @override
  Stream<void> get dataMayBeStale => _stale.stream;

  void emitStatus(ConnectionStatus status) => _statuses.add(status);

  void emitStale() => _stale.add(null);

  void emitManagementChanged({required String snapshotToken}) {
    _events.add(
      SseEvent(
        data: SesoriSseEvent.pluginManagementChanged(snapshotToken: snapshotToken),
      ),
    );
  }

  void emitInstallProgress({
    required String pluginId,
    required PluginInstallPhase phase,
    int? percent,
  }) {
    _events.add(
      SseEvent(
        data: SesoriSseEvent.pluginInstallProgress(
          pluginId: pluginId,
          phase: phase,
          percent: percent,
          receivedBytes: null,
          totalBytes: null,
          message: null,
        ),
      ),
    );
  }

  void emitAuthenticationProgress({required String pluginId, required PluginAuthenticationProgress progress}) {
    _events.add(
      SseEvent(
        data: SesoriSseEvent.pluginAuthenticationProgress(pluginId: pluginId, progress: progress),
      ),
    );
  }

  @override
  Future<void> dispose() async {
    await Future.wait([_statuses.close(), _events.close(), _stale.close()]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
