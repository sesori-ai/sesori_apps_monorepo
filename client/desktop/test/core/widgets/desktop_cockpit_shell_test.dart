import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:get_it/get_it.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_desktop/core/di/injection.dart";
import "package:sesori_desktop/core/widgets/desktop_cockpit_shell.dart";
import "package:sesori_desktop/core/widgets/desktop_command_palette.dart";
import "package:sesori_desktop/core/widgets/desktop_connection_pill.dart";
import "package:sesori_desktop/core/widgets/desktop_page_toolbar.dart";
import "package:sesori_desktop/core/widgets/desktop_title_line.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/trackpad_overscroll.dart";

void main() {
  late _MockBridgeControlCubit bridgeControlCubit;
  late _MockConnectionOverlayCubit overlay;
  late int contentTaps;
  late _MockProjectListCubit projects;
  late _MockComputerSwitcherCubit computerSwitcher;
  late _MockAuthGateCubit authGate;
  late _MockLocalBridgeStartupCubit startup;
  late _MockDesktopUpdatedNoticeCubit updatedNotice;
  late SessionLaunchRepository launches;
  late _MockWindowHost windowHost;
  late DesktopPageCommands pageCommands;

  setUpAll(() {
    registerFallbackValue(ComputerSwitchSource.menu);
  });
  tearDown(GetIt.instance.reset);
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1200, 600) * view.devicePixelRatio;
    addTearDown(view.resetPhysicalSize);
    launches = inMemorySessionLaunchRepository();
    pageCommands = DesktopPageCommands();
    // macOS only: the shell's title-line corner moves and zooms the window.
    windowHost = _MockWindowHost();
    when(windowHost.startDragging).thenAnswer((_) async {});
    when(windowHost.toggleZoom).thenAnswer((_) async {});
    GetIt.instance.registerSingleton<WindowHost>(windowHost);
    bridgeControlCubit = _MockBridgeControlCubit();
    authGate = _MockAuthGateCubit();
    whenListen(authGate, const Stream<AuthGateState>.empty(), initialState: const AuthGateState.signedIn(user: null));
    startup = _MockLocalBridgeStartupCubit();
    whenListen(startup, const Stream<LocalBridgeStartupState>.empty(), initialState: LocalBridgeStartupState.settled);
    updatedNotice = _MockDesktopUpdatedNoticeCubit();
    whenListen(
      updatedNotice,
      const Stream<DesktopUpdatedNoticeState>.empty(),
      initialState: const DesktopUpdatedNoticeState.hidden(),
    );
    overlay = _MockConnectionOverlayCubit();
    contentTaps = 0;
    whenListen(
      overlay,
      const Stream<ConnectionOverlayState>.empty(),
      initialState: const ConnectionOverlayState.hidden(connected: true),
    );
    projects = _MockProjectListCubit();
    whenListen(
      projects,
      const Stream<ProjectListState>.empty(),
      initialState: const ProjectListState.loaded(projects: [_sesori]),
    );
    computerSwitcher = _MockComputerSwitcherCubit();
    whenListen(
      computerSwitcher,
      const Stream<ComputerSwitcherState>.empty(),
      initialState: const ComputerSwitcherState(computers: [], targetId: null, localId: null, waitingCounts: {}),
    );
  });

  void seedComputers({
    required List<BridgeSummary> computers,
    required String? targetId,
    required String? localId,
  }) => whenListen(
    computerSwitcher,
    const Stream<ComputerSwitcherState>.empty(),
    initialState: ComputerSwitcherState(
      computers: computers,
      targetId: targetId,
      localId: localId,
      waitingCounts: const {},
    ),
  );

  Widget shell({
    bool onSesoriHome = true,
    VoidCallback onOpenBridgeSettings = _noOp,
    VoidCallback onOpenSettings = _noOp,
    VoidCallback onGoBack = _noOp,
    VoidCallback onOpenSesori = _noOp,
    Widget? child,
  }) => DesktopCockpitShell(
    onSesoriHome: onSesoriHome,
    onManageComputers: _noOp,
    onOpenBridgeSettings: onOpenBridgeSettings,
    onOpenSettings: onOpenSettings,
    onGoBack: onGoBack,
    onOpenSesori: onOpenSesori,
    child:
        child ??
        GestureDetector(
          key: const Key("cockpit-content"),
          behavior: HitTestBehavior.opaque,
          onTap: () => contentTaps++,
          child: const ColoredBox(color: Colors.transparent),
        ),
  );

  Widget app({required BridgeControlState state, Widget? child, bool onSesoriHome = true}) {
    whenListen(bridgeControlCubit, const Stream<BridgeControlState>.empty(), initialState: state);
    final launchService = inMemorySessionLaunchService(launchRepository: launches);
    return MultiBlocProvider(
      providers: [
        BlocProvider<BridgeControlCubit>.value(value: bridgeControlCubit),
        BlocProvider<ConnectionOverlayCubit>.value(value: overlay),
        BlocProvider<AuthGateCubit>.value(value: authGate),
        BlocProvider<LocalBridgeStartupCubit>.value(value: startup),
        BlocProvider<DesktopUpdatedNoticeCubit>.value(value: updatedNotice),
      ],
      child: MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // As in the router, the cockpit's cubits sit below the root navigator,
        // out of reach of the popups it hosts.
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ProjectListCubit>.value(value: projects),
            BlocProvider<ComputerSwitcherCubit>.value(value: computerSwitcher),
            RepositoryProvider.value(value: launchService),
            RepositoryProvider.value(value: pageCommands),
            BlocProvider(create: (_) => SessionLaunchCubit(launchService: launchService)),
          ],
          child: child ?? shell(onSesoriHome: onSesoriHome),
        ),
      ),
    );
  }

  final running = _state(processState: const BridgeProcessRunning(pid: 42));
  final page = find.byKey(const Key("cockpit-content"));
  final computerButton = find.byKey(const Key("desktop-title-computer"));
  final settingsButton = find.byKey(const Key("desktop-title-settings"));
  final computerName = find.byKey(const Key("desktop-title-computer-name"));
  // The name's full drawn width, as the label lays it out.
  double nameFullWidth(WidgetTester tester) =>
      tester.renderObject<RenderParagraph>(computerName).getMaxIntrinsicWidth(double.infinity).ceilToDouble();
  // As in the router, a page's top bar clears the title line's controls.
  const toolbarPage = TopBarLeadingClearance(
    wrap: DesktopTitleLineInset.new,
    child: Align(
      alignment: Alignment.topCenter,
      child: DesktopPageToolbar(
        breadcrumb: null,
        status: null,
        title: "Fixture page",
        titleDetail: null,
        subtitle: null,
        keptSuffix: null,
        actions: [],
      ),
    ),
  );
  final toolbarTitle = find.text("Fixture page");
  final popover = find.byKey(const Key("desktop-bridge-popover"));
  final recoveryCard = find.byKey(const Key("desktop-bridge-recovery"));
  String computerTooltip(WidgetTester tester) =>
      tester.widget<Tooltip>(find.ancestor(of: computerButton, matching: find.byType(Tooltip)).first).message ?? "";
  // The status dot's circle, one per colour while a change crossfades.
  final statusDots = find.descendant(
    of: computerButton,
    matching: find.byWidgetPredicate(
      (widget) => switch (widget) {
        DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle)) => true,
        _ => false,
      },
    ),
  );

  group("the title line's computer button", () {
    final local = _computer(id: "local", name: "this-mac", status: BridgeRegistrationStatus.active);
    final studio = _computer(id: "studio", name: "Studio Mac", status: BridgeRegistrationStatus.active);
    final gpu = _computer(id: "gpu", name: "gpu-box", status: BridgeRegistrationStatus.inactive);

    late _MockComputerSwitchDispatcher switches;

    setUp(() {
      switches = _MockComputerSwitchDispatcher();
      when(
        () => switches.switchTo(
          bridgeId: any(named: "bridgeId"),
          source: any(named: "source"),
        ),
      ).thenAnswer((_) async {});
      getIt.registerSingleton<ComputerSwitchDispatcher>(switches);
      addTearDown(() => getIt.unregister<ComputerSwitchDispatcher>());
    });

    testWidgets("names the computer being viewed, not this one, in its tooltip and semantics", (tester) async {
      final semantics = tester.ensureSemantics();
      seedComputers(computers: [local, studio], targetId: studio.id, localId: local.id);
      await tester.pumpWidget(app(state: running));
      await tester.pumpAndSettle();

      expect(computerTooltip(tester), "Studio Mac, Online");
      expect(find.bySemanticsLabel("Studio Mac, Online"), findsOneWidget);
      // The title line shows the name beside the glyph, in full on a wide window.
      expect(find.descendant(of: computerButton, matching: find.text("Studio Mac")), findsOneWidget);
      expect(tester.renderObject<RenderParagraph>(computerName).didExceedMaxLines, isFalse);
      expect(find.textContaining("This computer"), findsNothing);
      // A click target like the toolbar's.
      expect(tester.widget<InkWell>(computerButton).mouseCursor, WidgetStateMouseCursor.clickable);
      semantics.dispose();
    });

    testWidgets("its name follows a switch and a rename, and the page keeps clear of it", (tester) async {
      final states = StreamController<ComputerSwitcherState>();
      addTearDown(states.close);
      whenListen(
        computerSwitcher,
        states.stream,
        initialState: ComputerSwitcherState(
          computers: [local, studio],
          targetId: local.id,
          localId: local.id,
          waitingCounts: const {},
        ),
      );
      await tester.pumpWidget(
        app(
          state: running,
          child: shell(child: toolbarPage),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(computerName).data, "This computer");

      states.add(
        ComputerSwitcherState(
          computers: [local, studio],
          targetId: studio.id,
          localId: local.id,
          waitingCounts: const {},
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(computerName).data, "Studio Mac");
      final shortClearance = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));

      final renamed = _computer(id: "studio", name: "Studio Mac 2", status: BridgeRegistrationStatus.active);
      states.add(
        ComputerSwitcherState(
          computers: [local, renamed],
          targetId: studio.id,
          localId: local.id,
          waitingCounts: const {},
        ),
      );
      // The rebuild starts the slide, and its first frame is still at the start.
      await tester.pump();
      await tester.pump();
      await tester.pump(DesktopTitleLineScope.resize ~/ 2);
      expect(tester.widget<Text>(computerName).data, "Studio Mac 2");
      expect(computerTooltip(tester), "Studio Mac 2, Online");
      // Mid-slide, the controls and the page's toolbar move together: it stays past them.
      final midClearance = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));
      expect(midClearance, greaterThan(shortClearance));
      expect(tester.getRect(settingsButton).right, lessThanOrEqualTo(midClearance));
      expect(tester.getTopLeft(toolbarTitle).dx, greaterThanOrEqualTo(midClearance));

      await tester.pumpAndSettle();
      // The longer name settles on its drawn width, and the page's toolbar past the controls.
      final clearance = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));
      expect(clearance, greaterThan(midClearance));
      expect(tester.getRect(computerName).width, nameFullWidth(tester));
      expect(tester.getTopLeft(toolbarTitle).dx, greaterThanOrEqualTo(clearance));
      expect(tester.getTopLeft(toolbarTitle).dx, greaterThan(tester.getRect(settingsButton).right));
    });

    testWidgets("a window resize across the name's cap resizes the controls and the page at once", (tester) async {
      final long = _computer(
        id: "long",
        name: "Alexandru's MacBook Pro in the upstairs studio",
        status: BridgeRegistrationStatus.active,
      );
      seedComputers(computers: [local, long], targetId: long.id, localId: local.id);
      await tester.pumpWidget(
        app(
          state: running,
          child: shell(child: toolbarPage),
        ),
      );
      await tester.pumpAndSettle();
      // Capped at 16% of the 1200-point window.
      expect(tester.getRect(computerName).width, 192);

      // A live drag-resize: the controls keep up with the window's edge, frame by frame.
      tester.view.physicalSize = const Size(700, 600) * tester.view.devicePixelRatio;
      await tester.pump();
      expect(tester.getRect(computerName).width, 112);
      final clearance = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));
      expect(tester.getRect(settingsButton).right, lessThanOrEqualTo(clearance));
      expect(tester.getTopLeft(toolbarTitle).dx, greaterThanOrEqualTo(clearance));
      await tester.pumpAndSettle();
      expect(DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle)), clearance);
    });

    testWidgets("with reduced motion, a rename resizes the controls and the page at once", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final states = StreamController<ComputerSwitcherState>();
      addTearDown(states.close);
      whenListen(
        computerSwitcher,
        states.stream,
        initialState: ComputerSwitcherState(
          computers: [local, studio],
          targetId: studio.id,
          localId: local.id,
          waitingCounts: const {},
        ),
      );
      await tester.pumpWidget(
        app(
          state: running,
          child: shell(child: toolbarPage),
        ),
      );
      await tester.pumpAndSettle();
      final before = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));

      final renamed = _computer(id: "studio", name: "Studio Mac 2", status: BridgeRegistrationStatus.active);
      states.add(
        ComputerSwitcherState(
          computers: [local, renamed],
          targetId: studio.id,
          localId: local.id,
          waitingCounts: const {},
        ),
      );
      await tester.pump();
      await tester.pump();
      final after = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));
      expect(after, greaterThan(before));
      expect(tester.getRect(computerName).width, nameFullWidth(tester));
      await tester.pumpAndSettle();
      expect(DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle)), after);
    });

    testWidgets("its name is measured as drawn, with bold text on", (tester) async {
      seedComputers(computers: [local, studio], targetId: studio.id, localId: local.id);
      await tester.pumpWidget(
        app(
          state: running,
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(boldText: true),
              child: shell(child: toolbarPage),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Fits in full: the clearance counted the bold name the label draws.
      expect(tester.renderObject<RenderParagraph>(computerName).didExceedMaxLines, isFalse);
      expect(tester.getRect(computerName).width, nameFullWidth(tester));
    });

    testWidgets("a large text scale stops at the app's largest text size, so the name never clips", (tester) async {
      seedComputers(computers: [local, studio], targetId: studio.id, localId: local.id);
      await tester.pumpWidget(
        app(
          state: running,
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(3)),
              child: shell(child: toolbarPage),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final paragraph = tester.renderObject<RenderParagraph>(computerName);
      expect(paragraph.textScaler, TextScaler.linear(DesktopTextSize.larger.scale));
      // The whole line fits the title line's button, which stays on the lights' line.
      expect(paragraph.size.height, lessThanOrEqualTo(DesktopTitleLineInset.buttonSize));
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.getRect(computerButton).height, DesktopTitleLineInset.buttonSize);
      expect(tester.getTopLeft(toolbarTitle).dx, greaterThan(tester.getRect(settingsButton).right));
    });

    testWidgets("a narrow window cuts a long name short with an ellipsis, clear of the other controls", (tester) async {
      tester.view.physicalSize = const Size(560, 600) * tester.view.devicePixelRatio;
      final long = _computer(
        id: "long",
        name: "Alexandru's MacBook Pro in the upstairs studio",
        status: BridgeRegistrationStatus.active,
      );
      seedComputers(computers: [local, long], targetId: long.id, localId: local.id);
      await tester.pumpWidget(
        app(
          state: running,
          child: shell(child: toolbarPage),
        ),
      );
      await tester.pumpAndSettle();

      final name = tester.widget<Text>(computerName);
      expect(name.data, long.name);
      expect(name.overflow, TextOverflow.ellipsis);
      expect(tester.renderObject<RenderParagraph>(computerName).didExceedMaxLines, isTrue);
      // The full name stays in the tooltip.
      expect(computerTooltip(tester), startsWith("${long.name}, "));
      // Its width is capped at the narrowest window's 100, and the button holds it.
      final nameRect = tester.getRect(computerName);
      expect(nameRect.width, 100);
      final computer = tester.getRect(computerButton);
      expect(nameRect.right, lessThanOrEqualTo(computer.right));
      // Settings keeps its place after the button, and the page's toolbar starts past both.
      final settings = tester.getRect(settingsButton);
      expect(settings.left, greaterThan(computer.right));
      final clearance = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));
      expect(settings.right, lessThanOrEqualTo(clearance));
      expect(tester.getTopLeft(toolbarTitle).dx, greaterThanOrEqualTo(clearance));
      expect(tester.takeException(), isNull);
    });

    testWidgets("says This computer on this computer, with its own bridge's status", (tester) async {
      seedComputers(computers: [local, studio], targetId: local.id, localId: local.id);
      await tester.pumpWidget(app(state: running));
      await tester.pumpAndSettle();

      expect(computerTooltip(tester), "This computer, Bridge status");
      expect(tester.widget<Text>(computerName).data, "This computer");
      expect(find.textContaining("this-mac"), findsNothing);
    });

    testWidgets("doesn't claim this computer before the list names another", (tester) async {
      seedComputers(computers: const [], targetId: studio.id, localId: local.id);
      await tester.pumpWidget(app(state: running));
      await tester.pumpAndSettle();

      expect(computerTooltip(tester), "Computers, Switch computer");
    });

    testWidgets("a switch crossfades the status dot's colour in place", (tester) async {
      final states = StreamController<ComputerSwitcherState>();
      addTearDown(states.close);
      whenListen(
        computerSwitcher,
        states.stream,
        initialState: ComputerSwitcherState(
          computers: [local, gpu],
          targetId: local.id,
          localId: local.id,
          waitingCounts: const {},
        ),
      );
      await tester.pumpWidget(app(state: running));
      await tester.pumpAndSettle();
      expect(statusDots, findsOneWidget);
      final dotRect = tester.getRect(statusDots);

      states.add(
        ComputerSwitcherState(computers: [local, gpu], targetId: gpu.id, localId: local.id, waitingCounts: const {}),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(statusDots, findsNWidgets(2));
      // Both colours sit where the dot was; it never moves.
      expect(tester.getRect(statusDots.first), dotRect);
      expect(tester.getRect(statusDots.last), dotRect);

      await tester.pumpAndSettle();
      expect(statusDots, findsOneWidget);
      expect(tester.getRect(statusDots), dotRect);
      expect(computerTooltip(tester), startsWith("gpu-box, "));
    });

    testWidgets("with reduced motion, a switch changes the status dot's colour at once", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final states = StreamController<ComputerSwitcherState>();
      addTearDown(states.close);
      whenListen(
        computerSwitcher,
        states.stream,
        initialState: ComputerSwitcherState(
          computers: [local, gpu],
          targetId: local.id,
          localId: local.id,
          waitingCounts: const {},
        ),
      );
      await tester.pumpWidget(app(state: running));
      await tester.pumpAndSettle();

      states.add(
        ComputerSwitcherState(computers: [local, gpu], targetId: gpu.id, localId: local.id, waitingCounts: const {}),
      );
      await tester.pump();
      await tester.pump();
      expect(statusDots, findsOneWidget);
    });

    testWidgets("its menu switches computers above this computer's bridge controls", (tester) async {
      seedComputers(computers: [local, studio, gpu], targetId: studio.id, localId: local.id);
      await tester.pumpWidget(app(state: running));
      await tester.pumpAndSettle();

      await tester.tap(computerButton);
      await tester.pumpAndSettle();
      expect(find.text("Manage computers…"), findsOneWidget);
      expect(find.text("Open logs"), findsOneWidget);
      expect(tester.getTopLeft(find.text("gpu-box")).dy, lessThan(tester.getTopLeft(popover).dy));

      await tester.tap(find.text("gpu-box"));
      await tester.pumpAndSettle();
      verify(() => switches.switchTo(bridgeId: gpu.id, source: ComputerSwitchSource.menu)).called(1);
    });

    testWidgets("with the viewed computer offline, its menu still switches and Settings still opens", (tester) async {
      seedComputers(computers: [local, studio], targetId: studio.id, localId: local.id);
      whenListen(
        overlay,
        const Stream<ConnectionOverlayState>.empty(),
        initialState: const ConnectionOverlayState.bridgeOffline(),
      );
      var settingsOpens = 0;
      await tester.pumpWidget(
        app(
          state: running,
          child: shell(onOpenSettings: () => settingsOpens++),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(settingsButton);
      await tester.pumpAndSettle();
      expect(settingsOpens, 1);

      await tester.tap(computerButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text("This computer"));
      await tester.pumpAndSettle();
      verify(() => switches.switchTo(bridgeId: local.id, source: ComputerSwitchSource.menu)).called(1);
    });

    testWidgets("its menu names this computer as such", (tester) async {
      seedComputers(computers: [local, studio], targetId: studio.id, localId: local.id);
      await tester.pumpWidget(app(state: running));
      await tester.pumpAndSettle();

      await tester.tap(computerButton);
      await tester.pumpAndSettle();
      expect(find.text("This computer"), findsOneWidget);
      expect(find.text("this-mac"), findsNothing);
    });

    testWidgets("the account's only computer gets its bridge controls and no list", (tester) async {
      seedComputers(computers: [local], targetId: local.id, localId: local.id);
      await tester.pumpWidget(app(state: running));
      await tester.pumpAndSettle();

      await tester.tap(computerButton);
      await tester.pumpAndSettle();
      expect(popover, findsOneWidget);
      expect(find.text("Manage computers…"), findsNothing);
      expect(find.byKey(const ValueKey("computer-menu-local")), findsNothing);
    });

    testWidgets("the palette offers the other computers", (tester) async {
      seedComputers(computers: [local, studio, gpu], targetId: studio.id, localId: local.id);
      await tester.pumpWidget(app(state: running));
      await tester.pumpAndSettle();
      final palette = find.byKey(const Key("desktop-command-palette"));
      final query = find.descendant(of: palette, matching: find.byType(TextField));

      await _pressShortcut(tester: tester, key: LogicalKeyboardKey.keyK);
      await tester.enterText(query, "switch");
      await tester.pump();
      expect(find.textContaining("Switch to this computer"), findsOneWidget);
      expect(find.textContaining("Switch to gpu-box"), findsOneWidget);
      expect(find.textContaining("Switch to Studio Mac"), findsNothing);

      await tester.enterText(query, "gpu");
      await tester.pump();
      await tester.tap(find.textContaining("Switch to gpu-box"));
      await tester.pumpAndSettle();
      verify(() => switches.switchTo(bridgeId: gpu.id, source: ComputerSwitchSource.commandPalette)).called(1);
    });
  });

  testWidgets("Bridge opens from the computer menu without replacing the page", (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    tester.view.physicalSize = const Size(1060, 480);
    await tester.pumpWidget(app(state: running));
    await tester.pumpAndSettle();
    final content = tester.element(page);
    await tester.tap(computerButton);
    await tester.pumpAndSettle();
    expect(popover, findsOneWidget);
    expect(tester.element(page), same(content));
    await tester.tapAt(const Offset(1050, 400));
    await tester.pumpAndSettle();
    expect(popover, findsNothing);
    expect(contentTaps, 0);
  });

  testWidgets("the computer menu opens Bridge settings", (tester) async {
    var bridgeOpens = 0;
    var settingsOpens = 0;
    await tester.pumpWidget(
      app(
        state: running,
        child: shell(onOpenBridgeSettings: () => bridgeOpens++, onOpenSettings: () => settingsOpens++),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsNothing);
    await tester.tap(computerButton);
    await tester.pumpAndSettle();
    expect(popover, findsOneWidget);
    expect(bridgeOpens, 0);
    await tester.tap(find.text("Bridge settings…"));
    await tester.pumpAndSettle();
    expect((bridgeOpens, settingsOpens), (1, 0));
  });

  group("the title line's Restart to update", () {
    final restartButton = find.byKey(const Key("desktop-title-restart-to-update"));
    const ready = DesktopUpdateReady(version: "1.10.0", internalBuildNumber: 1341);
    final staged = _state(processState: const BridgeProcessRunning(pid: 42), updateState: ready);

    setUp(() => when(bridgeControlCubit.askToRestartToUpdate).thenAnswer((_) async {}));

    testWidgets("shows only once an update is staged", (tester) async {
      for (final update in const <DesktopUpdateState>[
        DesktopUpdateIdle(),
        DesktopUpdateManagedBySystem(),
        DesktopUpdateUnavailable(reason: DesktopUpdateUnavailableReason.developmentBuild),
      ]) {
        await tester.pumpWidget(
          app(
            state: _state(processState: const BridgeProcessRunning(pid: 42), updateState: update),
          ),
        );
        await tester.pumpAndSettle();
        expect(restartButton, findsNothing, reason: "$update");
      }

      await tester.pumpWidget(app(state: staged));
      await tester.pumpAndSettle();
      expect(find.descendant(of: restartButton, matching: find.text("Restart to update")), findsOneWidget);
      expect(
        tester.widget<Tooltip>(find.ancestor(of: restartButton, matching: find.byType(Tooltip)).first).message,
        "Version 1.10.0 (build 1341) is ready. Restart Sesori to start using it.",
      );
    });

    testWidgets("a tap restarts into the update, and the page keeps clear of it", (tester) async {
      await tester.pumpWidget(
        app(
          state: staged,
          child: shell(child: toolbarPage),
        ),
      );
      await tester.pumpAndSettle();
      final button = tester.getRect(restartButton);
      expect(button.left, greaterThan(tester.getRect(settingsButton).right));
      expect(button.center.dy, DesktopTitleLineInset.titleLineCentre);
      expect(tester.getTopLeft(toolbarTitle).dx, greaterThan(button.right));
      expect(
        tester.getTopLeft(toolbarTitle).dx,
        greaterThanOrEqualTo(DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle))),
      );
      // The label is drawn whole in the width the clearance counts.
      final label = find.descendant(of: restartButton, matching: find.byType(Text));
      expect(
        tester.getRect(label).width,
        tester.renderObject<RenderParagraph>(label).getMaxIntrinsicWidth(double.infinity).ceilToDouble(),
      );

      await tester.tap(restartButton);
      await tester.pump();
      verify(bridgeControlCubit.askToRestartToUpdate).called(1);
    });

    testWidgets("an update arriving on an open page slides in with the page's clearance", (tester) async {
      final states = StreamController<BridgeControlState>();
      addTearDown(states.close);
      final widget = app(
        state: running,
        child: shell(child: toolbarPage),
      );
      whenListen(bridgeControlCubit, states.stream, initialState: running);
      await tester.pumpWidget(widget);
      await tester.pumpAndSettle();
      final before = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));

      states.add(staged);
      await tester.pump();
      await tester.pump();
      await tester.pump(DesktopTitleLineScope.resize ~/ 2);
      // Mid-slide, the button and the page's toolbar move together.
      final mid = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));
      expect(mid, greaterThan(before));
      expect(tester.getTopLeft(toolbarTitle).dx, greaterThanOrEqualTo(mid));

      await tester.pumpAndSettle();
      final settled = DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle));
      expect(settled, greaterThan(mid));
      expect(tester.getTopLeft(toolbarTitle).dx, greaterThan(tester.getRect(restartButton).right));
    });

    testWidgets("while the controls are locked, a tap says why instead of restarting", (tester) async {
      await tester.pumpWidget(
        app(
          state: _state(
            processState: const BridgeProcessRunning(pid: 42),
            activity: BridgeControlActivity.signingOut,
            updateState: ready,
          ),
        ),
      );
      await tester.pumpAndSettle();
      const reason = "Wait for sign-out to finish, then restart.";
      expect(find.text(reason), findsNothing);

      await tester.tap(restartButton);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(reason), findsOneWidget);
      verifyNever(bridgeControlCubit.askToRestartToUpdate);
      await tester.pumpAndSettle(const Duration(seconds: 2));
    });

    BridgeControlState restarting({required int agents, required int commands}) => _state(
      processState: const BridgeProcessRunning(pid: 42),
      activity: BridgeControlActivity.restartingToUpdate,
      updateState: const DesktopUpdateReady(version: "2.0.1", internalBuildNumber: null),
      activeSessionCount: agents,
      stoppingCommandCount: commands,
    );

    for (final (agents, commands, label) in [
      (2, 0, "Stopping 2 agents…"),
      (1, 0, "Stopping 1 agent…"),
      (0, 0, "Restarting…"),
      (2, 2, "Stopping 2 agents and 2 commands…"),
    ]) {
      testWidgets("after the click it spins and reads $label, and the page keeps clear of it", (tester) async {
        await tester.pumpWidget(
          app(
            state: restarting(agents: agents, commands: commands),
            child: shell(child: toolbarPage),
          ),
        );
        await tester.pump();

        expect(find.descendant(of: restartButton, matching: find.text(label)), findsOneWidget);
        expect(find.descendant(of: restartButton, matching: find.byType(PregoActivityIndicator)), findsOneWidget);
        expect(tester.getTopLeft(toolbarTitle).dx, greaterThan(tester.getRect(restartButton).right));
      });
    }

    testWidgets("a second click says it is already restarting", (tester) async {
      await tester.pumpWidget(app(state: restarting(agents: 2, commands: 0)));
      await tester.pump();
      const answer = "Already restarting. Sesori reopens on its own.";
      expect(find.text(answer), findsNothing);

      await tester.tap(restartButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(answer), findsOneWidget);
      // On screen, not just in the tree: the tooltip has faded in.
      final fade = tester.widget<FadeTransition>(
        find.ancestor(of: find.text(answer), matching: find.byType(FadeTransition)).first,
      );
      expect(fade.opacity.value, 1);
      verifyNever(bridgeControlCubit.askToRestartToUpdate);
      await tester.pumpAndSettle(const Duration(seconds: 2));
    });

    testWidgets("with reduced motion its spinner stands still", (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: app(state: restarting(agents: 2, commands: 0)),
        ),
      );
      await tester.pump();

      final spinners = tester.widgetList<PregoSteppedActivityIndicator>(
        find.descendant(of: restartButton, matching: find.byType(PregoSteppedActivityIndicator)),
      );
      expect(spinners, isNotEmpty);
      expect(spinners.every((spinner) => !spinner.animating), isTrue);
    });
  });

  group("after an update", () {
    Future<void> pumpNotice(WidgetTester tester, DesktopUpdatedNoticeState state) async {
      whenListen(updatedNotice, const Stream<DesktopUpdatedNoticeState>.empty(), initialState: state);
      await tester.pumpWidget(app(state: _state(processState: const BridgeProcessStarting())));
      await tester.pump();
    }

    const version = DesktopUpdateVersion(version: "2.0.1", internalBuildNumber: null);

    testWidgets("the pill says so while the bridge starts", (tester) async {
      await pumpNotice(tester, const DesktopUpdatedNoticeState.startingBridge(version: version));

      expect(find.text("Updated to Sesori 2.0.1 · Starting the bridge…"), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key("desktop-connection-pill")),
          matching: find.byType(PregoActivityIndicator),
        ),
        findsOneWidget,
      );
    });

    testWidgets("then names the version alone", (tester) async {
      await pumpNotice(tester, const DesktopUpdatedNoticeState.updated(version: version));

      expect(find.text("Updated to Sesori 2.0.1"), findsOneWidget);
    });

    testWidgets("a connection problem still takes the pill", (tester) async {
      whenListen(
        overlay,
        const Stream<ConnectionOverlayState>.empty(),
        initialState: const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
      );
      await pumpNotice(tester, const DesktopUpdatedNoticeState.startingBridge(version: version));

      expect(find.text("Reconnect"), findsOneWidget);
      expect(find.text("Updated to Sesori 2.0.1 · Starting the bridge…"), findsNothing);
    });
  });

  testWidgets("the Settings button opens settings and names its shortcut", (tester) async {
    var settingsOpens = 0;
    await tester.pumpWidget(
      app(
        state: running,
        child: shell(onOpenSettings: () => settingsOpens++),
      ),
    );
    await tester.pumpAndSettle();
    final hint = defaultTargetPlatform == TargetPlatform.macOS ? "⌘," : "Ctrl+,";
    expect(find.byTooltip("Settings ($hint)"), findsOneWidget);
    await tester.tap(settingsButton);
    await tester.pumpAndSettle();
    expect(settingsOpens, 1);
    await _pressShortcut(tester: tester, key: LogicalKeyboardKey.comma);
    expect(settingsOpens, 2);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets(
    "on macOS a double-click on the title line's corner zooms the window, and its buttons' taps aren't delayed",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      var settingsOpens = 0;
      await tester.pumpWidget(
        app(
          state: running,
          child: shell(onOpenSettings: () => settingsOpens++),
        ),
      );
      await tester.pumpAndSettle();
      final strip = find.byKey(const Key("desktop-title-zoom-strip"));
      expect(tester.getRect(strip).width, DesktopTitleLineInset.clearanceOf(tester.element(strip)));

      // Under the traffic lights, where nothing else takes a click.
      final corner = tester.getTopLeft(strip) + const Offset(40, 46);
      await tester.tapAt(corner);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(corner);
      await tester.pumpAndSettle();
      verify(windowHost.toggleZoom).called(1);

      // A button on the strip answers its tap at once, with no double-tap wait.
      await tester.tap(settingsButton);
      await tester.pump();
      expect(settingsOpens, 1);
      verifyNever(windowHost.toggleZoom);
    },
  );

  testWidgets(
    "on macOS the title line's controls clear the traffic lights and a page toolbar clears the controls",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      await tester.pumpWidget(
        app(
          state: running,
          child: shell(child: toolbarPage),
        ),
      );
      await tester.pumpAndSettle();
      const size = DesktopTitleLineInset.buttonSize;
      // The controls start past the lights and share their line.
      expect(DesktopTitleLineInset.controlsStart, 84);
      final computer = tester.getRect(computerButton);
      expect(computer.left, DesktopTitleLineInset.controlsStart);
      expect(computer.center.dy, DesktopTitleLineInset.titleLineCentre);
      expect(computer.height, size);
      // Its glyph sits where a square button would centre it.
      final glyph = find.descendant(of: computerButton, matching: find.byType(Icon));
      expect(
        tester.getCenter(glyph),
        Offset(DesktopTitleLineInset.controlsStart + size / 2, DesktopTitleLineInset.titleLineCentre),
      );
      final settings = tester.getRect(settingsButton);
      expect(settings.center.dy, DesktopTitleLineInset.titleLineCentre);
      expect(settings.left, greaterThan(computer.right));
      // The toolbar's title starts past the controls, so they never cover it.
      final title = tester.getTopLeft(toolbarTitle).dx;
      expect(title, greaterThanOrEqualTo(DesktopTitleLineInset.clearanceOf(tester.element(toolbarTitle))));
      expect(title, greaterThan(settings.right));
    },
  );

  testWidgets("on other desktops the title line's controls start near the window's edge", (tester) async {
    await tester.pumpWidget(app(state: running));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(computerButton).dx, DesktopTitleLineInset.controlsStart);
    expect(tester.getCenter(computerButton).dy, DesktopTitleLineInset.titleLineCentre);
  }, variant: const TargetPlatformVariant({TargetPlatform.linux, TargetPlatform.windows}));

  testWidgets("the page fills the window while the bridge runs", (tester) async {
    await tester.pumpWidget(app(state: running));
    await tester.pumpAndSettle();
    expect(tester.getRect(page), const Rect.fromLTWH(0, 0, 1200, 600));
  });

  testWidgets("a stopped bridge leaves relay recovery reachable", (tester) async {
    whenListen(
      overlay,
      const Stream<ConnectionOverlayState>.empty(),
      initialState: const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
    );
    await tester.pumpWidget(
      app(state: _state(processState: const BridgeProcessCrashGiveUp(exitCode: 1, crashCount: 6))),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key("desktop-connection-pill")), findsOneWidget);
  });

  testWidgets("a refused handshake says why in the pill and Reconnect retries", (tester) async {
    whenListen(
      overlay,
      const Stream<ConnectionOverlayState>.empty(),
      initialState: const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.computerNeedsUpdate),
    );
    await tester.pumpWidget(app(state: running));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Update Sesori on your computer, then reconnect."), findsOneWidget);
    expect(find.text("Connection lost"), findsNothing);
    await tester.tap(find.text("Reconnect"));
    verify(overlay.reconnect).called(1);
  });

  testWidgets("connection transitions overlay unchanged content bounds", (tester) async {
    final root = app(state: running);
    final updates = StreamController<ConnectionOverlayState>();
    addTearDown(updates.close);
    whenListen(overlay, updates.stream, initialState: const ConnectionOverlayState.hidden(connected: true));
    await tester.pumpWidget(root);
    final bounds = tester.getRect(page);
    for (final state in [
      const ConnectionOverlayState.reconnecting(),
      const ConnectionOverlayState.bridgeOffline(),
      const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
      const ConnectionOverlayState.hidden(connected: true),
    ]) {
      updates.add(state);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(tester.getRect(page), bounds);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const Key("desktop-connection-pill")),
        state is ConnectionOverlayHidden ? findsNothing : findsOneWidget,
      );
      expect(tester.getRect(page), bounds);
    }
  });

  testWidgets("intentional Off suppresses bridge-offline but retains relay recovery", (tester) async {
    final root = app(state: _state(processState: const BridgeProcessStopped()));
    final updates = StreamController<ConnectionOverlayState>();
    addTearDown(updates.close);
    whenListen(overlay, updates.stream, initialState: const ConnectionOverlayState.bridgeOffline());
    await tester.pumpWidget(root);
    expect(find.byKey(const Key("desktop-connection-pill")), findsNothing);
    updates.add(const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped));
    await tester.pumpAndSettle();
    expect(find.text("Reconnect"), findsOneWidget);
  });

  testWidgets("this computer's starting bridge is no disconnection, until the start fails", (tester) async {
    final root = app(state: _state(processState: const BridgeProcessStarting()));
    final updates = StreamController<ConnectionOverlayState>();
    addTearDown(updates.close);
    whenListen(overlay, updates.stream, initialState: const ConnectionOverlayState.bridgeOffline());
    final starts = BehaviorSubject<LocalBridgeStartupState>.seeded(LocalBridgeStartupState.starting);
    addTearDown(starts.close);
    whenListen(startup, starts, initialState: starts.value);
    await tester.pumpWidget(root);
    expect(find.byKey(const Key("desktop-connection-pill")), findsNothing);

    updates.add(const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped));
    await tester.pumpAndSettle();
    expect(find.text("Reconnect"), findsOneWidget);

    updates.add(const ConnectionOverlayState.bridgeOffline());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("desktop-connection-pill")), findsNothing);
    starts.add(LocalBridgeStartupState.settled);
    await tester.pumpAndSettle();
    expect(find.text("Bridge disconnected"), findsOneWidget);
  });

  testWidgets("a restart that never came back says so in the pill's one line", (tester) async {
    final root = app(state: running);
    for (final (restarting, line) in [
      (
        RestartingApp.sesoriDesktop,
        "Studio Mac hasn't come back since the restart. Open Sesori Desktop there to check.",
      ),
      (RestartingApp.bridge, "Studio Mac hasn't come back since the restart. Check the bridge there."),
    ]) {
      whenListen(
        overlay,
        const Stream<ConnectionOverlayState>.empty(),
        initialState: ConnectionOverlayState.bridgeRestarting(
          computerName: "Studio Mac",
          app: restarting,
          step: BridgeRestartStep.notBack,
        ),
      );
      await tester.pumpWidget(KeyedSubtree(key: ValueKey(restarting), child: root));
      await tester.pumpAndSettle();
      expect(find.text(line), findsOneWidget);
    }
  });

  testWidgets("Retry works and a departing pill lets content receive the click", (tester) async {
    final root = app(state: running);
    final updates = StreamController<ConnectionOverlayState>();
    addTearDown(updates.close);
    whenListen(
      overlay,
      updates.stream,
      initialState: const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
    );
    await tester.pumpWidget(root);
    final position = tester.getCenter(find.text("Reconnect"));
    await tester.tapAt(position);
    verify(overlay.reconnect).called(1);
    updates.add(const ConnectionOverlayState.hidden(connected: true));
    await tester.pump();
    expect(find.byKey(const Key("desktop-connection-pill")), findsOneWidget);
    final departing = find.ancestor(
      of: find.byKey(const Key("desktop-connection-pill")),
      matching: find.byType(ExcludeSemantics),
    );
    expect(tester.widget<ExcludeSemantics>(departing).excluding, isTrue);
    await tester.tapAt(position);
    verifyNever(overlay.reconnect);
    expect(contentTaps, 1);
    await tester.pumpAndSettle();
    expect(find.byType(DesktopConnectionPill), findsOneWidget);
    expect(find.byKey(const Key("desktop-connection-pill")), findsNothing);
  });

  testWidgets("recovery docks under the page without covering it and respects command locks", (tester) async {
    when(bridgeControlCubit.takeOver).thenAnswer((_) async {});
    final base = _state(processState: const BridgeProcessContention());
    final widget = app(state: base);
    final updates = StreamController<BridgeControlState>();
    addTearDown(updates.close);
    whenListen(bridgeControlCubit, updates.stream, initialState: base);
    await tester.pumpWidget(widget);
    final card = tester.getRect(recoveryCard);
    final content = tester.getRect(page);
    expect(content.top, 0);
    expect(card.top, greaterThanOrEqualTo(content.bottom));
    expect(card.overlaps(content), isFalse);
    expect(card.bottom, lessThanOrEqualTo(600));
    // As wide as its message needs, centred under the page.
    expect(card.width, lessThanOrEqualTo(560));
    expect(card.center.dx, moreOrLessEquals(600));
    final takeOver = find.widgetWithText(PregoButtonsSolid, "Take over");
    await tester.tap(takeOver);
    verify(bridgeControlCubit.takeOver).called(1);
    final locked = BridgeControlState(
      stoppingCommandCount: 0,
      trayAvailability: base.trayAvailability,
      activity: BridgeControlActivity.quitting,
      statusLabel: base.statusLabel,
      statusDetail: base.statusDetail,
      processState: base.processState,
      desiredState: base.desiredState,
      toggleTarget: base.toggleTarget,
      launchAtLoginEnabled: base.launchAtLoginEnabled,
      controlStatus: base.controlStatus,
      updateState: base.updateState,
      otherBridgeSurvived: false,
    );
    updates.add(locked);
    await tester.pump();
    expect(tester.widget<PregoButtonsSolid>(takeOver).onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final onSesoriHome in [true, false]) {
    testWidgets(
      "a lost bridge's recovery card ${onSesoriHome ? "leaves Sesori's home to explain it" : "shows on every other page"}",
      (tester) async {
        whenListen(
          projects,
          const Stream<ProjectListState>.empty(),
          initialState: const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true),
        );
        await tester.pumpWidget(
          app(
            state: _state(processState: const BridgeProcessCrashGiveUp(exitCode: 1, crashCount: 6)),
            onSesoriHome: onSesoriHome,
          ),
        );
        expect(recoveryCard, onSesoriHome ? findsNothing : findsOneWidget);
        // Without the card, the page keeps the window's whole height.
        if (onSesoriHome) expect(tester.getRect(page).bottom, 600);
      },
    );
  }

  testWidgets("keeps ordinary running supervision out of the content", (tester) async {
    await tester.pumpWidget(app(state: running));
    expect(recoveryCard, findsNothing);
  });

  testWidgets("renders retained bundle repair guidance with explicit retry but no child log action", (tester) async {
    when(bridgeControlCubit.startBridge).thenAnswer((_) async {});
    final failed = _state(processState: const BridgeProcessStartFailed(message: _bundleRepairMessage));
    final widget = app(state: failed);
    final updates = StreamController<BridgeControlState>();
    addTearDown(updates.close);
    whenListen(bridgeControlCubit, updates.stream, initialState: failed);
    await tester.pumpWidget(widget);

    expect(recoveryCard, findsOneWidget);
    expect(tester.getRect(recoveryCard).top, greaterThanOrEqualTo(tester.getRect(page).bottom));
    expect(find.text(_bundleRepairMessage), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    verifyNever(bridgeControlCubit.startBridge);
    expect(find.text("Open logs"), findsNothing);
    await tester.ensureVisible(find.widgetWithText(PregoButtonsSolid, "Retry"));
    // The card's scroll view lays out the jump before the tap lands.
    await tester.pump();
    await tester.tap(find.widgetWithText(PregoButtonsSolid, "Retry"));
    verify(bridgeControlCubit.startBridge).called(1);

    updates.add(running);
    await tester.pump();
    // It fades and shrinks away rather than vanishing.
    await tester.pump(const Duration(seconds: 1));
    expect(recoveryCard, findsNothing);
  });

  testWidgets("a trackpad overscroll stretches steadily while the buttons slide under a resting cursor", (
    tester,
  ) async {
    // The window's minimum width, with large text, so the long guidance scrolls in the card.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 600);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      app(
        state: _state(processState: const BridgeProcessStartFailed(message: _bundleRepairMessage)),
      ),
    );

    await expectSteadyTrackpadOverscroll(tester: tester, target: find.widgetWithText(PregoButtonsSolid, "Retry"));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets("integrates crash recovery and logs under the page", (tester) async {
    when(bridgeControlCubit.openLogs).thenAnswer((_) async => true);
    when(bridgeControlCubit.recoverConnection).thenAnswer((_) async {});
    await tester.pumpWidget(
      app(
        state: _state(
          processState: const BridgeProcessCrashGiveUp(exitCode: 1, crashCount: 6),
        ),
      ),
    );
    expect(find.text("The local bridge stopped after repeated crashes."), findsOneWidget);
    expect(tester.getRect(recoveryCard).top, greaterThanOrEqualTo(tester.getRect(page).bottom));
    await tester.tap(find.widgetWithText(PregoButtonsSolid, "Retry"));
    await tester.tap(find.widgetWithText(PregoButtonsSolid, "Open logs"));
    verify(bridgeControlCubit.recoverConnection).called(1);
    verify(bridgeControlCubit.openLogs).called(1);
  });

  testWidgets("offers takeover from the integrated supervision surface", (tester) async {
    when(bridgeControlCubit.takeOver).thenAnswer((_) async {});
    await tester.pumpWidget(app(state: _state(processState: const BridgeProcessContention())));
    await tester.tap(find.widgetWithText(PregoButtonsSolid, "Take over"));
    verify(bridgeControlCubit.takeOver).called(1);
  });

  testWidgets("prioritizes takeover when a displaced relay meets a login-required process state", (tester) async {
    when(bridgeControlCubit.takeOver).thenAnswer((_) async {});
    await tester.pumpWidget(
      app(
        state: _state(
          processState: const BridgeProcessLoginRequired(),
          relay: ControlRelayConnectionState.takenOver,
        ),
      ),
    );
    expect(find.text("Take over"), findsOneWidget);
    expect(find.text("Start bridge"), findsNothing);
    await tester.tap(find.widgetWithText(PregoButtonsSolid, "Take over"));
    verify(bridgeControlCubit.takeOver).called(1);
  });

  testWidgets("offers authenticated bridge retry without CLI-install copy", (tester) async {
    when(bridgeControlCubit.recoverConnection).thenAnswer((_) async {});
    await tester.pumpWidget(app(state: _state(processState: const BridgeProcessLoginRequired())));
    expect(find.textContaining("account is required"), findsOneWidget);
    expect(find.textContaining("install"), findsNothing);
    await tester.tap(find.widgetWithText(PregoButtonsSolid, "Start bridge"));
    verify(bridgeControlCubit.recoverConnection).called(1);
  });

  testWidgets("the command palette filters, picks by keyboard, closes on Esc and runs commands", (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = StreamController<AuthGateState>();
    addTearDown(auth.close);
    whenListen(authGate, auth.stream, initialState: const AuthGateState.signedIn(user: null));
    var backs = 0;
    var settingsOpens = 0;
    await tester.pumpWidget(
      PregoInteractionScope(
        mode: PregoInteractionMode.pointer,
        child: app(
          state: running,
          child: shell(
            onOpenSettings: () => settingsOpens++,
            onGoBack: () => backs++,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final palette = find.byKey(const Key("desktop-command-palette"));
    Finder inPalette(String text) => find.descendant(of: palette, matching: find.textContaining(text));
    Future<void> press(LogicalKeyboardKey key) => _pressShortcut(tester: tester, key: key);

    Future<void> type(String query) async {
      await tester.enterText(find.descendant(of: palette, matching: find.byType(TextField)), query);
      await tester.pumpAndSettle();
    }

    // Cmd/Ctrl+K still opens the palette now that no sidebar row does.
    await press(LogicalKeyboardKey.keyK);
    expect(palette, findsOneWidget);
    expect(inPalette("New session"), findsNothing);
    expect(inPalette("Settings"), findsOneWidget);
    expect(inPalette("Go back"), findsOneWidget);
    // The sidebar, and its command, are gone.
    expect(inPalette("Toggle sidebar"), findsNothing);
    // Commands only: the palette searches no sessions.
    expect(find.descendant(of: palette, matching: find.text("Sessions")), findsNothing);
    expect(find.descendant(of: palette, matching: find.text("Search commands, agents and profiles")), findsOneWidget);

    await type("SIDEBAR");
    expect(find.descendant(of: palette, matching: find.text("No matches")), findsOneWidget);
    await type("GO BACK");
    expect(inPalette("Go back"), findsOneWidget);
    expect(inPalette("Settings"), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(palette, findsNothing);
    expect(backs, 0);

    // Enter runs the first command, Settings.
    await press(LogicalKeyboardKey.keyK);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(settingsOpens, 1);
    expect(palette, findsNothing);

    // A command runs from the palette, and its shortcut still works.
    await press(LogicalKeyboardKey.keyK);
    await type("go back");
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(backs, 1);
    await press(LogicalKeyboardKey.bracketLeft);
    expect(backs, 2);

    // Pull requests moved to Sesori's PRs tab, so the palette has no command.
    await press(LogicalKeyboardKey.keyK);
    await type("pull requests");
    expect(inPalette("Pull requests"), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    // Signing out takes the palette with the cockpit.
    await press(LogicalKeyboardKey.keyK);
    auth.add(const AuthGateState.signedOut());
    await tester.pumpAndSettle();
    expect(palette, findsNothing);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets("the palette lists the page's tabs, agents and profiles, best match first, on Sesori's home", (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final events = <String>[];
    DesktopCommand pageCommand(DesktopCommandSection section, String label) => DesktopCommand(
      section: section,
      label: label,
      icon: TablerRegular.point,
      shortcut: null,
      run: () => events.add(label),
    );
    final owner = _PageState();
    pageCommands.provide(
      by: owner,
      commands: () => [
        pageCommand(DesktopCommandSection.panel, "Calendar"),
        pageCommand(DesktopCommandSection.agents, "Outside help"),
        pageCommand(DesktopCommandSection.agents, "SEO"),
        pageCommand(DesktopCommandSection.profiles, "Side"),
      ],
    );
    await tester.pumpWidget(
      PregoInteractionScope(
        mode: PregoInteractionMode.pointer,
        child: app(
          state: running,
          child: shell(
            onSesoriHome: false,
            onOpenSesori: () => events.add("home"),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final palette = find.byKey(const Key("desktop-command-palette"));
    Finder inPalette(String text) => find.descendant(of: palette, matching: find.text(text));
    double top(String text) => tester.getTopLeft(inPalette(text)).dy;
    Future<void> type(String query) async {
      await tester.enterText(find.descendant(of: palette, matching: find.byType(TextField)), query);
      await tester.pumpAndSettle();
    }

    // With no query, the shell's commands lead, then the page's, each under its heading.
    await _pressShortcut(tester: tester, key: LogicalKeyboardKey.keyK);
    // Headings show in capitals.
    final headings = ["COMMANDS", "PANEL", "AGENTS", "PROFILES"];
    for (final heading in headings) {
      expect(inPalette(heading), findsOneWidget);
    }
    expect([for (final heading in headings) top(heading)], orderedEquals([...headings.map(top)]..sort()));

    // A label starting with the query leads, its section with it.
    await type("side");
    expect(inPalette("Outside help"), findsOneWidget);
    expect(top("PROFILES"), lessThan(top("AGENTS")));
    expect(inPalette("Calendar"), findsNothing);
    expect(inPalette("COMMANDS"), findsNothing);

    // Off Sesori's home, a page command goes there first.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(palette, findsNothing);
    expect(events, ["home", "Side"]);

    // Once the page releases them, the palette has only the shell's commands.
    pageCommands.release(by: owner);
    await _pressShortcut(tester: tester, key: LogicalKeyboardKey.keyK);
    expect(inPalette("AGENTS"), findsNothing);
    expect(inPalette("COMMANDS"), findsOneWidget);
  }, variant: TargetPlatformVariant.desktop());

  testWidgets("on Sesori's home, a page command runs without going there again", (tester) async {
    final events = <String>[];
    pageCommands.provide(
      by: _PageState(),
      commands: () => [
        DesktopCommand(
          section: DesktopCommandSection.agents,
          label: "SEO",
          icon: TablerRegular.point,
          shortcut: null,
          run: () => events.add("SEO"),
        ),
      ],
    );
    await tester.pumpWidget(
      PregoInteractionScope(
        mode: PregoInteractionMode.pointer,
        child: app(
          state: running,
          child: shell(onOpenSesori: () => events.add("home"), child: const SizedBox.expand()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _pressShortcut(tester: tester, key: LogicalKeyboardKey.keyK);
    await tester.enterText(find.byType(TextField), "seo");
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(events, ["SEO"]);
  }, variant: TargetPlatformVariant.desktop());

  for (final onSesoriHome in [true, false]) {
    testWidgets(
      "a page command picked after its page left does nothing${onSesoriHome ? "" : ", not even leave the page"}",
      (
        tester,
      ) async {
        final events = <String>[];
        final owner = _PageState();
        pageCommands.provide(
          by: owner,
          commands: () => [
            DesktopCommand(
              section: DesktopCommandSection.panel,
              label: "Questions",
              icon: TablerRegular.point,
              shortcut: null,
              run: () => events.add("Questions"),
            ),
          ],
        );
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: PregoInteractionMode.pointer,
            child: app(
              state: running,
              child: shell(
                onSesoriHome: onSesoriHome,
                onOpenSesori: () => events.add("home"),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _pressShortcut(tester: tester, key: LogicalKeyboardKey.keyK);
        await tester.enterText(find.byType(TextField), "questions");
        await tester.pumpAndSettle();

        // The chat leaves while the palette is open, as on a bridge disconnect.
        pageCommands.release(by: owner);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(events, isEmpty);
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant.desktop(),
    );
  }
}

/// Presses [key] with the platform's command modifier: Cmd on macOS, else Ctrl.
Future<void> _pressShortcut({required WidgetTester tester, required LogicalKeyboardKey key}) async {
  final modifier = defaultTargetPlatform == TargetPlatform.macOS
      ? LogicalKeyboardKey.metaLeft
      : LogicalKeyboardKey.controlLeft;
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(modifier);
  await tester.pumpAndSettle();
}

BridgeControlState _state({
  required BridgeProcessState processState,
  ControlRelayConnectionState relay = ControlRelayConnectionState.disconnected,
  BridgeControlActivity activity = BridgeControlActivity.idle,
  DesktopUpdateState updateState = const DesktopUpdateManagedBySystem(),
  int activeSessionCount = 0,
  int stoppingCommandCount = 0,
}) => BridgeControlState(
  stoppingCommandCount: stoppingCommandCount,
  trayAvailability: SystemTrayAvailability.available,
  activity: activity,
  statusLabel: "Bridge status",
  statusDetail: null,
  processState: processState,
  desiredState: processState is BridgeProcessStopped ? BridgeProcessDesiredState.off : BridgeProcessDesiredState.on,
  toggleTarget: BridgeProcessDesiredState.off,
  launchAtLoginEnabled: false,
  controlStatus: BridgeControlStatus(
    startup: ControlStartupState.ready,
    helperOnline: false,
    bridgeId: null,
    relay: relay,
    unhealthyPlugins: [],
    activeSessionCount: activeSessionCount,
    updateOffer: const DesktopUpdateOffer.none(),
  ),
  updateState: updateState,
  otherBridgeSurvived: false,
);

const _bundleRepairMessage =
    "The bundled bridge is missing or does not match this app. Restart Sesori after an update. "
    "If this persists, reinstall the matching desktop download.";

const _sesori = ProjectSummary(id: "project-1", name: "Sesori Desktop", path: "/work/sesori", time: null);

BridgeSummary _computer({required String id, required String name, required BridgeRegistrationStatus status}) =>
    BridgeSummary(
      id: id,
      name: name,
      hostname: name,
      platform: BridgePlatform.macos,
      status: status,
      addedAt: DateTime.utc(2026),
      lastSeenAt: null,
      kind: null,
      identityKey: null,
    );

/// A page that provides palette commands; only its identity counts.
class _PageState() extends State<StatefulWidget> {
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _MockComputerSwitchDispatcher() extends Mock implements ComputerSwitchDispatcher;

class _MockAuthGateCubit() extends MockCubit<AuthGateState> implements AuthGateCubit;

void _noOp() {}

class _MockBridgeControlCubit() extends MockCubit<BridgeControlState> implements BridgeControlCubit;
class _MockConnectionOverlayCubit() extends MockCubit<ConnectionOverlayState> implements ConnectionOverlayCubit;
class _MockLocalBridgeStartupCubit() extends MockCubit<LocalBridgeStartupState> implements LocalBridgeStartupCubit;

class _MockDesktopUpdatedNoticeCubit()
    extends MockCubit<DesktopUpdatedNoticeState>
    implements DesktopUpdatedNoticeCubit;

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit {
  @override
  Future<void> refreshWaitingCounts() async {}
}

class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

class _MockWindowHost() extends Mock implements WindowHost;
