import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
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

class _MockDesktopRestartOfferCubit() extends MockCubit<DesktopRestartOfferState> implements DesktopRestartOfferCubit {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockProfileSwitcherCubit() extends MockCubit<ProfileSwitcherState> implements ProfileSwitcherCubit;

class _MockSesoriNewProfileCubit() extends MockCubit<SesoriNewProfileState> implements SesoriNewProfileCubit;

/// The header with the cubits its computer and Settings buttons read, the
/// computer still being looked up.
Widget _header({
  VoidCallback? onProfiles,
  bool othersWaiting = false,
  Widget? subtitle,
  VoidCallback? onVoice,
}) {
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
      onVoice: onVoice,
      subtitle: subtitle,
    ),
  );
}

const _codex = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null);

void main() {
  testWidgets("the weekly allowance's reset time follows a 24-hour device", (tester) async {
    PregoSystemDatePatterns.debugSetPatterns({"jm": "HH:mm"});
    addTearDown(() => PregoSystemDatePatterns.debugSetPatterns(const {}));
    final allowances = _MockWeeklyAllowanceCubit();
    when(() => allowances.state).thenReturn([
      HarnessWeeklyAllowance(
        pluginId: "codex",
        displayName: "Codex",
        percentLeft: 80,
        resetsAt: DateTime(2026, 12, 17, 15),
      ),
    ]);
    await tester.pumpWidget(
      _app(
        child: BlocProvider<WeeklyAllowanceCubit>.value(value: allowances, child: const WeeklyAllowanceLine()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel("Codex: 80% of the weekly allowance left, resets Thu 15:00"), findsOneWidget);
  });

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

  for (final scale in [1.5, 2.0]) {
    testWidgets("at ${scale}x text on a narrow phone, the docked ring leads the title and the buttons fit", (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: _header(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final dock = tester.getRect(find.byType(SesoriRingDock));
      expect(dock.size, const Size.square(SesoriRingHost.dockedDiameter));
      expect(dock.right, lessThanOrEqualTo(tester.getRect(find.byKey(const Key("sesori-header-profiles"))).left));
      expect(tester.getRect(find.byKey(const Key("sesori-header-settings"))).right, lessThanOrEqualTo(320));
    });
  }

  group("SesoriTabBar", () {
    Widget bar({required InboxCounts? counts, GlassVerticalBarData? strip}) => _app(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SesoriTabBar(
          strip: strip,
          selected: SesoriTab.chat,
          counts: counts,
          showsPullRequests: false,
          onSelect: (_) {},
        ),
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

    testWidgets("says the Inbox count once when it stands in a foldable's side strip", (tester) async {
      await tester.pumpWidget(
        bar(
          counts: const InboxCounts(profileId: "main", questions: 3, todos: 120, unread: null),
          strip: const GlassVerticalBarData(edge: GlassVerticalBarEdge.trailing, width: 84, top: 200),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("99+"), findsWidgets);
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
            strip: null,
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
            strip: null,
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
            child: SesoriTabBar(
              strip: null,
              selected: selected,
              counts: null,
              showsPullRequests: shows,
              onSelect: onSelect,
            ),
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
        child: SesoriTabBar(
          strip: null,
          selected: SesoriTab.chat,
          counts: null,
          showsPullRequests: shows,
          onSelect: (_) {},
        ),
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

  // The voice button leaves the title 10 px here; without it there are 60, too few for the words in larger text.
  for (final (:textScale, :hasVoice, :tapWidth) in const [
    (textScale: 1.0, hasVoice: true, tapWidth: 10.0),
    (textScale: 2.0, hasVoice: true, tapWidth: 10.0),
    (textScale: 1.35, hasVoice: false, tapWidth: 44.0),
    (textScale: 2.0, hasVoice: false, tapWidth: 44.0),
  ]) {
    testWidgets("on a 320 px phone at ${textScale}x text, ${hasVoice ? "with" : "without"} the voice button, the title "
        "gives way to the buttons", (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      var opened = 0;

      await tester.pumpWidget(
        _app(
          child: _header(onVoice: hasVoice ? () {} : null, onProfiles: () => opened++),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text("Sesori · Main"), findsNothing);
      expect(find.bySemanticsLabel("Sesori · Main"), findsOneWidget);
      final buttons = [
        for (final name in [if (hasVoice) "voice", "agents", "calendar", "settings"])
          tester.getRect(find.byKey(Key("sesori-header-$name"))),
      ];
      expect([for (final button in buttons) button.width], everyElement(44));
      expect(buttons.last.right, 320 - PregoSpacing.lg);
      final title = tester.getRect(find.byKey(const Key("sesori-header-profiles")));
      expect(title.size, Size(tapWidth, 44));
      expect(title.right, lessThanOrEqualTo(buttons.first.left - PregoSpacing.sm));
      expect(tester.getRect(find.byIcon(TablerRegular.chevron_down)).left, title.left);
      await tester.tapAt(title.centerRight - const Offset(1, 0));
      expect(opened, 1);
      semantics.dispose();
    });
  }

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
