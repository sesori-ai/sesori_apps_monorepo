import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  Future<int Function()> pumpRow(WidgetTester tester, {required PregoInteractionMode mode}) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: Material(
          child: PregoInteractionScope(
            mode: mode,
            child: PregoReadableSelectionArea(
              page: true,
              child: Align(
                alignment: Alignment.topLeft,
                child: PregoSelectableTapTarget(
                  tappable: true,
                  child: InkWell(
                    mouseCursor: WidgetStateMouseCursor.clickable,
                    onTap: () => taps++,
                    child: const Padding(padding: EdgeInsets.all(16), child: Text("Add a DNS record")),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return () => taps;
  }

  Future<String?> dragAcross(WidgetTester tester) async {
    final text = find.text("Add a DNS record");
    final rect = tester.getRect(text);
    final gesture = await tester.startGesture(rect.centerLeft + const Offset(2, 0), kind: PointerDeviceKind.mouse);
    await tester.pump();
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(rect.centerLeft + Offset(rect.width * i / 10 - 2, 0));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    return tester
        .stateList<PregoReadableSelectionAreaState>(
          find.ancestor(of: text, matching: find.byType(PregoReadableSelectionArea)),
        )
        .map((area) => area.selectedText)
        .firstWhere((selected) => selected != null, orElse: () => null);
  }

  testWidgets(
    "under a pointer, a drag selects the target's text, and a click still taps it with the hand cursor",
    (tester) async {
      final taps = await pumpRow(tester, mode: PregoInteractionMode.pointer);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: tester.getCenter(find.text("Add a DNS record")));
      await tester.pump();
      expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1), SystemMouseCursors.click);
      await mouse.removePointer();

      expect(await dragAcross(tester), isNotEmpty);
      expect(taps(), 0, reason: "a drag is no tap");

      await tester.tap(find.text("Add a DNS record"), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(taps(), 1);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets("under touch, the target's text stays out of the selection", (tester) async {
    final taps = await pumpRow(tester, mode: PregoInteractionMode.touch);
    expect(await dragAcross(tester), isNull);

    await tester.tap(find.text("Add a DNS record"));
    await tester.pumpAndSettle();
    expect(taps(), 1);
  });
}
