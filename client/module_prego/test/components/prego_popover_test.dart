import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/components/menus/anchored_flat_panel.dart";
import "package:theme_prego/components/menus/more_below_fade.dart";
import "package:theme_prego/module_prego.dart";

import "../helpers/trackpad_overscroll.dart";

Widget _harness({
  required PregoPopoverContentBuilder contentBuilder,
  // ignore: no_slop_linter/prefer_required_named_parameters, most cases open a content-sized popover in the middle
  Alignment alignment = Alignment.center,
  // ignore: no_slop_linter/prefer_required_named_parameters, most cases open a content-sized popover in the middle
  double? popoverMaxHeight,
  // ignore: no_slop_linter/prefer_required_named_parameters, most cases open a content-sized popover in the middle
  bool contentScrolls = false,
}) {
  return MaterialApp(
    theme: ThemeData(extensions: [PregoDesignSystem.light]),
    home: Scaffold(
      body: Align(
        alignment: alignment,
        child: PregoPopover(
          popoverMaxHeight: popoverMaxHeight,
          contentScrolls: contentScrolls,
          onClosed: null,
          triggerBuilder: (context, toggle) => IconButton(
            onPressed: toggle,
            icon: const Icon(Icons.more_horiz),
          ),
          contentBuilder: contentBuilder,
        ),
      ),
    ),
  );
}

Widget _rows(BuildContext context, VoidCallback close) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [for (var i = 0; i < 40; i++) const SizedBox(height: 60, child: Text("row"))],
);

double _fadeOpacity({required WidgetTester tester}) => tester
    .widget<AnimatedOpacity>(find.descendant(of: find.byType(MoreBelowFade), matching: find.byType(AnimatedOpacity)))
    .opacity;

Rect _panel({required WidgetTester tester}) =>
    tester.getRect(find.descendant(of: find.byType(AnchoredFlatPanel), matching: find.byType(Material)).first);

Rect _trigger({required WidgetTester tester}) => tester.getRect(find.byType(IconButton));

void _useSmallPhone({required WidgetTester tester}) {
  tester.view.physicalSize = const Size(375, 667);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

// Free-form content with its own dismiss affordance — the case a menu can't
// express and that motivates PregoPopover over PregoAnchorMenu.
Widget _bodyWithClose(BuildContext context, VoidCallback close) => Padding(
  padding: const EdgeInsets.all(16),
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text("Popover body"),
      TextButton(onPressed: close, child: const Text("Done")),
    ],
  ),
);

// PregoPopover renders the same flat, `cue`-sprung Material bubble on every
// platform, so the behaviour is asserted across both Android and Apple.
const _everyPlatform = TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS});

void main() {
  testWidgets("opens flat content and closes via the content's close callback", (tester) async {
    await tester.pumpWidget(_harness(contentBuilder: _bodyWithClose));

    // Content stays hidden until the trigger is tapped.
    expect(find.text("Popover body"), findsNothing);

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    expect(find.text("Popover body"), findsOneWidget);

    // The content's own affordance dismisses the bubble via `close`.
    await tester.tap(find.text("Done"));
    await tester.pumpAndSettle();
    expect(find.text("Popover body"), findsNothing);
  }, variant: _everyPlatform);

  testWidgets("scrolls overflowing content instead of overflowing the bubble", (tester) async {
    // A column taller than the room beside the trigger. Without the panel owning
    // a scroll view this overflows (a RenderFlex error); the panel must cap the
    // height and scroll the content instead.
    await tester.pumpWidget(_harness(contentBuilder: _rows));

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();

    // No overflow was thrown, and the content rides the panel's scroll view.
    expect(tester.takeException(), isNull);
    expect(find.byType(PregoSingleChildScrollView), findsOneWidget);
  }, variant: _everyPlatform);

  testWidgets("a long popover fades its last row while more follows, and shows it whole at the end", (tester) async {
    await tester.pumpWidget(_harness(contentBuilder: _rows));
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    expect(_fadeOpacity(tester: tester), 1);

    await tester.drag(find.byType(PregoSingleChildScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(_fadeOpacity(tester: tester), 1);

    await tester.drag(find.byType(PregoSingleChildScrollView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(_fadeOpacity(tester: tester), 0);
  });

  testWidgets("a popover that fits has no fade", (tester) async {
    await tester.pumpWidget(_harness(contentBuilder: _bodyWithClose));
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    expect(_fadeOpacity(tester: tester), 0);
  });

  testWidgets("opens and closes at once under reduced motion", (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(_harness(contentBuilder: _bodyWithClose));

    // One frame after the tap, not a spring's worth.
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text("Popover body"), findsOneWidget);
    // Already at rest: fully opaque, and where it settles.
    final shown = _panel(tester: tester);
    final fades = tester.widgetList<Opacity>(
      find.ancestor(of: find.text("Popover body"), matching: find.byType(Opacity)),
    );
    expect(fades.every((fade) => fade.opacity == 1), isTrue);
    await tester.pumpAndSettle();
    expect(_panel(tester: tester), shown);

    await tester.tap(find.text("Done"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text("Popover body"), findsNothing);
  });

  testWidgets("dismisses on an outside tap", (tester) async {
    await tester.pumpWidget(
      _harness(
        contentBuilder: (context, close) => const Padding(
          padding: EdgeInsets.all(16),
          child: Text("Tap outside me"),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    expect(find.text("Tap outside me"), findsOneWidget);

    // The transparent barrier closes the popover.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text("Tap outside me"), findsNothing);
  }, variant: _everyPlatform);

  testWidgets("hands content that scrolls itself the capped height", (tester) async {
    await tester.pumpWidget(
      _harness(
        popoverMaxHeight: 200,
        contentScrolls: true,
        contentBuilder: (context, close) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Pinned"),
            Flexible(
              child: ListView(shrinkWrap: true, children: [for (var i = 0; i < 40; i++) Text("item $i")]),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(PregoSingleChildScrollView), findsNothing);
    expect(_panel(tester: tester).height, 200);
    expect(find.text("Pinned"), findsOneWidget);
  });

  testWidgets("stays above a trigger that the keyboard lifts after it opens", (tester) async {
    _useSmallPhone(tester: tester);
    await tester.pumpWidget(
      _harness(alignment: Alignment.bottomCenter, popoverMaxHeight: 360, contentBuilder: _rows),
    );
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();
    expect(_panel(tester: tester).height, 360);

    // A search field inside the popover raises the keyboard, and the page
    // underneath carries the trigger up with it.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    final trigger = _trigger(tester: tester);
    final panel = _panel(tester: tester);
    expect(trigger.bottom, 367);
    expect(panel.top, greaterThanOrEqualTo(12));
    expect(panel.bottom, lessThanOrEqualTo(trigger.top));
  });

  testWidgets("keeps inside the window edges beside a corner trigger", (tester) async {
    _useSmallPhone(tester: tester);
    await tester.pumpWidget(_harness(alignment: Alignment.topRight, contentBuilder: _bodyWithClose));
    await tester.tap(find.byIcon(Icons.more_horiz));
    await tester.pumpAndSettle();

    final panel = _panel(tester: tester);
    expect(panel.right, lessThanOrEqualTo(375 - 12));
    expect(panel.top, greaterThanOrEqualTo(_trigger(tester: tester).bottom));
  });

  testWidgets(
    "a trackpad overscroll stretches steadily while buttons slide under a resting cursor",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      await tester.pumpWidget(
        PregoInteractionScope(
          mode: PregoInteractionMode.pointer,
          child: _harness(
            popoverMaxHeight: 300,
            contentBuilder: (context, close) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < 20; index++)
                  PregoButtonsSolid(
                    label: "Option $index",
                    hierarchy: PregoButtonsSolidHierarchy.secondary,
                    size: PregoButtonsSolidSize.md,
                    fullWidth: true,
                    onPressed: () {},
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await expectSteadyTrackpadOverscroll(tester: tester, target: find.text("Option 19"));
    },
  );
}
