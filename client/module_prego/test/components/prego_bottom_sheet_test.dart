import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

/// Bottom-anchors the sheet with loose constraints so it wraps to its content
/// height — matching how a modal route lays it out (and making the height
/// measurable).
Widget _harness(Widget child) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  home: Scaffold(
    body: Align(alignment: Alignment.bottomCenter, child: child),
  ),
);

Widget _sheet({
  String title = "Sheet title",
  String? subtitle,
  PregoSheetTitleAlignment alignment = PregoSheetTitleAlignment.center,
  VoidCallback? onClose,
  VoidCallback? onBack,
  List<Widget>? actions,
  Widget? child,
}) => PregoBottomSheet(
  title: title,
  subtitle: subtitle,
  alignment: alignment,
  onClose: onClose,
  onBack: onBack,
  actions: actions,
  child: child ?? const SizedBox(height: 120),
);

void main() {
  group("PregoBottomSheet", () {
    testWidgets("renders the header title, subtitle, and grabber", (tester) async {
      await tester.pumpWidget(_harness(_sheet(title: "Why", subtitle: "Because")));
      await tester.pump();

      expect(find.text("Why"), findsOneWidget);
      expect(find.text("Because"), findsOneWidget);
      expect(find.byType(PregoTopNavigationSheets), findsOneWidget);
    });

    testWidgets("a centred title of any length keeps clear of the close button", (tester) async {
      for (var length = 1; length <= 60; length++) {
        await tester.pumpWidget(_harness(_sheet(title: "W" * length, onClose: () {})));

        final titleRight = tester.getRect(find.text("W" * length)).right;
        final closeLeft = tester.getRect(find.byType(PregoButtonsIconGlass)).left;
        expect(closeLeft - titleRight, greaterThanOrEqualTo(PregoSpacing.xl), reason: "$length letters");
      }
    });

    testWidgets("a title shows in full at large text sizes only, clear of the sheet's content", (tester) async {
      tester.view.physicalSize = const Size(320, 640) * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);
      const body = Key("body");
      var cut = false;
      Future<int> lines({
        required double textScale,
        String title = "Add a server for all agents",
        String? subtitle,
      }) async {
        await tester.pumpWidget(
          MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: _harness(
              _sheet(
                title: title,
                subtitle: subtitle,
                onClose: () {},
                child: const SizedBox(key: body, height: 120),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: "$textScale");
        final text = tester.getRect(find.text(title));
        expect(tester.getRect(find.byKey(body)).top, greaterThanOrEqualTo(text.bottom), reason: "$textScale");
        expect(text.height, lessThanOrEqualTo(320), reason: "leaves half the screen, $textScale");
        cut = tester.renderObject<RenderParagraph>(find.text(title)).didExceedMaxLines;
        return (text.height / (18 * 1.2 * textScale)).round();
      }

      expect(await lines(textScale: 1), 1);
      expect(
        tester.getRect(find.byKey(body)).top - tester.getRect(find.byType(PregoBottomSheet)).top,
        84,
        reason: "as before",
      );
      expect(await lines(textScale: 1.35), 1);
      for (final large in [1.6, 2.0, 3.1]) {
        expect(
          await lines(textScale: large, title: "Ask us now"),
          greaterThan(1),
          reason: "$large",
        );
        expect(cut, isFalse, reason: "$large");
        expect(
          await lines(textScale: large, subtitle: "Step 1 of 2"),
          1,
          reason: "$large",
        );
      }

      // Endless words, as an agent may send, end in an ellipsis.
      expect(await lines(textScale: 3.1, title: "Ask us now " * 20), 4);
      expect(cut, isTrue);

      // A title that fits on one line keeps the header at one.
      expect(await lines(textScale: 2, title: "Ask"), 1);
      expect(
        tester.getRect(find.byKey(body)).top - tester.getRect(find.byType(PregoBottomSheet)).top,
        84,
        reason: "as at normal sizes",
      );
    });

    testWidgets("close button is labelled and invokes onClose", (tester) async {
      var closed = 0;
      await tester.pumpWidget(_harness(_sheet(onClose: () => closed++)));
      await tester.pump();

      expect(find.byIcon(TablerRegular.x), findsOneWidget);
      // Uses the platform's localized close tooltip — no bespoke string.
      expect(find.bySemanticsLabel("Close"), findsOneWidget);

      await tester.tap(find.byIcon(TablerRegular.x));
      await tester.pump();
      expect(closed, 1);
    });

    testWidgets("onBack adds a back button beside the close button", (tester) async {
      var backs = 0;
      await tester.pumpWidget(_harness(_sheet(onClose: () {}, onBack: () => backs++)));
      await tester.pump();

      // Stepping back within the sheet and leaving it are different intents, so
      // navigating never costs the user the way out.
      expect(find.byIcon(TablerRegular.arrow_left), findsOneWidget);
      expect(find.byIcon(TablerRegular.x), findsOneWidget);

      await tester.tap(find.byIcon(TablerRegular.arrow_left));
      await tester.pump();
      expect(backs, 1);
    });

    testWidgets("renders trailing actions", (tester) async {
      await tester.pumpWidget(
        _harness(
          _sheet(
            actions: [PregoButtonsIconGlass(icon: TablerRegular.bell, onPressed: () {})],
          ),
        ),
      );
      await tester.pump();

      expect(find.byIcon(TablerRegular.bell), findsOneWidget);
    });

    testWidgets("centre alignment centres the title; start alignment leads it", (tester) async {
      // The default test surface is 800pt wide, so mid-screen is x=400.
      await tester.pumpWidget(_harness(_sheet(title: "Centered")));
      await tester.pump();
      expect((tester.getCenter(find.text("Centered")).dx - 400).abs(), lessThan(40));

      await tester.pumpWidget(_harness(_sheet(title: "Leading", alignment: PregoSheetTitleAlignment.start)));
      await tester.pump();
      expect(tester.getCenter(find.text("Leading")).dx, lessThan(300));
    });

    testWidgets("start alignment steps the title block down a size", (tester) async {
      // The leading variant is a nav bar over browsed content, not a headline,
      // so it uses the quieter scale and leaves room for a long second line.
      await tester.pumpWidget(
        _harness(_sheet(title: "Docs", subtitle: "mac/Docs", alignment: PregoSheetTitleAlignment.start)),
      );
      await tester.pump();

      final prego = PregoDesignSystem.light;
      expect(tester.widget<Text>(find.text("Docs")).style?.fontSize, prego.textTheme.textMd.medium.fontSize);
      expect(tester.widget<Text>(find.text("mac/Docs")).style?.fontSize, prego.textTheme.textXs.regular.fontSize);

      await tester.pumpWidget(_harness(_sheet(title: "Docs", subtitle: "mac/Docs")));
      await tester.pump();
      expect(tester.widget<Text>(find.text("Docs")).style?.fontSize, prego.textTheme.textLg.bold.fontSize);
    });

    testWidgets("wraps to its content when short", (tester) async {
      await tester.pumpWidget(_harness(_sheet(child: const SizedBox(height: 100))));
      await tester.pump();

      // header (60) + content (100) with no insets — well below the 600pt cap.
      expect(tester.getSize(find.byType(PregoBottomSheet)).height, lessThan(300));
    });

    testWidgets("caps at the screen height and scrolls when tall", (tester) async {
      await tester.pumpWidget(_harness(_sheet(child: const SizedBox(height: 2000))));
      await tester.pump();

      // Capped just below the (zero-height) status bar: the full 600pt surface.
      expect(tester.getSize(find.byType(PregoBottomSheet)).height, closeTo(600, 0.5));

      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      expect(position.maxScrollExtent, greaterThan(0));
    });

    testWidgets("fills the width but keeps its content clear of a one-sided safe area", (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(466, 678);
      tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_harness(_sheet(onClose: () {})));
      await tester.pump();

      expect(tester.getRect(find.byType(PregoBottomSheet)).right, 466);
      expect(tester.getRect(find.bySemanticsLabel("Close")).right, lessThanOrEqualTo(466 - 84));
    });

    testWidgets("reserves topInset so a full-height sheet clears the status bar", (tester) async {
      // The modal strips the sheet's own top padding, so the inset is passed in.
      await tester.pumpWidget(
        _harness(const PregoBottomSheet(title: "T", topInset: 50, child: SizedBox(height: 2000))),
      );
      await tester.pump();

      // 600pt surface - 50pt reserved inset = 550pt cap (header stays clear).
      expect(tester.getSize(find.byType(PregoBottomSheet)).height, closeTo(550, 0.5));
    });
  });

  group("showPregoBottomSheet", () {
    testWidgets("opens the sheet and the close button pops it", (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => showPregoBottomSheet<void>(
                    context: context,
                    title: "Info",
                    builder: (_) => const Text("Body content"),
                  ),
                  child: const Text("Open"),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();
      expect(find.text("Info"), findsOneWidget);
      expect(find.text("Body content"), findsOneWidget);

      // The glass close button works with no GlassPage ancestor (modal route).
      await tester.tap(find.byIcon(TablerRegular.x));
      await tester.pumpAndSettle();
      expect(find.text("Info"), findsNothing);
    });

    testWidgets("without its close button the sheet still closes on the scrim", (tester) async {
      await tester.pumpWidget(
        _harness(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showPregoBottomSheet<void>(
                context: context,
                title: "Info",
                showCloseButton: false,
                builder: (_) => const Text("Body content"),
              ),
              child: const Text("Open"),
            ),
          ),
        ),
      );

      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();
      expect(find.text("Info"), findsOneWidget);
      expect(find.byIcon(TablerRegular.x), findsNothing);

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text("Info"), findsNothing);
    });

    testWidgets("sizes a bounded body from the presenting viewport", (tester) async {
      Future<void> pumpSheet(PregoBottomSheetBodySize bodySize) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: [PregoDesignSystem.light]),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showPregoBottomSheet<void>(
                    context: context,
                    title: "Sized",
                    bodySize: bodySize,
                    builder: (_) => const ColoredBox(key: Key("body"), color: Colors.red),
                  ),
                  child: const Text("Open"),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text("Open"));
        await tester.pumpAndSettle();
      }

      await pumpSheet(PregoBottomSheetBodySize.seventyPercent);
      expect(tester.getSize(find.byKey(const Key("body"))).height, closeTo(420, 0.5));
      await tester.tap(find.byIcon(TablerRegular.x));
      await tester.pumpAndSettle();

      await pumpSheet(PregoBottomSheetBodySize.full);
      expect(
        tester.getSize(find.byKey(const Key("body"))).height,
        closeTo(600 - _sizedSheetInset(tester), 0.5),
      );
    });

    testWidgets("a seventy-percent sheet keeps its header still as the keyboard rises", (tester) async {
      final devicePixelRatio = tester.view.devicePixelRatio;
      tester.view.viewPadding = FakeViewPadding(bottom: 34 * devicePixelRatio);
      tester.view.padding = FakeViewPadding(bottom: 34 * devicePixelRatio);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showPregoBottomSheet<void>(
                  context: context,
                  title: "Sized",
                  bodySize: PregoBottomSheetBodySize.seventyPercent,
                  builder: (_) => const ColoredBox(key: Key("body"), color: Colors.red),
                ),
                child: const Text("Open"),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();
      final restingTop = tester.getTopLeft(find.text("Sized")).dy;

      // As the engine reports it: the keyboard covers the home indicator's inset.
      tester.view.viewInsets = FakeViewPadding(bottom: 200 * devicePixelRatio);
      tester.view.padding = FakeViewPadding.zero;
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(find.text("Sized")).dy, closeTo(restingTop, 0.5));
      expect(tester.getSize(find.byKey(const Key("body"))).height, closeTo(420 - (200 - 34), 0.5));
    });

    testWidgets("a field low in a natural-height sheet scrolls above the rising keyboard", (tester) async {
      final devicePixelRatio = tester.view.devicePixelRatio;
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showPregoBottomSheet<void>(
                  context: context,
                  title: "Form",
                  builder: (_) => const Column(children: [SizedBox(height: 300), TextField(), SizedBox(height: 80)]),
                ),
                child: const Text("Open"),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      for (final height in [100.0, 200.0, 300.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: height * devicePixelRatio);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();

      final screen = tester.view.physicalSize.height / devicePixelRatio;
      expect(tester.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(screen - 300));
    });

    testWidgets("bounded body never exceeds space left above the keyboard", (tester) async {
      final devicePixelRatio = tester.view.devicePixelRatio;
      tester.view.viewInsets = FakeViewPadding(bottom: 500 * devicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showPregoBottomSheet<void>(
                  context: context,
                  title: "Sized",
                  bodySize: PregoBottomSheetBodySize.full,
                  builder: (_) => const ColoredBox(key: Key("body"), color: Colors.red),
                ),
                child: const Text("Open"),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byKey(const Key("body"))).height,
        closeTo(600 - _sizedSheetInset(tester) - 500, 0.5),
      );
    });

    testWidgets("full body reserves the handled bottom safe area", (tester) async {
      final devicePixelRatio = tester.view.devicePixelRatio;
      tester.view.padding = FakeViewPadding(bottom: 34 * devicePixelRatio);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showPregoBottomSheet<void>(
                  context: context,
                  title: "Sized",
                  bodySize: PregoBottomSheetBodySize.full,
                  builder: (_) => const ColoredBox(key: Key("body"), color: Colors.red),
                ),
                child: const Text("Open"),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byKey(const Key("body"))).height,
        closeTo(600 - _sizedSheetInset(tester) - 34, 0.5),
      );
    });

    testWidgets("bounded body floors exhausted keyboard space at zero", (tester) async {
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showPregoBottomSheet<void>(
                  context: context,
                  title: "Sized",
                  bodySize: PregoBottomSheetBodySize.full,
                  builder: (_) => const ColoredBox(key: Key("body"), color: Colors.red),
                ),
                child: const Text("Open"),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text("Open"));
      await tester.pump();
      tester.view.viewInsets = FakeViewPadding(bottom: 700 * tester.view.devicePixelRatio);
      await tester.pump();

      expect(tester.getSize(find.byKey(const Key("body"))).height, 0);
    });
  });
}

/// The room above the body of the sheets titled "Sized".
double _sizedSheetInset(WidgetTester tester) => PregoBottomSheet.contentTopInsetOf(
  tester.element(find.byType(PregoBottomSheet)),
  title: "Sized",
  subtitle: null,
  hasBack: false,
);
