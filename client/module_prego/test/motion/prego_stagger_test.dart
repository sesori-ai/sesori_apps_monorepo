import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  Widget host({bool reduceMotion = false, VoidCallback? onTap}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Column(
          children: [
            for (final beat in PregoStaggerBeat.values)
              PregoStagger(
                beat: beat,
                child: TextButton(onPressed: onTap ?? () {}, child: Text(beat.name)),
              ),
          ],
        ),
      ),
    );
  }

  double opacityOf(WidgetTester tester, PregoStaggerBeat beat) => tester
      .widget<Opacity>(
        find.descendant(of: find.widgetWithText(PregoStagger, beat.name), matching: find.byType(Opacity)),
      )
      .opacity;

  testWidgets("enters label, headline, body, actions in order, then rests", (tester) async {
    await tester.pumpWidget(host());
    for (final beat in PregoStaggerBeat.values) {
      expect(opacityOf(tester, beat), 0);
    }

    await tester.pump(const Duration(milliseconds: 400));
    expect(opacityOf(tester, .label), greaterThan(opacityOf(tester, .headline)));
    expect(opacityOf(tester, .headline), greaterThan(0));
    expect(opacityOf(tester, .body), 0);
    expect(opacityOf(tester, .actions), 0);

    await tester.pumpAndSettle();
    for (final beat in PregoStaggerBeat.values) {
      expect(opacityOf(tester, beat), 1);
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets("reduced motion shows everything in place at once", (tester) async {
    await tester.pumpWidget(host(reduceMotion: true));
    for (final beat in PregoStaggerBeat.values) {
      expect(opacityOf(tester, beat), 1);
    }
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets("screen readers and taps reach content that is still fading in", (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(host(onTap: () => taps++));

    expect(find.semantics.byLabel(PregoStaggerBeat.actions.name), findsOne);
    await tester.tap(find.text(PregoStaggerBeat.actions.name), warnIfMissed: false);
    expect(taps, 1);

    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets("rebuilding does not replay the entrance", (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    await tester.pumpWidget(host(onTap: () {}));
    await tester.pump();
    expect(opacityOf(tester, .label), 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
