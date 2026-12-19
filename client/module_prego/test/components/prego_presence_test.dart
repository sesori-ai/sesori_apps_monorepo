import "dart:ui" as ui;

import "package:flutter/rendering.dart";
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
    bool speaking = false,
  }) {
    return MaterialApp(
      theme: ThemeData(extensions: [designSystem ?? PregoDesignSystem.dark]),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: TickerMode(
          enabled: tickerEnabled,
          child: Center(
            child: PregoPresence(phase: phase, diameter: 96, speaking: speaking),
          ),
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

  testWidgets("stops while the app is hidden, and moves again when it comes back", (tester) async {
    await tester.pumpWidget(host(phase: .waiting));
    await pumpUntilPainted(tester);
    expect(tester.hasRunningAnimations, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    // Flutter already stops frames while hidden; no ticker may even wait for one.
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("holds still while the window is unfocused, and moves again once focused", (tester) async {
    await tester.pumpWidget(host(phase: .waiting));
    await pumpUntilPainted(tester);
    expect(tester.hasRunningAnimations, isTrue);

    // An unfocused desktop window (or a phone under control centre) is inactive.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("losing focus freezes the frame it was on, and focus picks up from it", (tester) async {
    Future<List<int>> ringPixels() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.descendant(of: find.byType(PregoPresence), matching: find.byType(RepaintBoundary)),
      );
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData();
        image.dispose();
        return data;
      });
      if (bytes == null) throw StateError("no pixels");
      return bytes.buffer.asUint8List();
    }

    await tester.pumpWidget(host(phase: .resting));
    await pumpUntilPainted(tester);
    // Well past the ignite, and away from the reduced-motion pose.
    await tester.pump(const Duration(seconds: 3));
    final moving = await ringPixels();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(await ringPixels(), moving);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(await ringPixels(), moving);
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
                  PregoPresence(phase: .waiting, diameter: 96, speaking: false),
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

  group("speaking", () {
    /// The ring's pixel in its halo, just outside the line, on paper.
    Future<ui.Color> haloPixel(WidgetTester tester) async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.descendant(of: find.byType(PregoPresence), matching: find.byType(RepaintBoundary)),
      );
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData();
        image.dispose();
        return data;
      });
      if (bytes == null) throw StateError("no pixels");
      // 96 px box, R = 48 px: 0.95 R out along the diagonal, just past the line.
      const x = 48 + 32;
      const y = 48 + 32;
      const offset = (y * 96 + x) * 4;
      return ui.Color.fromARGB(
        bytes.getUint8(offset + 3),
        bytes.getUint8(offset),
        bytes.getUint8(offset + 1),
        bytes.getUint8(offset + 2),
      );
    }

    Future<(ui.Color, ui.Color)> haloBeforeAndAfter(WidgetTester tester, {required bool reduceMotion}) async {
      await tester.pumpWidget(host(phase: .resting, designSystem: PregoDesignSystem.light, reduceMotion: reduceMotion));
      await pumpUntilPainted(tester);
      await tester.pump(const Duration(seconds: 2));
      final before = await haloPixel(tester);
      await tester.pumpWidget(
        host(phase: .resting, designSystem: PregoDesignSystem.light, reduceMotion: reduceMotion, speaking: true),
      );
      await tester.pump(PregoPresence.speakingEaseIn + const Duration(milliseconds: 100));
      return (before, await haloPixel(tester));
    }

    testWidgets("lifts the halo while speaking", (tester) async {
      final (before, after) = await haloBeforeAndAfter(tester, reduceMotion: false);
      expect(after.a, greaterThan(before.a + 0.05));
    });

    testWidgets("under reduced motion only changes the colours, never the halo", (tester) async {
      final (before, after) = await haloBeforeAndAfter(tester, reduceMotion: true);
      expect(after.a, closeTo(before.a, 1 / 255));
      expect(after.toARGB32(), isNot(before.toARGB32()));
    });

    testWidgets("under reduced motion settles at once, drawing no frames", (tester) async {
      await tester.pumpWidget(host(phase: .resting, reduceMotion: true));
      await pumpUntilPainted(tester);
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);

      for (final speaking in [true, false]) {
        await tester.pumpWidget(host(phase: .resting, reduceMotion: true, speaking: speaking));
        await tester.pump();
        expect(tester.binding.hasScheduledFrame, isFalse);
      }
    });

    testWidgets("scrolled out of view, settles at once, drawing no frames", (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      Widget scrolled({required bool speaking}) => MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.dark]),
        home: CustomScrollView(
          controller: controller,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  PregoPresence(phase: .resting, diameter: 96, speaking: speaking),
                  const SizedBox(height: 3000),
                ],
              ),
            ),
          ],
        ),
      );
      await tester.pumpWidget(scrolled(speaking: false));
      await pumpUntilPainted(tester);
      controller.jumpTo(1200);
      await tester.pump();
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);

      for (final speaking in [true, false]) {
        await tester.pumpWidget(scrolled(speaking: speaking));
        await tester.pump();
        expect(tester.binding.hasScheduledFrame, isFalse);
      }
    });

    testWidgets("holds still while its route is hidden, even as it starts speaking", (tester) async {
      await tester.pumpWidget(host(phase: .resting, tickerEnabled: false));
      await pumpUntilPainted(tester);
      await tester.pump();
      await tester.pumpWidget(host(phase: .resting, tickerEnabled: false, speaking: true));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });
}
