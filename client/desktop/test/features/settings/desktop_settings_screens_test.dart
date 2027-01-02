import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart" show defaultTargetPlatform;
import "package:flutter/gestures.dart" show PointerDeviceKind;
import "package:flutter/rendering.dart" show RendererBinding;
import "package:flutter/services.dart" show FontLoader, LogicalKeyboardKey, rootBundle;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:package_info_plus/package_info_plus.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_desktop/core/di/injection.dart";
import "package:sesori_desktop/core/routing/desktop_router.dart";
import "package:sesori_desktop/core/widgets/desktop_cockpit_shell.dart";
import "package:sesori_desktop/core/widgets/desktop_command_palette.dart";
import "package:sesori_desktop/core/widgets/desktop_escape_dismissal.dart";
import "package:sesori_desktop/features/auth_gate/auth_gate.dart";
import "package:sesori_desktop/features/settings/desktop_general_settings_screen.dart";
import "package:sesori_desktop/features/settings/desktop_settings_modal.dart";
import "package:sesori_desktop/features/settings/desktop_update_check_request_listener.dart";
import "package:sesori_desktop/features/settings/desktop_update_section.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

/// Reads no waiting counts, as if every other computer were unreachable.
const _seo = SesoriAgentSummary(
  id: "seo",
  name: "SEO",
  label: null,
  pluginId: "claude",
  sessionNumber: 1,
  sessionId: "s-seo",
  pause: null,
  retiredAt: null,
  outage: null,
);

final _consoleSkill = SesoriSkill(
  id: "console",
  name: "Search Console",
  description: "",
  audience: const SesoriSkillAudience.sesori(),
  learnedByAgentId: "seo",
  createdAt: DateTime(2026, 12, 2).millisecondsSinceEpoch,
  text: "",
);

class _NoCountsSesoriRepository() extends Fake implements SesoriRepository {
  @override
  Future<int?> waitingCountOn({required String bridgeId}) async => null;
}

class _MockBridgeIdentityCubit() extends MockCubit<BridgeIdentityState> implements BridgeIdentityCubit;

class _MockAuthGateCubit() extends MockCubit<AuthGateState> implements AuthGateCubit;
class _MockBridgeControlCubit() extends MockCubit<BridgeControlState> implements BridgeControlCubit;
class _MockFileAccessCubit() extends MockCubit<FileAccessState> implements FileAccessCubit;
class _MockAppearanceStore() extends Mock implements AppearanceStore;
class _MockChatInputModeStore() extends Mock implements ChatInputModeStore;
class _MockDesktopTextSizeCubit() extends MockCubit<DesktopTextSize> implements DesktopTextSizeCubit;
class _MockBridgeSettingsService() extends Mock implements BridgeSettingsService;
class _MockConnectionService() extends Mock implements ConnectionService;
class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockAddedMcpServersRepository() extends Mock implements AddedMcpServersRepository;

class _MockAddedMcpSignInService() extends Mock implements AddedMcpSignInService;
class _MockRouteDispatcher() extends Mock implements RouteDispatcher;
class _MockProductAnalyticsService() extends Mock implements ProductAnalyticsService;

class _MockPluginManagementService() extends Mock implements PluginManagementService {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockAccountDeletionService() extends Mock implements AccountDeletionService;
class _MockDesktopLogoutOrchestrator() extends Mock implements DesktopLogoutOrchestrator;
class _MockDesktopAttentionService() extends Mock implements DesktopAttentionService;
class _MockDesktopUpdateService() extends Mock implements DesktopUpdateService;
class _MockUrlLauncher() extends Mock implements UrlLauncher;
class _MockComputerSwitchDispatcher() extends Mock implements ComputerSwitchDispatcher;
class _MockConnectionOverlayCubit() extends MockCubit<ConnectionOverlayState> implements ConnectionOverlayCubit;

/// A desktop whose own bridge is [bridgeId].
class const _LocalBridge({required final String bridgeId}) implements ActiveBridgeLocality {
  @override
  String? get localBridgeId => bridgeId;

  @override
  Stream<String?> get localBridgeIdStream => Stream.value(bridgeId);

  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == this.bridgeId;
}

const AuthUser _user = AuthUser(
  id: "user-1",
  provider: AuthProvider.github,
  providerUserId: "gh-1",
  providerUsername: "alex",
  email: null,
);
const ServerConnectionConfig _connectionConfig = ServerConnectionConfig(
  relayUrl: "relay.example.com",
  authToken: null,
  bridgeId: null,
);
const HealthResponse _health = HealthResponse(
  healthy: true,
  version: "test",
  filesystemAccessDegraded: false,
);
const ConnectionStatus _connected = ConnectionStatus.connected(config: _connectionConfig, health: _health);
const PluginManagementMetadata _plugin = PluginManagementMetadata(
  setup: PluginSetupMetadata(
    id: "opencode",
    displayName: "OpenCode",
    state: PluginSetupState.ready,
    runtimeVersion: null,
    newerRuntimeVersion: null,
    actionHint: null,
  ),
  runtimeState: PluginRuntimeState.active,
  workState: PluginManagementWorkState.idle,
  installActivity: PluginInstallActivity.idle,
  installProgress: null,
  idleTimeoutMins: 10,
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
const PluginManagementResponse _pluginResponse = PluginManagementResponse(
  snapshotToken: "snapshot-1",
  bridgeId: "bridge-1",
  defaultPluginId: "opencode",
  defaultIdleTimeoutMins: 10,
  plugins: [_plugin],
);
const _bridgeState = BridgeControlState(
  stoppingCommandCount: 0,
  trayAvailability: SystemTrayAvailability.available,
  activity: BridgeControlActivity.idle,
  statusLabel: "Off",
  statusDetail: null,
  processState: BridgeProcessStopped(),
  desiredState: BridgeProcessDesiredState.off,
  toggleTarget: BridgeProcessDesiredState.on,
  launchAtLoginEnabled: false,
  controlStatus: BridgeControlStatus.offline,
  updateState: DesktopUpdateManagedBySystem(),
  otherBridgeSurvived: false,
);

const _waitsForCommand = RestartWait(
  impact: RestartImpact(
    commandCount: 1,
    commandNames: ["npm run dev"],
    subAgentCount: 0,
    subAgentsResumable: true,
    requestCount: 0,
    secretCount: 0,
    scheduledJobCount: 0,
    scheduledJobNames: [],
    unseenPluginIds: [],
    agentTurnRunning: false,
  ),
  sessionCount: 0,
  quietPluginIds: [],
  activityUnavailable: false,
);

void main() {
  setUpAll(() async {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    // Ahem's uniform advances do not represent the packaged settings font at large text scales.
    final font = FontLoader("packages/theme_prego/Satoshi Prego");
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
    registerFallbackValue(AppearanceMode.system);
    registerFallbackValue(RouteStack(paths: const []));
    registerFallbackValue(ChatInputMode.voiceFirst);
    registerFallbackValue(DesktopTextSize.standard);
    registerFallbackValue(DesktopAttentionPreference.enabled);
    registerFallbackValue(DesktopAutomaticUpdates.enabled);
    registerFallbackValue(ComputerSwitchSource.settings);
  });

  late _MockAuthGateCubit authGateCubit;
  late _MockBridgeIdentityCubit bridgeIdentityCubit;
  late _MockAccountDeletionService accountDeletionService;
  late _MockDesktopLogoutOrchestrator desktopLogoutOrchestrator;
  late _MockBridgeControlCubit bridgeControl;
  late _MockAppearanceStore appearanceStore;
  late AppearanceCubit appearanceCubit;
  late _MockDesktopTextSizeCubit textSizeCubit;
  late ChatInputModeCubit chatInputModeCubit;
  late _MockBridgeSettingsService bridgeSettingsService;
  late _MockDesktopAttentionService desktopAttentionService;
  late _MockPluginManagementService pluginService;
  late BehaviorSubject<ConnectionStatus> connectionStatuses;
  late BehaviorSubject<SesoriComputerState> sesoriComputer;
  late MockSesoriAgentsService sesoriAgents;
  late _MockRouteDispatcher routeDispatcher;
  late BehaviorSubject<DesktopAttentionPreference> attentionPreferences;
  late _MockDesktopUpdateService desktopUpdateService;
  late BehaviorSubject<DesktopUpdateProgress?> updateProgress;
  late BehaviorSubject<DesktopUpdateState> updateStates;
  late BehaviorSubject<DesktopAutomaticUpdates> automaticUpdates;
  late BehaviorSubject<ProductAnalyticsState> analyticsStates;
  late BehaviorSubject<PluginManagementLoadResult> pluginSnapshots;
  late BehaviorSubject<Map<String, PluginInstallState>> installStates;
  late BehaviorSubject<Map<String, PluginAuthenticationChallenge>> authenticationChallenges;
  late BehaviorSubject<Map<String, PluginAuthenticationBrowserState>> authenticationBrowserStates;
  late StreamController<PluginAuthenticationTerminalUpdate> authenticationTerminal;
  late int logoutCompletions;
  late _MockFileAccessCubit fileAccess;
  late MockRegisteredBridgesService registeredBridges;
  late _MockComputerSwitchDispatcher computerSwitchDispatcher;
  late _MockConnectionOverlayCubit connectionOverlay;

  setUp(() async {
    await getIt.reset();
    PackageInfo.setMockInitialValues(
      appName: "Sesori",
      packageName: "com.sesori.desktop",
      version: "0.1.0",
      buildNumber: "1",
      buildSignature: "",
    );
    logoutCompletions = 0;
    fileAccess = _MockFileAccessCubit();
    when(() => fileAccess.steps).thenReturn(FullDiskAccessSteps.turnOnInList);
    whenListen(
      fileAccess,
      const Stream<FileAccessState>.empty(),
      initialState: FileAccessState.unsupported,
    );
    when(fileAccess.openSystemSettings).thenAnswer((_) async => true);
    authGateCubit = _MockAuthGateCubit();
    bridgeIdentityCubit = _MockBridgeIdentityCubit();
    when(() => bridgeIdentityCubit.state).thenReturn(BridgeIdentityState.named(bridge: testBridgeSummary()));
    whenListen(
      authGateCubit,
      const Stream<AuthGateState>.empty(),
      initialState: const AuthGateState.signedIn(user: _user),
    );
    bridgeControl = _MockBridgeControlCubit();
    whenListen(bridgeControl, const Stream<BridgeControlState>.empty(), initialState: _bridgeState);
    when(bridgeControl.refreshLaunchAtLogin).thenAnswer((_) async {});
    when(() => bridgeControl.setLaunchAtLogin(enabled: any(named: "enabled"))).thenAnswer((_) async {});
    when(bridgeControl.openLogs).thenAnswer((_) async => true);
    appearanceStore = _MockAppearanceStore();
    final chatInputModeStore = _MockChatInputModeStore();
    when(() => appearanceStore.write(mode: any(named: "mode"))).thenAnswer((_) async {});
    when(() => chatInputModeStore.write(mode: any(named: "mode"))).thenAnswer((_) async {});
    appearanceCubit = AppearanceCubit(store: appearanceStore, initialMode: AppearanceMode.system);
    textSizeCubit = _MockDesktopTextSizeCubit();
    when(() => textSizeCubit.state).thenReturn(DesktopTextSize.standard);
    when(() => textSizeCubit.select(size: any(named: "size"))).thenAnswer((_) async {});
    chatInputModeCubit = ChatInputModeCubit(store: chatInputModeStore, initialMode: ChatInputMode.voiceFirst);
    final connectionService = _MockConnectionService();
    connectionStatuses = BehaviorSubject<ConnectionStatus>.seeded(_connected);
    when(() => connectionService.currentStatus).thenAnswer((_) => connectionStatuses.value);
    when(() => connectionService.status).thenAnswer((_) => connectionStatuses.stream);
    when(() => connectionService.events).thenAnswer((_) => const Stream<SseEvent>.empty());
    sesoriComputer = BehaviorSubject.seeded(const SesoriComputerState.pending());
    final profileService = _MockSesoriProfileService();
    when(() => profileService.computer).thenAnswer((_) => sesoriComputer.stream);
    when(() => profileService.selection).thenAnswer(
      (_) => BehaviorSubject.seeded(const SesoriProfileSelection(bridgeId: "computer-a", profileId: "main")).stream,
    );
    getIt.registerSingleton<SesoriProfileService>(profileService);
    sesoriAgents = MockSesoriAgentsService();
    getIt.registerSingleton<SesoriAgentsService>(sesoriAgents);
    getIt.registerSingleton<SseEventTracker>(MockSseEventTracker());
    bridgeSettingsService = _MockBridgeSettingsService();
    when(bridgeSettingsService.load).thenAnswer(
      (_) async => const BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: PullRequestRefreshSettingsResponse(intervalSeconds: 30),
          yolo: YoloSettingsResponse(enabled: false),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: null,
          preventSleep: null,
        ),
      ),
    );
    when(() => bridgeSettingsService.savedCheckIns).thenAnswer((_) => const Stream<CheckInSettings>.empty());
    getIt.registerSingleton<BridgeSettingsService>(bridgeSettingsService);
    getIt.registerSingleton<ConnectionService>(connectionService);
    when(() => sesoriAgents.agentChats).thenAnswer((_) => const Stream<SesoriAgentChat>.empty());
    getIt.registerSingleton<SesoriAiWriteService>(
      SesoriAiWriteService(agentsService: sesoriAgents, connectionService: connectionService),
    );
    attentionPreferences = BehaviorSubject<DesktopAttentionPreference>.seeded(DesktopAttentionPreference.enabled);
    desktopAttentionService = _MockDesktopAttentionService();
    when(() => desktopAttentionService.currentPreference).thenAnswer((_) => attentionPreferences.value);
    when(() => desktopAttentionService.preference).thenAnswer((_) => attentionPreferences.stream);
    when(() => desktopAttentionService.setPreference(preference: any(named: "preference")))
        .thenAnswer((invocation) async {
          attentionPreferences.add(invocation.namedArguments[#preference] as DesktopAttentionPreference);
        });
    getIt.registerSingleton<DesktopAttentionService>(desktopAttentionService);
    updateStates = BehaviorSubject<DesktopUpdateState>.seeded(
      const DesktopUpdateUnavailable(reason: DesktopUpdateUnavailableReason.developmentBuild),
    );
    automaticUpdates = BehaviorSubject<DesktopAutomaticUpdates>.seeded(DesktopAutomaticUpdates.enabled);
    desktopUpdateService = _MockDesktopUpdateService();
    when(() => desktopUpdateService.states).thenAnswer((_) => updateStates.stream);
    when(() => desktopUpdateService.currentState).thenAnswer((_) => updateStates.value);
    updateProgress = BehaviorSubject<DesktopUpdateProgress?>.seeded(null);
    when(() => desktopUpdateService.progress).thenAnswer((_) => updateProgress.stream);
    when(() => desktopUpdateService.installKind).thenReturn(DesktopInstallKind.linuxPackage);
    when(() => desktopUpdateService.automaticUpdates).thenAnswer((_) => automaticUpdates.stream);
    when(() => desktopUpdateService.currentAutomaticUpdates).thenAnswer((_) => automaticUpdates.value);
    when(() => desktopUpdateService.setAutomaticUpdates(preference: any(named: "preference"))).thenAnswer((
      invocation,
    ) async {
      automaticUpdates.add(invocation.namedArguments[#preference] as DesktopAutomaticUpdates);
    });
    getIt.registerSingleton<DesktopUpdateService>(desktopUpdateService);
    analyticsStates = BehaviorSubject<ProductAnalyticsState>.seeded(
      const ProductAnalyticsState(
        preference: ProductAnalyticsPreferenceKnown(preference: ProductAnalyticsPreference.enabled),
        synchronization: ProductAnalyticsSynchronized(),
        availability: ProductAnalyticsInactive(reason: ProductAnalyticsInactiveReason.runtimeUnavailable),
      ),
    );
    final analyticsService = _MockProductAnalyticsService();
    when(() => analyticsService.state).thenAnswer((_) => analyticsStates.value);
    when(() => analyticsService.stateStream).thenAnswer((_) => analyticsStates.stream);
    getIt.registerSingleton<ProductAnalyticsService>(analyticsService);
    accountDeletionService = _MockAccountDeletionService();
    when(accountDeletionService.isOffered).thenAnswer((_) async => false);
    getIt.registerSingleton<AccountDeletionService>(accountDeletionService);
    desktopLogoutOrchestrator = _MockDesktopLogoutOrchestrator();
    getIt.registerSingleton<DesktopLogoutOrchestrator>(desktopLogoutOrchestrator);
    pluginSnapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
      const PluginManagementLoadResult.supported(response: _pluginResponse, refreshError: null),
    );
    installStates = BehaviorSubject<Map<String, PluginInstallState>>.seeded(const {});
    authenticationChallenges = BehaviorSubject<Map<String, PluginAuthenticationChallenge>>.seeded(const {});
    authenticationBrowserStates = BehaviorSubject<Map<String, PluginAuthenticationBrowserState>>.seeded(const {});
    authenticationTerminal = StreamController<PluginAuthenticationTerminalUpdate>.broadcast(sync: true);
    pluginService = _MockPluginManagementService();
    when(() => pluginService.snapshots).thenAnswer((_) => pluginSnapshots.stream);
    when(() => pluginService.installStates).thenAnswer((_) => installStates.stream);
    when(() => pluginService.authenticationChallenges).thenAnswer((_) => authenticationChallenges.stream);
    when(() => pluginService.authenticationBrowserStates).thenAnswer((_) => authenticationBrowserStates.stream);
    when(() => pluginService.authenticationTerminal).thenAnswer((_) => authenticationTerminal.stream);
    when(pluginService.onDispose).thenAnswer((_) async {});
    getIt.registerSingleton<PluginManagementService>(pluginService);
    getIt.registerSingleton<UrlLauncher>(_MockUrlLauncher());
    getIt.registerSingleton<HarnessTextDraftRepository>(textDraftsForTest());
    registeredBridges = MockRegisteredBridgesService();
    getIt.registerSingleton<RegisteredBridgesService>(registeredBridges);
    getIt.registerSingleton<SelectedComputerService>(FakeSelectedComputerService());
    getIt.registerSingleton<ActiveBridgeLocality>(const FakeActiveBridgeLocality());
    getIt.registerSingleton<SesoriRepository>(_NoCountsSesoriRepository());
    computerSwitchDispatcher = _MockComputerSwitchDispatcher();
    when(
      () => computerSwitchDispatcher.switchTo(
        bridgeId: any(named: "bridgeId"),
        source: any(named: "source"),
      ),
    ).thenAnswer((_) async {});
    getIt.registerSingleton<ComputerSwitchDispatcher>(computerSwitchDispatcher);
    connectionOverlay = _MockConnectionOverlayCubit();
    whenListen(
      connectionOverlay,
      const Stream<ConnectionOverlayState>.empty(),
      initialState: const ConnectionOverlayState.hidden(connected: true),
    );
  });

  tearDown(() async {
    await getIt.reset();
    await appearanceCubit.close();
    await textSizeCubit.close();
    await attentionPreferences.close();
    await updateStates.close();
    await automaticUpdates.close();
    await connectionStatuses.close();
    await sesoriComputer.close();
    await chatInputModeCubit.close();
    await analyticsStates.close();
    await pluginSnapshots.close();
    await installStates.close();
    await authenticationChallenges.close();
    await authenticationBrowserStates.close();
    await authenticationTerminal.close();
  });

  Future<GoRouter> openWith({
    required WidgetTester tester,
    required Future<void> Function({required BuildContext context}) show,
  }) async {
    final router = GoRouter(
      initialLocation: "/session",
      routes: [
        ShellRoute(
          // Below the root navigator, as in the cockpit.
          builder: (_, state, child) => MultiBlocProvider(
            providers: [
              BlocProvider<AuthGateCubit>.value(value: authGateCubit),
              BlocProvider<BridgeIdentityCubit>.value(value: bridgeIdentityCubit),
            ],
            child: Builder(
              builder: (context) {
                // Exercise registered shortcuts without mounting production DI or the cockpit.
                final shell = buildDesktopRoutes().single as ShellRoute;
                final gate = (shell.builder ?? fail("no builder"))(context, state, child) as AuthGate;
                final provider = gate.child as DesktopCockpitCubitProvider;
                final cockpit = ((provider.child as DesktopUpdateCheckRequestListener).child as Builder).builder(
                  context,
                ) as DesktopCockpitShell;
                return CallbackShortcuts(
                  bindings: {desktopShortcut(key: LogicalKeyboardKey.comma): cockpit.onOpenSettings},
                  child: cockpit.child,
                );
              },
            ),
          ),
          routes: [
            GoRoute(
              path: "/session",
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () => unawaited(show(context: context)),
                  child: const Text("open"),
                ),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<BridgeControlCubit>.value(value: bridgeControl),
          BlocProvider<DesktopRestartOfferCubit>(
            create: (_) => testDesktopRestartOfferCubit(state: const DesktopRestartOfferState.hidden()),
          ),
          BlocProvider<HostUpdateCubit>(
            create: (_) => testHostUpdateCubit(state: const HostUpdateState.hidden()),
          ),
          BlocProvider<FileAccessCubit>.value(value: fileAccess),
          BlocProvider<AppearanceCubit>.value(value: appearanceCubit),
          BlocProvider<DesktopTextSizeCubit>.value(value: textSizeCubit),
          BlocProvider<ChatInputModeCubit>.value(value: chatInputModeCubit),
          BlocProvider<ConnectionOverlayCubit>.value(value: connectionOverlay),
        ],
        // As in the desktop shell, so owned sheets open as dialogs.
        child: PregoInteractionScope(
          mode: PregoInteractionMode.pointer,
          child: MaterialApp.router(
            routerConfig: router,
            theme: buildPregoThemeData(brightness: Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (_, child) => DesktopEscapeDismissal(child: child ?? fail("MaterialApp built no child")),
          ),
        ),
      ),
    );
    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();
    return router;
  }

  Future<GoRouter> open({required WidgetTester tester, required DesktopSettingsTab tab}) => openWith(
    tester: tester,
    show: ({required context}) => showDesktopSettingsModal(
      context: context,
      initialTab: tab,
      onLogoutCompleted: () => logoutCompletions++,
    ),
  );

  /// As every Harness settings entry point opens it: on the list, or on
  /// [pluginId]'s own page.
  Future<GoRouter> openHarnesses({required WidgetTester tester, String? pluginId}) => openWith(
    tester: tester,
    show: ({required context}) => showDesktopHarnessSettings(
      context: context,
      pluginId: pluginId,
      onLogoutCompleted: () => logoutCompletions++,
    ),
  );

  bool selected({required WidgetTester tester, required DesktopSettingsTab tab}) {
    final row = find.byKey(ValueKey("desktop-settings-tab-${tab.name}"));
    return tester
            .widget<Semantics>(find.descendant(of: row, matching: find.byType(Semantics)).first)
            .properties
            .selected ??
        false;
  }

  Future<void> select({required WidgetTester tester, required DesktopSettingsTab tab}) async {
    await tester.tap(find.byKey(ValueKey("desktop-settings-tab-${tab.name}")));
    await tester.pumpAndSettle();
  }

  Widget app({required Widget child}) => MaterialApp(
    theme: buildPregoThemeData(brightness: Brightness.light),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );

  Widget updateSection() => app(
    child: MultiBlocProvider(
      providers: [
        BlocProvider<BridgeControlCubit>.value(value: bridgeControl),
        BlocProvider<DesktopRestartOfferCubit>(
          create: (_) => testDesktopRestartOfferCubit(state: const DesktopRestartOfferState.hidden()),
        ),
        BlocProvider<HostUpdateCubit>(
          create: (_) => testHostUpdateCubit(state: const HostUpdateState.hidden()),
        ),
        BlocProvider(create: (_) => DesktopUpdateCubit(service: desktopUpdateService)),
      ],
      child: const Scaffold(body: DesktopUpdateSection(requests: 0)),
    ),
  );

  testWidgets("a development build offers no updater controls", (tester) async {
    await tester.pumpWidget(updateSection());
    expect(find.text("Development build"), findsOneWidget);
    expect(find.text("Check for updates"), findsNothing);
    expect(find.byType(PregoSwitch), findsNothing);
  });

  testWidgets("a package install toggles and checks, then Restart to update takes the check's place", (tester) async {
    updateStates.add(const DesktopUpdateManagedBySystem());
    when(() => desktopUpdateService.check(userStarted: true)).thenAnswer((_) async {
      updateStates.add(const DesktopUpdateReady(version: "1.10.0", internalBuildNumber: 1066));
      return DesktopUpdateCheckOutcome.finished;
    });
    when(bridgeControl.askToRestartToUpdate).thenAnswer((_) async {});
    await tester.pumpWidget(updateSection());
    expect(find.text("Restart to update"), findsNothing);

    await tester.tap(find.byType(PregoSwitch));
    await tester.pump();
    verify(() => desktopUpdateService.setAutomaticUpdates(preference: DesktopAutomaticUpdates.disabled)).called(1);
    expect(tester.widget<PregoSwitch>(find.byType(PregoSwitch)).value, isFalse);

    final checkRow = tester.getTopLeft(find.text("Check for updates"));
    await tester.tap(find.text("Check for updates"));
    await tester.pumpAndSettle();
    verify(() => desktopUpdateService.check(userStarted: true)).called(1);
    // The restart row replaces the check row in place.
    expect(find.text("Check for updates"), findsNothing);
    expect(tester.getTopLeft(find.text("Restart to update")), checkRow);
    expect(find.textContaining("Version 1.10.0 (build 1066) is ready"), findsOneWidget);

    await tester.tap(find.text("Restart to update"));
    await tester.pump();
    verify(bridgeControl.askToRestartToUpdate).called(1);
  });

  testWidgets("while the controls are locked, Restart to update says why instead of restarting", (tester) async {
    updateStates.add(const DesktopUpdateReady(version: "1.10.0", internalBuildNumber: null));
    whenListen(
      bridgeControl,
      const Stream<BridgeControlState>.empty(),
      initialState: const BridgeControlState(
        stoppingCommandCount: 0,
        trayAvailability: SystemTrayAvailability.available,
        activity: BridgeControlActivity.toggling,
        statusLabel: "Off",
        statusDetail: null,
        processState: BridgeProcessStopped(),
        desiredState: BridgeProcessDesiredState.off,
        toggleTarget: BridgeProcessDesiredState.on,
        launchAtLoginEnabled: false,
        controlStatus: BridgeControlStatus.offline,
        updateState: DesktopUpdateReady(version: "1.10.0", internalBuildNumber: null),
        otherBridgeSurvived: false,
      ),
    );
    when(bridgeControl.askToRestartToUpdate).thenAnswer((_) async {});
    await tester.pumpWidget(updateSection());
    await tester.pumpAndSettle();
    const reason = "Wait for the bridge to finish turning on or off, then restart.";
    expect(find.text(reason), findsNothing);

    await tester.tap(find.text("Restart to update"));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(reason), findsOneWidget);
    verifyNever(bridgeControl.askToRestartToUpdate);
    await tester.pumpAndSettle(const Duration(seconds: 2));
  });

  testWidgets("while a restart waits, the row names what for and a tap opens the question", (tester) async {
    const ready = DesktopUpdateReady(version: "1.10.0", internalBuildNumber: null);
    updateStates.add(ready);
    whenListen(
      bridgeControl,
      const Stream<BridgeControlState>.empty(),
      initialState: BridgeControlState(
        stoppingCommandCount: 0,
        trayAvailability: SystemTrayAvailability.available,
        activity: BridgeControlActivity.idle,
        statusLabel: "Connected",
        statusDetail: null,
        processState: const BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
        toggleTarget: BridgeProcessDesiredState.off,
        launchAtLoginEnabled: false,
        controlStatus: BridgeControlStatus.offline.copyWith(
          updateOffer: const DesktopUpdateOffer.restartWhenIdle(
            update: DesktopUpdateVersion(version: "1.10.0", internalBuildNumber: null),
            waitingFor: _waitsForCommand,
          ),
        ),
        updateState: ready,
        otherBridgeSurvived: false,
      ),
    );
    when(bridgeControl.askToRestartToUpdate).thenAnswer((_) async {});
    await tester.pumpWidget(updateSection());
    await tester.pumpAndSettle();

    await tester.tap(find.text("Waiting for npm run dev"));
    verify(bridgeControl.askToRestartToUpdate).called(1);
  });

  for (final (agents, commands, title, subtitle) in [
    (2, 0, "Stopping 2 agents…", "Sesori's agents go on after the restart. Then Sesori installs 2.0.1 and reopens."),
    (
      2,
      2,
      "Stopping 2 agents and 2 commands…",
      "Sesori's agents go on after the restart. Then Sesori installs 2.0.1 and reopens.",
    ),
    (1, 0, "Stopping 1 agent…", "Sesori's agents go on after the restart. Then Sesori installs 2.0.1 and reopens."),
    (0, 0, "Restarting…", "Sesori closes and reopens with version 2.0.1."),
  ]) {
    testWidgets(
      "after the click with $agents agents and $commands commands the row reads $title; another click says why",
      (
        tester,
      ) async {
        updateStates.add(const DesktopUpdateReady(version: "2.0.1", internalBuildNumber: null));
        whenListen(
          bridgeControl,
          const Stream<BridgeControlState>.empty(),
          initialState: BridgeControlState(
            stoppingCommandCount: commands,
            trayAvailability: SystemTrayAvailability.available,
            activity: BridgeControlActivity.restartingToUpdate,
            statusLabel: "Running",
            statusDetail: null,
            processState: const BridgeProcessRunning(pid: 42),
            desiredState: BridgeProcessDesiredState.on,
            toggleTarget: BridgeProcessDesiredState.off,
            launchAtLoginEnabled: false,
            controlStatus: BridgeControlStatus(
              startup: ControlStartupState.ready,
              helperOnline: true,
              bridgeId: null,
              relay: ControlRelayConnectionState.connected,
              unhealthyPlugins: const [],
              activeSessionCount: agents,
              updateOffer: const DesktopUpdateOffer.none(),
            ),
            updateState: const DesktopUpdateReady(version: "2.0.1", internalBuildNumber: null),
            otherBridgeSurvived: false,
          ),
        );
        await tester.pumpWidget(updateSection());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text(title), findsOneWidget);
        expect(find.text(subtitle), findsOneWidget);
        expect(find.text("Restart to update"), findsNothing);

        await tester.tap(find.text(title));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text("Already restarting. Sesori reopens on its own."), findsOneWidget);
        verifyNever(bridgeControl.askToRestartToUpdate);
        await tester.pumpAndSettle(const Duration(seconds: 2));
      },
    );
  }

  testWidgets("a found update names itself, its download and its last step, then Restart to update", (tester) async {
    updateStates.add(const DesktopUpdateIdle());
    when(() => desktopUpdateService.installKind).thenReturn(DesktopInstallKind.velopack);
    final Completer<DesktopUpdateCheckOutcome> check = Completer<DesktopUpdateCheckOutcome>();
    when(() => desktopUpdateService.check(userStarted: true)).thenAnswer((_) => check.future);
    await tester.pumpWidget(updateSection());
    await tester.tap(find.text("Check for updates"));
    await tester.pump();

    DesktopUpdateDownloading downloading({required DesktopUpdateDownloadBytes? bytes}) =>
        DesktopUpdateDownloading(version: "2.0.4", internalBuildNumber: 1400, bytes: bytes);
    double? ring() => tester.widget<PregoProgressRing>(find.byType(PregoProgressRing)).fraction;

    updateProgress.add(downloading(bytes: null));
    await tester.pumpAndSettle();
    expect(find.text("Check for updates"), findsNothing);
    expect(find.text("Update found: 2.0.4 (build 1400)"), findsOneWidget);
    expect(find.text("Downloading…"), findsOneWidget);
    expect(ring(), isNull);

    updateProgress.add(downloading(bytes: const DesktopUpdateDownloadBytes(received: 12000000, total: 48000000)));
    await tester.pumpAndSettle();
    expect(find.text("Downloading 12 / 48 MB"), findsOneWidget);
    expect(ring(), 0.25);

    updateProgress.add(const DesktopUpdatePreparing(version: "2.0.4", internalBuildNumber: 1400));
    await tester.pumpAndSettle();
    expect(find.text("Update found: 2.0.4 (build 1400)"), findsOneWidget);
    expect(find.text("Finishing up…"), findsOneWidget);
    expect(ring(), isNull);

    updateStates.add(const DesktopUpdateReady(version: "2.0.4", internalBuildNumber: 1400));
    updateProgress.add(null);
    check.complete(DesktopUpdateCheckOutcome.finished);
    await tester.pumpAndSettle();
    expect(find.text("Restart to update"), findsOneWidget);
    expect(find.textContaining("Update found"), findsNothing);
  });

  testWidgets("a waiting update keeps Restart to update while a newer one downloads", (tester) async {
    updateStates.add(const DesktopUpdateReady(version: "2.0.4", internalBuildNumber: null));
    updateProgress.add(const DesktopUpdateDownloading(version: "2.0.5", internalBuildNumber: null, bytes: null));
    await tester.pumpWidget(updateSection());

    expect(find.text("Restart to update"), findsOneWidget);
    expect(find.textContaining("Update found"), findsNothing);
  });

  testWidgets("a failed download says so and offers Check now", (tester) async {
    updateStates.add(const DesktopUpdateIdle());
    when(() => desktopUpdateService.installKind).thenReturn(DesktopInstallKind.velopack);
    when(() => desktopUpdateService.check(userStarted: true))
        .thenAnswer((_) async => DesktopUpdateCheckOutcome.downloadFailed);
    await tester.pumpWidget(updateSection());

    await tester.tap(find.text("Check for updates"));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't download the update. Try again later."), findsOneWidget);
    expect(find.text("Check now"), findsOneWidget);

    await tester.pump(DesktopUpdateCubit.checkResultDuration);
    await tester.pumpAndSettle();
    expect(find.text("Couldn't download the update. Try again later."), findsNothing);
  });

  testWidgets("Check for updates shows progress, then up to date for a few seconds", (tester) async {
    updateStates.add(const DesktopUpdateIdle());
    when(() => desktopUpdateService.installKind).thenReturn(DesktopInstallKind.velopack);
    final Completer<DesktopUpdateCheckOutcome> check = Completer<DesktopUpdateCheckOutcome>();
    when(() => desktopUpdateService.check(userStarted: true)).thenAnswer((_) => check.future);
    await tester.pumpWidget(updateSection());

    await tester.tap(find.text("Check for updates"));
    await tester.pump();
    expect(find.text("Checking for updates…"), findsOneWidget);
    expect(find.byType(PregoActivityIndicator), findsOneWidget);

    check.complete(DesktopUpdateCheckOutcome.finished);
    await tester.pumpAndSettle();
    expect(find.text("You're up to date"), findsOneWidget);

    await tester.pump(DesktopUpdateCubit.checkResultDuration);
    await tester.pumpAndSettle();
    expect(find.text("You're up to date"), findsNothing);
    expect(find.text("Check now"), findsNothing);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets(
      "at ${(scale * 100).toInt()}% text, Check for updates keeps one height through every stage",
      (
        tester,
      ) async {
        updateStates.add(const DesktopUpdateIdle());
        when(() => desktopUpdateService.installKind).thenReturn(DesktopInstallKind.velopack);
        final Completer<DesktopUpdateCheckOutcome> check = Completer<DesktopUpdateCheckOutcome>();
        when(() => desktopUpdateService.check(userStarted: true)).thenAnswer((_) => check.future);
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: PregoInteractionScope(mode: PregoInteractionMode.pointer, child: updateSection()),
          ),
        );
        final row = find.ancestor(of: find.text("Check for updates"), matching: find.byType(PregoGroupedRow));
        final found = find.ancestor(
          of: find.text("Update found: 2.0.4 (build 1400)"),
          matching: find.byType(PregoGroupedRow),
        );
        final double idleHeight = tester.getSize(row).height;

        await tester.tap(find.text("Check for updates"));
        await tester.pumpAndSettle();
        expect(find.text("Checking for updates…"), findsOneWidget);
        expect(tester.getSize(row).height, idleHeight);

        for (final bytes in [null, const DesktopUpdateDownloadBytes(received: 12000000, total: 48000000)]) {
          updateProgress.add(DesktopUpdateDownloading(version: "2.0.4", internalBuildNumber: 1400, bytes: bytes));
          await tester.pumpAndSettle();
          expect(tester.getSize(found).height, idleHeight);
        }
        updateProgress.add(null);

        check.complete(DesktopUpdateCheckOutcome.checkFailed);
        await tester.pumpAndSettle();
        expect(find.text("Check now"), findsOneWidget);
        expect(tester.getSize(row).height, idleHeight);

        await tester.pump(DesktopUpdateCubit.checkResultDuration);
        await tester.pumpAndSettle();
        expect(tester.getSize(row).height, idleHeight);
      },
    );
  }

  testWidgets("an idle Velopack install shows Check for updates alone, at the height a status needs", (
    tester,
  ) async {
    updateStates.add(const DesktopUpdateIdle());
    when(() => desktopUpdateService.installKind).thenReturn(DesktopInstallKind.velopack);
    when(() => desktopUpdateService.check(userStarted: true))
        .thenAnswer((_) async => DesktopUpdateCheckOutcome.checkFailed);
    await tester.pumpWidget(updateSection());
    expect(find.byType(PregoSwitch), findsOneWidget);
    expect(find.text("Restart to update"), findsNothing);
    expect(find.text("Check now"), findsNothing);
    final row = find.ancestor(of: find.text("Check for updates"), matching: find.byType(PregoGroupedRow));
    expect(
      find.descendant(of: row, matching: find.byWidgetPredicate((widget) => widget is Text)),
      findsOneWidget,
    );
    final double idleHeight = tester.getSize(row).height;

    await tester.tap(find.text("Check for updates"));
    await tester.pumpAndSettle();
    verify(() => desktopUpdateService.check(userStarted: true)).called(1);
    expect(find.text("Couldn't check for updates. Try again later."), findsOneWidget);
    expect(find.text("Check now"), findsOneWidget);
    expect(tester.getSize(row).height, greaterThanOrEqualTo(idleHeight));

    await tester.pump(DesktopUpdateCubit.checkResultDuration);
    await tester.pumpAndSettle();
    expect(find.text("Check now"), findsNothing);
    expect(tester.getSize(row).height, idleHeight);
  });

  for (final access in FileAccessState.values) {
    testWidgets("Bridge shows local permission $access", (tester) async {
      whenListen(
        fileAccess,
        const Stream<FileAccessState>.empty(),
        initialState: access,
      );
      await open(tester: tester, tab: DesktopSettingsTab.bridge);
      if (access == FileAccessState.unsupported) {
        expect(find.text("Full Disk Access"), findsNothing);
      } else {
        final title = find.text("Full Disk Access");
        await Scrollable.ensureVisible(tester.element(title), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(title);
        verify(fileAccess.openSystemSettings).called(1);
        final accessOff = switch (access) {
          FileAccessState.denied || FileAccessState.waiting || FileAccessState.dismissed => true,
          FileAccessState.unknown ||
          FileAccessState.unsupported ||
          FileAccessState.justGranted ||
          FileAccessState.granted => false,
        };
        expect(
          find.textContaining("Turn on Sesori in the list. Not there? Press + and choose it."),
          accessOff ? findsOneWidget : findsNothing,
        );
        expect(find.text("This computer"), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets("General offers the four text sizes and marks the current one", (tester) async {
    when(() => textSizeCubit.state).thenReturn(DesktopTextSize.large);
    await open(tester: tester, tab: DesktopSettingsTab.general);
    expect(find.text("Text size"), findsOneWidget);
    for (final label in ["Small", "Default", "Large", "Larger"]) {
      expect(find.text(label), findsOneWidget);
    }
    bool selected(String size) =>
        tester
            .widget<Semantics>(
              find
                  .descendant(of: find.byKey(ValueKey("desktop-text-size-$size")), matching: find.byType(Semantics))
                  .first,
            )
            .properties
            .selected ??
        false;
    expect(selected("large"), isTrue);
    expect(selected("standard"), isFalse);

    await tester.tap(find.byKey(const ValueKey("desktop-text-size-larger")));
    await tester.pumpAndSettle();

    verify(() => textSizeCubit.select(size: DesktopTextSize.larger)).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets("the menu's Check for Updates… opens General on the update row and checks, once per request", (
    tester,
  ) async {
    updateStates.add(const DesktopUpdateIdle());
    when(() => desktopUpdateService.installKind).thenReturn(DesktopInstallKind.macosSparkle);
    final Completer<DesktopUpdateCheckOutcome> check = Completer<DesktopUpdateCheckOutcome>();
    when(() => desktopUpdateService.check(userStarted: true)).thenAnswer((_) => check.future);
    final requests = StreamController<void>.broadcast();
    addTearDown(requests.close);
    when(() => desktopUpdateService.checkRequests).thenAnswer((_) => requests.stream);
    await openWith(
      tester: tester,
      show: ({required context}) => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => DesktopUpdateCheckRequestListener(
            onRequested: ({required context}) =>
                showDesktopUpdateSettings(context: context, onLogoutCompleted: () => logoutCompletions++),
            child: const Scaffold(),
          ),
        ),
      ),
    );

    requests.add(null);
    await tester.pumpAndSettle();
    expect(selected(tester: tester, tab: DesktopSettingsTab.general), isTrue);
    expect(find.text("Checking for updates…").hitTestable(), findsOneWidget);
    verify(() => desktopUpdateService.check(userStarted: true)).called(1);

    // Coming back to the tab is no new request.
    await select(tester: tester, tab: DesktopSettingsTab.notifications);
    await select(tester: tester, tab: DesktopSettingsTab.general);
    verifyNever(() => desktopUpdateService.check(userStarted: true));

    // A window that is already open goes to the row itself.
    await select(tester: tester, tab: DesktopSettingsTab.notifications);
    requests.add(null);
    await tester.pumpAndSettle();
    expect(find.text("Checking for updates…").hitTestable(), findsOneWidget);
    expect(find.byKey(const ValueKey("desktop-settings-tab-general")), findsOneWidget);
    verify(() => desktopUpdateService.check(userStarted: true)).called(1);
  });

  testWidgets("General composes preferences instead of a mobile navigation menu", (tester) async {
    final router = await open(tester: tester, tab: DesktopSettingsTab.general);
    expect(router.state.uri.path, "/session");
    expect(find.byType(SettingsView), findsNothing);
    expect(find.byKey(const ValueKey("desktop-theme-system")), findsOneWidget);
    expect(find.byType(ChatInputModePicker), findsNothing);
    expect(find.text("Default input"), findsNothing);
    expect(find.text("Desktop updates"), findsOneWidget);
    expect(find.text("Development build"), findsOneWidget);
    expect(find.text("alex"), findsNothing);
    expect(find.text("YOLO mode"), findsNothing);
    expect(find.text("AI interactions"), findsNothing);
    verify(bridgeControl.refreshLaunchAtLogin).called(1);
    verifyNever(bridgeSettingsService.load);
    await tester.tap(find.text("Dark"));
    await tester.pumpAndSettle();
    expect(appearanceCubit.state, AppearanceMode.dark);
    await tester.ensureVisible(find.text("Launch Sesori at login"));
    await tester.tap(find.byType(PregoSwitch));
    verify(() => bridgeControl.setLaunchAtLogin(enabled: true)).called(1);
    await tester.ensureVisible(find.text("v0.1.0 (1)"));
    await tester.pump();
    expect(find.text("v0.1.0 (1)").hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  /// Opens Sesori profile Main, with agent SEO, on the connected computer.
  void openSesoriProfile() {
    const profile = SesoriProfileSummary(
      id: "main",
      name: "Main",
      pluginId: "claude",
      openCount: 0,
      agentCount: 0,
      skillCount: 0,
      orchestrator: SesoriOrchestratorSummary(
        agentId: "sesori",
        projectId: "scratch",
        sessionNumber: 1,
        sessionId: "sesori-session",
      ),
    );
    const harnesses = [
      SesoriEligibleHarness(pluginId: "claude", name: "Claude Code", available: true, unavailableReason: null),
    ];
    when(
      () => sesoriAgents.loadAi(
        agentId: "sesori",
        known: any(named: "known"),
      ),
    ).thenAnswer(
      (_) async => (
        sessionId: "sesori-session",
        sessionNumber: 1,
        projectId: "scratch",
        pluginId: "claude",
        model: const AgentModel(providerID: "anthropic", modelID: "opus-5.5", variant: "high"),
        accountId: null,
      ),
    );
    when(
      () => sesoriAgents.switchableAccounts(pluginIds: {"claude"}),
    ).thenAnswer((_) async => {"claude": const <HarnessAccountSummary>[]});
    when(() => sesoriAgents.loadProfileSkills(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriProfileSkills(
          agents: const [_seo],
          everyone: const [],
          sesoriOnly: const [],
          byAgent: {
            "seo": [_consoleSkill],
          },
        ),
      ),
    );
    when(
      () => sesoriAgents.loadModels(projectId: "scratch", pluginId: "claude"),
    ).thenAnswer((_) async => const <ProviderInfo>[]);
    sesoriComputer.add(
      const SesoriComputerState.ready(
        bridgeId: "computer-a",
        sesori: SesoriState(
          profiles: [profile],
          eligibleHarnesses: harnesses,
          supportsOrchestratorHarness: true,
          supportsAddedMcpServers: true,
        ),
        openProfile: profile,
      ),
    );
  }

  /// Agent SEO's page loads, with its ⋯ menu, and the main window's routes
  /// land in [replacedStacks].
  void stubSeoPage() {
    final sessionRepository = MockSessionRepository();
    routeDispatcher = _MockRouteDispatcher();
    getIt
      ..registerSingleton<SessionRepository>(sessionRepository)
      ..registerSingleton<AgentStopService>(
        AgentStopService(
          abortService: SessionAbortService(repository: sessionRepository),
          sessionRepository: sessionRepository,
          composerDraftRepository: inMemoryComposerDraftRepository(),
        ),
      )
      ..registerSingleton<RouteDispatcher>(routeDispatcher);
    when(() => routeDispatcher.homePath).thenReturn("/sesori");
    when(
      () => sesoriAgents.loadAgentPage(
        computer: any(named: "computer"),
        profileId: "main",
        agentId: "seo",
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriAgentPage.found(
          agent: _seo,
          projectId: "project-1",
          canSetModel: false,
          accounts: const {},
          harnesses: const [],
          work: const [],
          wakeUps: const [],
          pullRequests: ApiResponse.success(const []),
          recurring: const [],
          skills: const SesoriAgentSkills(instructions: null, own: [], shared: []),
        ),
      ),
    );
    when(
      () => sesoriAgents.loadPullRequests(profileId: "main"),
    ).thenAnswer((_) async => ApiResponse.success(const <SesoriPullRequest>[]));
    when(
      () => sesoriAgents.loadWorktrees(
        computer: any(named: "computer"),
        agentId: "seo",
      ),
    ).thenAnswer((_) async => ApiResponse.success(const <SesoriAgentWorktree>[]));
    when(
      () => sesoriAgents.loadAi(
        agentId: "seo",
        known: any(named: "known"),
      ),
    ).thenAnswer((_) async => null);
  }

  testWidgets("General leads with Sesori's AI once a profile is open, and its row opens the AI sheet", (tester) async {
    openSesoriProfile();

    await open(tester: tester, tab: DesktopSettingsTab.general);
    expect(find.text("Sesori · Main"), findsOneWidget);
    expect(find.text("Claude Code · opus-5.5 · High"), findsOneWidget);
    final row = find.byKey(const Key("sesori-settings-ai"));
    // 52, and the divider above Check-ins.
    expect(tester.getSize(row).height, 53);
    // The whole row is one click target: its name, its value and its far edge.
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    for (final point in [
      tester.getCenter(find.text("Sesori's AI")),
      tester.getCenter(find.text("Claude Code · opus-5.5 · High")),
      tester.getTopRight(row) + const Offset(-4, 4),
    ]) {
      await mouse.moveTo(point);
      await tester.pump();
      expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1), SystemMouseCursors.click);
    }

    await tester.tap(find.byKey(const Key("sesori-settings-ai")));
    await tester.pumpAndSettle();
    // Once to name the row's model, and once for the sheet's list.
    verify(() => sesoriAgents.loadModels(projectId: "scratch", pluginId: "claude")).called(2);
    expect(tester.takeException(), isNull);
  });

  testWidgets("Check-ins and Skills open inside the General tab, an agent's page over them, each with Back", (
    tester,
  ) async {
    openSesoriProfile();
    stubSeoPage();

    await open(tester: tester, tab: DesktopSettingsTab.general);
    expect(find.byKey(const Key("sesori-settings-check-ins")), findsOneWidget);
    expect(find.byKey(const Key("sesori-settings-skills")), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-settings-check-ins")));
    await tester.pumpAndSettle();
    expect(find.byType(CheckInsSettingsView), findsOneWidget);
    expect(find.byType(DesktopGeneralSettingsScreen), findsNothing);

    // An agent's row opens its page over Check-ins, and Back returns there.
    await tester.tap(find.text("SEO"));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriAgentView), findsOneWidget);
    expect(find.byType(CheckInsSettingsView), findsNothing);
    await tester.tap(find.bySemanticsLabel("Back"));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriAgentView), findsNothing);
    expect(find.byType(CheckInsSettingsView), findsOneWidget);

    await tester.tap(find.text("Back"));
    await tester.pumpAndSettle();
    expect(find.byType(DesktopGeneralSettingsScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-settings-skills")));
    await tester.pumpAndSettle();
    expect(find.byType(SkillsSettingsView), findsOneWidget);

    // Picking a tab leaves the page.
    await select(tester: tester, tab: DesktopSettingsTab.general);
    expect(find.byType(SkillsSettingsView), findsNothing);
    expect(find.byType(DesktopGeneralSettingsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("MCP servers opens over General, adds from its sheet, and goes back", (tester) async {
    openSesoriProfile();
    final servers = _MockAddedMcpServersRepository();
    getIt.registerSingleton<AddedMcpServersRepository>(servers);
    getIt.registerSingleton<AddedMcpSignInService>(_MockAddedMcpSignInService());
    when(() => servers.list(profileId: "main")).thenAnswer((_) async => const []);
    await open(tester: tester, tab: DesktopSettingsTab.general);
    await tester.tap(find.byKey(const Key("sesori-settings-mcp-servers")));
    await tester.pumpAndSettle();
    expect(find.byType(McpServersSettingsView), findsOneWidget);

    await tester.tap(find.byKey(const Key("mcp-servers-add")));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("add-mcp-server-address")), findsOneWidget);
    Navigator.of(tester.element(find.byKey(const Key("add-mcp-server-address")))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text("Back"));
    await tester.pumpAndSettle();
    expect(find.byType(McpServersSettingsView), findsNothing);
    expect(find.byKey(const Key("sesori-settings-mcp-servers")), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("adding an MCP server closes only its sheet, and the page behind shows the server", (tester) async {
    openSesoriProfile();
    final events = StreamController<SseEvent>.broadcast();
    addTearDown(events.close);
    when(() => getIt<ConnectionService>().events).thenAnswer((_) => events.stream);
    final servers = _MockAddedMcpServersRepository();
    getIt.registerSingleton<AddedMcpServersRepository>(servers);
    getIt.registerSingleton<AddedMcpSignInService>(_MockAddedMcpSignInService());
    when(() => servers.list(profileId: "main")).thenAnswer((_) async => const []);
    when(
      () => servers.add(
        attemptId: any(named: "attemptId"),
        profileId: "main",
        name: "Notes",
        address: "https://mcp.example.com",
        key: null,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      when(() => servers.list(profileId: "main")).thenAnswer(
        (_) async => const [
          AddedMcpServerSummary(
            id: "notes",
            name: "Notes",
            signIn: AddedMcpServerSignIn.none,
            status: AddedMcpServerStatus.ready,
            users: AddedMcpServerUsers.all,
            toolCount: 2,
          ),
        ],
      );
      events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
      return const AddedMcpServerAdded();
    });
    await open(tester: tester, tab: DesktopSettingsTab.general);
    await tester.tap(find.byKey(const Key("sesori-settings-mcp-servers")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("mcp-servers-add")));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key("add-mcp-server-address")), "https://mcp.example.com");
    await tester.enterText(find.byKey(const Key("add-mcp-server-name")), "Notes");
    await tester.ensureVisible(find.byKey(const Key("add-mcp-server-add")));
    await tester.tap(find.byKey(const Key("add-mcp-server-add")));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("add-mcp-server-address")), findsNothing);
    expect(find.byKey(const ValueKey("desktop-settings-tab-general")), findsOneWidget);
    expect(find.byType(McpServersSettingsView), findsOneWidget);
    expect(find.byKey(const ValueKey("mcp-server-notes")), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (name, rowKey) in [("Check-ins", "sesori-settings-check-ins"), ("Skills", "sesori-settings-skills")]) {
    testWidgets("an agent's ⋯ on $name clears the window's close and opens its session in the main window", (
      tester,
    ) async {
      openSesoriProfile();
      stubSeoPage();
      await open(tester: tester, tab: DesktopSettingsTab.general);
      await tester.tap(find.byKey(Key(rowKey)));
      await tester.pumpAndSettle();
      // Skills names the agent with its count.
      await tester.tap(find.textContaining("SEO"));
      await tester.pumpAndSettle();

      final close = tester.getRect(find.byKey(const Key("desktop-settings-close")));
      expect(close.overlaps(tester.getRect(find.bySemanticsLabel("Pause"))), isFalse);
      expect(find.byKey(const Key("desktop-settings-modal")), findsOneWidget);
      await tester.tap(find.byKey(const Key("sesori-agent-open-chat")));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("desktop-settings-modal")), findsNothing);
      final stack = verify(() => routeDispatcher.replaceStack(stack: captureAny(named: "stack"))).captured.single;
      expect((stack as RouteStack).paths.first, "/sesori");
      expect(stack.paths.last, contains("s-seo"));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets("a logs folder or System Settings that doesn't open says so", (tester) async {
    when(bridgeControl.openLogs).thenAnswer((_) async => false);
    when(fileAccess.openSystemSettings).thenAnswer((_) async => false);
    whenListen(
      fileAccess,
      const Stream<FileAccessState>.empty(),
      initialState: FileAccessState.denied,
    );
    await open(tester: tester, tab: DesktopSettingsTab.bridge);

    for (final (:row, :alert) in [
      (row: "Open logs", alert: "Could not open the logs folder"),
      (row: "Full Disk Access", alert: "Could not open System Settings"),
    ]) {
      await Scrollable.ensureVisible(tester.element(find.text(row)), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      expect(find.text(alert), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 4));
      expect(find.text(alert), findsNothing);
    }
  });

  testWidgets("Bridge distinguishes connected configuration from local diagnostics", (tester) async {
    await open(tester: tester, tab: DesktopSettingsTab.bridge);
    expect(find.text("Desktop updates"), findsNothing);
    expect(find.text("Connected bridge"), findsOneWidget);
    expect(find.text("This computer"), findsOneWidget);
    expect(find.text("Local bridge"), findsOneWidget);
    expect(find.text("Off"), findsOneWidget);
    expect(find.text("YOLO mode"), findsOneWidget);
    expect(find.text("Warm harness on session open"), findsNothing);
    // A bridge the desktop app runs does not update itself, so it has no track.
    expect(find.text("Internal builds"), findsNothing);
    expect(find.text("Launch Sesori at login"), findsNothing);
    expect(find.text("Quit Sesori"), findsNothing);
    await tester.ensureVisible(find.text("Open logs"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Open logs"));
    verify(bridgeControl.openLogs).called(1);
    verifyNever(bridgeControl.refreshLaunchAtLogin);
  });

  testWidgets("a connected bridge toggles Keep computer awake", (tester) async {
    var loads = 0;
    when(bridgeSettingsService.load).thenAnswer(
      (_) async => BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: null,
          yolo: const YoloSettingsResponse(enabled: false),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: null,
          preventSleep: loads++ == 0 ? SleepPreventionStatus.off : SleepPreventionStatus.awake,
        ),
      ),
    );
    when(() => bridgeSettingsService.updatePreventSleep(enabled: true)).thenAnswer(
      (_) async => const PreventSleepSettingsMutationCommitted(enabled: true),
    );
    await open(tester: tester, tab: DesktopSettingsTab.bridge);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("prevent_sleep_switch"))).value, isFalse);

    await tester.ensureVisible(find.byKey(const Key("prevent_sleep_switch")));
    await tester.tap(find.byKey(const Key("prevent_sleep_switch")));
    await tester.pumpAndSettle();

    verify(() => bridgeSettingsService.updatePreventSleep(enabled: true)).called(1);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("prevent_sleep_switch"))).value, isTrue);
  });

  testWidgets("a connected bridge that updates itself toggles Internal builds", (tester) async {
    when(bridgeSettingsService.load).thenAnswer(
      (_) async => const BridgeSettingsLoadSupported(
        response: BridgeSettingsResponse(
          checkIns: null,
          pullRequestRefresh: null,
          yolo: YoloSettingsResponse(enabled: false),
          warmUpPluginsOnSessionOpen: true,
          agentToolsEnabled: null,
          releaseTrack: BridgeReleaseTrack.internal,
          preventSleep: null,
        ),
      ),
    );
    when(() => bridgeSettingsService.updateReleaseTrack(internalBuilds: false)).thenAnswer(
      (_) async => const ReleaseTrackSettingsMutationCommitted(internalBuilds: false),
    );
    await open(tester: tester, tab: DesktopSettingsTab.bridge);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("release_track_switch"))).value, isTrue);

    await tester.ensureVisible(find.byKey(const Key("release_track_switch")));
    await tester.tap(find.byKey(const Key("release_track_switch")));
    await tester.pumpAndSettle();

    verify(() => bridgeSettingsService.updateReleaseTrack(internalBuilds: false)).called(1);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("release_track_switch"))).value, isFalse);
  });

  testWidgets("a bridge without /settings shows the bridge settings as unsupported", (tester) async {
    when(bridgeSettingsService.load).thenAnswer((_) async => const BridgeSettingsLoadUnsupported());
    await open(tester: tester, tab: DesktopSettingsTab.bridge);

    expect(find.text("Update the connected bridge to configure this setting."), findsOneWidget);
  });

  testWidgets("Bridge opens with the computer entry, and a switch closes the window", (tester) async {
    registeredBridges.emitBridges(
      bridges: [
        BridgeSummary(
          id: "a",
          name: "studio-mac",
          hostname: "studio-mac",
          platform: BridgePlatform.macos,
          status: BridgeRegistrationStatus.active,
          addedAt: DateTime.utc(2026),
          lastSeenAt: DateTime.utc(2026, 7),
          kind: null,
          identityKey: null,
        ),
        BridgeSummary(
          id: "b",
          name: "build-box",
          hostname: "build-box",
          platform: BridgePlatform.linux,
          status: BridgeRegistrationStatus.inactive,
          addedAt: DateTime.utc(2026),
          lastSeenAt: null,
          kind: null,
          identityKey: null,
        ),
      ],
    );
    await open(tester: tester, tab: DesktopSettingsTab.bridge);
    final entry = find.byKey(const Key("computer_settings_entry"));
    expect(find.descendant(of: entry, matching: find.text("studio-mac")), findsOneWidget);
    expect(tester.getTopLeft(find.text("Connected bridge")).dy, lessThan(tester.getTopLeft(entry).dy));
    expect(tester.getBottomLeft(entry).dy, lessThan(tester.getTopLeft(find.text("YOLO mode")).dy));

    await tester.tap(entry);
    await tester.pumpAndSettle();
    await tester.tap(find.text("build-box"));
    await tester.pumpAndSettle();
    verify(() => computerSwitchDispatcher.switchTo(bridgeId: "b", source: ComputerSwitchSource.settings)).called(1);
    expect(find.byKey(const Key("desktop-settings-modal")), findsNothing);
  });

  testWidgets("Bridge shows no computer card until the list names the current computer", (tester) async {
    await open(tester: tester, tab: DesktopSettingsTab.bridge);

    expect(find.byKey(const Key("computer_settings_entry")), findsNothing);
    // The page's first card is the bridge settings one, not an empty computer card.
    expect(find.descendant(of: find.byType(PregoGroupedRows).first, matching: find.text("Harnesses")), findsOneWidget);
  });

  testWidgets("Harnesses is a Bridge row, not a tab, and opens inside the Bridge tab with Back to it", (tester) async {
    await open(tester: tester, tab: DesktopSettingsTab.general);
    expect(find.byKey(const ValueKey("desktop-settings-tab-harnesses")), findsNothing);
    expect(find.text("Harnesses"), findsNothing);

    await select(tester: tester, tab: DesktopSettingsTab.bridge);
    // The connected bridge's card leads with it, as on the phone.
    final row = find.text("Harnesses");
    expect(row, findsOneWidget);
    expect(tester.getBottomLeft(row).dy, lessThan(tester.getTopLeft(find.text("YOLO mode")).dy));

    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(HarnessesSettingsView), findsOneWidget);
    expect(find.text("OpenCode"), findsOneWidget);
    expect(find.text("YOLO mode"), findsNothing);
    // The page names itself under its Back while the sidebar keeps Bridge.
    expect(find.text("Harnesses"), findsOneWidget);
    expect(selected(tester: tester, tab: DesktopSettingsTab.bridge), isTrue);

    // Back stays inside the window, on the Bridge tab.
    await tester.tap(find.text("Back"));
    await tester.pumpAndSettle();
    expect(find.byType(HarnessesSettingsView), findsNothing);
    expect(find.text("YOLO mode"), findsOneWidget);
    expect(find.byKey(const Key("desktop-settings-modal")), findsOneWidget);
  });

  testWidgets("the window holds no Archived row on any tab", (tester) async {
    await open(tester: tester, tab: DesktopSettingsTab.general);
    for (final tab in DesktopSettingsTab.values) {
      await select(tester: tester, tab: tab);
      expect(find.byKey(const Key("desktop-settings-archived")), findsNothing);
      expect(find.text("Archived sessions"), findsNothing, reason: "the ${tab.name} tab");
    }
  });

  testWidgets("Manage computers pushes Computers inside the Bridge tab, and a switch there closes the window", (
    tester,
  ) async {
    registeredBridges.emitBridges(
      bridges: [
        BridgeSummary(
          id: "a",
          name: "Studio",
          hostname: "studio-mac.local",
          platform: BridgePlatform.macos,
          status: BridgeRegistrationStatus.active,
          addedAt: DateTime.utc(2026),
          lastSeenAt: DateTime.utc(2026, 7),
          kind: null,
          identityKey: null,
        ),
        BridgeSummary(
          id: "b",
          name: "build-box",
          hostname: "build-box",
          platform: BridgePlatform.linux,
          status: BridgeRegistrationStatus.inactive,
          addedAt: DateTime.utc(2026),
          lastSeenAt: null,
          kind: null,
          identityKey: null,
        ),
      ],
    );
    await open(tester: tester, tab: DesktopSettingsTab.bridge);

    Future<void> manageComputers() async {
      await tester.tap(find.byKey(const Key("computer_settings_entry")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey("computer-menu-manage")));
      await tester.pumpAndSettle();
    }

    await manageComputers();
    expect(find.text("Computers"), findsOneWidget);
    expect(find.text("studio-mac.local"), findsOneWidget);
    expect(find.text("YOLO mode"), findsNothing);

    // Back stays inside the window, on the Bridge tab.
    await tester.tap(find.text("Back"));
    await tester.pumpAndSettle();
    expect(find.text("YOLO mode"), findsOneWidget);
    expect(find.byKey(const Key("desktop-settings-modal")), findsOneWidget);

    // Picking the Bridge tab again leaves the Computers page too.
    await manageComputers();
    await tester.tap(find.byKey(const ValueKey("desktop-settings-tab-bridge")));
    await tester.pumpAndSettle();
    expect(find.text("YOLO mode"), findsOneWidget);
    expect(find.text("studio-mac.local"), findsNothing);

    await manageComputers();
    await tester.tap(find.byKey(const ValueKey("computers-actions-b")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("computers-switch-b")));
    await tester.pumpAndSettle();
    verify(
      () => computerSwitchDispatcher.switchTo(bridgeId: "b", source: ComputerSwitchSource.computersPage),
    ).called(1);
    expect(find.byKey(const Key("desktop-settings-modal")), findsNothing);
  });

  testWidgets("Remove on this computer offers to turn its bridge off only while it is on", (tester) async {
    await getIt.unregister<ActiveBridgeLocality>();
    getIt.registerSingleton<ActiveBridgeLocality>(const _LocalBridge(bridgeId: "a"));
    final bridgeStates = StreamController<BridgeControlState>();
    addTearDown(bridgeStates.close);
    whenListen(
      bridgeControl,
      bridgeStates.stream,
      initialState: const BridgeControlState(
        stoppingCommandCount: 0,
        trayAvailability: SystemTrayAvailability.available,
        activity: BridgeControlActivity.idle,
        statusLabel: "Running",
        statusDetail: null,
        processState: BridgeProcessRunning(pid: 42),
        desiredState: BridgeProcessDesiredState.on,
        toggleTarget: BridgeProcessDesiredState.off,
        launchAtLoginEnabled: false,
        controlStatus: BridgeControlStatus.offline,
        updateState: DesktopUpdateManagedBySystem(),
        otherBridgeSurvived: false,
      ),
    );
    when(bridgeControl.stopBridge).thenAnswer((_) async => bridgeStates.add(_bridgeState));
    registeredBridges.emitBridges(
      bridges: [
        BridgeSummary(
          id: "a",
          name: "Studio",
          hostname: "studio-mac.local",
          platform: BridgePlatform.macos,
          status: BridgeRegistrationStatus.active,
          addedAt: DateTime.utc(2026),
          lastSeenAt: DateTime.utc(2026, 7),
          kind: null,
          identityKey: null,
        ),
      ],
    );
    await open(tester: tester, tab: DesktopSettingsTab.bridge);
    await tester.tap(find.byKey(const Key("computer_settings_entry")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("computer-menu-manage")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("computers-actions-a")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("computers-remove-a")));
    await tester.pumpAndSettle();

    expect(find.text("This computer can't be removed"), findsOneWidget);
    await tester.tap(find.byKey(const Key("desktop-computers-turn-off-bridge")));
    await tester.pumpAndSettle();

    verify(bridgeControl.stopBridge).called(1);
    expect(find.byKey(const Key("desktop-computers-turn-off-bridge")), findsNothing);
    expect(find.text("This computer can't be removed"), findsOneWidget);
    verifyNever(() => registeredBridges.remove(bridgeId: any(named: "bridgeId")));
  });

  testWidgets("Notifications uses desktop attention and Account retains supervised logout", (tester) async {
    await open(tester: tester, tab: DesktopSettingsTab.notifications);
    expect(find.text("AI interactions"), findsOneWidget);
    expect(find.text("Session messages"), findsNothing);
    expect(find.text("Connection status"), findsNothing);
    await tester.tap(find.byType(PregoSwitch));
    await tester.pumpAndSettle();
    expect(attentionPreferences.value, DesktopAttentionPreference.disabled);
    when(authGateCubit.signOut).thenAnswer((_) async => DesktopLogoutOutcome.completed);
    await select(tester: tester, tab: DesktopSettingsTab.account);
    expect(find.text("alex"), findsOneWidget);
    expect(find.bySemanticsLabel("Back"), findsNothing);
    expect(find.text("Profile"), findsNothing);
    // This server can't delete accounts, so there is no dead row.
    expect(find.text("Delete account"), findsNothing);
    // The sign-in method is said once, beside its provider icon.
    expect(find.textContaining("Signed in with"), findsOneWidget);
    await tester.tap(find.text("Log out"));
    await tester.pumpAndSettle();
    // Logging out asks first, in a dialog rather than a sheet on desktop.
    verifyNever(authGateCubit.signOut);
    expect(find.byType(PregoBottomSheet), findsNothing);
    expect(
      find.ancestor(of: find.byKey(const Key("logout_confirm_action")), matching: find.byType(Dialog)),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key("logout_confirm_action")));
    await tester.pumpAndSettle();
    verify(authGateCubit.signOut).called(1);
    expect(logoutCompletions, 1);
    expect(find.byKey(const Key("desktop-settings-modal")), findsNothing);
    expect(find.text("open"), findsOneWidget);
  });

  for (final failure in DesktopLogoutOutcome.values.where((outcome) => outcome != DesktopLogoutOutcome.completed)) {
    testWidgets("failed logout ${failure.name} keeps Account open", (tester) async {
      when(authGateCubit.signOut).thenAnswer((_) async => failure);
      final router = await open(tester: tester, tab: DesktopSettingsTab.account);
      await tester.tap(find.text("Log out"));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("logout_confirm_action")));
      await tester.pumpAndSettle();
      verify(authGateCubit.signOut).called(1);
      expect(logoutCompletions, 0);
      expect(find.byKey(const Key("desktop-settings-modal")), findsOneWidget);
      expect(router.state.uri.path, "/session");
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets("external auth rejection dismisses Settings without requesting another logout", (tester) async {
    final auth = StreamController<AuthGateState>();
    addTearDown(auth.close);
    whenListen(authGateCubit, auth.stream, initialState: const AuthGateState.signedIn(user: _user));
    await open(tester: tester, tab: DesktopSettingsTab.general);
    auth.add(const AuthGateState.signedOut());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("desktop-settings-modal")), findsNothing);
    expect(logoutCompletions, 0);
    verifyNever(authGateCubit.signOut);
  });

  testWidgets("Escape closes the window in one frame, with no exit animation", (tester) async {
    await open(tester: tester, tab: DesktopSettingsTab.account);
    expect(find.byKey(const Key("desktop-settings-modal")), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key("desktop-settings-modal")), findsNothing);
  });

  testWidgets("Delete account shows once the server offers it, and ends this account's bridge", (tester) async {
    when(accountDeletionService.isOffered).thenAnswer((_) async => true);
    when(
      () => accountDeletionService.proveInBrowser(isCancelled: any(named: "isCancelled")),
    ).thenAnswer((_) async => const AccountProofPassed(deletionPass: "pass-1"));
    when(
      () => accountDeletionService.deleteAccount(deletionPass: "pass-1"),
    ).thenAnswer((_) async => const AccountDeleted(userId: "user-1"));
    when(
      () => desktopLogoutOrchestrator.finishAccountDeletion(userId: any(named: "userId")),
    ).thenAnswer((_) async {});
    await open(tester: tester, tab: DesktopSettingsTab.account);
    await tester.tap(find.text("Delete account"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("delete_account_continue")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("delete_account_sign_in")));
    await tester.pump();
    await tester.pump();

    verify(() => desktopLogoutOrchestrator.finishAccountDeletion(userId: "user-1")).called(1);
  });

  testWidgets("late logout completion cannot pop the opener after dismissal", (tester) async {
    final logout = Completer<DesktopLogoutOutcome>();
    when(authGateCubit.signOut).thenAnswer((_) => logout.future);
    final router = await open(tester: tester, tab: DesktopSettingsTab.account);
    await tester.tap(find.text("Log out"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("logout_confirm_action")));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    logout.complete(DesktopLogoutOutcome.completed);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, "/session");
    expect(logoutCompletions, 1);
    expect(find.text("open"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("the window starts below the macOS window buttons, and stays centred where it fits", (tester) async {
    final macOS = defaultTargetPlatform == TargetPlatform.macOS;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(560, 480);
    await open(tester: tester, tab: DesktopSettingsTab.general);
    Rect bounds() => tester.getRect(find.byKey(const Key("desktop-settings-modal")));
    expect(bounds(), Rect.fromLTRB(12, macOS ? 41 : 12, 548, 468));

    tester.view.physicalSize = const Size(1280, 960);
    await tester.pumpAndSettle();
    expect(bounds(), Rect.fromCenter(center: const Offset(640, 480), width: 780, height: 724));
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux}));

  for (final scale in [1.0, 2.0, 2.5]) {
    testWidgets("minimum window at ${scale}x keeps tabs reachable and preserves the route", (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(560, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = await open(tester: tester, tab: DesktopSettingsTab.general);
      final opener = tester.element(find.text("open", skipOffstage: false));
      expect(SessionDetailRouteVisibility.isVisibleOf(context: opener), isFalse);
      final bounds = tester.getRect(find.byKey(const Key("desktop-settings-modal")));
      expect(bounds.left, greaterThanOrEqualTo(12));
      expect(bounds.right, lessThanOrEqualTo(548));
      expect(bounds.bottom, lessThanOrEqualTo(468));
      for (final tab in DesktopSettingsTab.values) {
        final target = find.byKey(ValueKey("desktop-settings-tab-${tab.name}"));
        await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
        expect(MediaQuery.textScalerOf(tester.element(target)).scale(10), 10 * scale);
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key("desktop-settings-close")).hitTestable(),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: "${tab.name} at scale $scale");
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(router.state.uri.path, "/session");
      expect(tester.element(find.text("open")), same(opener));
      expect(SessionDetailRouteVisibility.isVisibleOf(context: opener), isTrue);
      await tester.tap(find.text("open"));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("desktop-settings-modal")), findsNothing);
      expect(tester.element(find.text("open")), same(opener));
      final modifier = Theme.of(tester.element(find.text("open"))).platform == TargetPlatform.macOS
          ? LogicalKeyboardKey.metaLeft
          : LogicalKeyboardKey.controlLeft;
      await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyEvent(LogicalKeyboardKey.comma);
      await tester.sendKeyUpEvent(modifier);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey("desktop-theme-system")), findsOneWidget);
      expect(router.state.uri.path, "/session");
      expect(tester.element(find.text("open", skipOffstage: false)), same(opener));
      expect(tester.takeException(), isNull);
    }, variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.windows}));
  }

  testWidgets("Harness settings lands on Bridge with Harnesses open; detail shares its owner and Close returns", (
    tester,
  ) async {
    final router = await openHarnesses(tester: tester);
    final opener = tester.element(find.text("open", skipOffstage: false));
    final cubit = tester.element(find.byType(HarnessesSettingsView)).read<PluginManagementCubit>();
    expect(selected(tester: tester, tab: DesktopSettingsTab.bridge), isTrue);
    expect(find.text("YOLO mode"), findsNothing);
    // The overview's one Back leads to Bridge's own page.
    expect(find.bySemanticsLabel("Back"), findsOneWidget);
    // Pulling the overview still refreshes the harness list, as the old tab did.
    when(pluginService.refresh).thenAnswer((_) async {});
    await tester.drag(find.text("OpenCode"), const Offset(0, 300));
    await tester.pumpAndSettle();
    verify(pluginService.refresh).called(1);
    await tester.tap(find.text("OpenCode"));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(HarnessSettingsDetailView)).read<PluginManagementCubit>(), same(cubit));
    expect(find.byType(HarnessSettingsFlowView), findsOneWidget);
    await tester.tap(find.bySemanticsLabel("Back"));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(HarnessesSettingsView)).read<PluginManagementCubit>(), same(cubit));
    await tester.tap(find.text("OpenCode"));
    await tester.pumpAndSettle();
    // Flutter 3.50 also exposes the modal barrier under this label; the button is last.
    await tester.tap(find.bySemanticsLabel("Close settings").last);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, "/session");
    expect(tester.element(find.text("open")), same(opener));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    expect(cubit.isClosed, isTrue);
    expect(pluginSnapshots.hasListener, isFalse);
    expect(authenticationTerminal.hasListener, isFalse);
  });

  testWidgets("opened for one harness, the window shows its page, and Back leaves the window", (tester) async {
    final router = await openHarnesses(tester: tester, pluginId: "opencode");
    final opener = tester.element(find.text("open", skipOffstage: false));
    expect(selected(tester: tester, tab: DesktopSettingsTab.bridge), isTrue);
    expect(tester.widget<HarnessSettingsDetailView>(find.byType(HarnessSettingsDetailView)).pluginId, "opencode");

    await tester.tap(find.bySemanticsLabel("Back"));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("desktop-settings-modal")), findsNothing);
    expect(router.state.uri.path, "/session");
    expect(tester.element(find.text("open")), same(opener));
  });

  testWidgets("opened for one harness, leaving the Bridge tab's pages forgets it", (tester) async {
    await openHarnesses(tester: tester, pluginId: "opencode");

    await select(tester: tester, tab: DesktopSettingsTab.bridge);
    // The Bridge tab's own page, with no harness page left over it.
    expect(find.text("YOLO mode"), findsOneWidget);
    expect(find.byType(HarnessSettingsDetailView), findsNothing);
    await tester.tap(find.text("Harnesses"));
    await tester.pumpAndSettle();

    expect(find.byType(HarnessesSettingsView), findsOneWidget);
    expect(find.byType(HarnessSettingsDetailView), findsNothing);
  });

  testWidgets("closing the harness modal also dismisses its authentication sheet without cancellation", (tester) async {
    final challenge = PluginAuthenticationDeviceCodeChallenge(
      verificationUri: Uri.parse("https://auth.example/device"),
      userCode: "ABCD-EFGH",
    );
    when(
      () => pluginService.startAuthentication(
        pluginId: "opencode",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      authenticationChallenges.add({"opencode": challenge});
      return PluginAuthenticationStartResult.challenge(challenge: challenge);
    });
    pluginSnapshots.add(
      PluginManagementLoadResult.supported(
        response: _pluginResponse.copyWith(
          plugins: [
            _plugin.copyWith(
              setup: _plugin.setup.copyWith(state: PluginSetupState.authenticationRequired),
              managementCapabilities: {PluginManagementCapability.authentication},
            ),
          ],
        ),
        refreshError: null,
      ),
    );
    await openHarnesses(tester: tester);
    await tester.tap(find.text("OpenCode"));
    await tester.pumpAndSettle();
    final detail = tester.widget<HarnessSettingsDetailView>(find.byType(HarnessSettingsDetailView));
    await tester.tap(find.byKey(const Key("harness_authentication_opencode")));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    detail.onClose();
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.text("open"), findsOneWidget);
    expect(pluginSnapshots.hasListener, isFalse);
    verifyNever(() => pluginService.cancelAuthentication(pluginId: "opencode"));
  });

  testWidgets("pasted-code sheet defers opening and reaches the waiting state once applied", (tester) async {
    final challenge = PluginAuthenticationPastedCodeChallenge(
      authorizationUri: Uri.parse("https://auth.example/authorize"),
    );
    when(
      () => pluginService.startAuthentication(
        pluginId: "opencode",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      authenticationChallenges.add({"opencode": challenge});
      return PluginAuthenticationStartResult.challenge(challenge: challenge);
    });
    when(
      () => pluginService.submitAuthenticationCode(pluginId: "opencode", code: "PASTE-CODE-123"),
    ).thenAnswer((_) async => const PluginAuthenticationContinuationResult.applied());
    pluginSnapshots.add(
      PluginManagementLoadResult.supported(
        response: _pluginResponse.copyWith(
          plugins: [
            _plugin.copyWith(
              setup: _plugin.setup.copyWith(state: PluginSetupState.authenticationRequired),
              managementCapabilities: {PluginManagementCapability.authentication},
            ),
          ],
        ),
        refreshError: null,
      ),
    );
    await openHarnesses(tester: tester);
    await tester.tap(find.text("OpenCode"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("harness_authentication_opencode")));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    verifyNever(
      () => getIt<UrlLauncher>().launch(Uri.parse("https://auth.example/authorize"), mode: UrlLaunchMode.externalApp),
    );

    final codeField = find.descendant(
      of: find.byKey(const Key("harness_authentication_code_input")),
      matching: find.byType(TextFormField),
    );
    final submitButton = find.byKey(const Key("harness_authentication_submit_code"));
    expect(tester.widget<PregoButtonsSolid>(submitButton).onPressed, isNull);

    await tester.enterText(codeField, "PASTE-CODE-123");
    await tester.pump();
    expect(tester.widget<PregoButtonsSolid>(submitButton).onPressed, isNotNull);

    await tester.tap(submitButton);
    await tester.pump();
    verify(() => pluginService.submitAuthenticationCode(pluginId: "opencode", code: "PASTE-CODE-123")).called(1);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key("harness_authentication_activity")), findsOneWidget);
    expect(find.byKey(const Key("harness_authentication_code_input")), findsNothing);
  });
}
