import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

Widget _harness({required Widget child, bool disableAnimations = false}) {
  return MaterialApp(
    theme: ThemeData(extensions: [PregoDesignSystem.light]),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
      child: child ?? fail("MaterialApp gave the builder no child"),
    ),
    home: Scaffold(body: Center(child: child)),
  );
}

Widget _button({required VoidCallback? onTap}) {
  return PregoTappable.stateAware(
    onTap: onTap,
    borderRadius: BorderRadius.circular(22),
    childBuilder: ({required Set<WidgetState> state}) => SizedBox(
      width: 100,
      height: 44,
      child: Center(child: Text(state.contains(WidgetState.disabled) ? "Disabled" : "Ready")),
    ),
    containerBuilder: ({required Widget child, required Set<WidgetState> state}) => ColoredBox(
      key: const ValueKey("press-fill"),
      color: state.contains(WidgetState.pressed) ? Colors.blue : Colors.transparent,
      child: child,
    ),
  );
}

double _scale({required WidgetTester tester}) {
  final transform = tester.widget<Transform>(
    find.descendant(of: find.byType(PregoTappable), matching: find.byType(Transform)).first,
  );
  return transform.transform.entry(0, 0);
}

/// The tap handlers wired anywhere in the tappable [of] finds.
List<Object> _tapHandlers({required WidgetTester tester, required Finder of}) => [
  for (final detector in tester.widgetList<GestureDetector>(
    find.descendant(of: of, matching: find.byType(GestureDetector)),
  ))
    ...[detector.onTap, detector.onTapDown, detector.onTapUp].nonNulls,
];

Color _pressColor({required WidgetTester tester}) =>
    tester.widget<ColoredBox>(find.byKey(const ValueKey("press-fill"))).color;

void main() {
  testWidgets("iOS loading preserves the active press until it settles at rest", (tester) async {
    var loading = false;
    var calls = 0;
    await tester.pumpWidget(
      _harness(
        child: StatefulBuilder(
          builder: (context, setState) => PregoButtonsSolid(
            label: "Send",
            hierarchy: .primary,
            size: .md,
            isLoading: loading,
            onPressed: () => setState(() {
              calls++;
              loading = true;
            }),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(tester.getCenter(find.byType(PregoTappable)));
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 300));
    final heldScale = _scale(tester: tester);
    expect(heldScale, greaterThan(1));

    await gesture.up();
    await tester.pump();
    expect(calls, 1);
    expect(loading, isTrue);
    expect(_scale(tester: tester), moreOrLessEquals(heldScale));

    await tester.pump(const Duration(milliseconds: 75));
    expect(_scale(tester: tester), greaterThan(1));
    expect(_scale(tester: tester), lessThan(heldScale));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_scale(tester: tester), 1);

    await tester.tap(find.byType(PregoTappable));
    expect(calls, 1);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets("disabling a held iOS control cancels the press and remains inert", (tester) async {
    var calls = 0;
    void onTap() => calls++;
    await tester.pumpWidget(_harness(child: _button(onTap: onTap)));
    final gesture = await tester.startGesture(tester.getCenter(find.byType(PregoTappable)));
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_scale(tester: tester), greaterThan(1));

    await tester.pumpWidget(_harness(child: _button(onTap: null)));
    expect(find.text("Disabled"), findsOneWidget);
    expect(_pressColor(tester: tester), Colors.transparent);
    await tester.pump(const Duration(milliseconds: 160));
    await gesture.up();
    await tester.pump();
    expect(_scale(tester: tester), 1);
    expect(calls, 0);
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(_harness(child: _button(onTap: onTap)));
    await tester.tap(find.byType(PregoTappable));
    await tester.pumpAndSettle();
    expect(find.text("Ready"), findsOneWidget);
    expect(calls, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets("removing a held iOS control drops the press", (tester) async {
    var calls = 0;
    await tester.pumpWidget(_harness(child: _button(onTap: () => calls++)));
    final gesture = await tester.startGesture(tester.getCenter(find.byType(PregoTappable)));
    await tester.pump(const Duration(milliseconds: 110));
    expect(_pressColor(tester: tester), Colors.blue);

    await tester.pumpWidget(_harness(child: const SizedBox()));
    expect(tester.takeException(), isNull);
    await gesture.up();
    await tester.pump();
    expect(calls, 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  for (final useIosPreference in [true, false]) {
    testWidgets(
      "${useIosPreference ? 'iOS Reduce Motion' : 'MediaQuery disableAnimations'} keeps static press feedback",
      (tester) async {
        if (useIosPreference) {
          tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
            reduceMotion: true,
          );
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        }
        var calls = 0;
        await tester.pumpWidget(
          _harness(
            disableAnimations: !useIosPreference,
            child: _button(onTap: () => calls++),
          ),
        );
        final gesture = await tester.startGesture(tester.getCenter(find.byType(PregoTappable)));
        await tester.pump(const Duration(milliseconds: 110));
        await tester.pump(const Duration(milliseconds: 160));
        expect(_scale(tester: tester), 1);
        expect(_pressColor(tester: tester), Colors.blue);
        expect(tester.hasRunningAnimations, isFalse);

        await gesture.up();
        await tester.pump();
        expect(calls, 1);
        expect(_scale(tester: tester), 1);
        expect(_pressColor(tester: tester), Colors.transparent);
        expect(tester.hasRunningAnimations, isFalse);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  testWidgets("enabling Reduce Motion mid-press restores the resting scale on release", (tester) async {
    await tester.pumpWidget(_harness(child: _button(onTap: () {})));
    final gesture = await tester.startGesture(tester.getCenter(find.byType(PregoTappable)));
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 80));
    expect(_scale(tester: tester), greaterThan(1));

    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await gesture.up();
    await tester.pump();
    expect(_scale(tester: tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets("non-iOS disabled controls stay static and enabled taps activate", (tester) async {
    await tester.pumpWidget(_harness(child: _button(onTap: null)));
    expect(find.text("Disabled"), findsOneWidget);
    expect(_tapHandlers(tester: tester, of: find.byType(PregoTappable)), isEmpty);
    expect(find.descendant(of: find.byType(PregoTappable), matching: find.byType(Transform)), findsNothing);

    var calls = 0;
    await tester.pumpWidget(_harness(child: _button(onTap: () => calls++)));
    await tester.tap(find.byType(PregoTappable));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.descendant(of: find.byType(PregoTappable), matching: find.byType(Transform)), findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.macOS}));

  Widget small({required VoidCallback? onTap}) => PregoTappable(
    key: const ValueKey("small"),
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    containerBuilder: (child) => child,
    child: const SizedBox(key: ValueKey("small-content"), width: 60, height: 20),
  );

  testWidgets("a small tappable gets a 44 pt hit area with the click cursor, and taps once", (tester) async {
    var calls = 0;
    await tester.pumpWidget(_harness(child: small(onTap: () => calls++)));
    await tester.pumpAndSettle();

    final area = tester.getRect(find.byKey(const ValueKey("small")));
    expect(area.size, const Size(60, 44));
    // The control keeps its own size, centred in the area.
    expect(tester.getRect(find.byKey(const ValueKey("small-content"))).center, area.center);

    // The margin above the control as drawn.
    final margin = area.topCenter + const Offset(0, 2);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse, pointer: 1);
    await mouse.addPointer(location: margin);
    await tester.pump();
    expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1), SystemMouseCursors.click);
    await mouse.removePointer();

    await tester.tapAt(margin);
    await tester.pumpAndSettle();
    expect(calls, 1);
    await tester.tapAt(area.center);
    await tester.pumpAndSettle();
    expect(calls, 2);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android, TargetPlatform.macOS}));

  testWidgets("a disabled small tappable keeps the area but takes no tap", (tester) async {
    await tester.pumpWidget(_harness(child: small(onTap: null)));
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byKey(const ValueKey("small"))), const Size(60, 44));
    expect(_tapHandlers(tester: tester, of: find.byKey(const ValueKey("small"))), isEmpty);
    await tester.tapAt(tester.getRect(find.byKey(const ValueKey("small"))).topCenter + const Offset(0, 2));
    await tester.pumpAndSettle();
  });

  testWidgets("tight constraints pass through, so a stretched tappable still fills them", (tester) async {
    await tester.pumpWidget(
      _harness(
        child: SizedBox(
          width: 200,
          height: 30,
          child: PregoTappable(
            key: const ValueKey("tight"),
            onTap: () {},
            borderRadius: BorderRadius.zero,
            containerBuilder: (child) => child,
            child: const SizedBox.expand(key: ValueKey("tight-content")),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byKey(const ValueKey("tight-content"))), const Size(200, 30));
  });

  testWidgets("overhanging tappables keep their pitch and split the gap between them", (tester) async {
    final taps = <String>[];
    Widget action(String name) => PregoHitAreaOverhang(
      width: 32,
      reachStart: 4,
      reachEnd: 4,
      child: PregoTappable(
        key: ValueKey(name),
        onTap: () => taps.add(name),
        borderRadius: BorderRadius.circular(4),
        containerBuilder: (child) => child,
        child: const SizedBox.square(dimension: 32),
      ),
    );
    await tester.pumpWidget(
      _harness(
        child: Row(
          key: const ValueKey("row"),
          mainAxisSize: MainAxisSize.min,
          children: [action("first"), const SizedBox(width: 8), action("second")],
        ),
      ),
    );

    final row = tester.getRect(find.byKey(const ValueKey("row")));
    // Two 32pt slots and the 8pt gap, as designed.
    expect(row.width, 72);
    expect(tester.getSize(find.byKey(const ValueKey("first"))), const Size.square(PregoTappable.minHitSize));

    // Each area reaches only half the 8pt gap, so the nearer button takes the tap.
    await tester.tapAt(row.centerLeft + const Offset(35, 0));
    await tester.tapAt(row.centerLeft + const Offset(37, 0));
    await tester.pumpAndSettle();
    expect(taps, ["first", "second"]);
  });

  testWidgets("a press in the margin gets the same press feedback as one on the control", (tester) async {
    var calls = 0;
    await tester.pumpWidget(_harness(child: small(onTap: () => calls++)));
    await tester.pumpAndSettle();

    final margin = tester.getRect(find.byKey(const ValueKey("small"))).topCenter + const Offset(0, 2);
    final gesture = await tester.startGesture(margin);
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_scale(tester: tester), greaterThan(1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(calls, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
