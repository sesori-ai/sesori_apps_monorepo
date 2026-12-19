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

  testWidgets("is decorative: a screen reader finds nothing in it", (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(host());
    await pumpUntilPainted(tester);

    expect(tester.getSemantics(find.byType(PregoHaloField)).label, isEmpty);
    semantics.dispose();
  });
}
