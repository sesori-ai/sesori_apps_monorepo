import "dart:async";

import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:get_it/get_it.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/routing/app_router.dart";
import "package:sesori_mobile/features/settings/harnesses_settings_screen.dart";
import "package:sesori_mobile/features/settings/settings_screen.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/test_helpers.dart";

class _MockPluginManagementService() extends Mock implements PluginManagementService {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockUrlLauncher() extends Mock implements UrlLauncher;

const _managed = PluginManagementMetadata(
  setup: PluginSetupMetadata(
    id: "future-harness",
    displayName: "Future Harness",
    state: PluginSetupState.ready,
    runtimeVersion: "9.8.7",
    newerRuntimeVersion: null,
    actionHint: null,
  ),
  runtimeState: PluginRuntimeState.active,
  workState: PluginManagementWorkState.idle,
  installActivity: PluginInstallActivity.idle,
  installProgress: null,
  idleTimeoutMins: 20,
  hasIdleTimeoutOverride: true,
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
);

const _externalOpenCode = PluginManagementMetadata(
  setup: PluginSetupMetadata(
    id: "opencode",
    displayName: "OpenCode",
    state: PluginSetupState.ready,
    runtimeVersion: null,
    newerRuntimeVersion: null,
    actionHint: "Run login if requests fail.",
  ),
  runtimeState: PluginRuntimeState.active,
  workState: PluginManagementWorkState.idle,
  installActivity: PluginInstallActivity.idle,
  installProgress: null,
  idleTimeoutMins: 0,
  hasIdleTimeoutOverride: false,
  managementCapabilities: {PluginManagementCapability.setupRefresh},
  mcpScopes: null,
  actionHint: null,
  failureReason: null,
  accountsSupport: null,
  accountDefaultName: null,
  accountRemovalNotice: null,
  computerAccountEmail: null,
);

const _authenticationRequired = PluginManagementMetadata(
  setup: PluginSetupMetadata(
    id: "codex",
    displayName: "Codex",
    state: PluginSetupState.authenticationRequired,
    runtimeVersion: "0.42.0",
    newerRuntimeVersion: null,
    actionHint: "Log in to continue.",
  ),
  runtimeState: PluginRuntimeState.blocked,
  workState: PluginManagementWorkState.idle,
  installActivity: PluginInstallActivity.idle,
  installProgress: null,
  authenticationState: PluginAuthenticationState.idle,
  idleTimeoutMins: 0,
  hasIdleTimeoutOverride: false,
  managementCapabilities: {PluginManagementCapability.authentication},
  mcpScopes: null,
  actionHint: "Log in to continue.",
  failureReason: null,
  accountsSupport: null,
  accountDefaultName: null,
  accountRemovalNotice: null,
  computerAccountEmail: null,
);

const _response = PluginManagementResponse(
  snapshotToken: "snapshot-1",
  bridgeId: "bridge-1",
  defaultPluginId: "opencode",
  defaultIdleTimeoutMins: 10,
  plugins: [_externalOpenCode, _managed],
);

const _conflict = PluginLifecycleConflict(
  pluginId: "future-harness",
  reasons: [PluginLifecycleConflictReason.busy],
  current: _managed,
);

Widget _app({String initialLocation = "/settings/harnesses"}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRouteDef.sesori.path,
        builder: (_, _) => const Scaffold(body: Text("home-route")),
      ),
      ..._signedInRoutes().map(
        (route) => route is GoRoute && route.path == AppRouteDef.settings.path
            ? GoRoute(
                path: route.path,
                routes: route.routes,
                builder: (_, _) => const Scaffold(body: Text("settings-ancestor")),
              )
            : route,
      ),
    ],
  );
  return MultiBlocProvider(
    providers: [
      BlocProvider<ConnectionOverlayCubit>.value(value: StubConnectionOverlayCubit()),
      BlocProvider(create: (_) => testBridgeKindCubit(kind: null)),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

/// The app's real route table with a stand-in for whatever screen raises
/// harness settings — the new-session harness menu in production. Exercises the
/// close button's pop branch, which `_app` (mounted at the router root) cannot.
Widget _appPushedFromOpener({
  HarnessSettingsPresentation presentation = HarnessSettingsPresentation.modal,
  String openerPath = "/opener",
  bool throughSettings = false,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: openerPath,
    routes: [
      GoRoute(
        path: openerPath,
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => context.pushRoute(
              throughSettings ? const AppRoute.settings() : AppRoute.settingsHarnesses(presentation: presentation),
            ),
            child: const Text("open-harnesses"),
          ),
        ),
      ),
      GoRoute(
        path: AppRouteDef.sesori.path,
        builder: (context, state) => const Scaffold(body: Text("home-route")),
      ),
      ..._signedInRoutes().map(
        (route) => throughSettings && route is GoRoute && route.path == AppRouteDef.settings.path
            ? GoRoute(
                path: route.path,
                routes: route.routes,
                builder: (context, _) => Scaffold(
                  body: TextButton(
                    onPressed: () => context.pushRoute(AppRoute.settingsHarnesses(presentation: presentation)),
                    child: const Text("settings-open-harnesses"),
                  ),
                ),
              )
            : route,
      ),
    ],
  );

  return MultiBlocProvider(
    providers: [
      BlocProvider<ConnectionOverlayCubit>.value(value: StubConnectionOverlayCubit()),
      BlocProvider(create: (_) => testBridgeKindCubit(kind: null)),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _openRow(WidgetTester tester, String key) async {
  if (find.byKey(Key(key)).evaluate().isEmpty && !key.contains("default_timeout")) {
    final pluginId = key.substring(key.lastIndexOf("_") + 1);
    await _showDetail(tester, pluginId);
  }
  final row = find.byKey(Key(key));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

Finder _switchFor(String pluginId) => find.byKey(Key("harness_management_enabled_$pluginId"));

Future<void> _showDetail(WidgetTester tester, String pluginId) async {
  if (find.byType(HarnessSettingsDetailView).evaluate().isNotEmpty) {
    if (tester.widget<HarnessSettingsDetailView>(find.byType(HarnessSettingsDetailView)).pluginId == pluginId) return;
    GoRouter.of(tester.element(find.byType(HarnessSettingsDetailView))).pop();
    await tester.pumpAndSettle();
  }
  final row = find.byKey(Key("harnesses_card_$pluginId"));
  await tester.ensureVisible(row);
  await tester.tap(find.descendant(of: row, matching: find.byType(Text)).first);
  await tester.pumpAndSettle();
}

Finder _timeoutField() => find.descendant(
  of: find.byKey(const Key("harness_management_timeout_input")),
  matching: find.byType(TextFormField),
);

Finder _pastedCodeField() => find.descendant(
  of: find.byKey(const Key("harness_authentication_code_input")),
  matching: find.byType(TextFormField),
);

int? _timeoutMinutes(PluginManagementIdleTimeoutInput input) => switch (input) {
  PluginManagementIdleTimeoutInputNoTimeout() => 0,
  PluginManagementIdleTimeoutInputCustom(:final input) => switch (int.tryParse(input.trim())) {
    final minutes? when minutes > 0 => minutes,
    _ => null,
  },
};

void main() {
  late _MockPluginManagementService service;
  late BehaviorSubject<PluginManagementLoadResult> snapshots;
  late BehaviorSubject<Map<String, PluginInstallState>> installStates;
  late BehaviorSubject<Map<String, PluginAuthenticationChallenge>> authenticationChallenges;
  late StreamController<PluginAuthenticationTerminalUpdate> authenticationTerminal;
  late BehaviorSubject<Map<String, PluginAuthenticationBrowserState>> authenticationBrowserStates;
  late _MockUrlLauncher urlLauncher;

  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(const PluginLifecycleCommandRequest.enable());
    registerFallbackValue(const PluginAuthenticationTarget.computer());
    registerFallbackValue(const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 10));
    registerFallbackValue(const PluginManagementIdleTimeoutInput.noTimeout());
    registerFallbackValue(_conflict);
    registerFallbackValue(PluginManagementForceAction.disable);
    registerFallbackValue(Uri.parse("https://example.com"));
    registerFallbackValue(UrlLaunchMode.externalApp);
  });

  setUp(() async {
    await GetIt.instance.reset();
    service = _MockPluginManagementService();
    urlLauncher = _MockUrlLauncher();
    snapshots = BehaviorSubject();
    installStates = BehaviorSubject.seeded(const {});
    authenticationChallenges = BehaviorSubject.seeded(const {});
    authenticationTerminal = StreamController.broadcast(sync: true);
    authenticationBrowserStates = BehaviorSubject.seeded(const {}, sync: true);
    when(() => service.snapshots).thenAnswer((_) => snapshots.stream);
    when(() => service.signsInComputer(pluginId: any(named: "pluginId"))).thenReturn(false);
    when(() => service.installStates).thenAnswer((_) => installStates.stream);
    when(() => service.authenticationChallenges).thenAnswer((_) => authenticationChallenges.stream);
    when(() => service.authenticationTerminal).thenAnswer((_) => authenticationTerminal.stream);
    when(() => service.authenticationBrowserStates).thenAnswer((_) => authenticationBrowserStates.stream);
    when(() => service.refresh()).thenAnswer((_) async {});
    when(() => service.onDispose()).thenAnswer((_) async {});
    when(
      () => service.command(
        pluginId: any(named: "pluginId"),
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => const PluginManagementMutationResult.success(response: _response));
    when(
      () => service.updateIdleTimeout(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => const PluginManagementMutationResult.success(response: _response));
    when(
      () => service.startAuthentication(
        pluginId: any(named: "pluginId"),
        target: any(named: "target"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => PluginAuthenticationStartResult.challenge(
        challenge: PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        ),
      ),
    );
    when(
      () => service.retryBrowserAuthentication(pluginId: any(named: "pluginId")),
    ).thenAnswer((_) async {});
    when(
      () => service.cancelAuthentication(pluginId: any(named: "pluginId")),
    ).thenAnswer((_) async => const PluginAuthenticationCancelResult.success());
    when(
      () => service.submitAuthenticationCode(
        pluginId: any(named: "pluginId"),
        code: any(named: "code"),
      ),
    ).thenAnswer((_) async => const PluginAuthenticationContinuationResult.applied());
    when(
      () => urlLauncher.launch(any(), mode: any(named: "mode")),
    ).thenAnswer((_) async => true);
    when(
      () => service.planApplyAllIdleTimeout(input: any(named: "input")),
    ).thenAnswer((invocation) {
      final input = invocation.namedArguments[#input] as PluginManagementIdleTimeoutInput;
      final minutes = _timeoutMinutes(input);
      return minutes == null
          ? const PluginManagementCommandPlan.invalidInput()
          : PluginManagementCommandPlan.request(
              request: PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: minutes),
            );
    });
    when(
      () => service.planSetIdleTimeoutOverride(
        pluginId: any(named: "pluginId"),
        input: any(named: "input"),
      ),
    ).thenAnswer((invocation) {
      final pluginId = invocation.namedArguments[#pluginId] as String;
      final input = invocation.namedArguments[#input] as PluginManagementIdleTimeoutInput;
      final minutes = _timeoutMinutes(input);
      return minutes == null
          ? const PluginManagementCommandPlan.invalidInput()
          : PluginManagementCommandPlan.request(
              request: PluginIdleTimeoutUpdateRequest.setOverride(
                pluginId: pluginId,
                idleTimeoutMins: minutes,
              ),
            );
    });
    when(
      () => service.planClearIdleTimeoutOverride(pluginId: any(named: "pluginId")),
    ).thenAnswer(
      (invocation) => PluginManagementCommandPlan.request(
        request: PluginIdleTimeoutUpdateRequest.clearOverride(
          pluginId: invocation.namedArguments[#pluginId] as String,
        ),
      ),
    );
    GetIt.instance.registerSingleton<PluginManagementService>(service);
    GetIt.instance.registerSingleton<UrlLauncher>(urlLauncher);
    GetIt.instance.registerSingleton<HarnessTextDraftRepository>(textDraftsForTest());
  });

  tearDown(() async {
    await GetIt.instance.reset();
    await snapshots.close();
    await installStates.close();
    await authenticationChallenges.close();
    await authenticationTerminal.close();
    await authenticationBrowserStates.close();
  });

  testWidgets("renders loading, unsupported, and initial failure treatments", (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();

    expect(find.byType(PregoActivityIndicator), findsOneWidget);
    expect(find.bySemanticsLabel("Loading harnesses"), findsOneWidget);

    snapshots.add(const PluginManagementLoadResult.unsupported());
    await tester.pumpAndSettle();
    expect(find.text("Your bridge needs an update"), findsOneWidget);
    expect(find.text("Update the connected bridge to view and manage its harnesses."), findsOneWidget);
    await tester.tap(find.byKey(const Key("harnesses_bridge_update")));
    await tester.pumpAndSettle();
    expect(find.text("Update Sesori Bridge"), findsOneWidget);
    expect(find.text("sesori-bridge update"), findsOneWidget);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();

    snapshots.add(PluginManagementLoadResult.failure(error: ApiError.dartHttpClient(Exception("offline"))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("harnesses_retry")));

    verify(() => service.refresh()).called(1);
    expect(find.byKey(const Key("harness_management_retry")), findsOneWidget);
  });

  testWidgets("authentication row is gated by capability and setup state", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired, _managed]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();

    await _showDetail(tester, "codex");
    expect(find.byKey(const Key("harness_authentication_codex")), findsOneWidget);
    expect(find.text("Log in"), findsOneWidget);
    expect(find.text("0.42.0"), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_future-harness")), findsNothing);

    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(
          plugins: [
            _authenticationRequired.copyWith(
              setup: _authenticationRequired.setup.copyWith(state: PluginSetupState.ready),
            ),
          ],
        ),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("harness_authentication_codex")), findsNothing);
  });

  testWidgets("one authentication start disables every other harness login", (tester) async {
    _useTallSurface(tester);
    final startResult = Completer<PluginAuthenticationStartResult>();
    when(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => startResult.future);
    final secondAuthentication = _authenticationRequired.copyWith(
      setup: _authenticationRequired.setup.copyWith(id: "claude", displayName: "Claude"),
    );
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired, secondAuthentication]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();

    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pump();
    expect(find.text("Preparing sign-in…"), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await _showDetail(tester, "claude");
    await _expectSignInStillOpen(tester: tester, row: const Key("harness_authentication_claude"));
    verifyNever(
      () => service.startAuthentication(
        pluginId: "claude",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    );
    await _showDetail(tester, "codex");

    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    startResult.complete(
      PluginAuthenticationStartResult.challenge(
        challenge: PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        ),
      ),
    );
    await tester.pumpAndSettle();
  });

  testWidgets("dismissed authentication stays gated and can be reopened", (tester) async {
    _useTallSurface(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final secondAuthentication = _authenticationRequired.copyWith(
      setup: _authenticationRequired.setup.copyWith(id: "claude", displayName: "Claude"),
    );
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired, secondAuthentication]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pumpAndSettle();
    expect(find.text("ABCD-EFGH"), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp("Security notice")), findsOneWidget);
    verifyNever(() => urlLauncher.launch(any(), mode: any(named: "mode")));
    await tester.tap(find.byKey(const Key("harness_authentication_open_browser")));
    await tester.pumpAndSettle();
    verify(
      () => urlLauncher.launch(Uri.parse("https://auth.example/device"), mode: UrlLaunchMode.externalApp),
    ).called(1);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    verifyNever(() => service.cancelAuthentication(pluginId: any(named: "pluginId")));
    await _showDetail(tester, "claude");
    await _expectSignInStillOpen(tester: tester, row: const Key("harness_authentication_claude"));

    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_finish_sign_in_computer_codex")));
    await tester.pumpAndSettle();
    expect(find.text("ABCD-EFGH"), findsOneWidget);
    verify(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("device-code sheet copies only the presented one-time code", (tester) async {
    _useTallSurface(tester);
    MethodCall? clipboardCall;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.setData") clipboardCall = call;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_finish_sign_in_computer_codex")));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("harness_authentication_copy")));
    await tester.pump();

    expect(clipboardCall?.method, "Clipboard.setData");
    expect(clipboardCall?.arguments, {"text": "ABCD-EFGH"});
    expect(find.text("Code copied"), findsOneWidget);
  });

  testWidgets("retained unsupported challenge shows update-required guidance only", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    authenticationChallenges.add({
      "codex": const PluginAuthenticationUnsupportedChallenge(),
    });
    await tester.pumpAndSettle();

    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_finish_sign_in_computer_codex")));
    await tester.pumpAndSettle();

    expect(find.text("Update Sesori to continue this harness login."), findsOneWidget);
    expect(find.textContaining("Verify the provider's website address"), findsNothing);
    expect(find.byKey(const Key("harness_authentication_open_browser")), findsNothing);
    expect(find.byKey(const Key("harness_authentication_cancel")), findsOneWidget);
    verifyNever(() => urlLauncher.launch(any(), mode: any(named: "mode")));
  });

  testWidgets("browser authentication opens automatically without manual redirect controls", (tester) async {
    _useTallSurface(tester);
    final browserChallenge = PluginAuthenticationBrowserChallenge(
      authorizationUri: Uri.parse("https://accounts.example/authorize"),
      expectedCallbackUri: Uri.parse("http://127.0.0.1/callback"),
    );
    when(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: browserChallenge));
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    authenticationChallenges.add({"codex": browserChallenge});
    authenticationBrowserStates.add({"codex": const PluginAuthenticationBrowserOpening()});
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pump();

    verifyNever(() => service.retryBrowserAuthentication(pluginId: "codex"));
    expect(find.byKey(const Key("harness_authentication_redirect_input")), findsNothing);
    expect(find.byKey(const Key("harness_authentication_submit_redirect")), findsNothing);

    await tester.pump();
    expect(
      BlocProvider.of<PluginManagementCubit>(
        tester.element(find.byKey(const Key("harness_authentication_cancel"))),
      ).state,
      isA<PluginManagementReady>().having(
        (state) => state.authentication,
        "authentication",
        isA<PluginAuthenticationPresentationBrowserOpening>(),
      ),
    );
    expect(find.text("Opening the secure provider page…"), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_activity")), findsOneWidget);
    authenticationBrowserStates.add({"codex": const PluginAuthenticationBrowserWaiting()});
    await tester.pump();
    expect(find.text("Complete sign-in in the provider page. Sesori will return automatically."), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_activity")), findsOneWidget);
    authenticationBrowserStates.add({"codex": const PluginAuthenticationBrowserFinalizing()});
    await tester.pump();
    expect(find.text("Finishing sign-in with the bridge…"), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_activity")), findsOneWidget);
    verifyNever(() => urlLauncher.launch(any(), mode: any(named: "mode")));
  });

  Future<void> openPastedCodeSheet(WidgetTester tester) async {
    _useTallSurface(tester);
    final challenge = PluginAuthenticationPastedCodeChallenge(
      authorizationUri: Uri.parse("https://auth.example/authorize"),
    );
    when(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    authenticationChallenges.add({"codex": challenge});
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pumpAndSettle();
  }

  testWidgets("pasted-code sheet opens the sign-in page only on tap and cancels explicitly", (tester) async {
    await openPastedCodeSheet(tester);

    expect(find.textContaining("Sesori will sign Codex on the connected computer"), findsOneWidget);
    verifyNever(() => urlLauncher.launch(any(), mode: any(named: "mode")));

    await tester.tap(find.byKey(const Key("harness_authentication_open_browser")));
    await tester.pump();
    verify(
      () => urlLauncher.launch(Uri.parse("https://auth.example/authorize"), mode: UrlLaunchMode.externalApp),
    ).called(1);

    await tester.tap(find.byKey(const Key("harness_authentication_cancel")));
    await tester.pump();
    verify(() => service.cancelAuthentication(pluginId: "codex")).called(1);
  });

  testWidgets("pasted-code submit is gated on entered text and reaches the waiting state", (tester) async {
    await openPastedCodeSheet(tester);

    final submitButton = find.byKey(const Key("harness_authentication_submit_code"));
    expect(tester.widget<PregoButtonsSolid>(submitButton).onPressed, isNull);

    await tester.enterText(_pastedCodeField(), "   ");
    await tester.pump();
    expect(tester.widget<PregoButtonsSolid>(submitButton).onPressed, isNull);

    await tester.enterText(_pastedCodeField(), "PASTE-CODE-123");
    await tester.pump();
    expect(tester.widget<PregoButtonsSolid>(submitButton).onPressed, isNotNull);

    await tester.tap(submitButton);
    await tester.pump();
    verify(() => service.submitAuthenticationCode(pluginId: "codex", code: "PASTE-CODE-123")).called(1);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key("harness_authentication_activity")), findsOneWidget);
    expect(find.text("Finishing sign-in with the bridge…"), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_code_input")), findsNothing);
  });

  for (final testCase in [
    (
      label: "invalid code",
      result: const PluginAuthenticationContinuationResult.invalidInput(),
      hint: "Paste the complete code shown after approval, without spaces.",
    ),
    (
      label: "not confirmed",
      result: const PluginAuthenticationContinuationResult.uncertain(),
      hint: "The code could not be confirmed. Submit it again.",
    ),
  ]) {
    testWidgets("pasted code retry (${testCase.label}) keeps the field editable with a hint", (tester) async {
      when(
        () => service.submitAuthenticationCode(pluginId: "codex", code: "WRONG-CODE"),
      ).thenAnswer((_) async => testCase.result);
      await openPastedCodeSheet(tester);

      await tester.enterText(_pastedCodeField(), "WRONG-CODE");
      await tester.pump();
      await tester.tap(find.byKey(const Key("harness_authentication_submit_code")));
      await tester.pumpAndSettle();

      verify(() => service.submitAuthenticationCode(pluginId: "codex", code: "WRONG-CODE")).called(1);
      expect(find.text(testCase.hint), findsOneWidget);
      expect(tester.widget<TextFormField>(_pastedCodeField()).controller?.text, "WRONG-CODE");
    });
  }

  testWidgets("retrying a failed pasted-code login clears the previous code", (tester) async {
    await openPastedCodeSheet(tester);
    await tester.enterText(_pastedCodeField(), "EXPIRED-CODE");
    authenticationTerminal.add((
      pluginId: "codex",
      progress: const PluginAuthenticationProgress.failed(message: "Authentication failed."),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("harness_authentication_retry")));
    await tester.pumpAndSettle();

    expect(tester.widget<TextFormField>(_pastedCodeField()).controller?.text, isEmpty);
  });

  testWidgets("shows preparing sheet before authentication start completes", (tester) async {
    _useTallSurface(tester);
    final start = Completer<PluginAuthenticationStartResult>();
    when(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => start.future);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pump();

    expect(find.text("Preparing sign-in…"), findsOneWidget);
    expect(find.text("The provider page will open after the bridge prepares this sign-in."), findsOneWidget);
    start.complete(const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.uncertain()));
    await tester.pumpAndSettle();

    expect(
      find.text("The connection changed before the result could be confirmed. Refresh before trying again."),
      findsWidgets,
    );
    expect(find.byKey(const Key("harness_authentication_retry")), findsNothing);
    expect(find.byKey(const Key("harness_authentication_close")), findsOneWidget);
    verify(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  for (final (name, error, message) in [
    (
      "a sign-in the computer could not run names the harness, not the connection",
      ApiError.nonSuccessCode(errorCode: 500, rawErrorString: "plugin authentication failed"),
      "Codex sign-in failed on your computer. Try again.",
    ),
    (
      "a sign-in the computer never received keeps the connection text",
      ApiError.dartHttpClient(Exception("Relay is not connected")),
      "Check your connection and try again.",
    ),
  ]) {
    testWidgets(name, (tester) async {
      _useTallSurface(tester);
      when(
        () => service.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.request(error: error)),
      );
      await tester.pumpWidget(_app());
      snapshots.add(
        PluginManagementLoadResult.supported(
          response: _response.copyWith(plugins: [_authenticationRequired]),
          refreshError: null,
        ),
      );
      await tester.pumpAndSettle();
      await _showDetail(tester, "codex");
      await _showDetail(tester, "codex");
      await tester.tap(find.byKey(const Key("harness_authentication_codex")));
      await tester.pumpAndSettle();

      // The sheet, and the banner on the page below it.
      expect(find.text(message), findsNWidgets(2));
      expect(find.byKey(const Key("harness_authentication_retry")), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key("harness_authentication_error")), matching: find.text(message)),
        findsOneWidget,
      );
    });
  }

  testWidgets("an old bridge's login failure closes the login sheet and shows the update steps", (tester) async {
    _useTallSurface(tester);
    when(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (_) async => const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.unsupported()),
    );
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("harness_authentication_retry")), findsNothing);
    await tester.tap(find.byKey(const Key("harness_authentication_bridge_update")));
    await tester.pumpAndSettle();

    expect(find.text("Log in to Codex"), findsNothing);
    expect(find.text("Update Sesori Bridge"), findsOneWidget);
  });

  testWidgets("cancel waits and terminal cancellation remains explicit until Close", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_finish_sign_in_computer_codex")));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("harness_authentication_cancel")));
    await tester.pump();
    verify(() => service.cancelAuthentication(pluginId: "codex")).called(1);
    expect(find.text("Cancelling…"), findsNWidgets(2));

    authenticationTerminal.add((pluginId: "codex", progress: const PluginAuthenticationProgress.cancelled()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text("Sign-in was cancelled. No account was connected."), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_close")), findsOneWidget);
    await tester.tap(find.byKey(const Key("harness_authentication_close")));
    await tester.pumpAndSettle();
    expect(find.text("Log in to Codex"), findsNothing);
  });

  testWidgets("completed authentication shows success until Done", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_finish_sign_in_computer_codex")));
    await tester.pumpAndSettle();

    authenticationTerminal.add((pluginId: "codex", progress: const PluginAuthenticationProgress.completed()));
    await tester.pumpAndSettle();

    expect(find.text("Sign-in completed successfully."), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_done")), findsOneWidget);
    await tester.tap(find.byKey(const Key("harness_authentication_done")));
    await tester.pumpAndSettle();
    expect(find.text("Log in to Codex"), findsNothing);
  });

  for (final progress in [
    const PluginAuthenticationProgress.completed(),
    const PluginAuthenticationProgress.cancelled(),
  ]) {
    testWidgets("barrier dismissal after $progress permits another login", (tester) async {
      _useTallSurface(tester);
      await tester.pumpWidget(_app());
      snapshots.add(
        PluginManagementLoadResult.supported(
          response: _response.copyWith(plugins: [_authenticationRequired]),
          refreshError: null,
        ),
      );
      await tester.pumpAndSettle();
      authenticationChallenges.add({
        "codex": PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        ),
      });
      await _showDetail(tester, "codex");
      await _showDetail(tester, "codex");
      await tester.tap(find.byKey(const Key("harness_authentication_codex")));
      await tester.pumpAndSettle();

      authenticationTerminal.add((pluginId: "codex", progress: progress));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ModalBarrier).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("harness_authentication_codex")));
      await tester.pumpAndSettle();

      verify(
        () => service.startAuthentication(
          pluginId: "codex",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).called(2);
      expect(find.text("ABCD-EFGH"), findsOneWidget);
    });
  }

  testWidgets("success delivered while sheet is dismissed permits another login", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    authenticationTerminal.add((pluginId: "codex", progress: const PluginAuthenticationProgress.completed()));
    await tester.pumpAndSettle();
    final detailContext = tester.element(find.byKey(const Key("harness_authentication_codex")));
    expect(
      BlocProvider.of<PluginManagementCubit>(detailContext).state,
      isA<PluginManagementReady>().having(
        (state) => state.authentication,
        "authentication",
        isA<PluginAuthenticationPresentationSucceeded>(),
      ),
    );
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pumpAndSettle();

    verify(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).called(2);
    expect(find.text("ABCD-EFGH"), findsOneWidget);
  });

  testWidgets("dismissed failure reopens preparation when a fresh start begins", (tester) async {
    _useTallSurface(tester);
    final retryStart = Completer<PluginAuthenticationStartResult>();
    var starts = 0;
    when(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) {
      if (starts++ == 0) {
        return Future.value(
          PluginAuthenticationStartResult.challenge(
            challenge: PluginAuthenticationDeviceCodeChallenge(
              verificationUri: Uri.parse("https://auth.example/device"),
              userCode: "ABCD-EFGH",
            ),
          ),
        );
      }
      return retryStart.future;
    });
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pumpAndSettle();
    authenticationTerminal.add((
      pluginId: "codex",
      progress: const PluginAuthenticationProgress.failed(message: "Authorization expired."),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ModalBarrier).last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pump();

    expect(find.text("Preparing sign-in…"), findsOneWidget);
    verify(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).called(2);
    retryStart.complete(const PluginAuthenticationStartResult.failed(failure: PluginAuthenticationFailure.uncertain()));
    await tester.pumpAndSettle();
  });

  testWidgets("terminal failure remains in the authentication sheet with retry", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_finish_sign_in_computer_codex")));
    await tester.pumpAndSettle();

    authenticationTerminal.add((
      pluginId: "codex",
      progress: const PluginAuthenticationProgress.failed(message: "Authorization expired."),
    ));
    await tester.pumpAndSettle();

    expect(find.text("Log in to Codex"), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_retry")), findsOneWidget);
    expect(find.text("Authorization expired."), findsWidgets);
  });

  testWidgets("terminal failure before sheet attachment does not leave an empty sheet", (tester) async {
    _useTallSurface(tester);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();

    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    authenticationTerminal.add((
      pluginId: "codex",
      progress: const PluginAuthenticationProgress.failed(message: "Authorization expired."),
    ));
    await tester.pumpAndSettle();

    expect(find.text("Log in to Codex"), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_retry")), findsOneWidget);
    expect(find.text("Authorization expired."), findsWidgets);
  });

  testWidgets("cancellation disables browser launch and uncertain cancellation enables retry", (tester) async {
    _useTallSurface(tester);
    final cancelResult = Completer<PluginAuthenticationCancelResult>();
    when(
      () => service.cancelAuthentication(pluginId: "codex"),
    ).thenAnswer((_) => cancelResult.future);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("harness_authentication_cancel")));
    await tester.pump();
    expect(
      tester.widget<PregoButtonsSolid>(find.byKey(const Key("harness_authentication_open_browser"))).onPressed,
      isNull,
    );
    expect(
      tester.widget<PregoButtonsSolid>(find.byKey(const Key("harness_authentication_cancel"))).onPressed,
      isNull,
    );

    cancelResult.complete(
      const PluginAuthenticationCancelResult.failed(failure: PluginAuthenticationFailure.uncertain()),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<PregoButtonsSolid>(find.byKey(const Key("harness_authentication_open_browser"))).onPressed,
      isNull,
    );
    expect(
      tester.widget<PregoButtonsSolid>(find.byKey(const Key("harness_authentication_cancel"))).onPressed,
      isNotNull,
    );

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text("Log in to Codex"), findsNothing);

    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_finish_sign_in_computer_codex")));
    await tester.pumpAndSettle();
    expect(find.text("ABCD-EFGH"), findsOneWidget);
    verify(
      () => service.startAuthentication(
        pluginId: "codex",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("dismissing during cancellation preserves terminal settlement", (tester) async {
    _useTallSurface(tester);
    final cancelResult = Completer<PluginAuthenticationCancelResult>();
    when(
      () => service.cancelAuthentication(pluginId: "codex"),
    ).thenAnswer((_) => cancelResult.future);
    await tester.pumpWidget(_app());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    await _showDetail(tester, "codex");
    await tester.tap(find.byKey(const Key("harness_finish_sign_in_computer_codex")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("harness_authentication_cancel")));
    await tester.pump();

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    authenticationTerminal.add((
      pluginId: "codex",
      progress: const PluginAuthenticationProgress.failed(message: "Cancellation failed."),
    ));
    cancelResult.complete(const PluginAuthenticationCancelResult.success());
    await tester.pumpAndSettle();

    expect(find.text("Log in to Codex"), findsNothing);
    expect(find.byKey(const Key("harness_authentication_error")), findsOneWidget);
    expect(find.text("Cancellation failed."), findsOneWidget);
  });

  testWidgets("setup-not-ready shows setup guidance and only meaningful eligibility controls", (tester) async {
    _useTallSurface(tester);
    final plugin = _managed.copyWith(
      setup: _managed.setup.copyWith(
        state: PluginSetupState.runtimeMissing,
        actionHint: "Install the harness runtime.",
      ),
      runtimeState: PluginRuntimeState.blocked,
      workState: PluginManagementWorkState.busy,
    );
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(defaultPluginId: plugin.setup.id, plugins: [plugin]),
        refreshError: null,
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _showDetail(tester, "future-harness");

    expect(find.text("Not installed"), findsOneWidget);
    expect(find.text("Install the harness runtime."), findsOneWidget);
    expect(find.byKey(const Key("harness_management_enabled_future-harness")), findsOneWidget);
    // A harness that isn't installed cannot run, so its switch reads off and
    // waits for the install instead of changing the stored setting.
    expect(tester.widget<PregoSwitch>(_switchFor("future-harness")).value, isFalse);
    expect(tester.widget<PregoSwitch>(_switchFor("future-harness")).onChanged, isNull);
    expect(find.byKey(const Key("harness_management_refresh_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_restart_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_timeout_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_default_timeout")), findsNothing);
    expect(find.text("Runtime"), findsNothing);
    expect(find.text("Work"), findsNothing);
    expect(find.text("Blocked"), findsNothing);
    expect(find.text("Working"), findsNothing);
    expect(find.text("20 min"), findsNothing);

    await tester.tap(_switchFor("future-harness"));
    await tester.pump();
    verifyNever(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
        computer: any(named: "computer"),
      ),
    );
  });

  testWidgets("overview opens install guidance before a missing runtime can be installed", (tester) async {
    _useTallSurface(tester);
    const guidance = "Review runtime terms at https://example.test/terms and docs at https://example.test/docs.";
    final plugin = _managed.copyWith(
      setup: _managed.setup.copyWith(state: PluginSetupState.runtimeMissing, actionHint: guidance),
      runtimeState: PluginRuntimeState.blocked,
      managementCapabilities: {..._managed.managementCapabilities, PluginManagementCapability.install},
    );
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [plugin]),
        refreshError: null,
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    final installRow = find.byKey(const Key("harness_management_install_future-harness"));
    expect(installRow, findsOneWidget);
    expect(find.byType(HarnessSettingsDetailView), findsNothing);

    await _openRow(tester, "harness_management_install_future-harness");
    expect(find.byType(HarnessSettingsDetailView), findsOneWidget);
    expect(find.text(guidance), findsOneWidget);
    verifyNever(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.install(),
        computer: any(named: "computer"),
      ),
    );

    await _openRow(tester, "harness_management_install_future-harness");
    verify(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.install(),
        computer: any(named: "computer"),
      ),
    ).called(1);

    // The service marks the install in flight from the tap; the streamed
    // phases are what the user sees. Two pumps: one delivers the stream event
    // to the cubit, the next rebuilds with it. The progress row animates
    // continuously, so never settle here.
    installStates.add(const {
      "future-harness": PluginInstallState.inProgress(
        progress: PluginInstallProgress.downloading(
          percent: 42,
          receivedBytes: null,
          totalBytes: null,
        ),
      ),
    });
    await tester.pump();
    await tester.pump();
    expect(find.text("Downloading… 42%"), findsOneWidget);

    installStates.add(const {
      "future-harness": PluginInstallState.inProgress(
        progress: PluginInstallProgress.extracting(),
      ),
    });
    await tester.pump();
    await tester.pump();
    expect(find.text("Extracting…"), findsOneWidget);

    // A second tap while installing must not send another command.
    expect(find.byKey(const Key("harness_management_install_future-harness")), findsNothing);
    await tester.pump();
    verifyNever(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.install(),
        computer: any(named: "computer"),
      ),
    );

    // A phase only a newer bridge names still reads as work in progress.
    installStates.add(const {
      "future-harness": PluginInstallState.inProgress(
        progress: PluginInstallProgress.unknown(),
      ),
    });
    await tester.pump();
    await tester.pump();
    expect(find.text("Installing…"), findsOneWidget);
  });

  testWidgets("a client that reconnected mid-download shows the megabytes from the snapshot", (tester) async {
    _useTallSurface(tester);
    const progress = PluginInstallProgress.downloading(
      percent: 12,
      receivedBytes: 20000000,
      totalBytes: 164000000,
    );
    // No progress event reached this connection; the service took the
    // progress from the snapshot's row.
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(
          plugins: [
            _managed.copyWith(
              setup: _managed.setup.copyWith(state: PluginSetupState.runtimeMissing, actionHint: null),
              runtimeState: PluginRuntimeState.blocked,
              managementCapabilities: {..._managed.managementCapabilities, PluginManagementCapability.install},
              installActivity: PluginInstallActivity.inProgress,
              installProgress: progress,
            ),
          ],
        ),
        refreshError: null,
      ),
    );
    installStates.add(const {"future-harness": PluginInstallState.inProgress(progress: progress)});

    await tester.pumpWidget(_app());
    await tester.pump();
    await tester.pump();
    // The progress indicator animates continuously, so never settle here.
    final row = find.byKey(const Key("harnesses_card_future-harness"));
    await tester.tap(find.descendant(of: row, matching: find.byType(Text)).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text("Downloading 20 / 164 MB"), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, closeTo(20 / 164, 0.0001));

    // A download of unknown size shows the megabytes alone.
    installStates.add(const {
      "future-harness": PluginInstallState.inProgress(
        progress: PluginInstallProgress.downloading(
          percent: null,
          receivedBytes: 20400000,
          totalBytes: null,
        ),
      ),
    });
    await tester.pump();
    await tester.pump();
    expect(find.text("Downloading 20 MB"), findsOneWidget);
  });

  testWidgets("direct detail keeps invalid-runtime guidance visible before install", (tester) async {
    _useTallSurface(tester);
    const guidance = "The local pair is invalid. Review https://example.test/terms and https://example.test/docs.";
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(
          plugins: [
            _managed.copyWith(
              setup: _managed.setup.copyWith(state: PluginSetupState.unavailable, actionHint: guidance),
              runtimeState: PluginRuntimeState.blocked,
              managementCapabilities: {..._managed.managementCapabilities, PluginManagementCapability.install},
            ),
          ],
        ),
        refreshError: null,
      ),
    );
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _showDetail(tester, "future-harness");
    expect(find.text(guidance), findsOneWidget);
    verifyNever(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.install(),
        computer: any(named: "computer"),
      ),
    );
    await _openRow(tester, "harness_management_install_future-harness");
    verify(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.install(),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("install is hidden without the capability and when the runtime is ready", (tester) async {
    _useTallSurface(tester);
    final installable = _managed.copyWith(
      setup: _managed.setup.copyWith(state: PluginSetupState.runtimeMissing, actionHint: null),
      runtimeState: PluginRuntimeState.blocked,
    );
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [installable]),
        refreshError: null,
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("harness_management_install_future-harness")), findsNothing);

    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(
          plugins: [
            _managed.copyWith(
              managementCapabilities: {..._managed.managementCapabilities, PluginManagementCapability.install},
            ),
          ],
        ),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("harness_management_install_future-harness")), findsNothing);
  });

  testWidgets("setup-ready disabled shows enable and setup refresh without operational facts", (tester) async {
    _useTallSurface(tester);
    final plugin = _managed.copyWith(runtimeState: PluginRuntimeState.disabled);
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [plugin]),
        refreshError: null,
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _showDetail(tester, "future-harness");

    expect(find.text("Disabled"), findsOneWidget);
    expect(find.byKey(const Key("harness_management_enabled_future-harness")), findsOneWidget);
    expect(tester.widget<PregoSwitch>(_switchFor("future-harness")).value, isFalse);
    expect(find.byKey(const Key("harness_management_refresh_future-harness")), findsOneWidget);
    expect(find.byKey(const Key("harness_management_restart_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_timeout_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_default_timeout")), findsNothing);
    expect(find.text("Runtime"), findsNothing);
    expect(find.text("Work"), findsNothing);
    expect(find.text("Ready to use"), findsNothing);
    expect(find.text("Version"), findsOneWidget);
    expect(find.text("9.8.7"), findsOneWidget);

    await tester.tap(_switchFor("future-harness"));
    await tester.pump();
    verify(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.enable(),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("overview opens known detail facts without a default badge", (tester) async {
    _useTallSurface(tester);
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(findBrandLogo("opencode"), findsOneWidget);
    expect(find.text("Default"), findsNothing);
    expect(find.text("9.8.7"), findsNothing);
    expect(find.byKey(const Key("harness_management_default_timeout")), findsOneWidget);
    await _showDetail(tester, "future-harness");
    expect(find.text("Version"), findsOneWidget);
    expect(find.text("9.8.7"), findsOneWidget);
    expect(find.text("Working"), findsNothing);
    expect(find.text("Ready to use"), findsOneWidget);
    expect(find.byKey(const Key("harness_management_restart_future-harness")), findsOneWidget);
    expect(find.byKey(const Key("harness_management_timeout_future-harness")), findsOneWidget);
    expect(find.text("20 min"), findsOneWidget);
  });

  testWidgets("capability-limited and external presentation is capability-driven", (tester) async {
    _useTallSurface(tester);
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(defaultPluginId: "opencode", plugins: [_externalOpenCode]),
        refreshError: null,
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _showDetail(tester, "opencode");

    expect(find.byKey(const Key("harness_management_external_opencode")), findsOneWidget);
    expect(find.text("Managed outside Sesori"), findsOneWidget);
    expect(find.byKey(const Key("harness_management_refresh_opencode")), findsOneWidget);
    expect(find.byKey(const Key("harness_management_enabled_opencode")), findsNothing);
    expect(find.byKey(const Key("harness_management_restart_opencode")), findsNothing);
    expect(find.byKey(const Key("harness_management_timeout_opencode")), findsNothing);
    expect(find.byKey(const Key("harness_management_default_timeout")), findsNothing);
    expect(find.text("Working"), findsNothing);
    expect(find.text("Ready to use"), findsOneWidget);
    expect(find.text("Version"), findsNothing);

    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(
          defaultPluginId: "future-harness",
          plugins: [
            _managed.copyWith(managementCapabilities: {PluginManagementCapability.unknown}),
          ],
        ),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("harness_management_external_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_enabled_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_refresh_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_restart_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_timeout_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_default_timeout")), findsNothing);
  });

  testWidgets("unknown runtime or work never implies disabled or Running", (tester) async {
    _useTallSurface(tester);
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(
          defaultPluginId: "future-harness",
          plugins: [
            _managed.copyWith(
              runtimeState: PluginRuntimeState.unknown,
              workState: PluginManagementWorkState.unknown,
            ),
          ],
        ),
        refreshError: null,
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _showDetail(tester, "future-harness");

    expect(find.text("Unknown"), findsOneWidget);
    expect(find.text("Runtime"), findsNothing);
    expect(find.text("Work"), findsNothing);
    expect(find.byKey(const Key("harness_management_enabled_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_restart_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_timeout_future-harness")), findsNothing);
    expect(find.byKey(const Key("harness_management_default_timeout")), findsNothing);
    expect(find.byKey(const Key("harness_management_refresh_future-harness")), findsOneWidget);

    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(
          defaultPluginId: "future-harness",
          plugins: [_managed.copyWith(workState: PluginManagementWorkState.unknown)],
        ),
        refreshError: null,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Working"), findsNothing);
    expect(find.text("Work"), findsNothing);
    expect(find.text("Unknown"), findsOneWidget);
  });

  testWidgets("supported response with no harnesses shows the empty state", (tester) async {
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: []),
        refreshError: null,
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text("No harnesses registered"), findsOneWidget);
    expect(find.text("The connected bridge hasn't registered any coding harnesses."), findsOneWidget);
    expect(find.byKey(const Key("harness_management_default_timeout")), findsNothing);
  });

  testWidgets("retained refresh and action errors keep the snapshot visible and dismiss independently", (tester) async {
    _useTallSurface(tester);
    when(
      () => service.command(
        pluginId: "opencode",
        request: const PluginLifecycleCommandRequest.refresh(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => const PluginManagementMutationResult.notFound());
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_externalOpenCode]),
        refreshError: ApiError.dartHttpClient(Exception("offline")),
      ),
    );

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("harnesses_refresh_error")), findsOneWidget);
    expect(find.byKey(const Key("harness_management_refresh_error")), findsOneWidget);
    expect(find.text("OpenCode"), findsOneWidget);

    await tester.tap(find.byTooltip("Dismiss refresh error"));
    await tester.pump();
    expect(find.byKey(const Key("harnesses_refresh_error")), findsNothing);
    expect(find.text("OpenCode"), findsOneWidget);

    await _showDetail(tester, "opencode");
    await tester.tap(find.byKey(const Key("harness_management_refresh_opencode")));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("harness_management_action_error_opencode")), findsOneWidget);
    expect(find.text("The harness is no longer registered on this bridge."), findsOneWidget);

    await tester.tap(find.byTooltip("Dismiss action error"));
    await tester.pump();
    expect(find.byKey(const Key("harness_management_action_error_opencode")), findsNothing);
    expect(find.text("OpenCode"), findsNWidgets(2));
  });

  testWidgets("safe setup refresh and restart actions dispatch once", (tester) async {
    _useTallSurface(tester);
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _showDetail(tester, "opencode");
    await tester.tap(find.byKey(const Key("harness_management_refresh_opencode")));
    await tester.pump();
    verify(
      () => service.command(
        pluginId: "opencode",
        request: const PluginLifecycleCommandRequest.refresh(),
        computer: any(named: "computer"),
      ),
    ).called(1);

    await _openRow(tester, "harness_management_restart_future-harness");
    verify(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("an in-progress action blocks only its own harness controls", (tester) async {
    _useTallSurface(tester);
    final commandCompleter = Completer<PluginManagementMutationResult>();
    when(
      () => service.command(
        pluginId: "opencode",
        request: const PluginLifecycleCommandRequest.refresh(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => commandCompleter.future);
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _showDetail(tester, "opencode");
    await tester.tap(find.byKey(const Key("harness_management_refresh_opencode")));
    await tester.pump();

    // A second tap says why instead of sending another check.
    await tester.tap(find.byKey(const Key("harness_management_refresh_opencode")));
    await tester.pump();
    expect(find.text("Wait for the current action to finish."), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await _showDetail(tester, "future-harness");
    final restart = find.byKey(const Key("harness_management_restart_future-harness"));
    expect(tester.widget<PregoGroupedRow>(restart).onTap, isNotNull);
    expect(tester.widget<PregoSwitch>(_switchFor("future-harness")).onChanged, isNotNull);
    await tester.tap(restart);
    await tester.pump();
    verify(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
        computer: any(named: "computer"),
      ),
    ).called(1);

    commandCompleter.complete(const PluginManagementMutationResult.success(response: _response));
    await tester.pumpAndSettle();
  });

  testWidgets("global timeout maps no-timeout and positive custom choices to typed inputs", (tester) async {
    _useTallSurface(tester);
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(defaultPluginId: "future-harness", plugins: [_managed]),
        refreshError: null,
      ),
    );
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _openRow(tester, "harness_management_default_timeout");
    expect(find.byType(PregoBottomSheet), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(PregoInputField), findsOneWidget);
    expect(find.byType(PregoButtonsSolid), findsNWidgets(2));
    expect(
      find.descendant(of: find.byType(PregoBottomSheet), matching: find.byType(TextButton)),
      findsNothing,
    );
    expect(_timeoutField(), findsOneWidget);
    expect(tester.widget<TextFormField>(_timeoutField()).controller?.text, "10");

    await tester.enterText(_timeoutField(), "25");
    await tester.tap(find.byKey(const Key("harness_management_timeout_save")));
    await tester.pumpAndSettle();

    final customInput =
        verify(
              () => service.planApplyAllIdleTimeout(input: captureAny(named: "input")),
            ).captured.single
            as PluginManagementIdleTimeoutInputCustom;
    expect(customInput.input, "25");
    verify(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 25),
        computer: any(named: "computer"),
      ),
    ).called(1);

    await _openRow(tester, "harness_management_default_timeout");
    await tester.tap(find.byKey(const Key("harness_management_timeout_no_timeout")));
    await tester.pump();
    expect(find.byType(PregoInputField), findsNothing);
    await tester.tap(find.byKey(const Key("harness_management_timeout_save")));
    await tester.pumpAndSettle();

    final inputs = verify(
      () => service.planApplyAllIdleTimeout(input: captureAny(named: "input")),
    ).captured;
    expect(inputs, hasLength(1));
    expect(inputs.single, isA<PluginManagementIdleTimeoutInputNoTimeout>());
    verify(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("zero global timeout opens with No timeout selected", (tester) async {
    _useTallSurface(tester);
    final plugin = _managed.copyWith(idleTimeoutMins: 0);
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(
          defaultPluginId: "future-harness",
          defaultIdleTimeoutMins: 0,
          plugins: [plugin],
        ),
        refreshError: null,
      ),
    );
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text("No timeout"), findsOneWidget);
    expect(find.text("0 min"), findsNothing);

    await _openRow(tester, "harness_management_default_timeout");
    expect(find.byType(PregoInputField), findsNothing);
    await tester.tap(find.byKey(const Key("harness_management_timeout_save")));
    await tester.pumpAndSettle();

    final input = verify(
      () => service.planApplyAllIdleTimeout(input: captureAny(named: "input")),
    ).captured.single;
    expect(input, isA<PluginManagementIdleTimeoutInputNoTimeout>());
  });

  testWidgets("per-harness timeout supports custom, no-timeout, inheritance, and clear override", (tester) async {
    _useTallSurface(tester);
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(defaultPluginId: "future-harness", plugins: [_managed]),
        refreshError: null,
      ),
    );
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _openRow(tester, "harness_management_timeout_future-harness");
    expect(_timeoutField(), findsOneWidget);
    expect(tester.widget<TextFormField>(_timeoutField()).controller?.text, "20");
    await tester.tap(find.byKey(const Key("harness_management_timeout_save")));
    await tester.pumpAndSettle();
    verify(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.setOverride(
          pluginId: "future-harness",
          idleTimeoutMins: 20,
        ),
        computer: any(named: "computer"),
      ),
    ).called(1);

    await _openRow(tester, "harness_management_timeout_future-harness");
    await tester.tap(find.byKey(const Key("harness_management_timeout_no_timeout")));
    await tester.tap(find.byKey(const Key("harness_management_timeout_save")));
    await tester.pumpAndSettle();
    verify(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.setOverride(
          pluginId: "future-harness",
          idleTimeoutMins: 0,
        ),
        computer: any(named: "computer"),
      ),
    ).called(1);

    await _openRow(tester, "harness_management_timeout_future-harness");
    await tester.tap(find.byKey(const Key("harness_management_timeout_use_default")));
    await tester.tap(find.byKey(const Key("harness_management_timeout_save")));
    await tester.pumpAndSettle();
    verify(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "future-harness"),
        computer: any(named: "computer"),
      ),
    ).called(1);

    await _openRow(tester, "harness_management_timeout_future-harness");
    await tester.tap(find.byKey(const Key("harness_management_timeout_use_default")));
    await tester.tap(find.byKey(const Key("harness_management_timeout_save")));
    await tester.pumpAndSettle();
    verify(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "future-harness"),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("inherited per-harness timeout opens with Use bridge default selected", (tester) async {
    _useTallSurface(tester);
    final plugin = _managed.copyWith(idleTimeoutMins: 10, hasIdleTimeoutOverride: false);
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(defaultPluginId: "future-harness", plugins: [plugin]),
        refreshError: null,
      ),
    );
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _openRow(tester, "harness_management_timeout_future-harness");
    expect(find.byType(PregoInputField), findsNothing);
    await tester.tap(find.byKey(const Key("harness_management_timeout_save")));
    await tester.pumpAndSettle();

    verify(
      () => service.updateIdleTimeout(
        request: const PluginIdleTimeoutUpdateRequest.clearOverride(pluginId: "future-harness"),
        computer: any(named: "computer"),
      ),
    ).called(1);
    verifyNever(
      () => service.planSetIdleTimeoutOverride(
        pluginId: any(named: "pluginId"),
        input: any(named: "input"),
      ),
    );
  });

  testWidgets("custom timeout rejects non-numeric, zero, and negative values locally", (tester) async {
    _useTallSurface(tester);
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(
          defaultPluginId: "future-harness",
          defaultIdleTimeoutMins: 0,
          plugins: [_managed],
        ),
        refreshError: null,
      ),
    );
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await _openRow(tester, "harness_management_default_timeout");
    await tester.tap(find.byKey(const Key("harness_management_timeout_custom")));
    await tester.pump();

    for (final invalid in ["invalid", "0", "-5"]) {
      await tester.enterText(_timeoutField(), invalid);
      await tester.tap(find.byKey(const Key("harness_management_timeout_save")));
      await tester.pump();
      expect(find.text("Enter a whole number greater than zero."), findsOneWidget);
      expect(find.byType(PregoBottomSheet), findsOneWidget);
    }

    verifyNever(() => service.planApplyAllIdleTimeout(input: any(named: "input")));
    verifyNever(
      () => service.updateIdleTimeout(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    );

    await tester.tap(find.byKey(const Key("harness_management_timeout_cancel")));
    await tester.pumpAndSettle();
    expect(find.byType(PregoBottomSheet), findsNothing);
  });

  testWidgets("safe restart opens named confirmation before one explicit force restart", (tester) async {
    when(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => const PluginManagementMutationResult.conflict(conflict: _conflict));
    when(
      () => service.assessForce(
        conflict: any(named: "conflict"),
        action: any(named: "action"),
      ),
    ).thenReturn(
      const PluginManagementForceAssessment.requiresConfirmation(
        request: PluginLifecycleCommandRequest.restart(mode: PluginStopMode.force),
      ),
    );
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _openRow(tester, "harness_management_restart_future-harness");
    expect(
      find.descendant(of: find.byType(PregoBottomSheet), matching: find.text("Restart Future Harness?")),
      findsOneWidget,
    );
    expect(find.text("Force restart"), findsOneWidget);
    verifyNever(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.force),
        computer: any(named: "computer"),
      ),
    );
    final confirm = find.byKey(const Key("harness_management_force_confirm"));
    final cancel = find.byKey(const Key("harness_management_force_cancel"));
    expect(tester.getTopLeft(confirm).dy, lessThan(tester.getTopLeft(cancel).dy));
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    verify(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.force),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("force cancel sends zero force requests, then confirm sends exactly one", (tester) async {
    _useTallSurface(tester);
    var safeCalls = 0;
    when(
      () => service.command(
        pluginId: "future-harness",
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) async {
      final request = invocation.namedArguments[#request] as PluginLifecycleCommandRequest;
      if (request == const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe)) {
        safeCalls++;
        return const PluginManagementMutationResult.conflict(conflict: _conflict);
      }
      return const PluginManagementMutationResult.success(response: _response);
    });
    when(
      () => service.assessForce(
        conflict: any(named: "conflict"),
        action: any(named: "action"),
      ),
    ).thenReturn(
      const PluginManagementForceAssessment.requiresConfirmation(
        request: PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
      ),
    );
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(defaultPluginId: "future-harness", plugins: [_managed]),
        refreshError: null,
      ),
    );
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(_switchFor("future-harness"));
    await tester.pumpAndSettle();
    expect(find.byType(PregoBottomSheet), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      tester.widget<PregoButtonsSolid>(find.byKey(const Key("harness_management_force_confirm"))).type,
      PregoButtonsSolidType.destructive,
    );

    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(defaultPluginId: "future-harness", plugins: [_managed]),
        refreshError: ApiError.dartHttpClient(Exception("offline")),
      ),
    );
    await tester.pump();
    expect(find.byType(PregoBottomSheet), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    expect(find.byType(PregoBottomSheet), findsOneWidget);

    await tester.tap(find.byKey(const Key("harness_management_force_cancel")));
    await tester.pumpAndSettle();
    expect(safeCalls, 1);
    expect(find.byKey(const Key("harnesses_refresh_error")), findsOneWidget);
    verifyNever(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
        computer: any(named: "computer"),
      ),
    );

    await tester.tap(_switchFor("future-harness"));
    await tester.pumpAndSettle();
    // Not dismissible, so Cancel is the only way out.
    expect(
      find.descendant(of: find.byType(PregoBottomSheet), matching: find.byType(PregoButtonsIconGlass)),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key("harness_management_force_cancel")));
    await tester.pumpAndSettle();
    expect(safeCalls, 2);
    verifyNever(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
        computer: any(named: "computer"),
      ),
    );

    await tester.tap(_switchFor("future-harness"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("harness_management_force_confirm")));
    await tester.pumpAndSettle();

    expect(safeCalls, 3);
    verify(
      () => service.command(
        pluginId: "future-harness",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
        computer: any(named: "computer"),
      ),
    ).called(1);
  });

  testWidgets("pull refresh delegates to the cubit and direct modal X returns home", (tester) async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // Dispatched on release, and the release must not be a fling: the control
    // waits for the overscroll to spring back to the extent it holds itself.
    final gesture = await tester.startGesture(const Offset(200, 200));
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 300));
    await tester.pump();
    await gesture.moveBy(Offset.zero);
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    for (var frame = 0; frame < 60; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    verify(() => service.refresh()).called(1);

    await tester.tap(find.bySemanticsLabel("Close settings"));
    await tester.pumpAndSettle();
    expect(find.text("home-route"), findsOneWidget);
  });

  testWidgets("pushed over another screen, close returns to the opener without stacking Settings", (tester) async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_appPushedFromOpener());
    await tester.pumpAndSettle();

    await tester.tap(find.text("open-harnesses"));
    await tester.pumpAndSettle();

    expect(find.byType(HarnessesSettingsScreen), findsOneWidget);
    // The harness-only shell never synthesizes an unrelated Settings page.
    expect(find.byType(SettingsScreen), findsNothing);

    await tester.tap(find.bySemanticsLabel("Close settings"));
    await tester.pumpAndSettle();

    expect(find.byType(HarnessesSettingsScreen), findsNothing);
    expect(find.text("open-harnesses"), findsOneWidget);
    expect(find.text("home-route"), findsNothing);
  });

  for (final openerPath in ["/sesori/agents", "/sessions/p/s"]) {
    testWidgets("pushed Back preserves Settings and its original $openerPath opener", (tester) async {
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await tester.pumpWidget(
        _appPushedFromOpener(
          openerPath: openerPath,
          throughSettings: true,
          presentation: HarnessSettingsPresentation.pushed,
        ),
      );
      await tester.pumpAndSettle();
      final opener = tester.element(find.text("open-harnesses"));
      await tester.tap(find.text("open-harnesses"));
      await tester.pumpAndSettle();
      final settings = tester.element(find.text("settings-open-harnesses"));
      await tester.tap(find.text("settings-open-harnesses"));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel("Close settings"), findsNothing);
      final cubit = tester.element(find.byType(HarnessesSettingsView)).read<PluginManagementCubit>();
      await _showDetail(tester, "future-harness");
      expect(find.bySemanticsLabel("Close settings"), findsNothing);
      await tester.tap(find.bySemanticsLabel("Back"));
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(HarnessesSettingsView)).read<PluginManagementCubit>(), same(cubit));
      await tester.tap(find.bySemanticsLabel("Back"));
      await tester.pumpAndSettle();
      expect(tester.element(find.text("settings-open-harnesses")), same(settings));
      // Stream cancellation completes outside the widget-test clock.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      expect(cubit.isClosed, isTrue);
      expect(snapshots.hasListener, isFalse);
      expect(authenticationTerminal.hasListener, isFalse);
      GoRouter.of(settings).pop();
      await tester.pumpAndSettle();
      expect(tester.element(find.text("open-harnesses")), same(opener));
      expect(find.byType(HarnessesSettingsView), findsNothing);
    });
  }

  testWidgets("closing the flow also removes its authentication sheet without cancelling the operation", (
    tester,
  ) async {
    snapshots.add(
      PluginManagementLoadResult.supported(
        response: _response.copyWith(plugins: [_authenticationRequired]),
        refreshError: null,
      ),
    );
    await tester.pumpWidget(_appPushedFromOpener());
    await tester.pumpAndSettle();
    await tester.tap(find.text("open-harnesses"));
    await tester.pumpAndSettle();
    await _showDetail(tester, "codex");
    final detail = tester.widget<HarnessSettingsDetailView>(find.byType(HarnessSettingsDetailView));
    authenticationChallenges.add({
      "codex": PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      ),
    });
    await tester.pump();
    await tester.tap(find.byKey(const Key("harness_authentication_codex")));
    await tester.pumpAndSettle();
    expect(find.byType(PregoBottomSheet), findsOneWidget);
    detail.onClose();
    await tester.pumpAndSettle();
    expect(find.byType(PregoBottomSheet), findsNothing);
    expect(find.text("open-harnesses"), findsOneWidget);
    verifyNever(() => service.cancelAuthentication(pluginId: any(named: "pluginId")));
  });

  testWidgets("direct pushed detail constructs only overview ancestry and Back falls back home", (tester) async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_app(initialLocation: "/settings/harnesses/future-harness?presentation=pushed"));
    await tester.pumpAndSettle();
    expect(find.byType(HarnessSettingsDetailView), findsOneWidget);
    expect(find.byType(HarnessesSettingsView, skipOffstage: false), findsOneWidget);
    await tester.tap(find.bySemanticsLabel("Back"));
    await tester.pumpAndSettle();
    expect(find.byType(HarnessesSettingsView), findsOneWidget);
    expect(find.text("settings-ancestor", skipOffstage: false), findsNothing);
    await tester.tap(find.bySemanticsLabel("Back"));
    await tester.pumpAndSettle();
    expect(find.text("home-route"), findsOneWidget);
  });

  testWidgets("production harness shell retains one cubit across detail Back and closes to the opener", (tester) async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_appPushedFromOpener());
    await tester.pumpAndSettle();
    await tester.tap(find.text("open-harnesses"));
    await tester.pumpAndSettle();
    final overview = tester.element(find.byType(HarnessesSettingsView));
    final cubit = overview.read<PluginManagementCubit>();
    unawaited(
      GoRouter.of(overview).push<void>(
        const AppRoute.settingsHarnessDetail(
          pluginId: "future-harness",
          presentation: HarnessSettingsPresentation.modal,
          back: HarnessSettingsBack.list,
        ).buildPath(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(HarnessSettingsDetailView)).read<PluginManagementCubit>(), same(cubit));
    expect(find.byType(HarnessesSettingsView, skipOffstage: false), findsOneWidget);
    expect(find.byType(HarnessSettingsFlowView), findsOneWidget);
    await tester.tap(find.bySemanticsLabel("Back"));
    await tester.pumpAndSettle();
    expect(find.byType(HarnessSettingsDetailView), findsNothing);
    expect(tester.element(find.byType(HarnessesSettingsView)).read<PluginManagementCubit>(), same(cubit));
    unawaited(
      GoRouter.of(overview).push<void>(
        const AppRoute.settingsHarnessDetail(
          pluginId: "future-harness",
          presentation: HarnessSettingsPresentation.modal,
          back: HarnessSettingsBack.list,
        ).buildPath(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel("Close settings"));
    await tester.pumpAndSettle();
    expect(find.text("open-harnesses"), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(HarnessesSettingsScreen, skipOffstage: false), findsNothing);
    expect(snapshots.hasListener, isFalse);
    expect(authenticationTerminal.hasListener, isFalse);
  });

  for (final exit in ["Back", "Close settings"]) {
    testWidgets("a harness page raised for itself alone leaves by $exit straight to its opener", (tester) async {
      snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
      await tester.pumpWidget(_appPushedFromOpener());
      await tester.pumpAndSettle();
      final opener = tester.element(find.text("open-harnesses"));
      var returned = false;
      unawaited(
        GoRouter.of(opener)
            .push<void>(
              const AppRoute.settingsHarnessDetail(
                pluginId: "future-harness",
                presentation: HarnessSettingsPresentation.modal,
                back: HarnessSettingsBack.opener,
              ).buildPath(),
            )
            .then((_) => returned = true),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HarnessSettingsDetailView), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(exit));
      await tester.pumpAndSettle();

      expect(find.byType(HarnessesSettingsView), findsNothing);
      expect(tester.element(find.text("open-harnesses")), same(opener));
      // The opener's await ends, so it can read its harnesses again.
      expect(returned, isTrue);
    });
  }

  testWidgets("raised as a modal, the bar closes with the X and shows no back button", (tester) async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_appPushedFromOpener());
    await tester.pumpAndSettle();

    await tester.tap(find.text("open-harnesses"));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel("Close settings"), findsOneWidget);
    expect(find.bySemanticsLabel("Back"), findsNothing);
  });

  testWidgets("pushed onto the settings stack, the bar offers Back only", (tester) async {
    snapshots.add(const PluginManagementLoadResult.supported(response: _response, refreshError: null));
    await tester.pumpWidget(_appPushedFromOpener(presentation: HarnessSettingsPresentation.pushed));
    await tester.pumpAndSettle();

    await tester.tap(find.text("open-harnesses"));
    await tester.pumpAndSettle();

    expect(find.byType(HarnessesSettingsScreen), findsOneWidget);
    expect(find.bySemanticsLabel("Close settings"), findsNothing);

    await tester.tap(find.bySemanticsLabel("Back"));
    await tester.pumpAndSettle();

    expect(find.byType(HarnessesSettingsScreen), findsNothing);
    expect(find.text("open-harnesses"), findsOneWidget);
  });
}

/// The signed-in routes without the scope around them, and without Sesori's
/// home and the session page, which need that scope; each test stands in its
/// own home.
List<RouteBase> _signedInRoutes() => [
  for (final route in buildAppRoutesForTesting().whereType<ShellRoute>().single.routes)
    if (!(route is GoRoute && {AppRouteDef.sesori.path, AppRouteDef.sessionDetail.path}.contains(route.path))) route,
];

/// Taps [row] while another harness's sign-in is open, which answers with why
/// instead of starting a second one, and lets the toast run out.
Future<void> _expectSignInStillOpen({required WidgetTester tester, required Key row}) async {
  await tester.tap(find.byKey(row));
  await tester.pump();
  expect(find.text("Finish or cancel the current sign-in first."), findsOneWidget);
  await tester.pump(const Duration(seconds: 10));
  await tester.pumpAndSettle();
}
