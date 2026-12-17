import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  // Inside its own package the shader has no package prefix.
  PregoPresence.debugShaderAsset = "shaders/prego_presence.frag";

  final ring = find.descendant(of: find.byType(PregoPresence), matching: find.byType(CustomPaint));

  Widget host({
    required PregoPresencePhase phase,
    PregoDesignSystem? designSystem,
    bool reduceMotion = false,
    bool tickerEnabled = true,
  }) {
    return MaterialApp(
      theme: ThemeData(extensions: [designSystem ?? PregoDesignSystem.dark]),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: TickerMode(
          enabled: tickerEnabled,
          child: Center(child: PregoPresence(phase: phase, diameter: 96)),
        ),
      ),
    );
  }

  /// The shader compiles off the frame loop, so its future needs real time.
  Future<void> pumpUntilPainted(WidgetTester tester) async {
    for (var i = 0; i < 100 && ring.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    expect(ring, findsOneWidget);
  }

  testWidgets("holds its size before the shader is ready, then paints the ring in both themes", (tester) async {
    for (final system in [PregoDesignSystem.dark, PregoDesignSystem.light]) {
      await tester.pumpWidget(host(phase: .resting, designSystem: system));
      expect(tester.getSize(find.byType(PregoPresence)), const Size.square(96));

      await pumpUntilPainted(tester);
      expect(tester.getSize(find.byType(PregoPresence)), const Size.square(96));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets("keeps moving while motion is allowed", (tester) async {
    await tester.pumpWidget(host(phase: .waiting));
    await pumpUntilPainted(tester);
    await tester.pump(const Duration(seconds: 3));

    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("an arrival plays, and the ring keeps breathing after it", (tester) async {
    await tester.pumpWidget(host(phase: .waiting));
    await pumpUntilPainted(tester);

    await tester.pumpWidget(host(phase: .arrived));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 1200));

    expect(tester.binding.hasScheduledFrame, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets("holds a still frame under reduced motion, through a phase change", (tester) async {
    await tester.pumpWidget(host(phase: .waiting, reduceMotion: true));
    await pumpUntilPainted(tester);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(host(phase: .arrived, reduceMotion: true));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets("stops while its route is hidden, and moves again when shown", (tester) async {
    await tester.pumpWidget(host(phase: .waiting, tickerEnabled: false));
    await pumpUntilPainted(tester);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(host(phase: .waiting));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("stops while scrolled out of view, and moves again when scrolled back", (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.dark]),
        home: CustomScrollView(
          controller: controller,
          slivers: const [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  PregoPresence(phase: .waiting, diameter: 96),
                  SizedBox(height: 3000),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    await pumpUntilPainted(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);

    controller.jumpTo(1200);
    await tester.pump();
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    controller.jumpTo(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("is decorative: a screen reader finds nothing in it", (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(host(phase: .arrived));
    await pumpUntilPainted(tester);

    expect(tester.getSemantics(find.byType(PregoPresence)).label, isEmpty);
    semantics.dispose();
  });
}
