import "dart:async";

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

class _MockPluginManagementService() extends Mock implements PluginManagementService {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockLifecycleSource() extends Mock implements LifecycleSource;

class _MockUrlLauncher() extends Mock implements UrlLauncher;

const claudeId = "claude";
const codexId = "codex";

const claudeCode = "abc123#state456";

final pastedCodeChallenge = PluginAuthenticationPastedCodeChallenge(
  authorizationUri: Uri.parse("https://claude.ai/oauth/authorize"),
);

final browserChallenge = PluginAuthenticationBrowserChallenge(
  authorizationUri: Uri.parse("https://auth.openai.com/oauth/authorize"),
  expectedCallbackUri: Uri.parse("http://127.0.0.1:1455/auth/callback"),
);
final deviceCodeChallenge = PluginAuthenticationDeviceCodeChallenge(
  verificationUri: Uri.parse("https://auth.openai.com/codex/device"),
  userCode: "KXTR-7Q2M",
);

BridgeSummary studioMac({BridgePlatform platform = BridgePlatform.macos}) => BridgeSummary(
  id: "studio",
  name: "Studio Mac",
  hostname: "studio",
  platform: platform,
  status: BridgeRegistrationStatus.active,
  addedAt: DateTime.utc(2026),
  lastSeenAt: null,
  kind: null,
  identityKey: null,
);

/// A computer the first setup's own cubits talk to.
class FirstSetupDriver({
  final Set<PluginManagementCapability> capabilities = const {
    PluginManagementCapability.lifecycle,
    PluginManagementCapability.install,
    PluginManagementCapability.authentication,
  },
}) {
  this {
    registerFallbackValue(const PluginLifecycleCommandRequest.install());
    registerFallbackValue(const PluginAuthenticationTarget.computer());
    registerFallbackValue(Uri());
    registerFallbackValue(UrlLaunchMode.externalApp);
    when(() => _profiles.computer).thenAnswer((_) => _computer.stream);
    when(() => _lifecycle.lifecycleStateStream)
        .thenAnswer((_) => BehaviorSubject.seeded(LifecycleState.resumed).stream);
    when(_profiles.refresh).thenAnswer((_) async {});
    when(() => service.snapshots).thenAnswer((_) => _snapshots.stream);
    when(() => service.installStates).thenAnswer((_) => installs.stream);
    when(() => service.authenticationChallenges).thenAnswer((_) => _challenges.stream);
    when(() => service.authenticationTerminal).thenAnswer((_) => _terminal.stream);
    when(() => service.authenticationBrowserStates).thenAnswer((_) => _browserStates.stream);
    when(service.refresh).thenAnswer((_) async {});
    when(() => service.checkSetup(pluginId: any(named: "pluginId"))).thenAnswer((_) async {});
    when(
      () => service.command(
        pluginId: any(named: "pluginId"),
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((
      call,
    ) async {
      if (call.namedArguments case {#pluginId: final String pluginId, #request: PluginLifecycleInstallRequest()}) {
        installs.add({pluginId: const PluginInstallState.inProgress(progress: PluginInstallProgress.unknown())});
      }
      return const PluginManagementMutationResult.uncertain();
    });
    when(
      () => service.startAuthentication(
        pluginId: any(named: "pluginId"),
        target: any(named: "target"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((call) async {
      final challenge = call.namedArguments[#pluginId] == claudeId ? pastedCodeChallenge : codexChallenge;
      if (call.namedArguments[#pluginId] case final String pluginId) _challenges.add({pluginId: challenge});
      return PluginAuthenticationStartResult.challenge(challenge: challenge);
    });
    when(() => service.cancelAuthentication(pluginId: any(named: "pluginId")))
        .thenAnswer((_) async => const PluginAuthenticationCancelResult.success());
    when(
      () => service.submitAuthenticationCode(
        pluginId: any(named: "pluginId"),
        code: any(named: "code"),
      ),
    ).thenAnswer((_) async => const PluginAuthenticationContinuationResult.applied());
    when(() => launcher.launch(any(), mode: any(named: "mode"))).thenAnswer((_) async => true);
    report(state: PluginSetupState.runtimeMissing);
  }

  final PluginManagementService service = _MockPluginManagementService();
  final SesoriProfileService _profiles = _MockSesoriProfileService();
  final LifecycleSource _lifecycle = _MockLifecycleSource();
  final UrlLauncher launcher = _MockUrlLauncher();
  final _computer = BehaviorSubject<SesoriComputerState>(sync: true);
  final _snapshots = BehaviorSubject<PluginManagementLoadResult>(sync: true);
  final installs = BehaviorSubject<Map<String, PluginInstallState>>.seeded(const {}, sync: true);
  final _challenges = BehaviorSubject<Map<String, PluginAuthenticationChallenge>>.seeded(const {}, sync: true);
  final _browserStates = BehaviorSubject<Map<String, PluginAuthenticationBrowserState>>.seeded(const {}, sync: true);
  final _terminal = StreamController<PluginAuthenticationTerminalUpdate>.broadcast(sync: true);

  /// The open page's cubits, which its home keeps while it shows something
  /// else.
  late SesoriFirstSetupCubit setup;
  late PluginManagementCubit management;

  /// What a new Codex sign-in starts with.
  PluginAuthenticationChallenge codexChallenge = deviceCodeChallenge;

  List<SesoriEligibleHarness> harnesses = const [];
  final List<String> uses = [];
  final List<String> settingsPages = [];

  /// What the computer says about every tool from now on: [reason] is why it
  /// can't start where [state] does not say it, and [hint] what to do.
  void report({required PluginSetupState state, SesoriHarnessUnavailableReason? reason, String? hint}) {
    harnesses = [
      for (final (id, name) in const [
        (claudeId, "Claude Code"),
        (codexId, "Codex"),
        ("opencode", "OpenCode"),
        ("cursor", "Cursor"),
      ])
        SesoriEligibleHarness(
          pluginId: id,
          name: name,
          available: state == PluginSetupState.ready && reason == null,
          unavailableReason: switch (state) {
            _ when reason != null => reason,
            PluginSetupState.ready => null,
            PluginSetupState.runtimeMissing => SesoriHarnessUnavailableReason.notInstalled,
            PluginSetupState.authenticationRequired => SesoriHarnessUnavailableReason.signInRequired,
            PluginSetupState.runtimeOutdated => SesoriHarnessUnavailableReason.outdated,
            PluginSetupState.notInspected ||
            PluginSetupState.unavailable ||
            PluginSetupState.unknown => SesoriHarnessUnavailableReason.unusable,
          },
        ),
    ];
    _snapshots.add(
      PluginManagementLoadResult.supported(
        refreshError: null,
        response: PluginManagementResponse(
          snapshotToken: "token",
          bridgeId: "studio",
          defaultPluginId: null,
          defaultIdleTimeoutMins: 10,
          plugins: [
            for (final harness in harnesses)
              PluginManagementMetadata(
                setup: PluginSetupMetadata(
                  id: harness.pluginId,
                  displayName: harness.name,
                  state: state,
                  runtimeVersion: null,
                  newerRuntimeVersion: null,
                  actionHint: hint,
                ),
                runtimeState: PluginRuntimeState.dormant,
                workState: PluginManagementWorkState.idle,
                installActivity: null,
                installProgress: null,
                idleTimeoutMins: 10,
                hasIdleTimeoutOverride: false,
                managementCapabilities: capabilities,
                mcpScopes: null,
                actionHint: null,
                failureReason: null,
                accountsSupport: null,
                accountDefaultName: null,
                accountRemovalNotice: null,
                computerAccountEmail: null,
              ),
          ],
        ),
      ),
    );
    _computer.add(SesoriComputerState.notSetUp(bridgeId: "studio", eligibleHarnesses: harnesses));
  }

  /// The open browser sign-in goes on as [state] says.
  void browserSignIn({required String pluginId, required PluginAuthenticationBrowserState state}) =>
      _browserStates.add({pluginId: state});

  /// The sign-in ends as [progress] says.
  void endSignIn({required String pluginId, required PluginAuthenticationProgress progress}) {
    _challenges.add(const {});
    _terminal.add((pluginId: pluginId, progress: progress));
  }

  /// A new app or phone, or the page opened again: new cubits on the same
  /// computer.
  void open() {
    setup = SesoriFirstSetupCubit(
      managementService: service,
      profileService: _profiles,
      lifecycleSource: _lifecycle,
    );
    management = PluginManagementCubit(service: service, urlLauncher: launcher, textDrafts: textDraftsForTest());
    addTearDown(management.close);
    addTearDown(setup.close);
  }

  Widget view({
    Brightness brightness = Brightness.light,
    PregoInteractionMode mode = PregoInteractionMode.touch,
    SesoriFirstRunSetup firstRunSetup = const SesoriFirstRunSetup.idle(),
    BridgePlatform platform = BridgePlatform.macos,
    TextScaler textScaler = TextScaler.noScaling,

    /// False while the home shows something else, such as a lost connection.
    bool showing = true,
  }) => PregoInteractionScope(
    mode: mode,
    child: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: setup),
        BlocProvider.value(value: management),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildPregoThemeData(brightness: brightness),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true, textScaler: textScaler),
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: showing
              ? SesoriFirstSetupView(
                  harnesses: harnesses,
                  setup: firstRunSetup,
                  computer: studioMac(platform: platform),
                  otherTools: switch (mode) {
                    PregoInteractionMode.touch => SesoriOtherToolsPresentation.sheet,
                    PregoInteractionMode.pointer => SesoriOtherToolsPresentation.menu,
                  },
                  onUse: ({required pluginId}) => uses.add(pluginId),
                  onOpenHarness: ({required pluginId}) => settingsPages.add(pluginId),
                  onOpenSettings: () {},
                )
              : null,
        ),
      ),
    ),
  );
}

/// Lets what a tap or the computer started land. The ring never settles.
Future<void> pumpSetup(WidgetTester tester) async {
  for (var frame = 0; frame < 6; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
