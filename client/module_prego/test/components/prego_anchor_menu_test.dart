import "package:flutter/gestures.dart" show PointerDeviceKind, kSecondaryButton;
import "package:flutter_test/flutter_test.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/menus/anchored_flat_panel.dart";
import "package:theme_prego/components/menus/anchored_spotlight_backdrop.dart";
import "package:theme_prego/components/menus/more_below_fade.dart";
import "package:theme_prego/module_prego.dart";

Widget _harness(
  List<PregoMenuEntry> entries, {
  bool flat = false,
  bool reverseScroll = false,
  PregoMenuSpotlight? spotlight,
  double? maxHeight,
}) {
  return MaterialApp(
    theme: ThemeData(extensions: [PregoDesignSystem.light]),
    home: Scaffold(
      body: Center(
        child: PregoAnchorMenu(
          menuWidth: 240,
          menuMaxHeight: maxHeight,
          flat: flat,
          reverseScroll: reverseScroll,
          spotlight: spotlight,
          entriesBuilder: () => entries,
          triggerBuilder: (context, toggle) => ElevatedButton(
            onPressed: toggle,
            child: const Text("Open"),
          ),
        ),
      ),
    ),
  );
}

/// The rows of an agent picker — the shape that broke: a heading, then several
/// rows carrying both a title and a subtitle.
List<PregoMenuEntry> _agentEntries(List<String> names, {void Function(String name)? onTap}) => [
  const PregoMenuLabel(text: "Agent"),
  for (final name in names)
    PregoMenuItem(
      title: name,
      subtitle: "The $name agent, described at some length",
      isSelected: name == names.last,
      shortcutLabel: null,
      onTap: () => onTap?.call(name),
    ),
];

/// Where an open glass menu should sit across a wide trigger: centred on it, or
/// pushed in from the screen edge it would cross, onto the 12 pt screen padding.
enum _GlassAlign() {
  leftMargin,
  centred,
  rightMargin,
}

/// The scroll position of the open glass popup.
ScrollPosition _popupScroll(WidgetTester tester) => tester.state<ScrollableState>(find.byType(Scrollable)).position;

/// The open flat panel's spring on the current frame: its opacity, the point it scales about, how far it has scaled
/// and slid, where layout put it, and where it paints.
({double opacity, Alignment origin, double scale, double slide, Rect laidOut, Rect painted}) _flatSpring(
  WidgetTester tester,
) {
  final bubble = find.descendant(of: find.byType(AnchoredFlatPanel), matching: find.byType(FadeTransition)).first;
  final scale = tester.widget<ScaleTransition>(
    find.descendant(of: bubble, matching: find.byType(ScaleTransition)).first,
  );
  final slide = tester.widget<SlideTransition>(
    find.descendant(of: bubble, matching: find.byType(SlideTransition)).first,
  );
  return (
    opacity: tester.widget<FadeTransition>(bubble).opacity.value,
    origin: scale.alignment,
    scale: scale.scale.value,
    slide: slide.position.value.dy,
    laidOut: tester.getRect(bubble),
    painted: tester.getRect(find.descendant(of: bubble, matching: find.byType(Material)).first),
  );
}

/// Pumps the flat panel just opened through its first frames and checks that it springs out of its [origin] point,
/// which layout puts [at] the trigger from the first frame. That first frame, which measures the panel, is never
/// painted; the first painted one already scales about [origin], without restarting the spring; and mid-spring the
/// panel is still smaller, pinned at [origin] across and short of its spot on the trigger's side.
Future<void> _expectSpringsOutOf(
  WidgetTester tester, {
  required Alignment origin,
  required Offset at,
  required double scaleFrom,
  required double slideShare,
}) async {
  await tester.pump();
  var spring = _flatSpring(tester);
  expect(spring.opacity, 0);
  expect(origin.withinRect(spring.laidOut), at);

  await tester.pump(const Duration(milliseconds: 16));
  spring = _flatSpring(tester);
  expect(spring.opacity, greaterThan(0));
  expect(origin.withinRect(spring.laidOut), at);
  expect(spring.origin, origin);
  // The scale and the slide share one progress, starting where the origin says.
  final progress = (spring.scale - scaleFrom) / (1 - scaleFrom);
  expect(progress, inExclusiveRange(0, 1));
  expect(spring.slide, moreOrLessEquals(slideShare * origin.y * (1 - progress), epsilon: 1e-6));

  await tester.pump(const Duration(milliseconds: 50));
  spring = _flatSpring(tester);
  expect(spring.scale, lessThan(1));
  expect(spring.painted.width, lessThan(spring.laidOut.width));
  final settled = origin.withinRect(spring.laidOut);
  final painted = origin.withinRect(spring.painted);
  expect(painted.dx, moreOrLessEquals(settled.dx));
  expect(painted.dy - settled.dy, origin.y < 0 ? lessThan(0) : greaterThan(0));
}

void main() {
  group("Android (flat) path", () {
    testWidgets("opens a flat menu, runs the tap callback, and dismisses", (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _harness([
          const PregoMenuLabel(text: "Section"),
          PregoMenuItem(
            title: "Alpha",
            subtitle: "first",
            isSelected: false,
            shortcutLabel: null,
            leadingIcon: Icons.mail_outline,
            onTap: () => taps++,
          ),
          const PregoMenuDivider(),
          PregoMenuItem(title: "Beta", subtitle: null, isSelected: true, shortcutLabel: null, onTap: () {}),
        ]),
      );

      // The glass widget is never built on Android.
      expect(find.byType(GlassMenu), findsNothing);
      expect(find.text("SECTION"), findsNothing);

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      // Label (uppercased, matching the glass path) + flat (InkWell) rows show.
      expect(find.text("SECTION"), findsOneWidget);
      expect(find.widgetWithText(InkWell, "Alpha"), findsOneWidget);
      expect(find.widgetWithText(InkWell, "Beta"), findsOneWidget);
      // The optional leading icon renders on the flat row.
      expect(find.widgetWithIcon(InkWell, Icons.mail_outline), findsOneWidget);

      await tester.tap(find.widgetWithText(InkWell, "Alpha"));
      await tester.pumpAndSettle();

      expect(taps, 1);
      // Selecting an item closes the menu.
      expect(find.text("Alpha"), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets("reverse scrolling opens at the last entries without reordering rows", (tester) async {
      await tester.pumpWidget(
        _harness(
          [
            for (final name in ["First", "Second", "Third", "Last"])
              PregoMenuItem(title: name, subtitle: null, isSelected: false, shortcutLabel: null, onTap: () {}),
          ],
          flat: true,
          reverseScroll: true,
          maxHeight: 120,
        ),
      );
      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      final first = find.widgetWithText(InkWell, "First");
      final last = find.widgetWithText(InkWell, "Last");
      expect(last.hitTestable(), findsOneWidget);
      expect(first.hitTestable(), findsNothing);
      expect(tester.getTopLeft(first).dy, lessThan(tester.getTopLeft(last).dy));
      final fade = find.descendant(of: find.byType(MoreBelowFade), matching: find.byType(AnimatedOpacity));
      expect(tester.widget<AnimatedOpacity>(fade).opacity, 0);
      await tester.drag(find.byType(PregoSingleChildScrollView), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(first.hitTestable(), findsOneWidget);
      expect(tester.widget<AnimatedOpacity>(fade).opacity, 1);
    });

    test("flat-only behavior rejects the glass path", () {
      expect(
        () => PregoAnchorMenu(
          reverseScroll: true,
          entriesBuilder: () => [],
          triggerBuilder: (context, toggle) => const SizedBox.shrink(),
        ),
        throwsAssertionError,
      );
      expect(
        () => PregoAnchorMenu(
          placement: PregoMenuPlacement.belowRightAligned,
          entriesBuilder: () => [],
          triggerBuilder: (context, toggle) => const SizedBox.shrink(),
        ),
        throwsAssertionError,
      );
    });

    group("right-aligned below the trigger", () {
      Widget aligned({required Alignment alignment}) => MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: Scaffold(
          body: Align(
            alignment: alignment,
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: PregoAnchorMenu(
                flat: true,
                placement: PregoMenuPlacement.belowRightAligned,
                menuWidth: 200,
                entriesBuilder: () => [
                  PregoMenuItem(title: "Rename", subtitle: null, isSelected: false, shortcutLabel: null, onTap: () {}),
                  PregoMenuItem(title: "Hide", subtitle: null, isSelected: false, shortcutLabel: null, onTap: () {}),
                ],
                triggerBuilder: (context, toggle) => IconButton(onPressed: toggle, icon: const Icon(Icons.more_horiz)),
              ),
            ),
          ),
        ),
      );
      final panel = find.descendant(of: find.byType(AnchoredFlatPanel), matching: find.byType(Material)).first;

      testWidgets("drops below while it fits, even with more room above", (tester) async {
        await tester.pumpWidget(aligned(alignment: const Alignment(1, 0.4)));
        await tester.tap(find.byType(IconButton));
        await tester.pumpAndSettle();

        final trigger = tester.getRect(find.byType(IconButton));
        expect(tester.getRect(panel).topRight, trigger.bottomRight + const Offset(0, 8));
      });

      testWidgets("flips above only when it does not fit below", (tester) async {
        await tester.pumpWidget(aligned(alignment: Alignment.bottomRight));
        await tester.tap(find.byType(IconButton));
        await tester.pumpAndSettle();

        final trigger = tester.getRect(find.byType(IconButton));
        expect(tester.getRect(panel).bottomRight, trigger.topRight - const Offset(0, 8));
      });

      testWidgets("grows down out of the ⋯", (tester) async {
        await tester.pumpWidget(aligned(alignment: const Alignment(1, 0.4)));
        final trigger = tester.getRect(find.byType(IconButton));
        await tester.tap(find.byType(IconButton));

        await _expectSpringsOutOf(
          tester,
          origin: Alignment.topRight,
          at: trigger.bottomRight + const Offset(0, 8),
          scaleFrom: 0.96,
          slideShare: 0.06,
        );
      });

      testWidgets("grows up out of the ⋯ when it flips above", (tester) async {
        await tester.pumpWidget(aligned(alignment: Alignment.bottomRight));
        final trigger = tester.getRect(find.byType(IconButton));
        await tester.tap(find.byType(IconButton));

        await _expectSpringsOutOf(
          tester,
          origin: Alignment.bottomRight,
          at: trigger.topRight - const Offset(0, 8),
          scaleFrom: 0.96,
          slideShare: 0.06,
        );
      });

      testWidgets("only fades in under reduced motion, full size and in place from the start", (tester) async {
        // Above the app, so the popup route sees it too.
        await tester.pumpWidget(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: aligned(alignment: Alignment.bottomRight),
            ),
          ),
        );
        final trigger = tester.getRect(find.byType(IconButton));
        await tester.tap(find.byType(IconButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final bubble = find.descendant(of: find.byType(AnchoredFlatPanel), matching: find.byType(FadeTransition)).first;
        expect(tester.widget<FadeTransition>(bubble).opacity.value, inExclusiveRange(0, 1));
        expect(tester.getRect(panel), tester.getRect(bubble));
        expect(tester.getRect(panel).bottomRight, trigger.topRight - const Offset(0, 8));
      });
    });

    testWidgets("first and last item highlights reach the panel edges", (tester) async {
      await tester.pumpWidget(
        _harness([
          PregoMenuItem(title: "Alpha", subtitle: null, isSelected: false, shortcutLabel: null, onTap: () {}),
          PregoMenuItem(title: "Beta", subtitle: null, isSelected: false, shortcutLabel: null, onTap: () {}),
        ], flat: true),
      );

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      final panelRect = tester.getRect(find.byType(PregoSingleChildScrollView));
      final firstItem = find.widgetWithText(InkWell, "Alpha");
      final lastItem = find.widgetWithText(InkWell, "Beta");
      final firstItemRect = tester.getRect(firstItem);
      final lastItemRect = tester.getRect(lastItem);

      expect(firstItemRect.top, panelRect.top);
      expect(lastItemRect.bottom, panelRect.bottom);
      expect(tester.widget<InkWell>(firstItem).borderRadius, BorderRadius.zero);
      expect(tester.widget<InkWell>(lastItem).borderRadius, BorderRadius.zero);
    });

    testWidgets("a status row leads its subtitle with the status dot and reaches the panel edges", (tester) async {
      await tester.pumpWidget(
        _harness([
          PregoMenuStatusItem(
            key: null,
            title: "Studio Mac",
            status: const PregoStatusLabel(
              status: PregoNavStatus.online,
              text: "Online",
              style: null,
              maxLines: 1,
            ),
            leadingIcon: TablerRegular.brand_apple,
            isSelected: false,
            onTap: () {},
            trailing: null,
          ),
        ], flat: true),
      );

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      final row = find.widgetWithText(InkWell, "Studio Mac");
      expect(
        find.descendant(of: row, matching: find.widgetWithText(PregoStatusLabel, "Online")),
        findsOneWidget,
      );
      final panelRect = tester.getRect(find.byType(PregoSingleChildScrollView));
      expect(tester.getRect(row).top, panelRect.top);
      expect(tester.getRect(row).bottom, panelRect.bottom);
    });

    testWidgets("custom entries keep the original inset at panel edges", (tester) async {
      await tester.pumpWidget(
        _harness([
          PregoMenuCustom(
            height: 12,
            builder: (context, close) => const SizedBox(key: ValueKey("first-custom"), height: 12),
          ),
          PregoMenuItem(title: "Alpha", subtitle: null, isSelected: false, shortcutLabel: null, onTap: () {}),
          PregoMenuCustom(
            height: 12,
            builder: (context, close) => const SizedBox(key: ValueKey("last-custom"), height: 12),
          ),
        ], flat: true),
      );

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      final panelRect = tester.getRect(find.byType(PregoSingleChildScrollView));
      final firstCustomRect = tester.getRect(find.byKey(const ValueKey("first-custom")));
      final lastCustomRect = tester.getRect(find.byKey(const ValueKey("last-custom")));

      expect(firstCustomRect.top - panelRect.top, 6);
      expect(panelRect.bottom - lastCustomRect.bottom, 6);
    });

    testWidgets("a custom entry can close the menu via its close callback", (tester) async {
      await tester.pumpWidget(
        _harness([
          PregoMenuCustom(
            height: 48,
            builder: (context, close) => TextButton(onPressed: close, child: const Text("Dismiss")),
          ),
          PregoMenuItem(title: "Alpha", subtitle: null, isSelected: false, shortcutLabel: null, onTap: () {}),
        ]),
      );

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();
      expect(find.text("Dismiss"), findsOneWidget);

      await tester.tap(find.text("Dismiss"));
      await tester.pumpAndSettle();
      // The menu (and its custom row) is gone.
      expect(find.text("Dismiss"), findsNothing);
      expect(find.widgetWithText(InkWell, "Alpha"), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets("clamps the menu width to the padded viewport on a narrow screen", (tester) async {
      // A menuWidth (320) wider than the 320dp viewport minus its 12+12 padding
      // must be shrunk to fit (→ 296), not just repositioned, or it overflows the
      // screen edge. Size the whole window so the dialog route sees the narrow
      // MediaQuery (it is pushed on the root navigator, above any local override).
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: Scaffold(
            body: Center(
              child: PregoAnchorMenu(
                menuWidth: 320,
                menuScreenPadding: const EdgeInsets.all(12),
                entriesBuilder: () => [
                  PregoMenuItem(title: "Alpha", subtitle: null, isSelected: false, shortcutLabel: null, onTap: () {}),
                ],
                triggerBuilder: (context, toggle) => ElevatedButton(
                  onPressed: toggle,
                  child: const Text("Open"),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(PregoSingleChildScrollView)).width, lessThanOrEqualTo(296.0));
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  });

  group("Apple (glass) path", () {
    testWidgets("nested overlays anchor glass locally and custom entries still dismiss", (tester) async {
      // The default 800x600 test screen, the 12 pt menuScreenPadding default,
      // and an explicit menuWidth. Since liquid_glass_widgets 1.18, GlassMenu
      // centres its menu over a wide trigger (the "Open" button is) and clamps
      // it to the screen padding; a trigger near the bottom flips the menu up.
      const screenWidth = 800.0;
      const margin = 12.0;
      const menuWidth = 240.0;
      // Each inset moves the nested Overlay, and so the trigger at (40, 60) in
      // it, on screen. The menu must follow the trigger's on-screen position.
      final cases = <({Offset inset, _GlassAlign align, bool flipsUp})>[
        (inset: Offset.zero, align: _GlassAlign.leftMargin, flipsUp: false),
        (inset: const Offset(120, 80), align: _GlassAlign.centred, flipsUp: false),
        (inset: const Offset(600, 80), align: _GlassAlign.rightMargin, flipsUp: false),
        (inset: const Offset(120, 440), align: _GlassAlign.centred, flipsUp: true),
      ];
      for (final (:inset, :align, :flipsUp) in cases) {
        final reason = "inset $inset: ${align.name}${flipsUp ? ", flipped up" : ""}";
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(inset),
            theme: ThemeData(extensions: [PregoDesignSystem.light]),
            home: Scaffold(
              body: Padding(
                padding: EdgeInsets.only(left: inset.dx, top: inset.dy),
                child: Overlay(
                  initialEntries: [
                    OverlayEntry(
                      builder: (context) => Stack(
                        children: [
                          Positioned(
                            left: 40,
                            top: 60,
                            child: PregoAnchorMenu(
                              menuWidth: menuWidth,
                              menuMaxHeight: 120,
                              entriesBuilder: () => [
                                PregoMenuCustom(
                                  height: 48,
                                  builder: (context, close) => TextButton(
                                    onPressed: close,
                                    child: const Text("Close custom"),
                                  ),
                                ),
                                ..._agentEntries(["Alpha", "Beta", "Gamma"]),
                              ],
                              triggerBuilder: (context, toggle) => ElevatedButton(
                                onPressed: toggle,
                                child: const Text("Open"),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final trigger = tester.getRect(find.byType(ElevatedButton));
        final menu = tester.widget<GlassMenu>(find.byType(GlassMenu));
        expect(menu.glowOnTapOnly, isTrue);
        await tester.tap(find.text("Open"));
        await tester.pumpAndSettle();

        // The scroll view sits centred in the menu, so its centre is the menu's.
        final rows = tester.getRect(find.byType(SingleChildScrollView));
        final menuLeft = rows.center.dx - menuWidth / 2;
        final menuRight = rows.center.dx + menuWidth / 2;
        expect(menuLeft, greaterThanOrEqualTo(margin - 0.01), reason: reason);
        expect(menuRight, lessThanOrEqualTo(screenWidth - margin + 0.01), reason: reason);
        switch (align) {
          case _GlassAlign.leftMargin:
            expect(menuLeft, closeTo(margin, 0.01), reason: reason);
            expect(rows.center.dx, greaterThan(trigger.center.dx), reason: reason);
          case _GlassAlign.centred:
            expect(rows.center.dx, closeTo(trigger.center.dx, 0.01), reason: reason);
          case _GlassAlign.rightMargin:
            expect(menuRight, closeTo(screenWidth - margin, 0.01), reason: reason);
            expect(rows.center.dx, lessThan(trigger.center.dx), reason: reason);
        }
        if (flipsUp) {
          // Too close to the bottom to open downward: it grows up from the
          // trigger's bottom edge instead.
          expect(rows.bottom, closeTo(trigger.bottom, 0.01), reason: reason);
          expect(rows.top, lessThan(trigger.top), reason: reason);
        } else {
          expect(rows.top, closeTo(trigger.top, 0.01), reason: reason);
        }
        expect(_popupScroll(tester).maxScrollExtent, greaterThan(0));

        await tester.tap(find.text("Close custom"));
        await tester.pumpAndSettle();
        expect(find.text("Close custom"), findsNothing);
      }
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.macOS}));

    testWidgets("renders a GlassMenu and routes item taps", (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _harness([
          const PregoMenuLabel(text: "Section"),
          PregoMenuItem(
            title: "Alpha",
            subtitle: "first",
            isSelected: false,
            shortcutLabel: null,
            leadingIcon: Icons.mail_outline,
            onTap: () => taps++,
          ),
        ]),
      );

      // The glass popup is used on Apple platforms (no flat InkWell rows).
      expect(find.byType(GlassMenu), findsOneWidget);

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(GlassMenuItem, "Alpha"), findsOneWidget);
      // The optional leading icon renders on the glass item.
      expect(find.widgetWithIcon(GlassMenuItem, Icons.mail_outline), findsOneWidget);

      await tester.tap(find.widgetWithText(GlassMenuItem, "Alpha"));
      await tester.pumpAndSettle();

      expect(taps, 1);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("flat: true forces the flat path even on Apple", (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _harness(
          flat: true,
          [
            PregoMenuItem(
              title: "Alpha",
              subtitle: null,
              isSelected: false,
              shortcutLabel: null,
              leadingIcon: Icons.mail_outline,
              onTap: () => taps++,
            ),
          ],
        ),
      );

      // With the flat override the glass popup is never built, even on iOS.
      expect(find.byType(GlassMenu), findsNothing);

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      // Flat (InkWell) row with its leading icon, and taps still route.
      expect(find.widgetWithText(InkWell, "Alpha"), findsOneWidget);
      expect(find.widgetWithIcon(InkWell, Icons.mail_outline), findsOneWidget);

      await tester.tap(find.widgetWithText(InkWell, "Alpha"));
      await tester.pumpAndSettle();

      expect(taps, 1);
      expect(find.text("Alpha"), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  // GlassMenu never measures its rows — it lays the popup out from the heights
  // they declare, and for a popup short enough not to scroll it even resolves
  // taps by doing index arithmetic over those same heights. Every row we hand it
  // therefore declares its true height. These guard that: under-declare, and the
  // last row is clipped with no way to scroll to it while taps land on the wrong
  // agent.
  group("Glass row heights", () {
    testWidgets("declare the height each row actually renders at", (tester) async {
      const custom = 64.0;
      final entries = <PregoMenuEntry>[
        const PregoMenuLabel(text: "Agent"),
        PregoMenuItem(title: "Titled", subtitle: null, isSelected: false, shortcutLabel: null, onTap: () {}),
        PregoMenuItem(
          title: "Subtitled",
          subtitle: "and described",
          isSelected: false,
          shortcutLabel: null,
          onTap: () {},
        ),
        const PregoMenuDivider(),
        PregoMenuCustom(
          height: custom,
          builder: (context, close) => const SizedBox(height: custom, child: Text("Custom")),
        ),
      ];
      await tester.pumpWidget(_harness(entries));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      // Each declaration matches the rendered row to the pixel. A package
      // upgrade that changes a row's chrome fails here, loudly, rather than
      // silently clipping the menu in the field.
      final context = tester.element(find.byType(GlassMenu));
      final rows = <PregoMenuEntry, Finder>{
        entries[1]: find.widgetWithText(GlassMenuItem, "Titled"),
        entries[2]: find.widgetWithText(GlassMenuItem, "Subtitled"),
        entries[3]: find.byType(GlassMenuDivider),
        entries[4]: find.widgetWithText(GlassMenuLabel, "Custom"),
      };
      rows.forEach((entry, row) {
        expect(
          tester.getSize(row).height,
          equals(debugGlassEntryHeight(context, entry: entry)),
          reason: "$entry renders taller or shorter than the popup was told",
        );
      });
      // The heading is the one row whose rendered box is the declared height
      // itself; assert it clears its line box rather than round-tripping it.
      expect(tester.getSize(find.widgetWithText(GlassMenuLabel, "AGENT")).height, equals(30.0));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("leave nothing hidden below the fold", (tester) async {
      await tester.pumpWidget(_harness(_agentEntries(["Alpha", "Beta", "Gamma", "Delta"])));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      // Uncapped and short enough to fit: the popup wraps its rows exactly, so
      // there is nothing to scroll to and the last agent is on screen.
      expect(_popupScroll(tester).maxScrollExtent, equals(0.0));
      expect(find.widgetWithText(GlassMenuItem, "Delta"), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("hold up when the reader scales their text", (tester) async {
      // Set on the view, not via a local MediaQuery: the popup is painted in the
      // app's Overlay, above any override we could wrap the trigger in.
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(_harness(_agentEntries(["Alpha", "Beta", "Gamma", "Delta"])));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      // Rows grow with the text scale, and the popup's budget grows with them.
      expect(_popupScroll(tester).maxScrollExtent, equals(0.0));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("route a tap to the row under the finger, edges included", (tester) async {
      final tapped = <String>[];
      const names = ["Alpha", "Beta", "Gamma", "Delta"];
      await tester.pumpWidget(_harness(_agentEntries(names, onTap: tapped.add)));

      for (final name in names) {
        await tester.tap(find.text("Open"));
        await tester.pumpAndSettle();

        // The lower edge of the row, where a height under-declared by a few
        // pixels per row has drifted far enough to hand the tap to the row below.
        final row = find.widgetWithText(GlassMenuItem, name);
        await tester.tapAt(tester.getRect(row).bottomCenter - const Offset(0, 4));
        await tester.pumpAndSettle();
      }

      expect(tapped, equals(names));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("scroll, rather than clip, once the rows outgrow the cap", (tester) async {
      final tapped = <String>[];
      const names = ["Alpha", "Beta", "Gamma", "Delta", "Epsilon", "Zeta", "Eta", "Theta"];
      await tester.pumpWidget(_harness(_agentEntries(names, onTap: tapped.add), maxHeight: 200));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      // The cap holds, and what it hides is scrollable rather than lost.
      expect(tester.getSize(find.byType(SingleChildScrollView)).height, equals(200.0));
      expect(_popupScroll(tester).maxScrollExtent, greaterThan(0.0));

      // Taps still land on the row they were aimed at once it has scrolled — the
      // last agent, which was past the cap, is now reachable.
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(GlassMenuItem, "Theta"));
      await tester.pumpAndSettle();

      expect(tapped, equals(["Theta"]));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("size the popup to its rows when they stay under the cap", (tester) async {
      await tester.pumpWidget(_harness(_agentEntries(["Alpha", "Beta"]), maxHeight: 380));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      // A cap is a ceiling, not a fixed height: a two-agent menu is a two-agent
      // menu, not 380px of glass with the bottom half empty.
      final label = tester.getRect(find.widgetWithText(GlassMenuLabel, "AGENT"));
      final lastRow = tester.getRect(find.widgetWithText(GlassMenuItem, "Beta"));
      final popup = tester.getSize(find.byType(SingleChildScrollView)).height;
      // The rows plus GlassMenu's 12px of padding at either end.
      expect(popup, closeTo(lastRow.bottom - label.top + 24, 0.1));
      expect(_popupScroll(tester).maxScrollExtent, equals(0.0));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group("Destructive entries", () {
    const entries = [
      PregoMenuItem(title: "Archive", subtitle: null, isSelected: false, shortcutLabel: null, onTap: _noop),
      PregoMenuItem(
        title: "Delete",
        subtitle: null,
        isSelected: false,
        shortcutLabel: null,
        isDestructive: true,
        onTap: _noop,
        leadingIcon: Icons.delete_outline,
      ),
    ];

    testWidgets("tint only the destructive row's title and glyph", (tester) async {
      await tester.pumpWidget(_harness(entries, flat: true));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      final error = PregoDesignSystem.light.colors.fgErrorPrimary;
      expect(tester.widget<Text>(find.text("Delete")).style?.color, equals(error));
      expect(tester.widget<Icon>(find.byIcon(Icons.delete_outline)).color, equals(error));
      // A menu where every row shouts warns about nothing.
      expect(tester.widget<Text>(find.text("Archive")).style?.color, isNot(equals(error)));
    });

    testWidgets("reach the glass path as destructive too", (tester) async {
      await tester.pumpWidget(_harness(entries));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      final item = tester.widget<GlassMenuItem>(find.widgetWithText(GlassMenuItem, "Delete"));
      expect(item.isDestructive, isTrue);
      // Tinted from the design system's error token, not Cupertino's system red.
      expect(item.titleStyle?.color, equals(PregoDesignSystem.light.colors.fgErrorPrimary));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group("Spotlight", () {
    const entries = [
      PregoMenuItem(title: "Alpha", subtitle: null, isSelected: false, shortcutLabel: null, onTap: _noop),
    ];

    const spotlight = PregoMenuSpotlight.listRow;

    testWidgets("cuts the hole around the trigger and releases it on dismiss", (tester) async {
      await tester.pumpWidget(_harness(entries, flat: true, spotlight: spotlight));

      // The page is untouched until the menu is open.
      expect(find.byType(AnchoredSpotlightBackdrop), findsNothing);

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      // The sharp region tracks the trigger's on-screen bounds, inset as asked —
      // otherwise the backdrop would cover the very row the menu is acting on.
      final backdrop = tester.widget<AnchoredSpotlightBackdrop>(find.byType(AnchoredSpotlightBackdrop));
      final triggerRect = tester.getRect(find.byType(ElevatedButton));
      expect(backdrop.spotlightRect, equals(spotlight.inset.deflateRect(triggerRect)));
      expect(backdrop.borderRadius, equals(spotlight.borderRadius));

      // It must not eat the tap-outside: the dismiss barrier lives beneath it.
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      expect(find.text("Alpha"), findsNothing);
      expect(find.byType(AnchoredSpotlightBackdrop), findsNothing);
    });

    testWidgets("blurs the page on iOS", (tester) async {
      await tester.pumpWidget(_harness(entries, flat: true, spotlight: spotlight));

      expect(find.byType(BackdropFilter), findsNothing);

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      expect(find.byType(BackdropFilter), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("darkens without blurring on macOS because AppKitViews cannot join the Flutter backdrop", (
      tester,
    ) async {
      await tester.pumpWidget(_harness(entries, flat: true, spotlight: spotlight));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      expect(find.byType(AnchoredSpotlightBackdrop), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      final scrim = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byType(AnchoredSpotlightBackdrop),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(scrim.color.a, closeTo(0.6, 0.001));
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets("spotlights without blurring on Android, where a full-screen BackdropFilter janks", (
      tester,
    ) async {
      await tester.pumpWidget(_harness(entries, flat: true, spotlight: spotlight));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      // The scrim and the cut-out still run — the page recedes and the trigger
      // still reads as lifted — but the Gaussian pass is skipped.
      expect(find.byType(AnchoredSpotlightBackdrop), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets("is off by default, leaving the page behind the menu untouched", (tester) async {
      await tester.pumpWidget(_harness(entries, flat: true));

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      expect(find.text("Alpha"), findsOneWidget);
      expect(find.byType(AnchoredSpotlightBackdrop), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
    });

    test("falls back to the trigger's raw bounds when the inset outsizes the trigger", () {
      const tight = PregoMenuSpotlight(
        borderRadius: 16,
        inset: EdgeInsets.symmetric(horizontal: 40, vertical: 30),
      );
      const smallTrigger = Rect.fromLTWH(0, 0, 60, 44);

      // Deflating would flip the rect inside out; the raw bounds keep the
      // backdrop's cut-out and outline geometrically valid.
      expect(tight.resolveRect(triggerRect: smallTrigger), equals(smallTrigger));

      // A trigger with room for the inset still gets the deflated rect.
      const wideTrigger = Rect.fromLTWH(0, 0, 400, 80);
      expect(
        tight.resolveRect(triggerRect: wideTrigger),
        equals(tight.inset.deflateRect(wideTrigger)),
      );
    });

    test("cannot be paired with the glass path, which hides its own trigger", () {
      expect(
        () => PregoAnchorMenu(
          entriesBuilder: () => entries,
          spotlight: const PregoMenuSpotlight(borderRadius: 16),
          triggerBuilder: (context, toggle) => const SizedBox.shrink(),
        ),
        throwsAssertionError,
      );
    });
  });

  group("Pointer mode", () {
    List<PregoMenuEntry> entries() => const [
      PregoMenuItem(title: "Mark as unread", subtitle: null, isSelected: false, shortcutLabel: "⇧⌘U", onTap: _noop),
      PregoMenuDivider(),
      PregoMenuItem(title: "Delete", subtitle: null, isSelected: false, shortcutLabel: null, onTap: _noop),
    ];

    // A spotlit list row that opens its menu on a secondary click, and a button that opens the same menu.
    Widget row({Alignment alignment = Alignment.topLeft}) => MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      home: Scaffold(
        body: Align(
          alignment: alignment,
          child: PregoAnchorMenu(
            flat: true,
            menuWidth: 200,
            spotlight: PregoMenuSpotlight.listRow,
            entriesBuilder: entries,
            triggerBuilder: (context, open) => GestureDetector(
              onSecondaryTap: open,
              child: SizedBox(
                width: 400,
                height: 40,
                child: TextButton(onPressed: open, child: const Text("Row")),
              ),
            ),
          ),
        ),
      ),
    );
    Widget pointer({required Widget child}) => PregoInteractionScope(mode: PregoInteractionMode.pointer, child: child);

    final panel = find.descendant(of: find.byType(AnchoredFlatPanel), matching: find.byType(Material)).first;

    Future<void> secondaryClick({required WidgetTester tester, required Offset at}) async {
      await tester.tapAt(at, buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
    }

    testWidgets("a secondary click drops a compact menu from the pointer, without dimming the window", (
      tester,
    ) async {
      await tester.pumpWidget(pointer(child: row()));
      await secondaryClick(tester: tester, at: const Offset(120, 30));

      expect(tester.getTopLeft(panel), const Offset(120, 30));
      expect(find.byType(AnchoredSpotlightBackdrop), findsNothing);
      expect(tester.getSize(find.widgetWithText(InkWell, "Delete")).height, 30);
      expect(find.text("⇧⌘U"), findsOneWidget);
    });

    testWidgets("a compact menu widens with its text, so a shortcut row still fits; a touch menu keeps its width", (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(pointer(child: row()));
      await secondaryClick(tester: tester, at: const Offset(120, 30));
      expect(tester.getSize(panel).width, closeTo(200 * 1.3, 0.01));
      expect(tester.takeException(), isNull);

      await tester.tapAt(const Offset(700, 500));
      await tester.pumpAndSettle();
      await tester.pumpWidget(row());
      await tester.tap(find.text("Row"));
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).width, 200);
    });

    testWidgets("a section label is in spaced capitals, as on the phone", (tester) async {
      await tester.pumpWidget(
        pointer(
          child: _harness(flat: true, [
            const PregoMenuLabel(text: "Section"),
            const PregoMenuItem(title: "Alpha", subtitle: null, isSelected: false, shortcutLabel: null, onTap: _noop),
          ]),
        ),
      );
      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      expect(find.text("Section"), findsNothing);
      expect(tester.widget<Text>(find.text("SECTION")).style?.letterSpacing, 0.8);
    });

    testWidgets("a menu that does not fit below the pointer flips above it", (tester) async {
      await tester.pumpWidget(pointer(child: row(alignment: Alignment.bottomLeft)));
      await secondaryClick(tester: tester, at: const Offset(120, 580));

      expect(tester.getBottomLeft(panel), const Offset(120, 580));
    });

    testWidgets("a secondary-click menu grows down out of the pointer", (tester) async {
      await tester.pumpWidget(pointer(child: row()));
      await tester.tapAt(const Offset(120, 30), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);

      await _expectSpringsOutOf(
        tester,
        origin: Alignment.topLeft,
        at: const Offset(120, 30),
        scaleFrom: 0.97,
        slideShare: 0.02,
      );
    });

    testWidgets("a secondary-click menu flipped above the pointer grows up out of it", (tester) async {
      await tester.pumpWidget(pointer(child: row(alignment: Alignment.bottomLeft)));
      await tester.tapAt(const Offset(120, 580), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);

      await _expectSpringsOutOf(
        tester,
        origin: Alignment.bottomLeft,
        at: const Offset(120, 580),
        scaleFrom: 0.97,
        slideShare: 0.02,
      );
    });

    for (final (rowAlignment, origin) in [
      (Alignment.topLeft, Alignment.topCenter),
      (Alignment.bottomLeft, Alignment.bottomCenter),
    ]) {
      testWidgets("a button-hung menu springs from its trigger's side, set up from the first frame ($origin)", (
        tester,
      ) async {
        await tester.pumpWidget(pointer(child: row(alignment: rowAlignment)));
        final trigger = tester.getRect(find.byType(TextButton));
        await tester.tap(find.text("Row"));
        await tester.pump();

        // Beside its trigger the panel knows its side before layout, so its first frame already holds the spring's
        // start.
        final first = _flatSpring(tester);
        expect(first.origin, origin);
        expect(first.scale, 0.97);
        expect(first.slide, 0.02 * origin.y);

        final edge = origin.y < 0 ? trigger.bottomCenter + const Offset(0, 8) : trigger.topCenter - const Offset(0, 8);
        await _expectSpringsOutOf(tester, origin: origin, at: edge, scaleFrom: 0.97, slideShare: 0.02);
      });
    }

    testWidgets("a button press still hangs the menu off its trigger", (tester) async {
      await tester.pumpWidget(pointer(child: row()));
      // A secondary click that opened nothing must not move a later menu.
      await secondaryClick(tester: tester, at: const Offset(120, 30));
      await tester.tapAt(const Offset(700, 500));
      await tester.pumpAndSettle();

      await tester.tap(find.text("Row"));
      await tester.pumpAndSettle();

      final trigger = tester.getRect(find.byType(TextButton));
      expect(tester.getRect(panel).topCenter, trigger.bottomCenter + const Offset(0, 8));
    });

    testWidgets("a touch shell, which installs no scope, keeps the spotlight and the roomy rows", (tester) async {
      await tester.pumpWidget(row());
      await secondaryClick(tester: tester, at: const Offset(120, 30));

      expect(find.byType(AnchoredSpotlightBackdrop), findsOneWidget);
      expect(tester.getSize(find.widgetWithText(InkWell, "Delete")).height, 54);
      expect(find.text("⇧⌘U"), findsNothing);
    });
  });
}

void _noop() {}
