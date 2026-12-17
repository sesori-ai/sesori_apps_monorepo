import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

Widget _app({required Widget child}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

class _MockConnectionOverlayCubit() extends MockCubit<ConnectionOverlayState> implements ConnectionOverlayCubit;

class _MockBridgeIdentityCubit() extends MockCubit<BridgeIdentityState> implements BridgeIdentityCubit;

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit {
  @override
  Future<void> refreshWaitingCounts() async {}
}

class _MockDesktopRestartOfferCubit() extends MockCubit<DesktopRestartOfferState> implements DesktopRestartOfferCubit;

class _MockProfileSwitcherCubit() extends MockCubit<ProfileSwitcherState> implements ProfileSwitcherCubit;

class _MockSesoriNewProfileCubit() extends MockCubit<SesoriNewProfileState> implements SesoriNewProfileCubit;

/// The header with the cubits its computer and Settings buttons read, the
/// computer still being looked up.
Widget _header({VoidCallback? onProfiles, bool othersWaiting = false, Widget? subtitle}) {
  final projects = _MockProjectListCubit();
  when(() => projects.state).thenReturn(const ProjectListState.loading());
  final overlay = _MockConnectionOverlayCubit();
  when(() => overlay.state).thenReturn(const ConnectionOverlayState.hidden(connected: true));
  final identity = _MockBridgeIdentityCubit();
  when(() => identity.state).thenReturn(const BridgeIdentityState.pending());
  final switcher = _MockComputerSwitcherCubit();
  when(() => switcher.state)
      .thenReturn(const ComputerSwitcherState(computers: [], targetId: null, localId: null, waitingCounts: {}));
  final restartOffer = _MockDesktopRestartOfferCubit();
  when(() => restartOffer.state).thenReturn(const DesktopRestartOfferState.hidden());
  return MultiBlocProvider(
    providers: [
      BlocProvider<ProjectListCubit>.value(value: projects),
      BlocProvider<ConnectionOverlayCubit>.value(value: overlay),
      BlocProvider<BridgeIdentityCubit>.value(value: identity),
      BlocProvider<ComputerSwitcherCubit>.value(value: switcher),
      BlocProvider<DesktopRestartOfferCubit>.value(value: restartOffer),
    ],
    child: SesoriHomeHeader(
      profileName: "Main",
      othersWaiting: othersWaiting,
      onProfiles: onProfiles ?? () {},
      onAgents: () {},
      onCalendar: () {},
      onSwitchComputer: ({required bridgeId, required source}) {},
      onManageComputers: ({required context}) {},
      onSettings: () {},
      subtitle: subtitle,
    ),
  );
}

const _codex = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null);
const _claude = SesoriEligibleHarness(
  pluginId: "claude",
  name: "Claude Code",
  available: true,
  unavailableReason: null,
);
const _hermes = SesoriEligibleHarness(pluginId: "hermes", name: "Hermes", available: false, unavailableReason: null);

void main() {
  testWidgets("the weekly allowance line spans the header under its title and buttons", (tester) async {
    final allowances = _MockWeeklyAllowanceCubit();
    when(() => allowances.state).thenReturn([
      HarnessWeeklyAllowance(
        pluginId: "claude-code",
        displayName: "Claude Code",
        percentLeft: 62,
        resetsAt: DateTime(2026, 12, 17, 9),
      ),
      const HarnessWeeklyAllowance(pluginId: "codex", displayName: "Codex", percentLeft: 80, resetsAt: null),
    ]);
    await tester.pumpWidget(
      _app(
        child: BlocProvider<WeeklyAllowanceCubit>.value(
          value: allowances,
          child: _header(subtitle: const WeeklyAllowanceLine()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Claude Code 62% · Codex 80% left this week"), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        // intl puts a narrow no-break space before AM.
        RegExp(
          r"^Claude Code: 62% of the weekly allowance left, resets Thu 9:00.AM\nCodex: 80% of the weekly allowance left$",
        ),
      ),
      findsOneWidget,
    );
    // Below the buttons, so it gets the header's full width.
    final line = tester.getRect(find.byKey(const Key("weekly-allowance-line")));
    expect(line.top, greaterThanOrEqualTo(tester.getRect(find.byKey(const Key("sesori-header-settings"))).bottom));
  });

  group("SesoriTabBar", () {
    Widget bar({required InboxCounts? counts}) => _app(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SesoriTabBar(selected: SesoriTab.chat, counts: counts, showsPullRequests: false, onSelect: (_) {}),
      ),
    );

    testWidgets("shows a badge for waiting items without moving the labels", (tester) async {
      // The glass bar paints its tabs in more than one layer, so every copy of
      // each label and icon is measured.
      List<Rect> layout() => [
        for (final finder in [
          for (final label in ["Chat", "Inbox"]) find.text(label),
          for (final tab in SesoriTab.values) find.byKey(Key("sesori-tab-${tab.name}")),
        ])
          for (final element in finder.evaluate()) tester.getRect(find.byElementPredicate((e) => e == element)),
      ];
      await tester.pumpWidget(bar(counts: null));
      final before = layout();

      await tester.pumpWidget(
        bar(
          counts: const InboxCounts(
            profileId: "main",
            questions: 3,
            todos: 120,
            unread: null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("99+"), findsWidgets, reason: "the Inbox counts pages and To-dos together");
      expect(layout(), before);
      expect(find.bySemanticsLabel("Inbox, 123 waiting"), findsOneWidget);
    });

    testWidgets("a badge of unread items says unread, not waiting", (tester) async {
      await tester.pumpWidget(
        bar(counts: const InboxCounts(profileId: "main", questions: 3, todos: 4, unread: 2)),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel("Inbox, 2 unread"), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp("waiting")), findsNothing);
    });

    testWidgets("reports the tapped tab", (tester) async {
      SesoriTab? tapped;
      await tester.pumpWidget(
        _app(
          child: SesoriTabBar(
            selected: SesoriTab.chat,
            counts: null,
            showsPullRequests: false,
            onSelect: (tab) => tapped = tab,
          ),
        ),
      );

      await tester.tap(find.text("Inbox").first);

      expect(tapped, SesoriTab.inbox);
    });

    testWidgets("lets screen readers switch tabs", (tester) async {
      final semantics = tester.ensureSemantics();
      SesoriTab? tapped;
      await tester.pumpWidget(
        _app(
          child: SesoriTabBar(
            selected: SesoriTab.chat,
            counts: null,
            showsPullRequests: false,
            onSelect: (tab) => tapped = tab,
          ),
        ),
      );

      tester.semantics.tap(find.semantics.byLabel("Inbox"));

      expect(tapped, SesoriTab.inbox);
      semantics.dispose();
    });

    testWidgets("PRs is a tab only once the profile has watched a pull request", (tester) async {
      Widget prsBar({required bool shows, required SesoriTab selected, required ValueChanged<SesoriTab> onSelect}) =>
          _app(
            child: SesoriTabBar(selected: selected, counts: null, showsPullRequests: shows, onSelect: onSelect),
          );
      await tester.pumpWidget(prsBar(shows: false, selected: SesoriTab.chat, onSelect: (_) {}));
      expect(find.text("PRs"), findsNothing);

      SesoriTab? tapped;
      await tester.pumpWidget(prsBar(shows: true, selected: SesoriTab.chat, onSelect: (tab) => tapped = tab));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text("PRs").first);

      expect(tapped, SesoriTab.pullRequests);
    });

    testWidgets("the PRs tab comes and goes only once nothing touches the bar", (tester) async {
      Widget prsBar({required bool shows}) => _app(
        child: SesoriTabBar(selected: SesoriTab.chat, counts: null, showsPullRequests: shows, onSelect: (_) {}),
      );
      await tester.pumpWidget(prsBar(shows: false));
      final finger = await tester.startGesture(tester.getCenter(find.text("Inbox").first));
      // Where the pressed tab sits once its press has settled.
      await tester.pumpAndSettle();
      final inboxAt = tester.getCenter(find.text("Inbox").first);
      await tester.pumpWidget(prsBar(shows: true));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text("PRs"), findsNothing, reason: "the tabs never shift under a finger");
      expect(tester.getCenter(find.text("Inbox").first), inboxAt);

      await finger.cancel();
      await tester.pump(const Duration(milliseconds: 1900));
      expect(find.text("PRs"), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text("PRs"), findsWidgets);

      final again = await tester.startGesture(tester.getCenter(find.text("Chat").first));
      await tester.pumpWidget(prsBar(shows: false));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text("PRs"), findsWidgets);
      await again.cancel();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text("PRs"), findsNothing);
    });
  });

  testWidgets("the header holds the pages, then the computer and Settings, as on the session list", (tester) async {
    await tester.pumpWidget(_app(child: _header()));

    final order = [
      for (final key in ["sesori-header-agents", "sesori-header-calendar", "home-computer", "sesori-header-settings"])
        tester.getCenter(find.byKey(Key(key))).dx,
    ];
    expect(order, [...order]..sort());
  });

  testWidgets("the profile's name opens the profile sheet", (tester) async {
    var opened = 0;
    await tester.pumpWidget(_app(child: _header(onProfiles: () => opened++)));

    expect(find.text("Sesori · Main"), findsOneWidget);
    await tester.tap(find.byKey(const Key("sesori-header-profiles")));

    expect(opened, 1);
  });

  testWidgets("a dot on the chevron says another profile waits, without moving the title", (tester) async {
    double dotScale() => tester.widget<AnimatedScale>(find.byKey(const Key("sesori-header-others-waiting"))).scale;
    await tester.pumpWidget(_app(child: _header()));
    final title = tester.getRect(find.text("Sesori · Main"));
    expect(dotScale(), 0);

    await tester.pumpWidget(_app(child: _header(othersWaiting: true)));
    await tester.pumpAndSettle();

    expect(dotScale(), 1);
    expect(tester.getRect(find.text("Sesori · Main")), title);
  });

  testWidgets("header actions sit at the right edge, clear of only the platform's side inset", (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Future<double> settingsRightGap({required double rightInset}) async {
      tester.view.padding = FakeViewPadding(right: rightInset * 3);
      await tester.pumpWidget(_app(child: _header()));
      return 402 - tester.getRect(find.byKey(const Key("sesori-header-settings"))).right;
    }

    final gap = await settingsRightGap(rightInset: 0);
    expect(gap, PregoSpacing.lg);
    expect(await settingsRightGap(rightInset: 84), gap + 84);
  });

  group("SesoriFirstRunView", () {
    Widget view({
      required SesoriFirstRunSetup setup,
      required void Function(String) onUse,
      VoidCallback? onOpenHarnessSettings,
    }) => _app(
      child: SesoriFirstRunView(
        harnesses: const [_claude, _codex, _hermes],
        setup: setup,
        onUse: ({required pluginId}) => onUse(pluginId),
        onOpenHarnessSettings: onOpenHarnessSettings ?? () {},
        onOpenSettings: () {},
      ),
    );

    testWidgets("picks an available harness, and links an unavailable one to its setup", (tester) async {
      final picks = <String>[];
      await tester.pumpWidget(view(setup: const SesoriFirstRunSetup.idle(), onUse: picks.add));

      await tester.tap(find.byKey(const Key("sesori-first-run-use-codex")));

      expect(picks, ["codex"]);
      expect(find.byKey(const Key("sesori-first-run-use-hermes")), findsNothing);
      expect(find.byKey(const Key("sesori-first-run-how-hermes")), findsOneWidget);
    });

    testWidgets("states the locked privacy wording under the AI list", (tester) async {
      await tester.pumpWidget(view(setup: const SesoriFirstRunSetup.idle(), onUse: (_) {}));

      expect(
        find.text(
          "Sesori doesn't collect or store your session histories. The AI providers you choose process what your "
          "agents send them.",
        ),
        findsOneWidget,
      );
      expect(find.textContaining("nothing leaves your computer"), findsNothing);
    });

    testWidgets("says why a harness cannot start, and a sign-in opens its settings", (tester) async {
      var settingsOpened = 0;
      await tester.pumpWidget(
        _app(
          child: SesoriFirstRunView(
            harnesses: const [
              SesoriEligibleHarness(
                pluginId: "codex",
                name: "Codex",
                available: false,
                unavailableReason: SesoriHarnessUnavailableReason.signInRequired,
              ),
              SesoriEligibleHarness(
                pluginId: "claude",
                name: "Claude Code",
                available: false,
                unavailableReason: SesoriHarnessUnavailableReason.installing,
              ),
              _hermes,
            ],
            setup: const SesoriFirstRunSetup.idle(),
            onUse: ({required pluginId}) {},
            onOpenHarnessSettings: () => settingsOpened++,
            onOpenSettings: () {},
          ),
        ),
      );

      expect(find.text("Needs sign-in"), findsOneWidget);
      expect(find.text("Installing, try again when it finishes"), findsOneWidget);
      // An older bridge sends no reason.
      expect(find.text("Not set up"), findsOneWidget);
      final signIn = find.byKey(const Key("sesori-first-run-how-codex"));
      expect(find.descendant(of: signIn, matching: find.text("Sign in")), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key("sesori-first-run-how-claude")), matching: find.text("How")),
        findsOneWidget,
      );

      await tester.tap(signIn);

      expect(settingsOpened, 1);
    });

    testWidgets("takes no other pick or settings while one sets up, and says why", (tester) async {
      final picks = <String>[];
      var settingsOpened = 0;
      await tester.pumpWidget(
        view(
          setup: const SesoriFirstRunSetup.settingUp(pluginId: "codex"),
          onUse: picks.add,
          onOpenHarnessSettings: () => settingsOpened++,
        ),
      );

      await tester.tap(find.byKey(const Key("sesori-first-run-how-hermes")));
      await tester.tap(find.byKey(const Key("sesori-first-run-use-claude")));
      await tester.pump(const Duration(milliseconds: 300));

      expect(picks, isEmpty);
      expect(settingsOpened, 0);
      expect(find.text("Sesori is starting on Codex. Wait for it to finish first."), findsOneWidget);
      // The popup dismisses itself.
      await tester.pump(PregoPopupAlertPresenter.defaultDuration);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets("names the harness a failed pick was for", (tester) async {
      await tester.pumpWidget(
        view(
          setup: const SesoriFirstRunSetup.failed(pluginId: "codex"),
          onUse: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Couldn't start Sesori on Codex. Try again or pick another."), findsOneWidget);
    });

    testWidgets("with no AI to pick, leads to harness setup or Settings", (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        _app(
          child: SesoriFirstRunView(
            harnesses: const [],
            setup: const SesoriFirstRunSetup.idle(),
            onUse: ({required pluginId}) {},
            onOpenHarnessSettings: () => taps.add("harnesses"),
            onOpenSettings: () => taps.add("settings"),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key("sesori-first-run-set-up-ai")));
      await tester.tap(find.byKey(const Key("sesori-first-run-open-settings")));

      expect(taps, ["harnesses", "settings"]);
    });
  });

  group("profile sheet", () {
    const main = SesoriProfileSummary(
      id: "main",
      name: "Main",
      pluginId: "claude",
      openCount: 3,
      agentCount: 2,
      skillCount: 1,
      orchestrator: null,
    );
    const game = SesoriProfileSummary(
      id: "game",
      name: "Game idea",
      pluginId: "claude",
      openCount: 2,
      agentCount: 0,
      skillCount: 0,
      orchestrator: null,
    );

    Future<({_MockProfileSwitcherCubit cubit, List<String> newProfiles})> openSheet(WidgetTester tester) async {
      final cubit = _MockProfileSwitcherCubit();
      when(
        () => cubit.state,
      ).thenReturn(const ProfileSwitcherState.ready(profiles: [main, game], openProfileId: "main"));
      when(() => cubit.select(profileId: any(named: "profileId"))).thenAnswer((_) async {});
      final newProfiles = <String>[];
      await tester.pumpWidget(
        _app(
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSesoriProfileSheet(
                context: context,
                cubit: cubit,
                onNewProfile: () => newProfiles.add("new"),
                newProfileBlockedNote: () => null,
              ),
              child: const Text("open"),
            ),
          ),
        ),
      );
      await tester.tap(find.text("open"));
      await tester.pumpAndSettle();
      return (cubit: cubit, newProfiles: newProfiles);
    }

    testWidgets("marks the open profile and badges the others", (tester) async {
      await openSheet(tester);

      final mainRow = find.byKey(const ValueKey("sesori-profile-main"));
      final gameRow = find.byKey(const ValueKey("sesori-profile-game"));
      expect(find.descendant(of: mainRow, matching: find.text("Open")), findsOneWidget);
      expect(find.descendant(of: mainRow, matching: find.byType(SesoriCountBadge)), findsNothing);
      expect(find.descendant(of: gameRow, matching: find.text("2")), findsOneWidget);
      expect(find.descendant(of: mainRow, matching: find.text("Sesori + 2 agents · 1 skill")), findsOneWidget);
      expect(find.descendant(of: gameRow, matching: find.text("Sesori alone · 0 skills")), findsOneWidget);
    });

    testWidgets("opens a picked profile and closes", (tester) async {
      final (:cubit, :newProfiles) = await openSheet(tester);

      await tester.tap(find.byKey(const ValueKey("sesori-profile-game")));
      await tester.pumpAndSettle();

      verify(() => cubit.select(profileId: "game")).called(1);
      expect(find.byKey(const ValueKey("sesori-profile-game")), findsNothing);
      expect(newProfiles, isEmpty);
    });

    testWidgets("picking the open profile only closes", (tester) async {
      final (:cubit, newProfiles: _) = await openSheet(tester);

      await tester.tap(find.byKey(const ValueKey("sesori-profile-main")));
      await tester.pumpAndSettle();

      verifyNever(() => cubit.select(profileId: any(named: "profileId")));
    });

    testWidgets("New profile closes the sheet before starting the new profile", (tester) async {
      final (cubit: _, :newProfiles) = await openSheet(tester);

      await tester.tap(find.byKey(const ValueKey("sesori-profile-new")));
      await tester.pumpAndSettle();

      expect(newProfiles, ["new"]);
      expect(find.byKey(const ValueKey("sesori-profile-new")), findsNothing);
    });
  });

  group("SesoriNewProfileView", () {
    const picking = SesoriNewProfileState.picking(eligibleHarnesses: [_codex], setup: SesoriFirstRunSetup.idle());

    Future<_MockSesoriNewProfileCubit> pumpView(
      WidgetTester tester, {
      Stream<SesoriNewProfileState> states = const Stream.empty(),
      VoidCallback? onAdded,
    }) async {
      final cubit = _MockSesoriNewProfileCubit();
      whenListen(cubit, states, initialState: picking);
      when(
        () => cubit.create(
          profileName: any(named: "profileName"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer((_) async {});
      await tester.pumpWidget(
        _app(
          child: BlocProvider<SesoriNewProfileCubit>.value(
            value: cubit,
            child: SesoriNewProfileView(onOpenHarnessSettings: () {}, onAdded: onAdded ?? () {}),
          ),
        ),
      );
      return cubit;
    }

    testWidgets("asks for a name before a pick", (tester) async {
      final cubit = await pumpView(tester);

      await tester.tap(find.byKey(const Key("sesori-first-run-use-codex")));
      await tester.pump();

      expect(find.text("Name the profile first."), findsOneWidget);
      verifyNever(
        () => cubit.create(
          profileName: any(named: "profileName"),
          pluginId: any(named: "pluginId"),
        ),
      );
    });

    testWidgets("adds the named profile on the picked harness", (tester) async {
      final cubit = await pumpView(tester);

      await tester.enterText(find.byType(TextField), "Game idea");
      await tester.tap(find.byKey(const Key("sesori-first-run-use-codex")));
      await tester.pump();

      verify(() => cubit.create(profileName: "Game idea", pluginId: "codex")).called(1);
    });

    testWidgets("closes once when the profile is added, even long after the pick failed", (tester) async {
      final states = StreamController<SesoriNewProfileState>();
      addTearDown(states.close);
      var closes = 0;
      await pumpView(tester, states: states.stream, onAdded: () => closes++);

      states.add(
        const SesoriNewProfileState.picking(
          eligibleHarnesses: [_codex],
          setup: SesoriFirstRunSetup.failed(pluginId: "codex"),
        ),
      );
      await tester.pump();
      expect(closes, 0);

      const added = SesoriNewProfileState.added(eligibleHarnesses: [_codex], pluginId: "codex");
      states.add(added);
      await tester.pump();
      states.add(added);
      await tester.pump();

      expect(closes, 1);
    });
  });
}

class _MockWeeklyAllowanceCubit() extends MockCubit<List<HarnessWeeklyAllowance>> implements WeeklyAllowanceCubit;
