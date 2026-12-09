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
              PregoGroupedRow(key: const Key("tappable"), title: const Text("Tappable"), onTap: () {}),
              const PregoGroupedRow(key: Key("read-only"), title: Text("Read-only")),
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
                    PregoGroupedRow(key: const Key("row"), title: const Text("Open row"), onTap: () => rowTaps++),
                    const PregoGroupedRow(title: Text("Detail line")),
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
                  children: [PregoGroupedRow(key: const Key("row"), title: const Text("Row"), onTap: () => rowTaps++)],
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
