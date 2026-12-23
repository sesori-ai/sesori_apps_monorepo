import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

const _page = Color(0xFF112233);

Widget _control({required Color color}) => ColoredBox(color: color);

Widget _layer({required List<Widget> children}) {
  return Theme(
    data: ThemeData(scaffoldBackgroundColor: _page),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 200,
          height: 100,
          child: PregoPageHaloLayer(child: Stack(children: children)),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets("every halo paints beneath every control, in its own control's shape", (tester) async {
    const pill = Color(0xFFFF0000);
    const neighbour = Color(0xFF00FF00);
    const composer = Color(0xFF0000FF);
    await tester.pumpWidget(
      _layer(
        children: [
          Positioned(
            left: 10,
            top: 10,
            width: 40,
            height: 20,
            child: PregoPageHalo(radius: 8, child: _control(color: pill)),
          ),
          Positioned(
            left: 56,
            top: 10,
            width: 40,
            height: 20,
            child: PregoPageHalo(radius: 8, child: _control(color: neighbour)),
          ),
          Positioned(
            left: 10,
            top: 40,
            width: 100,
            height: 30,
            child: PregoPageHalo(radius: 10, child: _control(color: composer)),
          ),
        ],
      ),
    );

    final pillShape = RRect.fromRectAndRadius(const Rect.fromLTWH(10, 10, 40, 20), const Radius.circular(8));
    final neighbourShape = RRect.fromRectAndRadius(const Rect.fromLTWH(56, 10, 40, 20), const Radius.circular(8));
    final composerShape = RRect.fromRectAndRadius(const Rect.fromLTWH(10, 40, 100, 30), const Radius.circular(10));
    expect(
      tester.renderObject(find.byType(PregoPageHaloLayer)),
      paints
        ..rrect(rrect: pillShape.inflate(5), color: _page)
        ..rrect(rrect: pillShape, color: _page)
        ..rrect(rrect: neighbourShape.inflate(5), color: _page)
        ..rrect(rrect: neighbourShape, color: _page)
        ..rrect(rrect: composerShape.inflate(5), color: _page)
        ..rrect(rrect: composerShape, color: _page)
        ..rect(color: pill)
        ..rect(color: neighbour)
        ..rect(color: composer),
    );
  });

  testWidgets("a fading control takes its halo with it", (tester) async {
    await tester.pumpWidget(
      _layer(
        children: [
          Positioned(
            left: 10,
            top: 10,
            width: 40,
            height: 20,
            child: Opacity(
              opacity: 0.5,
              child: PregoPageHalo(
                radius: 8,
                child: _control(color: const Color(0xFFFF0000)),
              ),
            ),
          ),
        ],
      ),
    );

    expect(
      tester.renderObject(find.byType(PregoPageHaloLayer)),
      paints..rrect(color: _page.withValues(alpha: 0.5)),
    );
  });

  testWidgets("a control and its halo keep presses from the content, which scrolls there and stays free between them", (
    tester,
  ) async {
    var taps = 0;
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            GestureDetector(
              onTap: () => taps++,
              child: ListView(
                controller: scroll,
                children: const [SizedBox(height: 3000, child: ColoredBox(color: _page))],
              ),
            ),
            const Positioned.fill(
              child: PregoPageHaloLayer(
                child: Stack(
                  children: [
                    Positioned(
                      left: 100,
                      top: 100,
                      child: PregoPageHalo(radius: 0, child: SizedBox.square(dimension: 40)),
                    ),
                    Positioned(
                      left: 200,
                      top: 100,
                      child: PregoPageHalo(radius: 0, child: SizedBox.square(dimension: 40)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    await tester.tapAt(const Offset(120, 120));
    await tester.tapAt(const Offset(143, 120));
    expect(taps, 0);
    await tester.tapAt(const Offset(170, 120));
    expect(taps, 1);
    await tester.dragFrom(const Offset(143, 120), const Offset(0, -60));
    expect(scroll.offset, greaterThan(0));
  });

  group("a halo leaves its own control's presses to the control:", () {
    var clicks = 0;
    setUp(() => clicks = 0);

    Widget page({required Widget control}) => MaterialApp(
      home: Material(
        child: PregoPageHaloLayer(
          child: Center(
            child: PregoPageHalo(
              radius: 8,
              child: SizedBox(width: 200, child: control),
            ),
          ),
        ),
      ),
    );

    testWidgets("a slow click and a right-click on a button", (tester) async {
      var rightClicks = 0;
      await tester.pumpWidget(
        page(
          control: InkWell(
            onTap: () => clicks++,
            onSecondaryTap: () => rightClicks++,
            child: const Text("Send"),
          ),
        ),
      );

      final press = await tester.startGesture(tester.getCenter(find.text("Send")));
      await tester.pump(const Duration(seconds: 1));
      await press.up();
      expect(clicks, 1);
      await tester.tap(find.text("Send"), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
      expect(rightClicks, 1);
    });

    testWidgets("a long-press in a text field opens its menu", (tester) async {
      final text = TextEditingController(text: "Draft");
      addTearDown(text.dispose);
      await tester.pumpWidget(page(control: TextField(controller: text)));

      await tester.longPressAt(tester.getTopLeft(find.byType(EditableText)) + const Offset(20, 8));
      await tester.pumpAndSettle();
      expect(find.text("Copy"), findsOneWidget);
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android}));

    testWidgets("a right-click in a text field opens its menu", (tester) async {
      final text = TextEditingController(text: "Draft");
      addTearDown(text.dispose);
      await tester.pumpWidget(page(control: TextField(controller: text)));

      await tester.tapAt(
        tester.getTopLeft(find.byType(EditableText)) + const Offset(20, 8),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text("Copy"), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets("a long-press on a card's selectable text selects it", (tester) async {
      SelectedContent? selected;
      await tester.pumpWidget(
        page(
          control: SelectionArea(
            onSelectionChanged: (content) => selected = content,
            child: const Text("Selectable"),
          ),
        ),
      );

      await tester.longPressAt(tester.getTopLeft(find.text("Selectable")) + const Offset(20, 8));
      await tester.pumpAndSettle();
      expect(selected?.plainText, "Selectable");
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android}));
  });
}
