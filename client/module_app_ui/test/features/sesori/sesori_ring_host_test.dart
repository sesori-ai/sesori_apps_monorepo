import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  late SesoriOpeningReporter reporter;

  Future<void> pumpHost(
    WidgetTester tester, {
    bool chatInView = true,
    bool reducedMotion = false,
    String sessionId = "ses-1",
    ScrollController? lines,
    bool collapses = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reducedMotion),
        child: SesoriRingHost(
          sessionId: sessionId,
          chatInView: chatInView,
          child: Builder(
            builder: (context) {
              reporter = SesoriRingHost.reporterOf(context) ?? ({required report}) {};
              const slot = SesoriRingSlot(sessionId: "ses-1");
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Stands in for the header, the dock before the title.
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        SesoriRingDock(collapses: collapses, gap: collapses ? _gap : 0),
                        const Text("Sesori"),
                      ],
                    ),
                  ),
                  // Stands in for the opening's lines, with the ring's slot above them.
                  Expanded(
                    child: switch (lines) {
                      null => const Center(child: slot),
                      final lines => ListView(
                        controller: lines,
                        children: const [
                          Center(child: slot),
                          SizedBox(height: 2000),
                        ],
                      ),
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Future<void> report(
    WidgetTester tester, {
    required SesoriRingPlace place,
    String sessionId = "ses-1",
    bool speaking = false,
  }) async {
    reporter(
      report: SesoriOpeningReport(sessionId: sessionId, place: place, speaking: speaking),
    );
    await tester.pump();
  }

  Rect ring(WidgetTester tester) => tester.getRect(find.byType(PregoPresence));
  Rect slot(WidgetTester tester) => tester.getRect(find.byType(SesoriRingSlot));
  Rect dock(WidgetTester tester) => tester.getRect(find.byType(SesoriRingDock));

  testWidgets("the ring speaks as its chat reports, centred and docked", (tester) async {
    bool speaking() => tester.widget<PregoPresence>(find.byType(PregoPresence)).speaking;
    await pumpHost(tester);
    await report(tester, place: SesoriRingPlace.centred, speaking: true);
    expect(speaking(), isTrue);

    await report(tester, place: SesoriRingPlace.docked, speaking: true);
    await tester.pump(const Duration(seconds: 1));
    expect(ring(tester), dock(tester));
    expect(speaking(), isTrue);

    await report(tester, place: SesoriRingPlace.docked);
    expect(speaking(), isFalse);

    // Another chat's words never reach this one's ring.
    await report(tester, place: SesoriRingPlace.docked, sessionId: "ses-2", speaking: true);
    expect(speaking(), isFalse);
  });

  testWidgets("draws no ring until the chat reports where it sits", (tester) async {
    await pumpHost(tester);
    expect(find.byType(PregoPresence), findsNothing);

    await report(tester, place: SesoriRingPlace.none);
    expect(find.byType(PregoPresence), findsNothing);
  });

  testWidgets("centred, the ring sits in the opening's slot at its full size", (tester) async {
    await pumpHost(tester);
    await report(tester, place: SesoriRingPlace.centred);

    expect(find.descendant(of: find.byType(SesoriRingSlot), matching: find.byType(PregoPresence)), findsOneWidget);
    expect(ring(tester).size, const Size.square(SesoriOpening.ringDiameter));
  });

  testWidgets("the user's first action flies the ring into the header over the slow token", (tester) async {
    await pumpHost(tester);
    await report(tester, place: SesoriRingPlace.centred);
    final from = slot(tester);
    final to = dock(tester);

    await report(tester, place: SesoriRingPlace.docked);
    await tester.pump(PregoMotion.slow ~/ 2);
    final halfway = ring(tester);
    expect(halfway.width, lessThan(from.width));
    expect(halfway.width, greaterThan(to.width));
    expect(halfway.top, lessThan(from.top));
    expect(halfway.top, greaterThan(to.top));

    await tester.pump(PregoMotion.slow);
    expect(find.descendant(of: find.byType(SesoriRingDock), matching: find.byType(PregoPresence)), findsOneWidget);
    expect(ring(tester), to);
    expect(to.width, SesoriRingHost.dockedDiameter);
  });

  testWidgets("under reduced motion the ring fades out where it was and in where it docks", (tester) async {
    await pumpHost(tester, reducedMotion: true);
    await report(tester, place: SesoriRingPlace.centred);
    final from = slot(tester);
    final to = dock(tester);

    await report(tester, place: SesoriRingPlace.docked);
    await tester.pump(SesoriOpening.reducedFade ~/ 2);
    expect(ring(tester), from);
    expect(_flightOpacity(tester), inExclusiveRange(0, 1));

    await tester.pump(SesoriOpening.reducedFade);
    expect(ring(tester), to);
    expect(_flightOpacity(tester), inExclusiveRange(0, 1));

    await tester.pump(SesoriOpening.reducedFade);
    expect(ring(tester), to);
    expect(find.descendant(of: find.byType(SesoriRingDock), matching: find.byType(PregoPresence)), findsOneWidget);
  });

  testWidgets("a chat that opens already done shows the ring docked, with no flight", (tester) async {
    await pumpHost(tester);
    await report(tester, place: SesoriRingPlace.none);
    await report(tester, place: SesoriRingPlace.docked);

    expect(ring(tester), dock(tester));
  });

  testWidgets("another chat's report, such as one fading out, draws no ring", (tester) async {
    await pumpHost(tester);
    await report(tester, place: SesoriRingPlace.centred, sessionId: "ses-old");

    expect(find.byType(PregoPresence), findsNothing);
  });

  testWidgets("the docked ring shows, and moves, on every tab", (tester) async {
    await pumpHost(tester, chatInView: false);
    await report(tester, place: SesoriRingPlace.docked);
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(PregoPresence), findsOneWidget);
    expect(ring(tester), dock(tester));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("switching to another tab mid-flight lands the ring in the dock at once, still in view", (
    tester,
  ) async {
    await pumpHost(tester);
    await report(tester, place: SesoriRingPlace.centred);
    await report(tester, place: SesoriRingPlace.docked);
    await tester.pump(PregoMotion.slow ~/ 2);

    await pumpHost(tester, chatInView: false);
    await tester.pump();

    expect(find.byType(PregoPresence), findsOneWidget);
    expect(find.descendant(of: find.byType(SesoriRingDock), matching: find.byType(PregoPresence)), findsOneWidget);
    expect(ring(tester), dock(tester));
  });

  testWidgets("switching to another chat mid-flight ends the flight at once", (tester) async {
    await pumpHost(tester);
    await report(tester, place: SesoriRingPlace.centred);
    await report(tester, place: SesoriRingPlace.docked);
    await tester.pump(PregoMotion.slow ~/ 2);

    await pumpHost(tester, sessionId: "ses-2");
    await tester.pump();

    await pumpHost(tester);
    expect(find.descendant(of: find.byType(SesoriRingDock), matching: find.byType(PregoPresence)), findsOneWidget);
  });

  testWidgets("a docked ring under another route schedules no frames", (tester) async {
    await pumpHost(tester, chatInView: false);
    await report(tester, place: SesoriRingPlace.docked);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isTrue);

    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            pageBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF000000)),
          ),
        );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets("a centred ring behind another tab schedules no frames, and moves again on Chat", (tester) async {
    await pumpHost(tester, chatInView: false);
    await report(tester, place: SesoriRingPlace.centred);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);

    await pumpHost(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("a ring scrolled out of sight docks with no flight and keeps moving", (tester) async {
    final lines = ScrollController();
    addTearDown(lines.dispose);
    await pumpHost(tester, lines: lines);
    await report(tester, place: SesoriRingPlace.centred);
    // Just out of sight, still built in the list's cache extent.
    lines.jumpTo(160);
    await tester.pump();
    await tester.pump();

    await report(tester, place: SesoriRingPlace.docked);
    await tester.pump();

    expect(ring(tester), dock(tester));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets("a quick switch away and back gives the ring only to the chat in view", (tester) async {
    // As the phone's shell cross-fades chats: the one fading out is not in view.
    Widget shell({required String chat}) => MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      home: SesoriRingHost(
        sessionId: chat,
        chatInView: true,
        child: Builder(
          builder: (context) {
            reporter = SesoriRingHost.reporterOf(context) ?? ({required report}) {};
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              layoutBuilder: (current, previous) => Stack(children: [...previous, ?current]),
              transitionBuilder: (child, animation) => AnimatedBuilder(
                animation: animation,
                builder: (context, _) => SessionDetailRouteVisibility(
                  isVisible: animation.status != AnimationStatus.reverse,
                  child: child,
                ),
              ),
              child: Center(
                key: ValueKey(chat),
                child: SesoriRingSlot(sessionId: chat),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpWidget(shell(chat: "ses-1"));
    await report(tester, place: SesoriRingPlace.centred);

    await tester.pumpWidget(shell(chat: "ses-2"));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(shell(chat: "ses-1"));
    await tester.pump(const Duration(milliseconds: 50));

    expect(tester.takeException(), isNull);
    expect(find.byType(PregoPresence), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PregoPresence), findsOneWidget);
  });

  testWidgets("without a host, the dock keeps the ring's room and the slot draws nothing", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            SesoriRingDock(),
            SesoriRingSlot(sessionId: "ses-1"),
          ],
        ),
      ),
    );

    expect(dock(tester).size, const Size.square(SesoriRingHost.dockedDiameter));
    expect(find.byType(PregoPresence), findsNothing);
  });

  group("a dock that collapses", () {
    double dockWidth(WidgetTester tester) => dock(tester).width;
    double titleLeft(WidgetTester tester) => tester.getTopLeft(find.text("Sesori")).dx;
    const open = SesoriRingHost.dockedDiameter + _gap;

    testWidgets("takes no room before the ring docks", (tester) async {
      await pumpHost(tester, collapses: true);
      expect(dockWidth(tester), 0);
      await report(tester, place: SesoriRingPlace.none);
      expect(dockWidth(tester), 0);
      await report(tester, place: SesoriRingPlace.centred);
      await tester.pump(const Duration(seconds: 1));

      expect(dockWidth(tester), 0);
      expect(titleLeft(tester), 16);
    });

    testWidgets("opens during the flight, and the ring lands where the dock starts", (tester) async {
      await pumpHost(tester, collapses: true);
      await report(tester, place: SesoriRingPlace.centred);
      final to = dock(tester).topLeft;

      await report(tester, place: SesoriRingPlace.docked);
      await tester.pump(PregoMotion.slow ~/ 2);
      expect(dockWidth(tester), inExclusiveRange(0, open));
      expect(titleLeft(tester), inExclusiveRange(16, 16 + open));

      await tester.pump(PregoMotion.slow);
      expect(dockWidth(tester), open);
      expect(titleLeft(tester), 16 + open);
      expect(ring(tester).topLeft, to);
      expect(ring(tester).size, const Size.square(SesoriRingHost.dockedDiameter));
    });

    testWidgets("is open at once, with no slide, for a chat that opens already done", (tester) async {
      await pumpHost(tester, collapses: true);
      await report(tester, place: SesoriRingPlace.none);
      await report(tester, place: SesoriRingPlace.docked);

      expect(dockWidth(tester), open);
      expect(titleLeft(tester), 16 + open);
      expect(ring(tester).topLeft, dock(tester).topLeft);
    });

    testWidgets("is open at once when the ring docks out of sight, with no flight", (tester) async {
      final lines = ScrollController();
      addTearDown(lines.dispose);
      await pumpHost(tester, collapses: true, lines: lines);
      await report(tester, place: SesoriRingPlace.centred);
      lines.jumpTo(160);
      await tester.pump();
      await tester.pump();

      await report(tester, place: SesoriRingPlace.docked);
      await tester.pump();
      expect(dockWidth(tester), open);
    });

    testWidgets("stays open once the ring has docked, through other chats and away from the chat", (tester) async {
      await pumpHost(tester, collapses: true);
      await report(tester, place: SesoriRingPlace.docked);

      await pumpHost(tester, collapses: true, sessionId: "ses-2");
      await report(tester, place: SesoriRingPlace.centred, sessionId: "ses-2");
      expect(dockWidth(tester), open);

      await pumpHost(tester, collapses: true, chatInView: false);
      expect(dockWidth(tester), open);
    });

    testWidgets("one that doesn't collapse, as for a chat whose opening is done, keeps the room and gap", (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Row(
            children: [
              SesoriRingDock(gap: _gap),
              Text("Sesori"),
            ],
          ),
        ),
      );
      expect(dockWidth(tester), open);
      expect(titleLeft(tester), open);
    });

    testWidgets("stays open when a later chat's ring flies in, with the title still", (tester) async {
      await pumpHost(tester, collapses: true, sessionId: "ses-2");
      await report(tester, place: SesoriRingPlace.docked, sessionId: "ses-2");
      final title = titleLeft(tester);
      expect(dockWidth(tester), open);

      await pumpHost(tester, collapses: true);
      await report(tester, place: SesoriRingPlace.centred);
      expect(dockWidth(tester), open);
      await report(tester, place: SesoriRingPlace.docked);
      for (var i = 0; i < 10; i++) {
        await tester.pump(PregoMotion.slow ~/ 10);
        expect(dockWidth(tester), open);
        expect(titleLeft(tester), title);
      }
      expect(ring(tester).topLeft, dock(tester).topLeft);
    });

    testWidgets("without a host, takes no room", (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Row(children: [SesoriRingDock(collapses: true), Text("Sesori")]),
        ),
      );
      expect(dockWidth(tester), 0);
    });
  });
}

const _gap = 12.0;

double _flightOpacity(WidgetTester tester) =>
    tester.widget<Opacity>(find.ancestor(of: find.byType(PregoPresence), matching: find.byType(Opacity)).first).opacity;
