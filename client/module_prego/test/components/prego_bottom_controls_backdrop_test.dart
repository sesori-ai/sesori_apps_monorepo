import "package:flutter/gestures.dart";
import "package:flutter/semantics.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

const _page = Color(0xFF112233);

/// What the rows under the controls answered.
final class _Presses() {
  int taps = 0;
  int longPresses = 0;
  int secondaryTaps = 0;
}

void main() {
  Future<ScrollController> pumpControls(
    WidgetTester tester, {
    required _Presses presses,
    ScrollBehavior? behavior,
  }) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final content = ListView.builder(
      controller: controller,
      itemCount: 100,
      itemExtent: 50,
      itemBuilder: (context, index) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => presses.taps++,
        onLongPress: () => presses.longPresses++,
        onSecondaryTap: () => presses.secondaryTaps++,
        child: Text("Row $index"),
      ),
    );
    await tester.pumpWidget(
      Theme(
        data: ThemeData(scaffoldBackgroundColor: _page),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: ScrollConfiguration(
              behavior: behavior ?? const ScrollBehavior(),
              child: Stack(
                children: [
                  Positioned.fill(child: content),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 100,
                    child: PregoBottomControlsBackdrop(
                      key: Key("backdrop"),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: SizedBox(width: 40, height: 40),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return controller;
  }

  Finder backdropPaint() => find.byKey(const Key("backdrop"));

  testWidgets("paints the page under the whole controls and fades the content into it above", (tester) async {
    await pumpControls(tester, presses: _Presses());
    final size = tester.getSize(find.byKey(const Key("backdrop")));

    expect(size.width, 800);
    expect(
      backdropPaint(),
      paints
        ..rect(rect: Rect.fromLTRB(0, -PregoBottomControlsBackdrop.fadeExtent, size.width, 0))
        ..rect(rect: Offset.zero & size, color: _page),
    );
  });

  testWidgets("leaves a desktop scrollbar's track clear", (tester) async {
    await pumpControls(tester, presses: _Presses(), behavior: const PregoDesktopScrollBehavior());
    final size = tester.getSize(find.byKey(const Key("backdrop")));

    expect(
      backdropPaint(),
      paints
        ..rect(rect: Rect.fromLTRB(0, -PregoBottomControlsBackdrop.fadeExtent, size.width - 12, 0))
        ..rect(rect: Rect.fromLTRB(0, 0, size.width - 12, size.height), color: _page),
    );
  });

  testWidgets("takes the presses on its surface, so nothing hidden beneath it acts", (tester) async {
    final presses = _Presses();
    await pumpControls(tester, presses: presses);
    final backdrop = tester.getRect(find.byKey(const Key("backdrop")));
    // Beside the control, on the surface.
    final beside = backdrop.topRight + const Offset(-10, 10);

    await tester.tapAt(beside);
    await tester.longPressAt(beside);
    await tester.tapAt(beside, buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect((presses.taps, presses.longPresses, presses.secondaryTaps), (0, 0, 0));

    // On the fade above it, the content still answers.
    await tester.tapAt(backdrop.topCenter - const Offset(0, PregoBottomControlsBackdrop.fadeExtent / 2));
    expect(presses.taps, 1);
  });

  testWidgets("adds no stop for a screen reader", (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpControls(tester, presses: _Presses());

    final shield = find.descendant(of: find.byKey(const Key("backdrop")), matching: find.byType(RawGestureDetector));
    final data = tester.getSemantics(shield.first).getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    expect(data.hasAction(SemanticsAction.longPress), isFalse);
    semantics.dispose();
  });

  testWidgets("lets a wheel and a drag beside the controls scroll the content", (tester) async {
    final controller = await pumpControls(tester, presses: _Presses());
    final beside = tester.getRect(find.byKey(const Key("backdrop"))).center;

    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(beside));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 200)));
    await tester.pumpAndSettle();
    expect(controller.offset, 200);

    await tester.dragFrom(beside, const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(300));
  });
}
