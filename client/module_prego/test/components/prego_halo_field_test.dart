import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  // Inside its own package the shader has no package prefix.
  PregoHaloField.debugShaderAsset = "shaders/prego_halo_field.frag";

  final field = find.descendant(of: find.byType(PregoHaloField), matching: find.byType(CustomPaint));

  Widget host({
    bool arrived = false,
    bool settled = false,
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
          child: PregoHaloField(arrived: arrived, settled: settled, presenceAt: const Alignment(0, -0.35)),
        ),
      ),
    );
  }

  /// The shader compiles off the frame loop, so its future needs real time.
  Future<void> pumpUntilPainted(WidgetTester tester) async {
    for (var i = 0; i < 100 && field.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    expect(field, findsOneWidget);
  }

  testWidgets("fills its space in both themes, before and after the shader loads", (tester) async {
    for (final system in [PregoDesignSystem.dark, PregoDesignSystem.light]) {
      await tester.pumpWidget(host(designSystem: system));
      expect(tester.getSize(find.byType(PregoHaloField)), tester.view.physicalSize / tester.view.devicePixelRatio);

      await pumpUntilPainted(tester);
      expect(tester.getSize(field), tester.view.physicalSize / tester.view.devicePixelRatio);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets("keeps drifting while motion is allowed, through an arrival", (tester) async {
    await tester.pumpWidget(host());
    await pumpUntilPainted(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.binding.hasScheduledFrame, isTrue);

    await tester.pumpWidget(host(arrived: true));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(tester.binding.hasScheduledFrame, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets("holds a still frame under reduced motion, with no flare", (tester) async {
    await tester.pumpWidget(host(reduceMotion: true));
    await pumpUntilPainted(tester);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(host(arrived: true, reduceMotion: true));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets("stops drawing frames once settled, and drifts again when unsettled", (tester) async {
    await tester.pumpWidget(host());
    await pumpUntilPainted(tester);

    await tester.pumpWidget(host(settled: true));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(host());
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("settles into the page colour of the theme it stands in", (tester) async {
    for (final brightness in Brightness.values) {
      for (final theme in [
        buildPregoThemeData(brightness: brightness),
        buildPregoDesktopThemeData(brightness: brightness),
      ]) {
        final boundary = GlobalKey();
        await tester.pumpWidget(
          Theme(
            data: theme,
            child: RepaintBoundary(
              key: boundary,
              child: const PregoHaloField(arrived: false, settled: true, presenceAt: null),
            ),
          ),
        );
        await pumpUntilPainted(tester);
        final centre = await tester.runAsync(() async {
          final image = await tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary)).toImage();
          final bytes = await image.toByteData();
          final at = (image.height ~/ 2 * image.width + image.width ~/ 2) * 4;
          image.dispose();
          return bytes?.buffer.asUint8List(at, 3).toList();
        });
        final page = theme.scaffoldBackgroundColor;
        expect(centre, [
          for (final channel in [page.r, page.g, page.b]) closeTo(channel * 255, 1),
        ]);
      }
    }
  });

  testWidgets("still dissolves into the next surface under reduced motion", (tester) async {
    await tester.pumpWidget(host(reduceMotion: true));
    await pumpUntilPainted(tester);

    await tester.pumpWidget(host(settled: true, reduceMotion: true));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets("stops while its route is hidden, and drifts again when shown", (tester) async {
    await tester.pumpWidget(host(tickerEnabled: false));
    await pumpUntilPainted(tester);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(host());
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("stops while the app is hidden, and drifts again when it comes back", (tester) async {
    await tester.pumpWidget(host());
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

  testWidgets("holds still while the window is unfocused, and drifts again once focused", (tester) async {
    await tester.pumpWidget(host());
    await pumpUntilPainted(tester);
    expect(tester.hasRunningAnimations, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("a flare cut off by losing focus holds its frame, then plays on from it", (tester) async {
    Future<List<int>> pixels() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey("halo")));
      final bytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 0.25);
        final data = await image.toByteData();
        image.dispose();
        return data;
      });
      if (bytes == null) throw StateError("no pixels");
      return bytes.buffer.asUint8List();
    }

    Future<void> arrive({required int run}) async {
      Widget field({required bool arrived}) => KeyedSubtree(
        key: ValueKey(run),
        child: RepaintBoundary(
          key: const ValueKey("halo"),
          child: host(arrived: arrived),
        ),
      );
      await tester.pumpWidget(field(arrived: false));
      await pumpUntilPainted(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(field(arrived: true));
      await tester.pump();
    }

    // Straight through: 800 ms into the 1,400 ms flare.
    await arrive(run: 0);
    await tester.pump(const Duration(milliseconds: 800));
    final straight = await pixels();

    // Cut off 300 ms in, held still while unfocused, then 500 ms more.
    await arrive(run: 1);
    await tester.pump(const Duration(milliseconds: 300));
    final cut = await pixels();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(seconds: 1));
    expect(await pixels(), cut);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(await pixels(), cut);
    await tester.pump(const Duration(milliseconds: 500));
    expect(await pixels(), straight);
  });

  testWidgets("is decorative: a screen reader finds nothing in it", (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(host());
    await pumpUntilPainted(tester);

    expect(tester.getSemantics(find.byType(PregoHaloField)).label, isEmpty);
    semantics.dispose();
  });
}
