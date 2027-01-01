import "package:flutter/gestures.dart" show PointerDeviceKind;
import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_laid_out_list_view.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  group("TranscriptLaidOutListView bottom edge", () {
    late ScrollController controller;
    late int carriedToNewestEnd;
    late bool rowsLeaving;

    setUp(() {
      controller = ScrollController();
      carriedToNewestEnd = 0;
      rowsLeaving = false;
    });
    tearDown(() => controller.dispose());

    // The scaffold resizes its body above the keyboard, as the session screen's does.
    Future<void> pumpList(
      WidgetTester tester, {
      required double inset,
      required bool detached,
      required double keyboard,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(viewInsets: EdgeInsets.only(bottom: keyboard)),
            child: Scaffold(
              body: TranscriptBottomInset(
                inset: inset,
                child: TranscriptLaidOutListView(
                  reverse: true,
                  controller: controller,
                  padding: const EdgeInsets.only(bottom: 8),
                  itemCount: 100,
                  onLaidOut: () {},
                  detached: () => detached,
                  rowsLeaving: () => rowsLeaving,
                  onCarriedToNewestEnd: () => carriedToNewestEnd++,
                  continuesBelow: false,
                  itemBuilder: (context, index) =>
                      SizedBox(key: ValueKey(index), height: 50, child: Text("row $index")),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    double rowTop(WidgetTester tester, {required int index}) => tester.getTopLeft(find.byKey(ValueKey(index))).dy;

    testWidgets("detached, the rows stay put as the inset grows and shrinks", (tester) async {
      await pumpList(tester, inset: 0, detached: true, keyboard: 0);
      controller.jumpTo(500);
      await tester.pump();
      final top = rowTop(tester, index: 15);

      await pumpList(tester, inset: 120, detached: true, keyboard: 0);
      expect(rowTop(tester, index: 15), top);
      expect(controller.offset, 620);

      await pumpList(tester, inset: 40, detached: true, keyboard: 0);
      expect(rowTop(tester, index: 15), top);
      expect(controller.offset, 540);
      expect(carriedToNewestEnd, 0);
    });

    testWidgets("detached while rows fold away, the rows stay put as the inset grows", (tester) async {
      rowsLeaving = true;
      await pumpList(tester, inset: 0, detached: true, keyboard: 0);
      controller.jumpTo(500);
      await tester.pump();
      final top = rowTop(tester, index: 15);

      await pumpList(tester, inset: 20, detached: true, keyboard: 0);
      expect(rowTop(tester, index: 15), top);
      expect(controller.offset, 520);
    });

    testWidgets("detached, the rows stay put as the keyboard opens and closes", (tester) async {
      await pumpList(tester, inset: 60, detached: true, keyboard: 0);
      controller.jumpTo(500);
      await tester.pump();
      final top = rowTop(tester, index: 15);

      await pumpList(tester, inset: 60, detached: true, keyboard: 300);
      expect(rowTop(tester, index: 15), top);
      expect(controller.offset, 800);

      await pumpList(tester, inset: 60, detached: true, keyboard: 0);
      expect(rowTop(tester, index: 15), top);
      expect(controller.offset, 500);
    });

    // The controls clear the home indicator as the keyboard uncovers it, so they
    // grow by what the page gains and only a rounding error is left.
    testWidgets("detached, the rows stay put as the keyboard's last pixels close", (tester) async {
      for (final offset in [500.0, 1500.0, 3000.0]) {
        await pumpList(tester, inset: 120, detached: true, keyboard: 34);
        controller.jumpTo(offset);
        await tester.pump();
        final index = offset ~/ 50 + 5;
        final top = rowTop(tester, index: index);
        for (var keyboard = 34.0; keyboard > 0.01; keyboard *= 0.83) {
          await pumpList(tester, inset: 154 - keyboard, detached: true, keyboard: keyboard);
          expect(tester.takeException(), isNull, reason: "$keyboard px left at $offset");
          expect(rowTop(tester, index: index), moreOrLessEquals(top), reason: "$keyboard px left at $offset");
        }
      }
    });

    testWidgets("following the newest end, the rows rise with the inset and the keyboard", (tester) async {
      await pumpList(tester, inset: 0, detached: false, keyboard: 0);
      final top = rowTop(tester, index: 0);

      await pumpList(tester, inset: 120, detached: false, keyboard: 0);
      expect(rowTop(tester, index: 0), top - 120);

      await pumpList(tester, inset: 120, detached: false, keyboard: 300);
      expect(rowTop(tester, index: 0), top - 420);
      expect(controller.offset, 0);
    });

    testWidgets("a glide back to the newest end is left to drive the offset", (tester) async {
      await pumpList(tester, inset: 120, detached: false, keyboard: 0);
      controller.jumpTo(300);
      await tester.pump();

      await pumpList(tester, inset: 40, detached: false, keyboard: 0);
      expect(controller.offset, 300);
    });

    testWidgets("detached, a shrink larger than the scroll offset settles at the newest end and says so", (
      tester,
    ) async {
      await pumpList(tester, inset: 120, detached: true, keyboard: 0);
      controller.jumpTo(30);
      await tester.pump();

      await pumpList(tester, inset: 0, detached: true, keyboard: 0);
      expect(controller.offset, 0);
      expect(carriedToNewestEnd, 1);
      final screenHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(tester.getBottomLeft(find.byKey(const ValueKey(0))).dy, screenHeight - 8);
    });
  });

  // The selection keeps a row alive when it scrolls away. The row still
  // rebuilds there, and a streamed paragraph with an inline link sorts its
  // pieces by where they are laid out, so the list lays that row out too.
  testWidgets("a long row stays put as rows below it swap heights", (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    // Row 18 folds away as row 19 unfolds, so only a rounding error is left.
    Future<void> pumpList({required double folded}) => tester.pumpWidget(
      MaterialApp(
        home: TranscriptLaidOutListView(
          reverse: true,
          controller: controller,
          itemCount: 100,
          onLaidOut: () {},
          detached: () => true,
          rowsLeaving: () => true,
          onCarriedToNewestEnd: () {},
          continuesBelow: false,
          itemBuilder: (context, index) => SizedBox(
            key: ValueKey(index),
            height: switch (index) {
              18 => 51.57 * (1 - folded),
              19 => 51.57 * folded,
              20 => 900,
              _ => 50,
            },
          ),
        ),
      ),
    );

    await pumpList(folded: 0);
    controller.jumpTo(1100);
    await tester.pump();
    final top = tester.getTopLeft(find.byKey(const ValueKey(20))).dy;
    for (var folded = 0.05; folded < 1; folded += 0.05) {
      await pumpList(folded: folded);
      expect(tester.takeException(), isNull, reason: "$folded folded");
      expect(tester.getTopLeft(find.byKey(const ValueKey(20))).dy, moreOrLessEquals(top));
    }
  });

  testWidgets("rows joining below an old part leave its rows still above tall bottom controls", (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Future<void> pumpList({required int joined}) => tester.pumpWidget(
      MaterialApp(
        home: TranscriptBottomInset(
          inset: 400,
          child: TranscriptLaidOutListView(
            reverse: true,
            controller: controller,
            itemCount: 60 + joined,
            findChildIndexCallback: (key) => key is ValueKey<int> ? key.value + joined : null,
            onLaidOut: () {},
            detached: () => true,
            rowsLeaving: () => false,
            onCarriedToNewestEnd: () {},
            continuesBelow: true,
            itemBuilder: (context, index) => SizedBox(key: ValueKey(index - joined), height: 30),
          ),
        ),
      ),
    );

    await pumpList(joined: 0);
    final top = tester.getTopLeft(find.byKey(const ValueKey(0))).dy;
    await pumpList(joined: 50);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byKey(const ValueKey(0))).dy, moreOrLessEquals(top));
    expect(find.byKey(const ValueKey(-1)), findsOneWidget);

    // Another page joins while a finger moves the list down to its end.
    final finger = await tester.startGesture(const Offset(200, 550));
    await finger.moveBy(const Offset(0, -20));
    await finger.moveBy(const Offset(0, -370));
    await tester.pump();
    final row = find.byKey(const ValueKey(-8));
    final held = tester.getTopLeft(row).dy;
    await finger.moveBy(const Offset(0, -15));
    await pumpList(joined: 100);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(row).dy, moreOrLessEquals(held - 15));
    await finger.moveBy(const Offset(0, -15));
    await tester.pump();
    expect(tester.getTopLeft(row).dy, moreOrLessEquals(held - 30));
    await finger.up();
  });

  testWidgets("a row the selection keeps alive off screen lays out a streamed paragraph with a link", (tester) async {
    final streamed = ValueNotifier(false);
    addTearDown(streamed.dispose);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final outer = GlobalKey<PregoReadableSelectionAreaState>();
    const firstKey = Key("first");
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: PregoReadableSelectionArea(
            key: outer,
            child: TranscriptLaidOutListView(
              controller: scroll,
              itemCount: 20,
              onLaidOut: () {},
              detached: () => true,
              rowsLeaving: () => false,
              onCarriedToNewestEnd: () {},
              continuesBelow: false,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 300),
                child: index == 0
                    ? ValueListenableBuilder(
                        valueListenable: streamed,
                        builder: (context, streamed, _) => PregoReadableSelectionArea(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("First message.", key: firstKey),
                              if (streamed)
                                const TextPartWidget(
                                  text: "Before [link](https://example.com) after.",
                                  isStreaming: true,
                                ),
                            ],
                          ),
                        ),
                      )
                    : PregoReadableSelectionArea(child: Text("Message $index.")),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    Future<void> drag({required Finder text, required int from, required int to}) async {
      final paragraph = tester.renderObject<RenderParagraph>(text);
      Offset at(int offset) => paragraph.localToGlobal(
        paragraph.getOffsetForCaret(TextPosition(offset: offset), Rect.zero) + Offset(0, paragraph.size.height / 2),
      );
      final gesture = await tester.startGesture(at(from), kind: PointerDeviceKind.mouse);
      await tester.pump();
      await gesture.moveTo(at(to));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      await gesture.removePointer();
    }

    await drag(
      text: find.descendant(of: find.byKey(firstKey), matching: find.byType(RichText)),
      from: 0,
      to: 5,
    );
    expect(outer.currentState?.selectedText, "First");

    scroll.jumpTo(3000);
    await tester.pump();
    streamed.value = true;
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pump();
    expect(tester.takeException(), isNull);

    scroll.jumpTo(0);
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
    final streamedText = find.descendant(of: find.byType(TextPartWidget), matching: find.byType(RichText)).first;
    await drag(text: streamedText, from: 0, to: "Before link after.".length);
    expect(outer.currentState?.selectedText, contains("after."));
  });
}
