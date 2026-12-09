import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

const _page = Color(0xFF112233);

void main() {
  Future<void> pumpControls(WidgetTester tester, {required VoidCallback onContentTap}) => tester.pumpWidget(
    Theme(
      data: ThemeData(scaffoldBackgroundColor: _page),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: const Key("content"),
                behavior: HitTestBehavior.opaque,
                onTap: onContentTap,
              ),
            ),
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
  );

  testWidgets("paints the page under the whole controls and fades the content into it above", (tester) async {
    await pumpControls(tester, onContentTap: () {});
    final backdrop = find.byKey(const Key("backdrop"));
    final size = tester.getSize(backdrop);

    expect(size.width, 800);
    expect(
      find.descendant(of: backdrop, matching: find.byType(CustomPaint)),
      paints
        ..rect(rect: Offset.zero & size, color: _page)
        ..rect(rect: Rect.fromLTRB(0, -PregoBottomControlsBackdrop.fadeExtent, size.width, 0)),
    );
  });

  testWidgets("takes the presses on its surface, so nothing hidden beneath it acts", (tester) async {
    var contentTaps = 0;
    await pumpControls(tester, onContentTap: () => contentTaps++);
    final backdrop = tester.getRect(find.byKey(const Key("backdrop")));

    // Beside the control, on the surface.
    await tester.tapAt(backdrop.topRight + const Offset(-10, 10));
    expect(contentTaps, 0);

    // On the fade above it, the content still answers.
    await tester.tapAt(backdrop.topCenter - const Offset(0, PregoBottomControlsBackdrop.fadeExtent / 2));
    expect(contentTaps, 1);
  });
}
