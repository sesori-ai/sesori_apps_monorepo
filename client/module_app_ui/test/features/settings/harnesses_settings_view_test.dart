import "dart:async";

import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _Service() extends Mock implements PluginManagementService {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _Launcher() extends Mock implements UrlLauncher;

const _ready = PluginManagementMetadata(
  setup: PluginSetupMetadata(
    id: "ready",
    displayName: "Ready harness",
    state: PluginSetupState.ready,
    runtimeVersion: "1.2.3",
    newerRuntimeVersion: null,
    actionHint: null,
  ),
  runtimeState: PluginRuntimeState.active,
  workState: PluginManagementWorkState.idle,
  installActivity: PluginInstallActivity.idle,
  installProgress: null,
  idleTimeoutMins: 10,
  hasIdleTimeoutOverride: false,
  managementCapabilities: {
    PluginManagementCapability.lifecycle,
    PluginManagementCapability.install,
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

PluginManagementMetadata _plugin({
  required String id,
  required PluginRuntimeState runtime,
  required PluginSetupState setup,
}) => _ready.copyWith(
  setup: _ready.setup.copyWith(id: id, displayName: id, state: setup),
  runtimeState: runtime,
);

void main() {
  late _Service service;
  late BehaviorSubject<PluginManagementLoadResult> snapshots;
  late BehaviorSubject<Map<String, PluginInstallState>> installs;
  late BehaviorSubject<Map<String, PluginAuthenticationChallenge>> authenticationChallenges;
  late StreamController<PluginAuthenticationTerminalUpdate> terminal;
  late BehaviorSubject<Map<String, PluginAuthenticationBrowserState>> browserStates;
  late PluginManagementCubit cubit;
  late FakeAuthSession authSession;
  late _Launcher launcher;
  final opened = <String>[];

  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(const PluginLifecycleCommandRequest.enable());
    registerFallbackValue(const PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0));
    registerFallbackValue(const PluginAuthenticationTarget.computer());
    registerFallbackValue(Uri());
    registerFallbackValue(const PluginManagementIdleTimeoutInput.noTimeout());
  });
  setUp(() {
    service = _Service();
    snapshots = BehaviorSubject(sync: true);
    installs = BehaviorSubject.seeded(const {}, sync: true);
    authenticationChallenges = BehaviorSubject.seeded(const {}, sync: true);
    terminal = StreamController.broadcast();
    browserStates = BehaviorSubject.seeded(const {});
    when(() => service.signsInComputer(pluginId: any(named: "pluginId"))).thenReturn(false);
    when(() => service.snapshots).thenAnswer((_) => snapshots.stream);
    when(() => service.installStates).thenAnswer((_) => installs.stream);
    when(() => service.authenticationChallenges).thenAnswer((_) => authenticationChallenges.stream);
    when(() => service.authenticationTerminal).thenAnswer((_) => terminal.stream);
    when(() => service.authenticationBrowserStates).thenAnswer((_) => browserStates.stream);
    when(
      () => service.command(
        pluginId: any(named: "pluginId"),
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => const PluginManagementMutationResult.uncertain());
    cubit = PluginManagementCubit(
      service: service,
      urlLauncher: launcher = _Launcher(),
      textDrafts: HarnessTextDraftRepository(
        authSession: authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser())),
      ),
    );
    opened.clear();
  });
  tearDown(() async {
    await cubit.close();
    await authSession.dispose();
    await snapshots.close();
    await installs.close();
    await authenticationChallenges.close();
    await terminal.close();
    await browserStates.close();
  });

  void publish({required List<PluginManagementMetadata> plugins}) => snapshots.add(
    PluginManagementLoadResult.supported(
      response: PluginManagementResponse(
        snapshotToken: "test",
        bridgeId: "bridge",
        defaultPluginId: "ready",
        defaultIdleTimeoutMins: 10,
        plugins: plugins,
      ),
      refreshError: null,
    ),
  );

  Widget app({
    String? detailId,
    double scale = 1,
    HarnessSettingsChrome chrome = HarnessSettingsChrome.modal,
  }) => BlocProvider.value(
    value: cubit,
    child: MaterialApp.router(
      theme: buildPregoThemeData(brightness: Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child ?? fail("The app built no child."),
      ),
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: "/",
            builder: (_, _) => HarnessSettingsFlowView(
              child: detailId == null
                  ? HarnessesSettingsView(
                      chrome: chrome,
                      connectionBanner: null,
                      onClose: () {},
                      onBack: () {},
                      onOpenHarness: ({required pluginId}) => opened.add(pluginId),
                    )
                  : HarnessSettingsDetailView(
                      onShowMcp: () {},
                      chrome: chrome,
                      pluginId: detailId,
                      connectionBanner: null,
                      onBack: () {},
                      onClose: () {},
                    ),
            ),
          ),
        ],
      ),
    ),
  );

  void phone({required WidgetTester tester}) {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  // The window draws no bar of its own; the desktop settings window owns it.
  for (final chrome in [HarnessSettingsChrome.modal, HarnessSettingsChrome.pushed]) {
    for (final detail in [false, true]) {
      testWidgets("$chrome ${detail ? 'detail' : 'overview'} header offers only its navigation actions", (
        tester,
      ) async {
        publish(plugins: [_ready]);
        await tester.pumpWidget(app(detailId: detail ? "ready" : null, chrome: chrome));
        await tester.pumpAndSettle();
        final hasBack = detail || chrome == HarnessSettingsChrome.pushed;
        final hasClose = chrome == HarnessSettingsChrome.modal;
        final back = find.bySemanticsLabel("Back");
        final close = find.bySemanticsLabel("Close settings");
        expect(back, hasBack ? findsOneWidget : findsNothing);
        expect(close, hasClose ? findsOneWidget : findsNothing);
        final center = tester.getCenter(find.byType(PregoGlassScaffold)).dx;
        if (hasBack) expect(tester.getCenter(back).dx, lessThan(center));
        if (hasClose) expect(tester.getCenter(close).dx, greaterThan(center));
      });
    }
  }

  testWidgets("stopping harness sits in the disabled group and keeps its status", (tester) async {
    phone(tester: tester);
    publish(
      plugins: [
        _plugin(id: "stopping", runtime: PluginRuntimeState.stopping, setup: PluginSetupState.ready),
        _ready,
      ],
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final ids = tester
        .widgetList<PregoGroupedRow>(find.byType(PregoGroupedRow))
        .map((row) => row.key)
        .whereType<Key>()
        .toList();
    expect(ids, [
      const Key("harnesses_card_ready"),
      const Key("harnesses_card_stopping"),
      const Key("harness_management_default_timeout"),
    ]);
    expect(find.text("Needs attention"), findsNothing);
    expect(find.text("Disabled"), findsOneWidget);
    expect(find.text("Stopping"), findsOneWidget);
  });

  testWidgets("a harness the bridge still checks says so among the enabled ones, a disabled one doesn't", (
    tester,
  ) async {
    phone(tester: tester);
    publish(
      plugins: [
        _plugin(id: "slow", runtime: PluginRuntimeState.blocked, setup: PluginSetupState.notInspected),
        _plugin(id: "off", runtime: PluginRuntimeState.disabled, setup: PluginSetupState.notInspected),
      ],
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text("Needs attention"), findsNothing);
    expect(find.text("Checking…"), findsOneWidget);

    publish(
      plugins: [_plugin(id: "slow", runtime: PluginRuntimeState.starting, setup: PluginSetupState.ready)],
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text("Starting"), findsOneWidget);
    expect(find.text("Checking…"), findsNothing);
  });

  testWidgets("a harness changing group animates out of the old section instead of jumping", (tester) async {
    phone(tester: tester);
    publish(plugins: [_ready]);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("harnesses_card_ready")), findsOneWidget);

    publish(plugins: [_ready.copyWith(runtimeState: PluginRuntimeState.disabled)]);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    // The outgoing snapshot closes with the section it left while the row opens
    // in the one it moved to.
    expect(find.byKey(const Key("harnesses_card_ready")), findsNWidgets(2));
    expect(find.text("Enabled"), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key("harnesses_card_ready")), findsOneWidget);
    expect(find.text("Enabled"), findsNothing);
    expect(find.text("Disabled"), findsOneWidget);
  });

  testWidgets("overview groups honest states in design order and preserves registry order", (tester) async {
    phone(tester: tester);
    publish(
      plugins: [
        _plugin(id: "disabled", runtime: PluginRuntimeState.disabled, setup: PluginSetupState.authenticationRequired),
        _ready,
        _plugin(id: "missing", runtime: PluginRuntimeState.blocked, setup: PluginSetupState.runtimeMissing),
        _plugin(id: "degraded", runtime: PluginRuntimeState.degraded, setup: PluginSetupState.ready),
        _plugin(id: "unknown", runtime: PluginRuntimeState.unknown, setup: PluginSetupState.ready),
        _plugin(id: "starting", runtime: PluginRuntimeState.starting, setup: PluginSetupState.ready),
      ],
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final ids = tester
        .widgetList<PregoGroupedRow>(find.byType(PregoGroupedRow))
        .map((row) => row.key)
        .whereType<Key>()
        .toList();
    expect(ids, [
      const Key("harnesses_card_degraded"),
      const Key("harnesses_card_unknown"),
      const Key("harnesses_card_ready"),
      const Key("harnesses_card_starting"),
      const Key("harnesses_card_missing"),
      const Key("harnesses_card_disabled"),
      const Key("harness_management_default_timeout"),
    ]);
    final disabled = tester.widget<PregoGroupedRow>(find.byKey(const Key("harnesses_card_disabled")));
    expect(disabled.subtitle, isNull);
    expect(disabled.minHeight, 68);
    expect(find.byKey(const Key("harness_management_enabled_unknown")), findsNothing);
    expect(find.text("Default"), findsNothing);
    expect(find.text("Automatic updates"), findsNothing);
    expect(find.text("Unknown"), findsOneWidget);
    for (final card in tester.widgetList<PregoGroupedRows>(find.byType(PregoGroupedRows)).take(4)) {
      expect(card.showDividers, isFalse);
      expect(card.color, PregoDesignSystem.light.colors.bgSurface2);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets("under a pointer the overview cards match the detail pages' fill", (tester) async {
    publish(
      plugins: [
        _ready,
        _plugin(id: "disabled", runtime: PluginRuntimeState.disabled, setup: PluginSetupState.authenticationRequired),
      ],
    );
    await tester.pumpWidget(PregoInteractionScope(mode: PregoInteractionMode.pointer, child: app()));
    await tester.pumpAndSettle();

    final cards = tester.widgetList<PregoGroupedRows>(find.byType(PregoGroupedRows));
    // The two groups and the defaults card.
    expect(cards, hasLength(3));
    for (final card in cards) {
      expect(card.color, PregoDesignSystem.light.colors.bgSurface2);
    }
  });

  testWidgets("name and download open detail while the enabled switch independently changes eligibility", (
    tester,
  ) async {
    phone(tester: tester);
    publish(
      plugins: [
        _ready,
        _plugin(id: "missing", runtime: PluginRuntimeState.blocked, setup: PluginSetupState.runtimeMissing),
      ],
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final toggle = find.byKey(const Key("harness_management_enabled_ready"));
    final toggleTarget = find.byKey(const Key("harness_management_enabled_target_ready"));
    expect(tester.widget<PregoSwitch>(toggle).value, isTrue);
    expect(tester.getSize(toggle), const Size(64, 28));
    expect(tester.getSize(toggleTarget), const Size(64, 44));
    final enabledSemantics = find.bySemanticsLabel("Ready harness enabled");
    expect(enabledSemantics, findsOneWidget);
    expect(tester.getSemantics(enabledSemantics).rect.height, 44);
    // The padding belongs to the switch, not the navigable harness row.
    await tester.tapAt(tester.getTopLeft(toggleTarget) + const Offset(32, 2));
    await tester.pumpAndSettle();
    verify(
      () => service.command(
        pluginId: "ready",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
        computer: any(named: "computer"),
      ),
    ).called(1);
    expect(opened, isEmpty);
    final install = find.byKey(const Key("harness_management_install_missing"));
    expect(tester.getSize(install).shortestSide, greaterThanOrEqualTo(44));
    await tester.tap(install);
    await tester.pumpAndSettle();
    verifyNever(
      () => service.command(
        pluginId: "missing",
        request: const PluginLifecycleCommandRequest.install(),
        computer: any(named: "computer"),
      ),
    );
    expect(opened, ["missing"]);
    opened.clear();
    await tester.tap(find.text("missing"));
    expect(opened, ["missing"]);
  });

  for (final detail in [false, true]) {
    testWidgets("${detail ? 'detail' : 'overview'} shows a not-installed harness switched off until it is installed", (
      tester,
    ) async {
      phone(tester: tester);
      final enabled = _plugin(
        id: "missing",
        runtime: PluginRuntimeState.blocked,
        setup: PluginSetupState.runtimeMissing,
      );
      final disabled = _plugin(
        id: "off",
        runtime: PluginRuntimeState.disabled,
        setup: PluginSetupState.runtimeMissing,
      );
      publish(plugins: [enabled, disabled]);
      await tester.pumpWidget(app(detailId: detail ? "missing" : null));
      await tester.pumpAndSettle();
      for (final id in detail ? ["missing"] : ["missing", "off"]) {
        final toggle = tester.widget<PregoSwitch>(find.byKey(Key("harness_management_enabled_$id")));
        expect(toggle.value, isFalse, reason: "$id cannot run until it is installed.");
        expect(toggle.onChanged, isNull, reason: "$id has nothing to switch until it is installed.");
        await tester.tap(find.byKey(Key("harness_management_enabled_target_$id")));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text("Install this harness before turning it on."), findsOneWidget, reason: id);
        await tester.pump(PregoPopupAlertPresenter.defaultDuration);
        await tester.pumpAndSettle();
      }
      verifyNever(
        () => service.command(
          pluginId: any(named: "pluginId"),
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      );
      if (detail) {
        expect(find.text("Not installed"), findsOneWidget);
      } else {
        // Each row explains why its switch is off, in its own section.
        for (final id in ["missing", "off"]) {
          final row = find.byKey(Key("harnesses_card_$id"));
          expect(
            find.descendant(of: row, matching: find.text("Not installed")),
            findsOneWidget,
            reason: id,
          );
        }
      }

      // Installing restores the setting the user left, without anyone touching it.
      publish(
        plugins: [
          enabled.copyWith(setup: enabled.setup.copyWith(state: PluginSetupState.ready)),
          disabled,
        ],
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      final installed = tester.widget<PregoSwitch>(find.byKey(const Key("harness_management_enabled_missing")));
      expect(installed.value, isTrue);
      expect(installed.onChanged, isNotNull);
    });
  }

  testWidgets("overview shows Working for busy work and omits idle or stopped subtitles", (tester) async {
    phone(tester: tester);
    publish(
      plugins: [
        _plugin(
          id: "busy",
          runtime: PluginRuntimeState.active,
          setup: PluginSetupState.ready,
        ).copyWith(workState: PluginManagementWorkState.busy),
        _plugin(id: "idle", runtime: PluginRuntimeState.active, setup: PluginSetupState.ready),
        _plugin(
          id: "stopped",
          runtime: PluginRuntimeState.dormant,
          setup: PluginSetupState.ready,
        ).copyWith(workState: PluginManagementWorkState.unknown),
        _plugin(id: "disabled", runtime: PluginRuntimeState.disabled, setup: PluginSetupState.ready),
        _plugin(
          id: "unknown-work",
          runtime: PluginRuntimeState.active,
          setup: PluginSetupState.ready,
        ).copyWith(workState: PluginManagementWorkState.unknown),
      ],
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text("Working"), findsOneWidget);
    expect(find.text("Unknown"), findsOneWidget);
    expect(find.text("Ready to use"), findsNothing);
    for (final id in ["idle", "stopped", "disabled"]) {
      final row = tester.widget<PregoGroupedRow>(find.byKey(Key("harnesses_card_$id")));
      expect(row.subtitle, isNull, reason: "$id must not reserve a subtitle section.");
    }
  });

  testWidgets("the page's Version row names a newer version only while the bridge reports one", (tester) async {
    phone(tester: tester);
    final behind = _ready.copyWith(setup: _ready.setup.copyWith(newerRuntimeVersion: "1.3.0"));
    final version = find.widgetWithText(PregoGroupedRow, "Version");
    final note = find.descendant(
      of: version,
      matching: find.text("1.3.0 is available.\nUpdate it the way you installed it."),
    );
    publish(plugins: [_ready]);
    await tester.pumpWidget(app(detailId: "ready"));
    await tester.pumpAndSettle();
    expect(find.descendant(of: version, matching: find.text("1.2.3")), findsOneWidget);
    expect(find.textContaining("is available"), findsNothing);
    final height = tester.getSize(find.ancestor(of: version, matching: find.byType(PregoAnimatedSize)).first).height;

    // A setup check that finds the copy behind eases the row open.
    publish(plugins: [behind]);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final row = find.ancestor(of: version, matching: find.byType(PregoAnimatedSize)).first;
    final easing = tester.getSize(row).height;
    await tester.pumpAndSettle();
    expect(note, findsOneWidget);
    expect(find.descendant(of: version, matching: find.text("1.2.3")), findsOneWidget);
    expect(easing, allOf(greaterThan(height), lessThan(tester.getSize(row).height)));
  });

  testWidgets("the overview never names a newer version, but says which harness needs an update", (tester) async {
    phone(tester: tester);
    publish(
      plugins: [
        _ready.copyWith(setup: _ready.setup.copyWith(newerRuntimeVersion: "1.3.0")),
        _plugin(id: "old", runtime: PluginRuntimeState.blocked, setup: PluginSetupState.runtimeOutdated),
      ],
    );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(tester.widget<PregoGroupedRow>(find.byKey(const Key("harnesses_card_ready"))).subtitle, isNull);
    expect(find.textContaining("is available"), findsNothing);
    final old = find.byKey(const Key("harnesses_card_old"));
    expect(find.descendant(of: old, matching: find.text("Needs an update")), findsOneWidget);
  });

  group("detail status", () {
    Finder statusRow() => find.widgetWithText(PregoGroupedRow, "Status");
    Color? dotColor(WidgetTester tester) => switch (tester
        .widget<Container>(find.descendant(of: statusRow(), matching: find.byType(Container)).last)
        .decoration) {
      BoxDecoration(:final color) => color,
      _ => null,
    };
    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    testWidgets("is green only for a harness that can take a task", (tester) async {
      phone(tester: tester);
      publish(plugins: [_ready]);
      await tester.pumpWidget(app(detailId: "ready"));
      await tester.pumpAndSettle();
      final colors = tester.element(statusRow()).prego.colors;
      PluginManagementMetadata harness({
        PluginSetupState setup = PluginSetupState.ready,
        PluginRuntimeState runtime = PluginRuntimeState.active,
        PluginManagementWorkState work = PluginManagementWorkState.idle,
      }) => _ready.copyWith(
        setup: _ready.setup.copyWith(state: setup),
        runtimeState: runtime,
        workState: work,
      );
      const unknownWork = PluginManagementWorkState.unknown;
      for (final (plugin, label, color) in [
        (harness(), "Ready to use", colors.fgSuccessPrimary),
        // Sesori starts a harness that isn't running when a task needs it.
        (harness(runtime: PluginRuntimeState.dormant, work: unknownWork), "Ready to use", colors.fgSuccessPrimary),
        (harness(work: PluginManagementWorkState.busy), "Working", colors.fgSuccessPrimary),
        (harness(work: unknownWork), "Unknown", colors.textTertiary),
        (harness(runtime: PluginRuntimeState.starting), "Starting", colors.textTertiary),
        (harness(runtime: PluginRuntimeState.stopping), "Stopping", colors.textTertiary),
        (harness(runtime: PluginRuntimeState.degraded), "Needs attention", colors.textTertiary),
        (harness(runtime: PluginRuntimeState.failed), "Failed", colors.textTertiary),
        (harness(runtime: PluginRuntimeState.blocked), "Blocked", colors.textTertiary),
        (harness(runtime: PluginRuntimeState.disabled), "Disabled", colors.textTertiary),
        (harness(setup: PluginSetupState.authenticationRequired), "Not signed in", colors.textTertiary),
        (harness(setup: PluginSetupState.runtimeMissing), "Not installed", colors.fgErrorPrimary),
        (harness(setup: PluginSetupState.runtimeOutdated), "Needs an update", colors.fgWarningPrimary),
        (harness(setup: PluginSetupState.unavailable), "Unavailable", colors.textTertiary),
      ]) {
        publish(plugins: [plugin]);
        await settle(tester);
        expect(
          find.descendant(of: statusRow(), matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
        expect(dotColor(tester), color, reason: label);
        final breathing = tester.widget<PregoBreathing>(
          find.descendant(of: statusRow(), matching: find.byType(PregoBreathing)),
        );
        expect(breathing.active, label == "Working", reason: label);
        expect(find.text("Activity"), findsNothing, reason: label);
      }
    });

    testWidgets("reaches Ready to use by itself after an install", (tester) async {
      phone(tester: tester);
      final missing = _plugin(
        id: "missing",
        runtime: PluginRuntimeState.blocked,
        setup: PluginSetupState.runtimeMissing,
      );
      publish(plugins: [missing]);
      installs.add(const {"missing": PluginInstallState.inProgress(progress: PluginInstallProgress.extracting())});
      await tester.pumpWidget(app(detailId: "missing"));
      await tester.pump();
      expect(find.descendant(of: statusRow(), matching: find.text("Installing")), findsOneWidget);

      publish(
        plugins: [_plugin(id: "missing", runtime: PluginRuntimeState.starting, setup: PluginSetupState.notInspected)],
      );
      installs.add(const {});
      await settle(tester);
      expect(find.descendant(of: statusRow(), matching: find.text("Checking…")), findsOneWidget);

      publish(
        plugins: [_plugin(id: "missing", runtime: PluginRuntimeState.dormant, setup: PluginSetupState.ready)],
      );
      await settle(tester);
      expect(find.descendant(of: statusRow(), matching: find.text("Ready to use")), findsOneWidget);
      verifyNever(() => service.checkSetup(pluginId: "missing"));
    });
  });

  for (final detail in [false, true]) {
    testWidgets("${detail ? 'detail enable' : 'overview disable'} keeps loading inside the affected switch slot", (
      tester,
    ) async {
      phone(tester: tester);
      final target = _ready.copyWith(
        runtimeState: detail ? PluginRuntimeState.disabled : PluginRuntimeState.active,
      );
      final peer = _plugin(id: "peer", runtime: PluginRuntimeState.active, setup: PluginSetupState.ready);
      publish(plugins: [target, peer]);
      final request = detail
          ? const PluginLifecycleCommandRequest.enable()
          : const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe);
      final result = Completer<PluginManagementMutationResult>();
      when(
        () => service.command(
          pluginId: "ready",
          request: request,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => result.future);
      await tester.pumpWidget(app(detailId: detail ? "ready" : null));
      await tester.pumpAndSettle();
      final flow = tester.element(find.byType(HarnessSettingsFlowView));
      final slot = find.byKey(const Key("harness_management_enabled_target_ready"));
      final slotRect = tester.getRect(slot);

      await tester.tap(find.byKey(const Key("harness_management_enabled_ready")));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(find.bySemanticsLabel("Loading harnesses"), findsNothing);
      expect(tester.element(find.byType(HarnessSettingsFlowView)), same(flow));
      expect(find.byKey(const Key("harness_management_enabled_ready")), findsNothing);
      expect(find.byKey(const Key("harness_management_enabled_progress_ready")), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp("Updating Ready harness")), findsOneWidget);
      expect(tester.getRect(slot), slotRect);
      expect(find.byType(PregoActivityIndicator), findsOneWidget);
      if (!detail) {
        final peerSwitch = tester.widget<PregoSwitch>(find.byKey(const Key("harness_management_enabled_peer")));
        expect(peerSwitch.value, isTrue);
        expect(peerSwitch.onChanged, isNotNull);
        expect(find.text("peer"), findsOneWidget);
      }

      publish(
        plugins: [
          target.copyWith(runtimeState: detail ? PluginRuntimeState.active : PluginRuntimeState.disabled),
          peer,
        ],
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      // The overview harness just changed group, so let it finish moving before
      // asserting that a single pending switch slot survived the move. The
      // move runs from the frame after the update.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.bySemanticsLabel("Loading harnesses"), findsNothing);
      expect(find.byKey(const Key("harness_management_enabled_progress_ready")), findsOneWidget);
      result.complete(
        PluginManagementMutationResult.success(
          response: (snapshots.value as PluginManagementLoadResultSupported).response,
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("harness_management_enabled_progress_ready")), findsNothing);
      expect(tester.widget<PregoSwitch>(find.byKey(const Key("harness_management_enabled_ready"))).value, detail);
      verify(
        () => service.command(
          pluginId: "ready",
          request: request,
          computer: any(named: "computer"),
        ),
      ).called(1);
    });
  }

  testWidgets("peer padding taps dispatch independently and failures stay on their harness", (tester) async {
    phone(tester: tester);
    final peer = _plugin(id: "peer", runtime: PluginRuntimeState.active, setup: PluginSetupState.ready);
    publish(plugins: [_ready, peer]);
    final first = Completer<PluginManagementMutationResult>();
    final second = Completer<PluginManagementMutationResult>();
    when(
      () => service.command(
        pluginId: "ready",
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => first.future);
    when(
      () => service.command(
        pluginId: "peer",
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => second.future);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("harness_management_enabled_ready")));
    await tester.pump();
    final peerSlot = tester.getRect(find.byKey(const Key("harness_management_enabled_target_peer")));
    await tester.tapAt(peerSlot.topCenter + const Offset(0, 2));
    await tester.pump();
    expect(find.byKey(const Key("harness_management_enabled_progress_ready")), findsOneWidget);
    expect(find.byKey(const Key("harness_management_enabled_progress_peer")), findsOneWidget);
    expect(opened, isEmpty);
    verify(
      () => service.command(
        pluginId: "ready",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
        computer: any(named: "computer"),
      ),
    ).called(1);
    verify(
      () => service.command(
        pluginId: "peer",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
        computer: any(named: "computer"),
      ),
    ).called(1);
    second.complete(const PluginManagementMutationResult.notFound());
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(find.byKey(const Key("harness_management_action_error_peer")), findsOneWidget);
    expect(find.byKey(const Key("harness_management_enabled_progress_ready")), findsOneWidget);
    first.complete(
      PluginManagementMutationResult.success(
        response: (snapshots.value as PluginManagementLoadResultSupported).response,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("harness_management_action_error_peer")), findsOneWidget);
    expect(find.byKey(const Key("harness_management_action_error_ready")), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key("harness_management_action_error_peer")),
        matching: find.byType(IconButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("harness_management_action_error_peer")), findsNothing);
  });

  testWidgets("a switch refused during a background update says so", (tester) async {
    phone(tester: tester);
    publish(plugins: [_ready]);
    final conflict = PluginLifecycleConflict(
      pluginId: "ready",
      reasons: const [PluginLifecycleConflictReason.updating],
      current: _ready.copyWith.setup(displayName: "Claude Code"),
    );
    when(
      () => service.command(
        pluginId: "ready",
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => PluginManagementMutationResult.conflict(conflict: conflict));
    when(
      () => service.assessForce(conflict: conflict, action: PluginManagementForceAction.disable),
    ).thenReturn(const PluginManagementForceAssessment.notForceable());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("harness_management_enabled_ready")));
    await tester.pumpAndSettle();
    expect(find.text("Claude Code is being updated. Try again in a few minutes."), findsOneWidget);
  });

  for (final stale in [false, true]) {
    testWidgets("additional force conflict requires Review without stacking; stale=$stale", (tester) async {
      phone(tester: tester);
      final peer = _plugin(id: "peer", runtime: PluginRuntimeState.active, setup: PluginSetupState.ready);
      publish(plugins: [_ready, peer]);
      final response = (snapshots.value as PluginManagementLoadResultSupported).response;
      final first = Completer<PluginManagementMutationResult>();
      final second = Completer<PluginManagementMutationResult>();
      const safe = PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe);
      const force = PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force);
      when(
        () => service.command(
          pluginId: "ready",
          request: safe,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => first.future);
      when(
        () => service.command(
          pluginId: "peer",
          request: safe,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => second.future);
      for (final plugin in [_ready, peer]) {
        final conflict = PluginLifecycleConflict(
          pluginId: plugin.setup.id,
          reasons: const [PluginLifecycleConflictReason.busy],
          current: plugin,
        );
        when(() => service.assessForce(conflict: conflict, action: PluginManagementForceAction.disable)).thenReturn(
          const PluginManagementForceAssessment.requiresConfirmation(request: force),
        );
      }
      final router = GoRouter(
        routes: [
          GoRoute(
            path: "/",
            builder: (context, state) => HarnessSettingsFlowView(
              child: HarnessesSettingsView(
                chrome: HarnessSettingsChrome.modal,
                connectionBanner: null,
                onClose: () {},
                onBack: () {},
                onOpenHarness: ({required pluginId}) {},
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: MaterialApp.router(
            routerConfig: router,
            theme: buildPregoThemeData(brightness: Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("harness_management_enabled_ready")));
      await tester.pump();
      await tester.tap(find.byKey(const Key("harness_management_enabled_peer")));
      first.complete(
        const PluginManagementMutationResult.conflict(
          conflict: PluginLifecycleConflict(
            pluginId: "ready",
            reasons: [PluginLifecycleConflictReason.busy],
            current: _ready,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      second.complete(
        PluginManagementMutationResult.conflict(
          conflict: PluginLifecycleConflict(
            pluginId: "peer",
            reasons: const [PluginLifecycleConflictReason.busy],
            current: peer,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("harness_management_force_confirm")), findsOneWidget);
      expect((cubit.state as PluginManagementReady).harnessActions, hasLength(2));
      expect(find.text("Force disable Ready harness?"), findsWidgets);
      await tester.tap(find.byKey(const Key("harness_management_force_cancel")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("harness_management_force_confirm")), findsNothing);
      final review = find.byKey(const Key("harness_management_force_review_peer"));
      expect(review, findsOneWidget);
      await tester.tap(find.descendant(of: review, matching: find.text("Review")));
      await tester.pumpAndSettle();
      verifyNever(
        () => service.command(
          pluginId: "peer",
          request: force,
          computer: any(named: "computer"),
        ),
      );
      expect(find.byKey(const Key("harness_management_force_confirm")), findsOneWidget);
      if (stale) {
        snapshots.add(const PluginManagementLoadResult.loading());
        await tester.pump();
        publish(plugins: [_ready, peer]);
        await tester.pump();
      }
      when(
        () => service.command(
          pluginId: "peer",
          request: force,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginManagementMutationResult.success(response: response));
      await tester.tap(find.byKey(const Key("harness_management_force_confirm")));
      await tester.pumpAndSettle();
      if (stale) {
        verifyNever(
          () => service.command(
            pluginId: "peer",
            request: force,
            computer: any(named: "computer"),
          ),
        );
      } else {
        verify(
          () => service.command(
            pluginId: "peer",
            request: force,
            computer: any(named: "computer"),
          ),
        ).called(1);
      }
      verifyNever(
        () => service.command(
          pluginId: "ready",
          request: force,
          computer: any(named: "computer"),
        ),
      );
    });
  }

  for (final detail in [false, true]) {
    testWidgets("retained force Review has one grouped surface without divider; detail=$detail", (tester) async {
      phone(tester: tester);
      publish(plugins: [_ready]);
      const conflict = PluginLifecycleConflict(
        pluginId: "ready",
        reasons: [PluginLifecycleConflictReason.busy],
        current: _ready,
      );
      when(
        () => service.command(
          pluginId: "ready",
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const PluginManagementMutationResult.conflict(conflict: conflict));
      when(() => service.assessForce(conflict: conflict, action: PluginManagementForceAction.disable)).thenReturn(
        const PluginManagementForceAssessment.requiresConfirmation(
          request: PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
        await cubit.disable(pluginId: "ready");
      });
      await tester.pumpWidget(app(detailId: detail ? "ready" : null));
      await tester.pumpAndSettle();
      final review = find.byKey(const Key("harness_management_force_review_ready"));
      expect(review, findsOneWidget);
      expect(find.ancestor(of: review, matching: find.byType(PregoGroupedRows)), findsOneWidget);
      expect(find.descendant(of: review, matching: find.byType(ColoredBox)), findsNothing);
      verifyNever(
        () => service.command(
          pluginId: "ready",
          request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.force),
          computer: any(named: "computer"),
        ),
      );
    });
  }

  testWidgets("busy sign-in explains the conflict and retries without cancelling the challenge", (tester) async {
    phone(tester: tester);
    publish(
      plugins: [
        _ready.copyWith(
          setup: _ready.setup.copyWith(state: PluginSetupState.authenticationRequired),
          managementCapabilities: {..._ready.managementCapabilities, PluginManagementCapability.authentication},
        ),
      ],
    );
    final challenge = PluginAuthenticationBrowserChallenge(
      authorizationUri: Uri.parse("https://fixture.example/authorize"),
      expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
    );
    browserStates.add({"ready": const PluginAuthenticationBrowserBlocked()});
    authenticationChallenges.add({"ready": challenge});
    when(
      () => service.startAuthentication(
        pluginId: "ready",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
    when(() => service.retryBrowserAuthentication(pluginId: "ready")).thenAnswer((_) async {});
    await tester.pumpWidget(app(detailId: "ready"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("harness_authentication_ready")));
    await tester.pumpAndSettle();
    expect(find.text("Finish the current sign-in first, then try again."), findsOneWidget);
    await tester.tap(find.byKey(const Key("harness_authentication_open_browser")));
    await tester.pumpAndSettle();
    verify(() => service.retryBrowserAuthentication(pluginId: "ready")).called(1);
    verifyNever(() => service.cancelAuthentication(pluginId: "ready"));
    expect(find.text("Finish the current sign-in first, then try again."), findsOneWidget);
  });

  testWidgets("a closed sign-in page fits 320 pt at 2x text", (tester) async {
    tester.view.physicalSize = const Size(320, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    publish(
      plugins: [
        _ready.copyWith(
          setup: _ready.setup.copyWith(state: PluginSetupState.authenticationRequired),
          managementCapabilities: {..._ready.managementCapabilities, PluginManagementCapability.authentication},
        ),
      ],
    );
    browserStates.add({"ready": const PluginAuthenticationBrowserPageClosed()});
    final challenge = PluginAuthenticationBrowserChallenge(
      authorizationUri: Uri.parse("https://fixture.example/authorize"),
      expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
    );
    authenticationChallenges.add({"ready": challenge});
    when(
      () => service.startAuthentication(
        pluginId: "ready",
        target: const PluginAuthenticationTarget.computer(),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
    await tester.pumpWidget(app(detailId: "ready", scale: 2));
    await tester.pumpAndSettle();
    final open = find.byKey(const Key("harness_authentication_ready"));
    await Scrollable.ensureVisible(tester.element(open), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(open);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final text in [
      "The sign-in page closed before you finished.",
      "Open the sign-in page again",
      "Use a code instead",
    ]) {
      await Scrollable.ensureVisible(tester.element(find.text(text)), alignment: 0.5);
      await tester.pumpAndSettle();
      final area = tester.getRect(find.text(text));
      expect(area.left >= 0 && area.right <= 320, isTrue, reason: "$text $area");
      expect(tester.renderObject<RenderParagraph>(find.text(text)).didExceedMaxLines, isFalse, reason: text);
    }
  });

  for (final (name, browserState, status) in [
    (
      "waiting for the page",
      const PluginAuthenticationBrowserWaiting(),
      "Complete sign-in in the provider page. Sesori will return automatically.",
    ),
    (
      "with a closed page",
      const PluginAuthenticationBrowserPageClosed(),
      "The sign-in page closed before you finished.",
    ),
  ]) {
    testWidgets("a browser sign-in $name opens the page again or goes on with a code", (tester) async {
      phone(tester: tester);
      publish(
        plugins: [
          _ready.copyWith(
            setup: _ready.setup.copyWith(state: PluginSetupState.authenticationRequired),
            managementCapabilities: {..._ready.managementCapabilities, PluginManagementCapability.authentication},
          ),
        ],
      );
      browserStates.add({"ready": browserState});
      final challenge = PluginAuthenticationBrowserChallenge(
        authorizationUri: Uri.parse("https://fixture.example/authorize"),
        expectedCallbackUri: Uri.parse("http://127.0.0.1:43120/callback"),
      );
      authenticationChallenges.add({"ready": challenge});
      when(
        () => service.startAuthentication(
          pluginId: "ready",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
      when(() => service.retryBrowserAuthentication(pluginId: "ready")).thenAnswer((_) async {});
      when(() => service.useAuthenticationCode(pluginId: "ready")).thenAnswer((_) async {});
      await tester.pumpWidget(app(detailId: "ready"));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("harness_authentication_ready")));
      // The spinner never settles.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(status), findsOneWidget);
      await tester.tap(find.text("Open the sign-in page again"));
      verify(() => service.retryBrowserAuthentication(pluginId: "ready")).called(1);
      await tester.tap(find.text("Use a code instead"));
      verify(() => service.useAuthenticationCode(pluginId: "ready")).called(1);
      verifyNever(() => service.cancelAuthentication(pluginId: "ready"));
    });
  }

  for (final (id, address, code, site) in [
    ("cursor", "https://cursor.com/made-up", null, null),
    ("grok", "https://cursor.com/made-up", null, "The page is on cursor.com."),
    ("grok", "https://accounts.x.ai/made-up", "WXYZ-AB2C", "The page is on accounts.x.ai."),
  ]) {
    testWidgets("a link sign-in of $id at $address opens the page and waits; code=$code", (tester) async {
      phone(tester: tester);
      publish(
        plugins: [
          _ready.copyWith(
            setup: _ready.setup.copyWith(id: id, state: PluginSetupState.authenticationRequired),
            managementCapabilities: {..._ready.managementCapabilities, PluginManagementCapability.linkAuthentication},
          ),
        ],
      );
      final challenge = PluginAuthenticationLinkChallenge(
        authorizationUri: Uri.parse(address),
        matchingCode: code,
        showsHost: site != null,
      );
      authenticationChallenges.add({id: challenge});
      when(
        () => service.startAuthentication(
          pluginId: id,
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
      when(() => launcher.launch(any())).thenAnswer((_) async => true);
      await tester.pumpWidget(app(detailId: id));
      await tester.pumpAndSettle();
      final open = find.byKey(Key("harness_authentication_$id"));
      await Scrollable.ensureVisible(tester.element(open), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(open);
      // The spinner never settles.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      verify(() => launcher.launch(challenge.authorizationUri)).called(1);
      expect(find.text("Sign in on the page, then come back here."), findsOneWidget);
      expect(find.textContaining("The page is on"), site == null ? findsNothing : findsOneWidget);
      if (site != null) expect(find.text(site), findsOneWidget);
      expect(find.text("The page should show this code"), code == null ? findsNothing : findsOneWidget);
      if (code != null) expect(find.text(code), findsOneWidget);
      expect(find.text("Use a code instead"), findsNothing);

      await tester.tap(find.text("Open the sign-in page again"));
      verify(() => launcher.launch(challenge.authorizationUri)).called(1);
    });
  }

  for (final uncertainCancel in [false, true]) {
    testWidgets("an open sign-in reopens even during a global timeout update; uncertainCancel=$uncertainCancel", (
      tester,
    ) async {
      phone(tester: tester);
      publish(
        plugins: [
          _ready.copyWith(
            setup: _ready.setup.copyWith(state: PluginSetupState.authenticationRequired),
            managementCapabilities: {..._ready.managementCapabilities, PluginManagementCapability.authentication},
          ),
        ],
      );
      final challenge = PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      );
      final challenges = BehaviorSubject<Map<String, PluginAuthenticationChallenge>>.seeded({"ready": challenge});
      addTearDown(challenges.close);
      when(() => service.authenticationChallenges).thenAnswer((_) => challenges.stream);
      when(
        () => service.startAuthentication(
          pluginId: "ready",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
      when(() => service.cancelAuthentication(pluginId: "ready")).thenAnswer(
        (_) async => const PluginAuthenticationCancelResult.failed(failure: PluginAuthenticationFailure.uncertain()),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
        await cubit.startAuthentication(
          pluginId: "ready",
          target: const PluginAuthenticationTarget.computer(),
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        if (uncertainCancel) await cubit.cancelAuthentication();
      });
      await tester.pumpWidget(app(detailId: "ready"));
      await tester.pumpAndSettle();
      final finish = find.byKey(const Key("harness_finish_sign_in_computer_ready"));
      expect(finish, findsOneWidget);
      const input = PluginManagementIdleTimeoutInput.noTimeout();
      const request = PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0);
      final pending = Completer<PluginManagementMutationResult>();
      when(() => service.planApplyAllIdleTimeout(input: input)).thenReturn(
        const PluginManagementCommandPlan.request(request: request),
      );
      when(
        () => service.updateIdleTimeout(
          request: request,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => pending.future);
      final updating = cubit.applyIdleTimeoutToAll(
        input: input,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect((cubit.state as PluginManagementReady).globalAction, isA<PluginManagementActionInProgress>());
      // Reopening its sheet starts nothing, so the update doesn't hold it back.
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("harness_authentication_code")), findsOneWidget);
      pending.complete(const PluginManagementMutationResult.uncertain());
      await updating;
      await tester.pumpAndSettle();
      verify(
        () => service.startAuthentication(
          pluginId: "ready",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).called(1);
    });
  }

  testWidgets("global timeout shows progress only for its own all-harness update", (tester) async {
    phone(tester: tester);
    publish(plugins: [_ready]);
    final response = (snapshots.value as PluginManagementLoadResultSupported).response;
    final harnessResult = Completer<PluginManagementMutationResult>();
    when(
      () => service.command(
        pluginId: "ready",
        request: const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => harnessResult.future);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    final harnessAction = cubit.disable(pluginId: "ready");
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    final timeoutRow = find.byKey(const Key("harness_management_default_timeout"));
    final busyPeerRow = tester.widget<PregoGroupedRow>(timeoutRow);
    expect(busyPeerRow.trailing, isA<Text>().having((text) => text.data, "value", "10 min"));
    await tester.ensureVisible(timeoutRow);
    await tester.tap(timeoutRow);
    await tester.pump();
    expect(find.text("Wait for the current action to finish."), findsOneWidget);
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    harnessResult.complete(PluginManagementMutationResult.success(response: response));
    await harnessAction;
    await tester.pumpAndSettle();

    const input = PluginManagementIdleTimeoutInput.noTimeout();
    const request = PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 0);
    final timeoutResult = Completer<PluginManagementMutationResult>();
    when(() => service.planApplyAllIdleTimeout(input: input)).thenReturn(
      const PluginManagementCommandPlan.request(request: request),
    );
    when(
      () => service.updateIdleTimeout(
        request: request,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => timeoutResult.future);
    final timeoutAction = cubit.applyIdleTimeoutToAll(
      input: input,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(tester.widget<PregoGroupedRow>(timeoutRow).trailing, isA<PregoActivityIndicator>());
    timeoutResult.complete(PluginManagementMutationResult.success(response: response));
    await timeoutAction;
    await tester.pumpAndSettle();
  });

  testWidgets("detail identity keeps its 52px row and a labeled 44px switch target", (tester) async {
    phone(tester: tester);
    publish(plugins: [_ready]);
    await tester.pumpWidget(app(detailId: "ready"));
    await tester.pumpAndSettle();
    // The row includes a one-pixel divider below its 52px content.
    expect(tester.getSize(find.byKey(const Key("harness_management_identity_ready"))).height, 53);
    expect(tester.getSize(find.byKey(const Key("harness_management_enabled_ready"))), const Size(64, 28));
    expect(tester.getSemantics(find.bySemanticsLabel("Ready harness enabled")).rect.height, 44);
  });

  for (final detail in [false, true]) {
    testWidgets("${detail ? 'detail' : 'overview'} shows a failed start's reason only when the plugin gave one", (
      tester,
    ) async {
      phone(tester: tester);
      const reason = "Remove --opencode-no-password to start OpenCode 2.";
      publish(
        plugins: [
          _plugin(
            id: "failed",
            runtime: PluginRuntimeState.failed,
            setup: PluginSetupState.ready,
          ).copyWith(failureReason: reason),
          _plugin(id: "silent", runtime: PluginRuntimeState.failed, setup: PluginSetupState.ready),
        ],
      );
      await tester.pumpWidget(app(detailId: detail ? "failed" : null));
      await tester.pumpAndSettle();

      expect(find.text(reason), findsOneWidget);
      expect(find.text("Failed"), findsNWidgets(detail ? 1 : 2));
    });
  }

  testWidgets("failed detail hides the generic hint only when a specific reason exists", (tester) async {
    phone(tester: tester);
    const generic = "Check the bridge console and restart the bridge to retry this plugin.";
    const reason = "Remove --opencode-no-password to start OpenCode 2.";
    final failed = _plugin(
      id: "failed",
      runtime: PluginRuntimeState.failed,
      setup: PluginSetupState.ready,
    ).copyWith(actionHint: generic);
    for (final (failureReason, showsHint) in [(reason, false), (null, true)]) {
      publish(plugins: [failed.copyWith(failureReason: failureReason)]);
      await tester.pumpWidget(app(detailId: "failed"));
      await tester.pumpAndSettle();

      expect(find.text(reason), failureReason == null ? findsNothing : findsOneWidget);
      expect(find.text(generic), showsHint ? findsOneWidget : findsNothing);
    }
  });

  testWidgets("a restart or a failure on the open detail eases its reason row out and in", (tester) async {
    phone(tester: tester);
    const reason = "Remove --opencode-no-password to start OpenCode 2.";
    final failed = _plugin(
      id: "failed",
      runtime: PluginRuntimeState.failed,
      setup: PluginSetupState.ready,
    ).copyWith(failureReason: reason);
    final active = _plugin(id: "failed", runtime: PluginRuntimeState.active, setup: PluginSetupState.ready);
    final card = find.byKey(const Key("harnesses_detail_card_failed"));
    publish(plugins: [failed]);
    await tester.pumpWidget(app(detailId: "failed"));
    await tester.pumpAndSettle();
    final failedHeight = tester.getSize(card).height;

    for (final (next, endsWithReason) in [(active, false), (failed, true)]) {
      publish(plugins: [next]);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      final startHeight = tester.getSize(card).height;
      // The first frame starts the transition's clock; the next is mid-way.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      // Mid-way the row is still on screen and the card, with what sits below
      // it, is between its two heights rather than snapped to either.
      expect(find.text(reason), findsOneWidget);
      final midHeight = tester.getSize(card).height;
      await tester.pumpAndSettle();
      final endHeight = tester.getSize(card).height;
      expect(find.text(reason), endsWithReason ? findsOneWidget : findsNothing);
      expect(endHeight, endsWithReason ? failedHeight : lessThan(failedHeight));
      final (low, high) = startHeight < endHeight ? (startHeight, endHeight) : (endHeight, startHeight);
      expect(midHeight, inExclusiveRange(low, high));
    }
  });

  testWidgets("failed detail retains truthful unavailable status and offers a functional retry", (tester) async {
    phone(tester: tester);
    publish(
      plugins: [_plugin(id: "unavailable", runtime: PluginRuntimeState.blocked, setup: PluginSetupState.unavailable)],
    );
    installs.add(const {"unavailable": PluginInstallState.failed()});
    await tester.pumpWidget(app(detailId: "unavailable"));
    await tester.pumpAndSettle();
    expect(find.text("Unavailable"), findsOneWidget);
    expect(find.text("Not installed"), findsNothing);
    expect(find.text("Installation failed"), findsOneWidget);
    final retry = find.byKey(const Key("harness_management_install_unavailable"));
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    verify(
      () => service.command(
        pluginId: "unavailable",
        request: const PluginLifecycleCommandRequest.install(),
        computer: any(named: "computer"),
      ),
    ).called(1);
    expect(find.byType(PregoBottomSheet), findsNothing);
  });

  testWidgets("a missing harness shows its install and any hint its plugin gives", (tester) async {
    phone(tester: tester);
    const hint = "Review the provider's terms, then install from Sesori.";
    final missing = _plugin(
      id: "missing",
      runtime: PluginRuntimeState.blocked,
      setup: PluginSetupState.runtimeMissing,
    ).copyWith(actionHint: null);
    publish(plugins: [missing]);
    await tester.pumpWidget(app(detailId: "missing"));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("harness_management_action_hint_missing")), findsNothing);
    // The button is the card's only "Install …"; no title repeats it.
    final install = find.text("Install ${missing.setup.displayName}");
    expect(install, findsOneWidget);
    expect(find.text("Install this harness on your connected computer to use it in Sesori."), findsOneWidget);
    verifyNever(
      () => service.command(
        pluginId: "missing",
        request: const PluginLifecycleCommandRequest.install(),
        computer: any(named: "computer"),
      ),
    );

    publish(plugins: [missing.copyWith(actionHint: hint)]);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text(hint), findsOneWidget);
    expect(install, findsOneWidget);

    publish(
      plugins: [
        missing.copyWith(actionHint: hint, managementCapabilities: {PluginManagementCapability.lifecycle}),
      ],
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text(hint), findsOneWidget);
    expect(install, findsNothing);
  });

  testWidgets("a setup hint's command shows as code, without Markdown backticks", (tester) async {
    phone(tester: tester);
    final grok = _plugin(
      id: "grok",
      runtime: PluginRuntimeState.blocked,
      setup: PluginSetupState.authenticationRequired,
    ).copyWith(actionHint: "Run `grok login` on this machine, then retry setup detection.");
    publish(plugins: [grok]);
    await tester.pumpWidget(app(detailId: "grok"));
    await tester.pumpAndSettle();

    final hint = find.byKey(const Key("harness_management_action_hint_grok"));
    expect(
      find.descendant(of: hint, matching: find.text("Run grok login on this machine, then retry setup detection.")),
      findsOneWidget,
    );
    expect(find.descendant(of: hint, matching: find.textContaining("`")), findsNothing);
  });

  testWidgets("disabled missing runtime keeps a false switch and truthful failed-install status", (tester) async {
    phone(tester: tester);
    publish(
      plugins: [_plugin(id: "missing", runtime: PluginRuntimeState.disabled, setup: PluginSetupState.runtimeMissing)],
    );
    installs.add(const {"missing": PluginInstallState.failed()});
    await tester.pumpWidget(app(detailId: "missing"));
    await tester.pumpAndSettle();
    expect(find.text("Not installed"), findsOneWidget);
    expect(find.text("Installation failed"), findsOneWidget);
    expect(tester.widget<PregoSwitch>(find.byKey(const Key("harness_management_enabled_missing"))).value, isFalse);
    expect(find.byKey(const Key("harness_management_restart_missing")), findsNothing);
    expect(find.byKey(const Key("harness_management_refresh_missing")), findsNothing);
  });

  testWidgets("only download percentage is determinate and conflicting switches stay honest", (tester) async {
    phone(tester: tester);
    publish(
      plugins: [_plugin(id: "missing", runtime: PluginRuntimeState.blocked, setup: PluginSetupState.runtimeMissing)],
    );
    installs.add(const {
      "missing": PluginInstallState.inProgress(
        progress: PluginInstallProgress.downloading(
          percent: 40,
          receivedBytes: null,
          totalBytes: null,
        ),
      ),
    });
    await tester.pumpWidget(app(detailId: "missing"));
    await tester.pump();
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, .4);
    final toggle = tester.widget<PregoSwitch>(find.byKey(const Key("harness_management_enabled_missing")));
    expect(toggle.value, isFalse);
    expect(toggle.onChanged, isNull);
    expect(find.byType(PregoButtonsSolid), findsNothing);
    installs.add(const {
      "missing": PluginInstallState.inProgress(
        progress: PluginInstallProgress.extracting(),
      ),
    });
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, isNull);
    expect(find.text("Extracting…"), findsOneWidget);
    expect(find.textContaining("40%"), findsNothing);
  });

  for (final (scopes, offered) in [
    // An older bridge that reports no scopes keeps the entry it always had.
    (null, true),
    ({McpScopeKind.harness, McpScopeKind.session}, true),
    // Session-only MCP, such as Claude Code, opens from a session's menu.
    ({McpScopeKind.session}, false),
    ({McpScopeKind.project, McpScopeKind.session}, false),
    // No MCP support at all, such as Hermes.
    (<McpScopeKind>{}, false),
  ]) {
    testWidgets("detail offers harness-wide MCP only where the harness answers it; scopes=$scopes", (tester) async {
      phone(tester: tester);
      publish(plugins: [_ready.copyWith(mcpScopes: scopes)]);
      await tester.pumpWidget(app(detailId: "ready"));
      await tester.pumpAndSettle();
      expect(find.text("MCP servers and connectors"), offered ? findsOneWidget : findsNothing);
    });
  }

  testWidgets("detail selection never substitutes an unknown identity", (tester) async {
    publish(plugins: [_ready]);
    await tester.pumpWidget(app(detailId: "removed"));
    await tester.pumpAndSettle();
    expect(find.text("The harness is no longer registered on this bridge."), findsOneWidget);
    expect(find.text("Ready harness"), findsNothing);
    expect(find.bySemanticsLabel("Back"), findsOneWidget);
    expect(find.bySemanticsLabel("Close settings"), findsOneWidget);
  });

  for (final detail in [false, true]) {
    testWidgets("${detail ? 'detail' : 'overview'} grows at phone width and larger text", (tester) async {
      phone(tester: tester);
      publish(
        plugins: [
          _ready.copyWith(
            setup: _ready.setup.copyWith(state: PluginSetupState.authenticationRequired),
            runtimeState: PluginRuntimeState.blocked,
          ),
        ],
      );
      await tester.pumpWidget(app(detailId: detail ? "ready" : null, scale: 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (detail) {
        publish(plugins: [_ready]);
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key("harness_management_timeout_ready")));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }

  group("accounts", () {
    final codex = _ready.copyWith(
      setup: _ready.setup.copyWith(id: Harness.codex.name, displayName: "Codex"),
      managementCapabilities: {..._ready.managementCapabilities, PluginManagementCapability.accounts},
      accounts: const [HarnessAccountSummary(id: "work", label: "Work", email: null)],
      accountsSupport: HarnessAccountsSupport.supported,
      accountDefaultName: HarnessAccountDefaultName.accountEmail,
      computerAccountEmail: null,
    );

    void stubStart() =>
        when(
          () => service.startAuthentication(
            pluginId: any(named: "pluginId"),
            target: any(named: "target"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer(
          (_) async => PluginAuthenticationStartResult.failed(
            failure: PluginAuthenticationFailure.request(error: ApiError.generic()),
          ),
        );

    final addAccount = find.byKey(Key("harness_accounts_add_${Harness.codex.name}"));
    const notReady = "Signing in needs the harness set up and ready first.";

    /// Taps [tap], which answers with [reason] instead of starting a sign-in,
    /// and lets the toast run out.
    Future<void> expectHold({required WidgetTester tester, required Finder tap, required String reason}) async {
      await tester.tap(tap);
      await tester.pump();
      expect(find.text(reason), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    }

    testWidgets("Add account and Sign in again say why while the harness installs", (tester) async {
      phone(tester: tester);
      publish(plugins: [codex]);
      installs.add({
        Harness.codex.name: const PluginInstallState.inProgress(
          progress: PluginInstallProgress.downloading(percent: 40, receivedBytes: null, totalBytes: null),
        ),
      });
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      const installing = "Wait for the install to finish before signing in.";
      await expectHold(tester: tester, tap: addAccount, reason: installing);
      await tester.tap(find.byKey(const Key("harness_account_actions_work")));
      await tester.pumpAndSettle();
      await expectHold(tester: tester, tap: find.byKey(const Key("harness_account_sign_in_work")), reason: installing);
      expect(find.byKey(const Key("harness_account_name_field")), findsNothing);
      verifyNever(
        () => service.startAuthentication(
          pluginId: any(named: "pluginId"),
          target: any(named: "target"),
          computer: any(named: "computer"),
        ),
      );
    });

    testWidgets("Log in and Add account say why while another action runs", (tester) async {
      phone(tester: tester);
      publish(
        plugins: [
          codex.copyWith(
            setup: codex.setup.copyWith(state: PluginSetupState.authenticationRequired),
            managementCapabilities: {...codex.managementCapabilities, PluginManagementCapability.authentication},
          ),
        ],
      );
      final restart = Completer<PluginManagementMutationResult>();
      when(
        () => service.command(
          pluginId: Harness.codex.name,
          request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => restart.future);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      unawaited(cubit.restart(pluginId: Harness.codex.name));
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      const actionRunning = "Wait for the current action to finish before signing in.";
      await expectHold(
        tester: tester,
        tap: find.byKey(Key("harness_authentication_${Harness.codex.name}")),
        reason: actionRunning,
      );
      await expectHold(tester: tester, tap: addAccount, reason: actionRunning);
      verifyNever(
        () => service.startAuthentication(
          pluginId: any(named: "pluginId"),
          target: any(named: "target"),
          computer: any(named: "computer"),
        ),
      );
      restart.complete(const PluginManagementMutationResult.uncertain());
      await tester.pumpAndSettle();
    });

    testWidgets("Remove and the harness controls say why while another action runs", (tester) async {
      phone(tester: tester);
      publish(plugins: [codex]);
      final restart = Completer<PluginManagementMutationResult>();
      when(
        () => service.command(
          pluginId: Harness.codex.name,
          request: const PluginLifecycleCommandRequest.restart(mode: PluginStopMode.safe),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => restart.future);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      unawaited(cubit.restart(pluginId: Harness.codex.name));
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key("harness_account_actions_work")));
      await tester.pumpAndSettle();
      const waits = "Wait for the current action to finish.";
      await expectHold(tester: tester, tap: find.byKey(const Key("harness_account_remove_work")), reason: waits);
      for (final control in ["refresh", "restart", "timeout"]) {
        final row = find.byKey(Key("harness_management_${control}_${Harness.codex.name}"));
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        await expectHold(tester: tester, tap: row, reason: waits);
      }
      verifyNever(
        () => service.removeAccount(
          pluginId: any(named: "pluginId"),
          accountId: any(named: "accountId"),
          computer: any(named: "computer"),
        ),
      );
      restart.complete(const PluginManagementMutationResult.uncertain());
      await tester.pumpAndSettle();
    });

    testWidgets("the overview's switch says why while the harness installs", (tester) async {
      phone(tester: tester);
      publish(plugins: [codex]);
      final toggle = find.byKey(Key("harness_management_enabled_target_${Harness.codex.name}"));
      installs.add({
        Harness.codex.name: const PluginInstallState.inProgress(
          progress: PluginInstallProgress.downloading(percent: 40, receivedBytes: null, totalBytes: null),
        ),
      });
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpWidget(app(detailId: null));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(toggle);
      await tester.pump();
      expect(find.text("Wait for the install to finish."), findsOneWidget);
      installs.add({});
      await tester.pump(PregoPopupAlertPresenter.defaultDuration);
      await tester.pumpAndSettle();
    });

    testWidgets("lists the computer's login and each added account", (tester) async {
      phone(tester: tester);
      publish(plugins: [codex]);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      expect(find.text("Accounts"), findsOneWidget);
      expect(find.text("This computer's login"), findsOneWidget);
      expect(find.text("Work"), findsOneWidget);
      expect(find.text("Add account"), findsOneWidget);
    });

    testWidgets("shows each login's email under its name when the harness keeps one", (tester) async {
      phone(tester: tester);
      publish(
        plugins: [
          codex.copyWith(
            accounts: const [
              HarnessAccountSummary(id: "work", label: "Work", email: "work@example.com"),
              HarnessAccountSummary(id: "named", label: "me@example.org", email: "me@example.org"),
              HarnessAccountSummary(id: "old", label: "Old", email: null),
            ],
            computerAccountEmail: "home@example.com",
          ),
        ],
      );
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      expect(find.text("home@example.com"), findsOneWidget);
      expect(find.text("work@example.com"), findsOneWidget);
      // An account named by its email shows it once.
      expect(find.text("me@example.org"), findsOneWidget);
      expect(find.text("Old"), findsOneWidget);
    });

    for (final support in [null, HarnessAccountsSupport.unknown]) {
      testWidgets("a harness declaring $support accounts shows no section", (tester) async {
        phone(tester: tester);
        publish(plugins: [codex.copyWith(accountsSupport: support, accountDefaultName: null)]);
        await tester.pumpWidget(app(detailId: Harness.codex.name));
        await tester.pumpAndSettle();

        expect(find.text("Accounts"), findsNothing);
        expect(find.text("Accounts aren't available on Windows yet."), findsNothing);
      });
    }

    testWidgets("a harness declaring accounts unavailable on this platform shows its login and the note", (
      tester,
    ) async {
      phone(tester: tester);
      publish(
        plugins: [
          codex.copyWith(
            managementCapabilities: _ready.managementCapabilities,
            accounts: const [],
            accountsSupport: HarnessAccountsSupport.unavailableOnThisPlatform,
          ),
        ],
      );
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      expect(find.text("This computer's login"), findsOneWidget);
      expect(find.text("Accounts aren't available on Windows yet."), findsOneWidget);
      expect(find.text("Add account"), findsNothing);
    });

    testWidgets("signing in waits for a ready harness while Remove stays available", (tester) async {
      phone(tester: tester);
      publish(
        plugins: [codex.copyWith(setup: codex.setup.copyWith(state: PluginSetupState.authenticationRequired))],
      );
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      await expectHold(tester: tester, tap: addAccount, reason: notReady);
      await tester.tap(find.byKey(const Key("harness_account_actions_work")));
      await tester.pumpAndSettle();
      await expectHold(tester: tester, tap: find.byKey(const Key("harness_account_sign_in_work")), reason: notReady);
      verifyNever(
        () => service.startAuthentication(
          pluginId: any(named: "pluginId"),
          target: any(named: "target"),
          computer: any(named: "computer"),
        ),
      );

      when(
        () => service.countAccountSessions(pluginId: Harness.codex.name, accountId: "work"),
      ).thenAnswer((_) async => 0);
      await tester.tap(find.byKey(const Key("harness_account_actions_work")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("harness_account_remove_work")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("harness_account_remove_confirm")), findsOneWidget);
    });

    /// Opens a device-code sign-in for [target] on Codex, as if its sheet was
    /// dismissed, then shows Codex's settings.
    Future<void> openSignIn({
      required WidgetTester tester,
      required PluginAuthenticationTarget target,
      required List<PluginManagementMetadata> plugins,
    }) async {
      publish(plugins: plugins);
      final challenge = PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      );
      authenticationChallenges.add({Harness.codex.name: challenge});
      when(
        () => service.startAuthentication(
          pluginId: Harness.codex.name,
          target: target,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
      when(
        () => service.cancelAuthentication(pluginId: Harness.codex.name),
      ).thenAnswer((_) async => const PluginAuthenticationCancelResult.success());
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
        await cubit.startAuthentication(
          pluginId: Harness.codex.name,
          target: target,
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
      });
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();
    }

    testWidgets("the section waits until the harness is installed", (tester) async {
      phone(tester: tester);
      final missing = codex.copyWith(
        setup: codex.setup.copyWith(state: PluginSetupState.runtimeMissing, runtimeVersion: null),
        runtimeState: PluginRuntimeState.blocked,
        accounts: const [],
        managementCapabilities: {...codex.managementCapabilities, PluginManagementCapability.authentication},
      );
      publish(plugins: [missing]);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();
      expect(find.text("Accounts"), findsNothing);
      expect(find.text("Install ${missing.setup.displayName}"), findsOneWidget);

      publish(
        plugins: [missing.copyWith(setup: codex.setup.copyWith(state: PluginSetupState.authenticationRequired))],
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text("Accounts"), findsOneWidget);
      expect(find.text("Log in"), findsOneWidget);
    });

    for (final (setup, email, subtitle, logIn) in [
      (PluginSetupState.ready, null, "Signed in", false),
      (PluginSetupState.ready, "home@example.com", "home@example.com", false),
      // The bridge may still remember the last login's email.
      (PluginSetupState.authenticationRequired, "home@example.com", "Not signed in", true),
      (PluginSetupState.unavailable, null, "Sign-in status unknown", false),
    ]) {
      testWidgets("the computer's login reads $subtitle for ${setup.name} setup; email=$email", (tester) async {
        phone(tester: tester);
        publish(
          plugins: [
            codex.copyWith(
              setup: codex.setup.copyWith(state: setup),
              managementCapabilities: {...codex.managementCapabilities, PluginManagementCapability.authentication},
              computerAccountEmail: email,
            ),
          ],
        );
        await tester.pumpWidget(app(detailId: Harness.codex.name));
        await tester.pumpAndSettle();

        final login = find.byKey(Key("harness_computer_login_${Harness.codex.name}"));
        expect(find.descendant(of: login, matching: find.text(subtitle)), findsOneWidget);
        expect(find.descendant(of: login, matching: find.text("Log in")), logIn ? findsOneWidget : findsNothing);
      });
    }

    testWidgets("a harness without added accounts signs its one login in from the same section", (tester) async {
      phone(tester: tester);
      stubStart();
      publish(
        plugins: [
          _ready.copyWith(
            setup: _ready.setup.copyWith(
              state: PluginSetupState.authenticationRequired,
              actionHint: "Log in from Sesori.",
            ),
            managementCapabilities: {..._ready.managementCapabilities, PluginManagementCapability.authentication},
          ),
        ],
      );
      await tester.pumpWidget(app(detailId: "ready"));
      await tester.pumpAndSettle();

      expect(find.text("This computer's login"), findsOneWidget);
      expect(find.text("Add account"), findsNothing);
      expect(find.text("Log in from Sesori."), findsNothing);
      await tester.tap(find.text("Log in"));
      await tester.pump();
      verify(
        () => service.startAuthentication(
          pluginId: "ready",
          target: const PluginAuthenticationTarget.computer(),
          computer: any(named: "computer"),
        ),
      ).called(1);
      await tester.pumpAndSettle();
    });

    for (final copies in [true, false]) {
      testWidgets("one tap copies the code, then opens the website; copies=$copies", (tester) async {
        phone(tester: tester);
        final calls = <String>[];
        when(() => launcher.launch(any())).thenAnswer((_) async {
          calls.add("open");
          return true;
        });
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method != "Clipboard.setData") return null;
          calls.add("copy");
          if (!copies) throw PlatformException(code: "denied");
          return null;
        });
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        await openSignIn(
          tester: tester,
          target: const PluginAuthenticationTarget.computer(),
          plugins: [codex],
        );
        await tester.tap(find.text("Finish sign-in"));
        await tester.pumpAndSettle();
        expect(find.text("Log in to Codex"), findsOneWidget);
        await tester.tap(find.text("Copy code to clipboard and open secure website"));
        await tester.pumpAndSettle();

        expect(calls, ["copy", "open"]);
        expect(
          find.text("The code wasn't copied. Enter it by hand on the website."),
          copies ? findsNothing : findsOneWidget,
        );
        expect(find.text("ABCD-EFGH"), findsOneWidget);
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
      });
    }

    testWidgets("a 320 pt phone shows the open sign-in's texts whole", (tester) async {
      phone(tester: tester);
      tester.view.physicalSize = const Size(320, 700);
      await openSignIn(tester: tester, target: const PluginAuthenticationTarget.computer(), plugins: [codex]);

      final login = find.text("This computer's login");
      final finish = find.byKey(Key("harness_finish_sign_in_computer_${Harness.codex.name}"));
      expect(tester.getTopLeft(finish).dy, greaterThan(tester.getBottomLeft(login).dy));
      await tester.tap(finish);
      await tester.pumpAndSettle();
      final button = find.descendant(
        of: find.byKey(const Key("harness_authentication_open_browser")),
        matching: find.byType(RichText),
      );
      expect(tester.renderObject<RenderParagraph>(button).didExceedMaxLines, isFalse);
      expect(find.ancestor(of: button, matching: find.byType(FittedBox)), findsNothing);
    });

    testWidgets("an open account sign-in puts Finish sign-in on the account's row", (tester) async {
      phone(tester: tester);
      await openSignIn(
        tester: tester,
        target: const PluginAuthenticationTarget.existingAccount(accountId: "work"),
        plugins: [codex],
      );

      final row = find.byKey(const Key("harness_account_work"));
      expect(find.descendant(of: row, matching: find.text("Finish sign-in")), findsOneWidget);
      expect(find.byKey(Key("harness_accounts_view_sign_in_${Harness.codex.name}")), findsNothing);
      expect(addAccount, findsOneWidget);
      await tester.tap(find.byKey(const Key("harness_finish_sign_in_work")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("harness_authentication_code")), findsOneWidget);
    });

    testWidgets("the signing-in account's ⋯ menu offers Rename and Cancel sign-in", (tester) async {
      phone(tester: tester);
      await openSignIn(
        tester: tester,
        target: const PluginAuthenticationTarget.existingAccount(accountId: "work"),
        plugins: [codex],
      );
      when(
        () => service.renameAccount(
          pluginId: Harness.codex.name,
          accountId: "work",
          label: "Office",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => null);

      await tester.tap(find.byKey(const Key("harness_account_actions_work")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("harness_rename_work")), findsOneWidget);
      expect(find.byKey(const Key("harness_cancel_sign_in_work")), findsOneWidget);
      expect(find.byKey(const Key("harness_account_sign_in_work")), findsNothing);
      expect(find.byKey(const Key("harness_account_remove_work")), findsNothing);

      await tester.tap(find.byKey(const Key("harness_rename_work")));
      await tester.pumpAndSettle();
      expect(find.text("Rename account"), findsOneWidget);
      await tester.enterText(find.byKey(const Key("harness_account_name_field")), " Office ");
      await tester.tap(find.byKey(const Key("harness_account_rename_save")));
      await tester.pumpAndSettle();
      verify(
        () => service.renameAccount(
          pluginId: Harness.codex.name,
          accountId: "work",
          label: "Office",
          computer: any(named: "computer"),
        ),
      ).called(1);

      await tester.tap(find.byKey(const Key("harness_account_actions_work")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("harness_cancel_sign_in_work")));
      await tester.pumpAndSettle();
      verify(() => service.cancelAuthentication(pluginId: Harness.codex.name)).called(1);
    });

    /// Hovers a mouse at [location] and expects the click cursor there.
    Future<void> expectClickCursorAt({required WidgetTester tester, required Offset location}) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: location);
      addTearDown(mouse.removePointer);
      await tester.pump();
      expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1), SystemMouseCursors.click);
    }

    testWidgets("Finish sign-in answers taps and shows the click cursor across a 44 pt target", (tester) async {
      phone(tester: tester);
      await openSignIn(
        tester: tester,
        target: const PluginAuthenticationTarget.existingAccount(accountId: "work"),
        plugins: [codex],
      );

      final target = find.byKey(const Key("harness_finish_sign_in_work"));
      final size = tester.getSize(target);
      expect(size.height, greaterThanOrEqualTo(44));
      // Near the target's edge, outside the compact button, a mouse still
      // shows the click cursor and a tap still opens the sheet.
      final edge = tester.getCenter(target) + Offset(0, size.height / 2 - 1);
      await expectClickCursorAt(tester: tester, location: edge);
      await tester.tapAt(edge);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("harness_authentication_code")), findsOneWidget);
    });

    for (final (row, actionsKey, menuItemKey) in [
      ("the computer's login", "harness_computer_login_actions_codex", "harness_computer_login_sign_in_codex"),
      ("the signing-in account", "harness_account_actions_work", "harness_rename_work"),
      ("another account", "harness_account_actions_home", "harness_account_sign_in_home"),
    ]) {
      testWidgets("the ⋯ button of $row answers taps and shows the click cursor across a 44 pt target", (tester) async {
        phone(tester: tester);
        await openSignIn(
          tester: tester,
          target: const PluginAuthenticationTarget.existingAccount(accountId: "work"),
          plugins: [
            codex.copyWith(
              managementCapabilities: {...codex.managementCapabilities, PluginManagementCapability.signInAgain},
              accounts: const [
                HarnessAccountSummary(id: "work", label: "Work", email: null),
                HarnessAccountSummary(id: "home", label: "Home", email: null),
              ],
            ),
          ],
        );

        // PregoTappable's 44 pt hit area wraps the compact button.
        final target = find.byKey(Key(actionsKey));
        final size = tester.getSize(target);
        expect(size, const Size.square(44));
        // Near the target's edge, outside the compact button, a mouse still
        // shows the click cursor and a tap still opens the menu.
        final edge = tester.getCenter(target) + Offset(0, size.height / 2 - 1);
        await expectClickCursorAt(tester: tester, location: edge);
        await tester.tapAt(edge);
        await tester.pumpAndSettle();
        expect(find.byKey(Key(menuItemKey)), findsOneWidget);
      });
    }

    for (final (name, failure, message) in [
      (
        "unconfirmed",
        const PluginAuthenticationFailure.uncertain(),
        "Cancellation was sent, but the response was lost. Waiting for the bridge to confirm…",
      ),
      ("failed", const PluginAuthenticationFailure.notFound(), "The harness is no longer registered on this bridge."),
    ]) {
      testWidgets("an $name Cancel sign-in from the row says why and reloads from the bridge", (tester) async {
        phone(tester: tester);
        await openSignIn(
          tester: tester,
          target: const PluginAuthenticationTarget.existingAccount(accountId: "work"),
          plugins: [codex],
        );
        when(
          () => service.cancelAuthentication(pluginId: Harness.codex.name),
        ).thenAnswer((_) async => PluginAuthenticationCancelResult.failed(failure: failure));
        when(() => service.refresh()).thenAnswer((_) async {});

        await tester.tap(find.byKey(const Key("harness_account_actions_work")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("harness_cancel_sign_in_work")));
        await tester.pumpAndSettle();

        expect(
          find.descendant(of: find.byType(PregoPopupAlertsNotifications), matching: find.text(message)),
          findsOneWidget,
        );
        verify(() => service.refresh()).called(1);
      });
    }

    testWidgets("a new account's open sign-in gets its own row until the account is added", (tester) async {
      phone(tester: tester);
      await openSignIn(
        tester: tester,
        target: const PluginAuthenticationTarget.newAccount(label: "Side"),
        plugins: [codex],
      );

      final row = find.byKey(Key("harness_account_pending_${Harness.codex.name}"));
      expect(find.descendant(of: row, matching: find.text("Side")), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text("Finish sign-in")), findsOneWidget);

      // It has no name to change yet, and the tap says so.
      await tester.tap(find.byKey(Key("harness_account_pending_actions_${Harness.codex.name}")));
      await tester.pumpAndSettle();
      await expectHold(
        tester: tester,
        tap: find.byKey(Key("harness_rename_pending_${Harness.codex.name}")),
        reason: "You can rename it once its sign-in finishes.",
      );
      expect(find.byKey(const Key("harness_account_name_field")), findsNothing);

      await tester.tap(find.byKey(Key("harness_account_pending_actions_${Harness.codex.name}")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key("harness_cancel_sign_in_pending_${Harness.codex.name}")));
      await tester.pumpAndSettle();
      verify(() => service.cancelAuthentication(pluginId: Harness.codex.name)).called(1);
    });

    testWidgets("Add account says why while this harness's sign-in is open", (tester) async {
      phone(tester: tester);
      await openSignIn(
        tester: tester,
        target: const PluginAuthenticationTarget.newAccount(label: null),
        plugins: [codex],
      );

      expect(find.text("New account"), findsOneWidget);
      await expectHold(tester: tester, tap: addAccount, reason: "Finish or cancel the current sign-in first.");
      expect(find.byKey(const Key("harness_account_name_field")), findsNothing);
    });

    testWidgets("Rename renames an added account and keeps an empty or unchanged name", (tester) async {
      phone(tester: tester);
      publish(plugins: [codex]);
      when(
        () => service.renameAccount(
          pluginId: any(named: "pluginId"),
          accountId: any(named: "accountId"),
          label: any(named: "label"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => null);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      Future<void> rename(String name) async {
        await tester.tap(find.byKey(const Key("harness_account_actions_work")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("harness_rename_work")));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key("harness_account_name_field")), name);
        await tester.tap(find.byKey(const Key("harness_account_rename_save")));
        await tester.pumpAndSettle();
      }

      await rename("   ");
      await rename("Work");
      verifyNever(
        () => service.renameAccount(
          pluginId: any(named: "pluginId"),
          accountId: any(named: "accountId"),
          label: any(named: "label"),
          computer: any(named: "computer"),
        ),
      );
      await rename("Office");
      verify(
        () => service.renameAccount(
          pluginId: Harness.codex.name,
          accountId: "work",
          label: "Office",
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    final nameField = find.byKey(const Key("harness_account_name_field"));
    final minutesField = find.byKey(const Key("harness_management_timeout_input"));
    for (final (:name, :detailId, :open, :field, :save, :typed) in [
      (
        name: "an account's new name",
        detailId: Harness.codex.name,
        open: const ["harness_account_actions_work", "harness_rename_work"],
        field: nameField,
        save: "harness_account_rename_save",
        typed: "Office",
      ),
      (
        name: "a new account's name",
        detailId: Harness.codex.name,
        open: ["harness_accounts_add_${Harness.codex.name}"],
        field: nameField,
        save: "harness_account_add_sign_in",
        typed: "Side",
      ),
      (
        name: "a harness's idle timeout",
        detailId: Harness.codex.name,
        open: ["harness_management_timeout_${Harness.codex.name}"],
        field: minutesField,
        save: "harness_management_timeout_save",
        typed: "45",
      ),
      (
        name: "the default idle timeout",
        detailId: null,
        open: const ["harness_management_default_timeout"],
        field: minutesField,
        save: "harness_management_timeout_save",
        typed: "45",
      ),
    ]) {
      testWidgets("$name stays with its computer until it is saved", (tester) async {
        phone(tester: tester);
        publish(plugins: [codex]);
        stubStart();
        when(
          () => service.renameAccount(
            pluginId: any(named: "pluginId"),
            accountId: any(named: "accountId"),
            label: any(named: "label"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => ApiError.generic());
        const request = PluginManagementCommandPlan.request(
          request: PluginIdleTimeoutUpdateRequest.applyAll(idleTimeoutMins: 45),
        );
        when(() => service.planApplyAllIdleTimeout(input: any(named: "input"))).thenReturn(request);
        when(
          () => service.planSetIdleTimeoutOverride(
            pluginId: any(named: "pluginId"),
            input: any(named: "input"),
          ),
        ).thenReturn(request);
        when(
          () => service.updateIdleTimeout(
            request: any(named: "request"),
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => PluginManagementMutationResult.failure(error: ApiError.generic()));

        // Each time as a new visit, for the computer the app works on then.
        Future<void> openOn(String bridgeId) async {
          when(() => service.computer).thenReturn(OnlyComputer(bridgeId: bridgeId));
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(app(detailId: detailId));
          await tester.pumpAndSettle();
          for (final key in open) {
            await tester.ensureVisible(find.byKey(Key(key)));
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(Key(key)));
            await tester.pumpAndSettle();
          }
        }

        Future<void> typeAndSave() async {
          if (field == minutesField) {
            await tester.tap(find.byKey(const Key("harness_management_timeout_custom")));
            await tester.pumpAndSettle();
          }
          await tester.enterText(field, typed);
          await tester.tap(find.byKey(Key(save)));
          await tester.pumpAndSettle();
        }

        final typedInField = find.descendant(of: field, matching: find.text(typed));

        await openOn("a");
        await typeAndSave();
        await openOn("b");
        expect(typedInField, findsNothing);
        await openOn("a");
        expect(typedInField, findsOneWidget);

        // Cancelled by the user.
        Navigator.of(tester.element(field)).pop();
        await tester.pumpAndSettle();
        await openOn("a");
        expect(typedInField, findsNothing);

        await typeAndSave();
        authSession.emit(const AuthState.unauthenticated());
        await openOn("a");
        expect(typedInField, findsNothing);
      });
    }

    testWidgets("a dismissed computer sign-in puts Finish sign-in on the computer's row", (tester) async {
      phone(tester: tester);
      publish(
        plugins: [
          codex.copyWith(
            setup: codex.setup.copyWith(state: PluginSetupState.authenticationRequired),
            managementCapabilities: {...codex.managementCapabilities, PluginManagementCapability.authentication},
          ),
        ],
      );
      final challenge = PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      );
      authenticationChallenges.add({Harness.codex.name: challenge});
      const target = PluginAuthenticationTarget.computer();
      when(
        () => service.startAuthentication(
          pluginId: Harness.codex.name,
          target: target,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
        await cubit.startAuthentication(
          pluginId: Harness.codex.name,
          target: target,
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
      });
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      final login = find.byKey(Key("harness_computer_login_${Harness.codex.name}"));
      final finish = find.descendant(of: login, matching: find.text("Finish sign-in"));
      expect(finish, findsOneWidget);
      expect(find.text("Finish sign-in"), findsOneWidget);
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("harness_authentication_code")), findsOneWidget);
    });

    testWidgets("Add account says why while another harness's sign-in is open", (tester) async {
      phone(tester: tester);
      publish(plugins: [codex, _ready]);
      final challenge = PluginAuthenticationDeviceCodeChallenge(
        verificationUri: Uri.parse("https://auth.example/device"),
        userCode: "ABCD-EFGH",
      );
      authenticationChallenges.add({"ready": challenge});
      const target = PluginAuthenticationTarget.computer();
      when(
        () => service.startAuthentication(
          pluginId: "ready",
          target: target,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
        await cubit.startAuthentication(
          pluginId: "ready",
          target: target,
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
      });
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(Key("harness_accounts_add_${Harness.codex.name}")));
      await tester.pump();
      expect(find.text("Finish or cancel the current sign-in first."), findsOneWidget);
      expect(find.byKey(const Key("harness_account_name_field")), findsNothing);
      verifyNever(
        () => service.startAuthentication(
          pluginId: Harness.codex.name,
          target: any(named: "target"),
          computer: any(named: "computer"),
        ),
      );
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets("Add account starts a sign-in for a new account with the name typed", (tester) async {
      phone(tester: tester);
      stubStart();
      publish(plugins: [codex]);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      await tester.tap(find.text("Add account"));
      await tester.pumpAndSettle();
      expect(find.text("Leave empty to use the account's email"), findsOneWidget);
      await tester.enterText(find.byKey(const Key("harness_account_name_field")), "  Side  ");
      await tester.tap(find.byKey(const Key("harness_account_add_sign_in")));
      await tester.pumpAndSettle();

      expect(
        verify(
          () => service.startAuthentication(
            pluginId: Harness.codex.name,
            target: captureAny(named: "target"),
            computer: any(named: "computer"),
          ),
        ).captured.single,
        isA<PluginAuthenticationTargetNewAccount>().having((t) => t.label, "label", "Side"),
      );
    });

    testWidgets("Add account refused during a background update says so", (tester) async {
      phone(tester: tester);
      publish(plugins: [codex]);
      when(
        () => service.startAuthentication(
          pluginId: Harness.codex.name,
          target: any(named: "target"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => PluginAuthenticationStartResult.failed(
          failure: PluginAuthenticationFailure.conflict(
            conflict: PluginAuthenticationConflict(
              pluginId: Harness.codex.name,
              reasons: const [PluginAuthenticationConflictReason.updating],
              current: codex.copyWith.setup(displayName: "Claude Code"),
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Add account"));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("harness_account_add_sign_in")));
      await tester.pumpAndSettle();
      expect(find.text("Claude Code is being updated. Try again in a few minutes."), findsWidgets);
    });

    testWidgets("an empty name leaves naming to the bridge, whose declared default the hint names", (tester) async {
      phone(tester: tester);
      stubStart();
      publish(plugins: [codex.copyWith(accountDefaultName: HarnessAccountDefaultName.numbered)]);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      await tester.tap(find.text("Add account"));
      await tester.pumpAndSettle();
      expect(find.text("Leave empty to name it Account N"), findsOneWidget);
      await tester.tap(find.byKey(const Key("harness_account_add_sign_in")));
      await tester.pumpAndSettle();

      expect(
        verify(
          () => service.startAuthentication(
            pluginId: Harness.codex.name,
            target: captureAny(named: "target"),
            computer: any(named: "computer"),
          ),
        ).captured.single,
        isA<PluginAuthenticationTargetNewAccount>().having((t) => t.label, "label", isNull),
      );
    });

    testWidgets("Sign in again targets the added account", (tester) async {
      phone(tester: tester);
      stubStart();
      publish(plugins: [codex]);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key("harness_account_actions_work")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Sign in again"));
      await tester.pumpAndSettle();

      expect(
        verify(
          () => service.startAuthentication(
            pluginId: Harness.codex.name,
            target: captureAny(named: "target"),
            computer: any(named: "computer"),
          ),
        ).captured.single,
        isA<PluginAuthenticationTargetExistingAccount>().having((t) => t.accountId, "id", "work"),
      );
    });

    final signInAgain = codex.copyWith(
      managementCapabilities: {...codex.managementCapabilities, PluginManagementCapability.signInAgain},
    );
    final computerActions = find.byKey(Key("harness_computer_login_actions_${Harness.codex.name}"));
    final computerSignIn = find.byKey(Key("harness_computer_login_sign_in_${Harness.codex.name}"));

    testWidgets("the computer's login offers Sign in again only when the bridge supports it", (tester) async {
      phone(tester: tester);
      publish(plugins: [codex]);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();
      expect(computerActions, findsNothing);

      publish(plugins: [signInAgain]);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(computerActions, findsOneWidget);

      // A harness that is not ready signs the computer in from its setup rows.
      publish(
        plugins: [
          codex.copyWith(
            managementCapabilities: signInAgain.managementCapabilities,
            setup: codex.setup.copyWith(state: PluginSetupState.authenticationRequired),
          ),
        ],
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(computerActions, findsNothing);
    });

    testWidgets("Sign in again on the computer's login targets the computer", (tester) async {
      phone(tester: tester);
      stubStart();
      publish(plugins: [signInAgain]);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      await tester.tap(computerActions);
      await tester.pumpAndSettle();
      await tester.tap(computerSignIn);
      await tester.pumpAndSettle();

      expect(
        verify(
          () => service.startAuthentication(
            pluginId: Harness.codex.name,
            target: captureAny(named: "target"),
            computer: any(named: "computer"),
          ),
        ).captured.single,
        isA<PluginAuthenticationTargetComputer>(),
      );
    });

    testWidgets("Sign in again on the computer's login says why while the harness installs", (tester) async {
      phone(tester: tester);
      publish(plugins: [signInAgain]);
      installs.add({
        Harness.codex.name: const PluginInstallState.inProgress(
          progress: PluginInstallProgress.downloading(percent: 40, receivedBytes: null, totalBytes: null),
        ),
      });
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      await tester.tap(computerActions);
      await tester.pumpAndSettle();
      await expectHold(
        tester: tester,
        tap: computerSignIn,
        reason: "Wait for the install to finish before signing in.",
      );
      verifyNever(
        () => service.startAuthentication(
          pluginId: any(named: "pluginId"),
          target: any(named: "target"),
          computer: any(named: "computer"),
        ),
      );
    });

    for (final appliesAfterRestart in [true, false]) {
      testWidgets("a finished computer sign-in again says the harness switches after it restarts: "
          "$appliesAfterRestart", (tester) async {
        phone(tester: tester);
        publish(plugins: [signInAgain]);
        final challenge = PluginAuthenticationDeviceCodeChallenge(
          verificationUri: Uri.parse("https://auth.example/device"),
          userCode: "ABCD-EFGH",
        );
        authenticationChallenges.add({Harness.codex.name: challenge});
        const target = PluginAuthenticationTarget.computer();
        when(
          () => service.startAuthentication(
            pluginId: Harness.codex.name,
            target: target,
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => PluginAuthenticationStartResult.challenge(challenge: challenge));
        await tester.runAsync(() async {
          await Future<void>.delayed(Duration.zero);
          await cubit.startAuthentication(
            pluginId: Harness.codex.name,
            target: target,
            computer: const OnlyComputer(bridgeId: "bridge"),
          );
        });
        await tester.pumpWidget(app(detailId: Harness.codex.name));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key("harness_finish_sign_in_computer_${Harness.codex.name}")));
        await tester.pumpAndSettle();

        await tester.runAsync(() async {
          terminal.add((
            pluginId: Harness.codex.name,
            progress: PluginAuthenticationProgress.completed(appliesAfterRestart: appliesAfterRestart),
          ));
          await Future<void>.delayed(Duration.zero);
        });
        await tester.pumpAndSettle();

        expect(find.text("Sign-in completed successfully."), findsOneWidget);
        expect(find.text("Codex switches after it restarts."), appliesAfterRestart ? findsOneWidget : findsNothing);
      });
    }

    Future<void> openRemove({required WidgetTester tester}) async {
      await tester.tap(find.byKey(const Key("harness_account_actions_work")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Remove"));
      await tester.pumpAndSettle();
    }

    for (final (count, message) in [
      (2, "2 sessions use this account. They'll use this computer's login from their next turn."),
      (0, "No sessions use this account."),
      // An older bridge answers the count route with 404, which reads as null.
      (null, "Couldn't check how many sessions use this account."),
    ]) {
      testWidgets("the remove dialog reads $count sessions and removes on confirm", (tester) async {
        phone(tester: tester);
        when(
          () => service.countAccountSessions(pluginId: Harness.codex.name, accountId: "work"),
        ).thenAnswer((_) async => count);
        when(
          () => service.removeAccount(
            pluginId: Harness.codex.name,
            accountId: "work",
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => const HarnessAccountRemoveResult.removed());
        publish(plugins: [codex]);
        await tester.pumpWidget(app(detailId: Harness.codex.name));
        await tester.pumpAndSettle();

        await openRemove(tester: tester);
        expect(find.text('Remove "Work"?'), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        await tester.tap(find.byKey(const Key("harness_account_remove_confirm")));
        await tester.pumpAndSettle();

        verify(
          () => service.removeAccount(
            pluginId: Harness.codex.name,
            accountId: "work",
            computer: any(named: "computer"),
          ),
        ).called(1);
      });
    }

    for (final (notice, shown) in [
      (HarnessAccountRemovalNotice.claudeAiSignInStaysActive, findsOneWidget),
      (HarnessAccountRemovalNotice.unknown, findsNothing),
      (null, findsNothing),
    ]) {
      testWidgets("the remove dialog says Claude keeps the sign-in only when the bridge does: $notice", (tester) async {
        phone(tester: tester);
        when(
          () => service.countAccountSessions(pluginId: Harness.codex.name, accountId: "work"),
        ).thenAnswer((_) async => 0);
        publish(plugins: [codex.copyWith(accountRemovalNotice: notice)]);
        await tester.pumpWidget(app(detailId: Harness.codex.name));
        await tester.pumpAndSettle();

        await openRemove(tester: tester);
        expect(find.text("No sessions use this account."), findsOneWidget);
        expect(
          find.text(
            "Claude keeps this sign-in active. "
            "To end it, open claude.ai › Settings › Account › Where you're logged in.",
          ),
          shown,
        );
        expect(find.byKey(const Key("harness_account_remove_notice")), shown);
      });
    }

    testWidgets("a removal confirmed once the harnesses are gone says it failed", (tester) async {
      phone(tester: tester);
      when(
        () => service.countAccountSessions(pluginId: Harness.codex.name, accountId: "work"),
      ).thenAnswer((_) async => 0);
      publish(plugins: [codex]);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();
      await openRemove(tester: tester);

      snapshots.add(const PluginManagementLoadResult.unsupported());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("harness_account_remove_confirm")));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text("Harness action failed"), findsOneWidget);
      expect(find.text("Check your connection and try again."), findsOneWidget);
      verifyNever(
        () => service.removeAccount(
          pluginId: any(named: "pluginId"),
          accountId: any(named: "accountId"),
          computer: any(named: "computer"),
        ),
      );
      await tester.pump(PregoPopupAlertPresenter.defaultDuration);
      await tester.pumpAndSettle();
    });

    testWidgets("Cancel keeps the account", (tester) async {
      phone(tester: tester);
      when(
        () => service.countAccountSessions(pluginId: Harness.codex.name, accountId: "work"),
      ).thenAnswer((_) async => 1);
      publish(plugins: [codex]);
      await tester.pumpWidget(app(detailId: Harness.codex.name));
      await tester.pumpAndSettle();

      await openRemove(tester: tester);
      expect(
        find.text("1 session uses this account. It'll use this computer's login from its next turn."),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key("harness_account_remove_cancel")));
      await tester.pumpAndSettle();

      verifyNever(
        () => service.removeAccount(
          pluginId: any(named: "pluginId"),
          accountId: any(named: "accountId"),
          computer: any(named: "computer"),
        ),
      );
    });
  });
}
