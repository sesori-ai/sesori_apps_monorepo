import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

/// The desktop rules: whatever a click acts on shows the hand, a disabled
/// control the arrow; a page's text is selectable while its controls keep
/// their clicks and stay out of the selection.
void main() {
  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  group("click cursor", () {
    testWidgets("an enabled button shows the hand and a disabled one the arrow", (tester) async {
      await tester.pumpWidget(
        _harness(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PregoButtonsSolid(
                key: const Key("enabled"),
                label: "Enabled",
                hierarchy: PregoButtonsSolidHierarchy.primary,
                size: PregoButtonsSolidSize.md,
                onPressed: () {},
              ),
              const PregoButtonsSolid(
                key: Key("disabled"),
                label: "Disabled",
                hierarchy: PregoButtonsSolidHierarchy.primary,
                size: PregoButtonsSolidSize.md,
                onPressed: null,
              ),
            ],
          ),
        ),
      );
      final mouse = await _mouse(tester: tester);

      expect(
        await _cursorOver(tester: tester, mouse: mouse, finder: find.byKey(const Key("enabled"))),
        SystemMouseCursors.click,
      );
      expect(
        await _cursorOver(tester: tester, mouse: mouse, finder: find.byKey(const Key("disabled"))),
        SystemMouseCursors.basic,
      );
    }, variant: desktop);

    testWidgets("a tappable row or card shows the hand and a read-only one the arrow", (tester) async {
      await tester.pumpWidget(
        _harness(
          child: PregoGroupedRows(
            children: [
              PregoGroupedRow(iconDot: null, key: const Key("tappable"), title: const Text("Tappable"), onTap: () {}),
              const PregoGroupedRow(iconDot: null, key: Key("read-only"), title: Text("Read-only")),
            ],
          ),
        ),
      );
      final mouse = await _mouse(tester: tester);

      expect(
        await _cursorOver(tester: tester, mouse: mouse, finder: find.byKey(const Key("tappable"))),
        SystemMouseCursors.click,
      );
      expect(
        await _cursorOver(tester: tester, mouse: mouse, finder: find.byKey(const Key("read-only"))),
        SystemMouseCursors.basic,
      );
    }, variant: desktop);
  });

  group("page selection area", () {
    testWidgets("selects the page's text but not its controls, whose clicks still land", (tester) async {
      var taps = 0;
      var rowTaps = 0;
      await tester.pumpWidget(
        _harness(
          child: PregoReadableSelectionArea(
            page: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Page heading", key: Key("heading")),
                PregoButtonsSolid(
                  key: const Key("button"),
                  label: "Do it",
                  hierarchy: PregoButtonsSolidHierarchy.primary,
                  size: PregoButtonsSolidSize.md,
                  onPressed: () => taps++,
                ),
                PregoGroupedRows(
                  children: [
                    PregoGroupedRow(
                      iconDot: null,
                      key: const Key("row"),
                      title: const Text("Open row"),
                      onTap: () => rowTaps++,
                    ),
                    const PregoGroupedRow(iconDot: null, title: Text("Detail line")),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      final mouse = await _mouse(tester: tester);
      await _click(tester: tester, mouse: mouse, finder: find.byKey(const Key("button")));
      await _click(tester: tester, mouse: mouse, finder: find.byKey(const Key("row")));
      expect(taps, 1);
      expect(rowTaps, 1);

      final copied = await _copyAll(tester: tester);
      expect(copied, contains("Page heading"));
      expect(copied, contains("Detail line"));
      expect(copied, isNot(contains("Do it")));
      expect(copied, isNot(contains("Open row")));

      // The page's text shows the text cursor; a control keeps the hand.
      expect(
        await _cursorOver(tester: tester, mouse: mouse, finder: find.byKey(const Key("heading"))),
        SystemMouseCursors.text,
      );
      expect(
        await _cursorOver(tester: tester, mouse: mouse, finder: find.byKey(const Key("button"))),
        SystemMouseCursors.click,
      );
    }, variant: desktop);

    testWidgets("a mouse drag over the page's text selects it, and a drag from a row does not tap it", (
      tester,
    ) async {
      var rowTaps = 0;
      await tester.pumpWidget(
        _harness(
          child: PregoReadableSelectionArea(
            page: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Selectable words on the page", key: Key("text")),
                PregoGroupedRows(
                  children: [
                    PregoGroupedRow(
                      iconDot: null,
                      key: const Key("row"),
                      title: const Text("Row"),
                      onTap: () => rowTaps++,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      await _mouseDrag(
        tester: tester,
        from: tester.getTopLeft(find.byKey(const Key("text"))) + const Offset(2, 8),
        by: const Offset(120, 0),
      );
      expect(_selectedText(tester: tester), isNotEmpty);

      await _mouseDrag(tester: tester, from: tester.getCenter(find.byKey(const Key("row"))), by: const Offset(0, 40));
      expect(rowTaps, 0);
    }, variant: desktop);

    testWidgets("an area nested in the page joins it, and the page selects outside it too", (tester) async {
      await tester.pumpWidget(
        _harness(
          child: const PregoReadableSelectionArea(
            page: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Outside the card", key: Key("outside")),
                PregoReadableSelectionArea(child: Text("Inside the card")),
              ],
            ),
          ),
        ),
      );

      // The areas take in their text a frame after they build.
      await tester.pump();
      expect(find.byType(SelectionArea), findsOneWidget);
      final copied = await _copyAll(tester: tester);
      expect(copied, contains("Outside the card"));
      expect(copied, contains("Inside the card"));

      await tester.tapAt(const Offset(1, 1));
      await tester.pump();
      await _mouseDrag(
        tester: tester,
        from: tester.getTopLeft(find.byKey(const Key("outside"))) + const Offset(2, 8),
        by: const Offset(80, 0),
      );
      expect(_selectedText(tester: tester), isNotEmpty);
    }, variant: desktop);

    testWidgets("an island keeps its own selection apart from the page's", (tester) async {
      await tester.pumpWidget(
        _harness(
          child: const PregoReadableSelectionArea(
            page: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Page text"),
                SelectionContainer.disabled(
                  child: PregoReadableSelectionArea(
                    key: Key("island"),
                    child: Text("Chat message text", key: Key("message")),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await _mouseDrag(
        tester: tester,
        from: tester.getTopLeft(find.byKey(const Key("message"))) + const Offset(2, 8),
        by: const Offset(80, 0),
      );
      final island = tester.state<PregoReadableSelectionAreaState>(find.byKey(const Key("island")));
      expect(island.selectedText, isNotNull);
      expect(island.selectedText, isNotEmpty);

      final page = tester.state<SelectionAreaState>(find.byType(SelectionArea).first);
      page.selectableRegion.selectAll();
      await tester.pump();
      final copied = await _copySelection(tester: tester, area: find.byType(SelectionArea).first);
      expect(copied, contains("Page text"));
      expect(copied, isNot(contains("Chat message")));
    }, variant: desktop);

    testWidgets("wheel and trackpad scroll a list on the page", (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _harness(
          child: SizedBox(
            height: 200,
            child: PregoReadableSelectionArea(
              page: true,
              child: ListView(
                controller: controller,
                children: [for (var i = 0; i < 40; i++) Text("Line $i", key: Key("line-$i"))],
              ),
            ),
          ),
        ),
      );

      final center = tester.getCenter(find.byType(ListView));
      final wheel = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(wheel.hover(center));
      await tester.sendEventToBinding(wheel.scroll(const Offset(0, 60)));
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(0));

      final before = controller.offset;
      final trackpad = TestPointer(2, PointerDeviceKind.trackpad);
      await tester.sendEventToBinding(trackpad.panZoomStart(center));
      await tester.sendEventToBinding(trackpad.panZoomUpdate(center, pan: const Offset(0, -60)));
      await tester.sendEventToBinding(trackpad.panZoomEnd());
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(before));
    }, variant: desktop);

    testWidgets("a text field on the page takes focus and typing, and clears the page's selection", (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _harness(
          child: PregoReadableSelectionArea(
            page: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Selectable words on the page", key: Key("text")),
                SizedBox(
                  width: 300,
                  child: TextField(key: const Key("field"), controller: controller),
                ),
              ],
            ),
          ),
        ),
      );

      await _mouseDrag(
        tester: tester,
        from: tester.getTopLeft(find.byKey(const Key("text"))) + const Offset(2, 8),
        by: const Offset(120, 0),
      );
      expect(_selectedText(tester: tester), isNotEmpty);

      await tester.tap(find.byKey(const Key("field")), kind: PointerDeviceKind.mouse);
      await tester.pump();
      await tester.enterText(find.byKey(const Key("field")), "typed");
      await tester.pump();
      expect(controller.text, "typed");
      expect(_selectedText(tester: tester), isEmpty);
    }, variant: desktop);

    testWidgets("a held press and drag in an island selects there, and Cmd+C copies the island's text", (
      tester,
    ) async {
      await tester.pumpWidget(
        _harness(
          child: const PregoReadableSelectionArea(
            page: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Page text"),
                SelectionContainer.disabled(
                  child: PregoReadableSelectionArea(child: Text("Chat message text", key: Key("message"))),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final from = tester.getTopLeft(find.byKey(const Key("message"))) + const Offset(2, 8);
      final gesture = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
      // Held past the tap-down timeout, where each region asks for the focus.
      await tester.pump(const Duration(milliseconds: 150));
      for (var step = 1; step <= 4; step++) {
        await gesture.moveTo(from + const Offset(400, 0) * (step / 4));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();

      final copied = await _copyWithKeys(tester: tester, select: false);
      expect(copied, "Chat message text");
    }, variant: desktop);

    testWidgets("copy keeps the page's own text around a nested area in a scrollable, in order", (tester) async {
      await tester.pumpWidget(
        _harness(
          child: SizedBox(
            height: 300,
            child: PregoReadableSelectionArea(
              page: true,
              child: ListView(
                children: const [
                  Text("Plain A"),
                  PregoReadableSelectionArea(child: Text("Nested B")),
                  Text("Plain C"),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(await _copyAll(tester: tester), "Plain A\nNested B\nPlain C");
    }, variant: desktop);

    testWidgets("Cmd+A and Cmd+C select and copy the page once its text is clicked", (tester) async {
      await tester.pumpWidget(
        _harness(
          child: const PregoReadableSelectionArea(
            page: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("First line", key: Key("first")),
                Text("Second line"),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      final mouse = await _mouse(tester: tester);
      await _click(tester: tester, mouse: mouse, finder: find.byKey(const Key("first")));

      expect(await _copyWithKeys(tester: tester, select: true), "First line\nSecond line");
    }, variant: desktop);

    testWidgets("a right-click on the page's text selects a word for its menu", (tester) async {
      await tester.pumpWidget(
        _harness(
          child: const PregoReadableSelectionArea(
            page: true,
            child: Text("Rightclick target", key: Key("text")),
          ),
        ),
      );
      await tester.pump();

      final gesture = await tester.startGesture(
        tester.getTopLeft(find.byKey(const Key("text"))) + const Offset(8, 8),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_selectedText(tester: tester), "Rightclick");
    }, variant: desktop);

    testWidgets("a click on blank space clears the page's selection, and a click on a control keeps it", (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _harness(
          child: PregoReadableSelectionArea(
            page: true,
            child: SizedBox(
              width: 400,
              height: 300,
              child: Column(
                children: [
                  const Text("Selectable words on the page", key: Key("text")),
                  PregoButtonsSolid(
                    key: const Key("button"),
                    label: "Do it",
                    hierarchy: PregoButtonsSolidHierarchy.primary,
                    size: PregoButtonsSolidSize.md,
                    onPressed: () => taps++,
                  ),
                  // A page's background, which takes a press.
                  const Expanded(
                    child: ColoredBox(
                      color: Color(0x00000000),
                      child: SizedBox.expand(key: Key("blank")),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final mouse = await _mouse(tester: tester);
      Future<void> select() => _mouseDrag(
        tester: tester,
        from: tester.getTopLeft(find.byKey(const Key("text"))) + const Offset(2, 8),
        by: const Offset(120, 0),
      );

      await select();
      await _click(tester: tester, mouse: mouse, finder: find.byKey(const Key("button")));
      expect(taps, 1);
      expect(_selectedText(tester: tester), isNotEmpty);

      await _click(tester: tester, mouse: mouse, finder: find.byKey(const Key("blank")));
      expect(_selectedText(tester: tester), isEmpty);
    }, variant: desktop);

    testWidgets("a page built under another selects once it shows, without ordering text it never laid out", (
      tester,
    ) async {
      final navigator = GlobalKey<NavigatorState>();
      Page<void> page({required String name, required Widget child}) => _RouteSelectionPage(name: name, child: child);
      await tester.pumpWidget(
        _harness(
          child: SizedBox(
            width: 400,
            height: 300,
            child: Navigator(
              key: navigator,
              onDidRemovePage: (_) {},
              pages: [
                page(
                  name: "under",
                  child: ListView(
                    children: [
                      for (final word in ["Under one", "Under two"]) Transform.scale(scale: 1, child: Text(word)),
                    ],
                  ),
                ),
                page(name: "over", child: const Text("Over page")),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      navigator.currentState?.pop();
      await tester.pumpAndSettle();
      expect(await _copyAll(tester: tester), "Under one\nUnder two");
    }, variant: desktop);

    testWidgets("a click beside a dialog's area reaches the barrier under it", (tester) async {
      var barrierTaps = 0;
      await tester.pumpWidget(
        _harness(
          child: Stack(
            children: [
              Positioned.fill(child: GestureDetector(onTap: () => barrierTaps++)),
              const PregoReadableSelectionArea(page: true, child: Center(child: Text("Dialog text"))),
            ],
          ),
        ),
      );
      await tester.pump();
      final mouse = await _mouse(tester: tester);
      await mouse.down(const Offset(5, 5));
      await mouse.up();
      await tester.pumpAndSettle();
      expect(barrierTaps, 1);
    }, variant: desktop);

    testWidgets("a Material button's label stays out of the page and keeps the hand", (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          home: Scaffold(
            body: Center(
              child: PregoReadableSelectionArea(
                page: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Page text"),
                    TextButton(key: const Key("button"), onPressed: () => taps++, child: const Text("Retry")),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final mouse = await _mouse(tester: tester);

      expect(
        await _cursorOver(tester: tester, mouse: mouse, finder: find.text("Retry")),
        SystemMouseCursors.click,
      );
      await _click(tester: tester, mouse: mouse, finder: find.byKey(const Key("button")));
      expect(taps, 1);
      expect(await _copyAll(tester: tester), "Page text");
    }, variant: desktop);

    for (final width in [600.0, 150.0, 90.0]) {
      testWidgets("copy keeps a text's inline widget in its line at width $width", (tester) async {
        await tester.pumpWidget(
          _harness(
            child: PregoReadableSelectionArea(
              page: true,
              child: SizedBox(
                width: width,
                child: const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: "Hello there ("),
                      WidgetSpan(child: Text("chip")),
                      TextSpan(text: "), and the rest…"),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(await _copyAll(tester: tester), "Hello there (chip), and the rest…");
      }, variant: desktop);
    }

    testWidgets("a disabled button's label stays out of the page and shows no text cursor", (tester) async {
      await tester.pumpWidget(
        _harness(
          child: const PregoReadableSelectionArea(
            page: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Page text"),
                PregoButtonsSolid(
                  label: "Disabled",
                  hierarchy: PregoButtonsSolidHierarchy.primary,
                  size: PregoButtonsSolidSize.md,
                  onPressed: null,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      final mouse = await _mouse(tester: tester);

      expect(await _cursorOver(tester: tester, mouse: mouse, finder: find.text("Disabled")), SystemMouseCursors.basic);
      expect(await _copyAll(tester: tester), "Page text");
    }, variant: desktop);

    // A Settings tab page, or a transcript, under the window's area.
    for (final islandPage in [true, false]) {
      // A transcript's messages are areas nested in its own.
      testWidgets("a click on blank space in an island${islandPage ? " page" : ""} clears the page around it too", (
        tester,
      ) async {
        await tester.pumpWidget(
          _harness(
            child: PregoReadableSelectionArea(
              page: true,
              child: SizedBox(
                width: 400,
                height: 300,
                child: Column(
                  children: [
                    const Text("Selectable words on the page", key: Key("text")),
                    Expanded(
                      child: SelectionContainer.disabled(
                        child: PregoReadableSelectionArea(
                          page: islandPage,
                          child: const PregoSelectionOnlyInNestedAreas(
                            child: Column(
                              children: [
                                PregoReadableSelectionArea(child: Text("Island words")),
                                Expanded(
                                  child: ColoredBox(
                                    color: Color(0x00000000),
                                    child: SizedBox.expand(key: Key("blank")),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final mouse = await _mouse(tester: tester);
        await _mouseDrag(
          tester: tester,
          from: tester.getTopLeft(find.byKey(const Key("text"))) + const Offset(2, 8),
          by: const Offset(120, 0),
        );
        expect(_selectedText(tester: tester), isNotEmpty);

        await _click(tester: tester, mouse: mouse, finder: find.byKey(const Key("blank")));
        expect(_selectedText(tester: tester), isEmpty);
      }, variant: desktop);
    }

    testWidgets("a horizontal drag handler on the page keeps its drag", (tester) async {
      var dragged = 0.0;
      await tester.pumpWidget(
        _harness(
          child: PregoReadableSelectionArea(
            page: true,
            child: GestureDetector(
              key: const Key("swipe"),
              onHorizontalDragUpdate: (details) => dragged += details.delta.dx,
              child: const SizedBox(width: 300, height: 60, child: Text("Swipe me")),
            ),
          ),
        ),
      );

      await _mouseDrag(
        tester: tester,
        from: tester.getCenter(find.byKey(const Key("swipe"))),
        by: const Offset(-80, 0),
      );
      expect(dragged, lessThan(0));
      expect(_selectedText(tester: tester), isEmpty);
    }, variant: desktop);
  });
}

Widget _harness({required Widget child}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  home: Scaffold(body: Center(child: child)),
);

Future<TestGesture> _mouse({required WidgetTester tester}) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  return gesture;
}

Future<MouseCursor?> _cursorOver({
  required WidgetTester tester,
  required TestGesture mouse,
  required Finder finder,
}) async {
  await mouse.moveTo(tester.getCenter(finder));
  await tester.pump();
  return RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
}

Future<void> _click({required WidgetTester tester, required TestGesture mouse, required Finder finder}) async {
  await mouse.moveTo(tester.getCenter(finder));
  await mouse.down(tester.getCenter(finder));
  await mouse.up();
  await tester.pumpAndSettle();
}

Future<void> _mouseDrag({required WidgetTester tester, required Offset from, required Offset by}) async {
  final gesture = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
  await tester.pump();
  for (var step = 1; step <= 4; step++) {
    await gesture.moveTo(from + by * (step / 4));
    await tester.pump();
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

String _selectedText({required WidgetTester tester}) {
  final area = tester.state<PregoReadableSelectionAreaState>(find.byType(PregoReadableSelectionArea).first);
  return area.selectedText ?? "";
}

Future<String?> _copyAll({required WidgetTester tester}) async {
  final selectionArea = tester.state<SelectionAreaState>(find.byType(SelectionArea).first);
  selectionArea.selectableRegion.selectAll();
  await tester.pump();
  return await _copySelection(tester: tester, area: find.byType(SelectionArea).first);
}

/// Copies with Cmd+C as a user does, after Cmd+A when [select] is on.
Future<String?> _copyWithKeys({required WidgetTester tester, required bool select}) async {
  String? copiedText;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == "Clipboard.setData") {
      copiedText = (call.arguments as Map<Object?, Object?>)["text"] as String?;
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
  await tester.sendKeyDownEvent(LogicalKeyboardKey.meta);
  if (select) await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.meta);
  await tester.pump();
  return copiedText;
}

Future<String?> _copySelection({required WidgetTester tester, required Finder area}) async {
  String? copiedText;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == "Clipboard.setData") {
      copiedText = (call.arguments as Map<Object?, Object?>)["text"] as String?;
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
  final selectionArea = tester.state<SelectionAreaState>(area);
  final copy = selectionArea.selectableRegion.contextMenuButtonItems.singleWhere(
    (item) => item.type == ContextMenuButtonType.copy,
  );
  (copy.onPressed ?? fail("the copy menu item is disabled"))();
  await tester.pump();
  return copiedText;
}

/// A page whose route gives it a [PregoRouteSelectionArea], as the desktop
/// router's transition does.
class const _RouteSelectionPage({super.name, required final Widget child}) extends Page<void> {
  @override
  Route<void> createRoute(BuildContext context) => _RouteSelectionRoute(settings: this, builder: (_) => child);
}

class _RouteSelectionRoute({super.settings, required super.builder}) extends MaterialPageRoute<void> {
  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => PregoRouteSelectionArea(route: this, child: child);
}
