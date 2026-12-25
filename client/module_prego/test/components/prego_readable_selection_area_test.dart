import "dart:ui" show PointerDeviceKind;

import "package:flutter/gestures.dart" show kSecondaryButton;
import "package:flutter/rendering.dart";
import "package:flutter/scheduler.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("copy uses one newline regardless of visual block spacing", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PregoReadableSelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Heading"),
                SizedBox(height: 8),
                Text("First paragraph."),
                SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: "Second "),
                      TextSpan(
                        text: "bold",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: " paragraph."),
                    ],
                  ),
                ),
                SizedBox(height: 8),
                Row(mainAxisSize: MainAxisSize.min, children: [Text("•"), SizedBox(width: 8), Text("item one")]),
                SizedBox(height: 32),
                Row(mainAxisSize: MainAxisSize.min, children: [Text("•"), SizedBox(width: 8), Text("item two")]),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      await _copyAll(tester: tester),
      "Heading\nFirst paragraph.\nSecond bold paragraph.\n• item one\n• item two",
    );
  });

  testWidgets("preserves empty text blocks when requested", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PregoReadableSelectionArea(
            preserveEmptyLines: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("first"),
                Text(PregoReadableSelectionArea.emptyLineMarker),
                Text("third"),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(await _copyAll(tester: tester), "first\n\nthird");
  });

  testWidgets("preserves a literal marker in source text", (tester) async {
    final encodedSource = PregoReadableSelectionArea.encodeText(
      text: PregoReadableSelectionArea.emptyLineMarker,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PregoReadableSelectionArea(
            preserveEmptyLines: true,
            child: Text(encodedSource),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(await _copyAll(tester: tester), PregoReadableSelectionArea.emptyLineMarker);
  });

  testWidgets("updates empty-line preservation when the widget changes", (tester) async {
    Widget buildArea({required bool preserveEmptyLines}) {
      return MaterialApp(
        home: Scaffold(
          body: PregoReadableSelectionArea(
            preserveEmptyLines: preserveEmptyLines,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("first"),
                Text(PregoReadableSelectionArea.emptyLineMarker),
                Text("third"),
              ],
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(buildArea(preserveEmptyLines: false));
    await tester.pump();
    expect(await _copyAll(tester: tester), "first\nthird");

    await tester.pumpWidget(buildArea(preserveEmptyLines: true));
    await tester.pump();
    expect(await _copyAll(tester: tester), "first\n\nthird");
  });

  testWidgets("copy separates adjacent text on the same visual line", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PregoReadableSelectionArea(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [Text("•"), SizedBox(width: 8), Text("item")],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(await _copyAll(tester: tester), "• item");
  });

  testWidgets("partial copy preserves a boundary between selected blocks", (tester) async {
    const firstKey = Key("first");
    const secondKey = Key("second");
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PregoReadableSelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("First paragraph.", key: firstKey),
                SizedBox(height: 8),
                Text("Second paragraph.", key: secondKey),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final first = _renderParagraph(tester: tester, textKey: firstKey);
    final second = _renderParagraph(tester: tester, textKey: secondKey);
    final gesture = await tester.startGesture(
      _textPosition(paragraph: first, offset: 6),
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(gesture.removePointer);
    await tester.pump();
    await gesture.moveTo(_textPosition(paragraph: second, offset: 6));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(await _copySelection(tester: tester), "paragraph.\nSecond");
  });

  testWidgets("a selection across nested areas paints as one continuous highlight", (tester) async {
    const firstKey = Key("first");
    const bulletKey = Key("bullet");
    const lastKey = Key("last");
    final moved = ChangeNotifier();
    addTearDown(moved.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PregoReadableSelectionArea(
            child: PregoNestedSelectionHighlight(
              moved: moved,
              child: const Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 400,
                      child: PregoReadableSelectionArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("First message.", key: firstKey),
                            SizedBox(height: 12),
                            Row(
                              children: [
                                Text("•", key: bulletKey),
                                SizedBox(width: 8),
                                Text("An item"),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 40),
                    SizedBox(
                      width: 400,
                      child: PregoReadableSelectionArea(child: Text("Last message.", key: lastKey)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final first = _renderParagraph(tester: tester, textKey: firstKey);
    final last = _renderParagraph(tester: tester, textKey: lastKey);
    final gesture = await tester.startGesture(
      _textPosition(paragraph: first, offset: 6),
      kind: PointerDeviceKind.mouse,
    );
    addTearDown(gesture.removePointer);
    await tester.pump();
    await gesture.moveTo(_textPosition(paragraph: last, offset: 4));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    // The text paints no boxes of its own, which would show as patches.
    for (final key in [firstKey, bulletKey, lastKey]) {
      expect(_renderParagraph(tester: tester, textKey: key).selectionColor?.a, 0);
    }

    final highlight = tester.renderObject<RenderBox>(find.byType(PregoNestedSelectionHighlight));
    Offset local(Offset global) => highlight.globalToLocal(global);
    final firstLine = _lineCenter(paragraph: first);
    final lastLine = _lineCenter(paragraph: last);
    final bullet = tester.getCenter(find.byKey(bulletKey));
    final gapBelowFirst = (tester.getBottomLeft(find.byKey(firstKey)).dy + bullet.dy) / 2;
    final gapBetweenAreas = tester.getTopLeft(find.byKey(lastKey)).dy - 20;
    final color = DefaultSelectionStyle.of(tester.element(find.byType(PregoNestedSelectionHighlight))).selectionColor;
    expect(
      highlight,
      paints..path(
        color: color,
        includes: [
          // The first line, from the start to the areas' far edge.
          local(Offset(_textPosition(paragraph: first, offset: 8).dx, firstLine.dy)),
          local(Offset(410, firstLine.dy)),
          // The gap between paragraphs, the bullet, and the gap between areas.
          local(Offset(30, gapBelowFirst)),
          local(bullet),
          local(Offset(400, gapBetweenAreas)),
          // The last line, from the near edge to the end.
          local(Offset(22, lastLine.dy)),
          local(Offset(_textPosition(paragraph: last, offset: 2).dx, lastLine.dy)),
        ],
        excludes: [
          local(Offset(22, firstLine.dy)),
          local(Offset(_textPosition(paragraph: last, offset: 8).dx, lastLine.dy)),
          local(Offset(10, gapBetweenAreas)),
          local(Offset(430, gapBetweenAreas)),
        ],
      ),
    );
    // Copying, which clears the selection on a phone, is as it was.
    expect(await _copySelection(tester: tester), "message.\n• An item\nLast");
  });

  group("a cross-message selection's highlight repaints after a rebuild drops", () {
    // A rebuild that drops selected text, as a streamed message's or a list's
    // does, leaves it registered until the frame ends, after the paint.
    Future<void> selectAcrossAndRebuild({
      required WidgetTester tester,
      required Widget Function({required bool rebuilt}) lastMessage,
    }) async {
      const firstKey = Key("first");
      final rebuilt = ValueNotifier(false);
      addTearDown(rebuilt.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PregoReadableSelectionArea(
              child: PregoNestedSelectionHighlight(
                moved: rebuilt,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PregoReadableSelectionArea(child: Text("First message.", key: firstKey)),
                      const SizedBox(height: 40),
                      ValueListenableBuilder(
                        valueListenable: rebuilt,
                        builder: (context, rebuilt, _) => lastMessage(rebuilt: rebuilt),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final first = _renderParagraph(tester: tester, textKey: firstKey);
      final gesture = await tester.startGesture(
        _textPosition(paragraph: first, offset: 6),
        kind: PointerDeviceKind.mouse,
      );
      addTearDown(gesture.removePointer);
      await tester.pump();
      await gesture.moveTo(tester.getBottomRight(find.byType(Scaffold)) - const Offset(30, 30));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(find.byType(PregoNestedSelectionHighlight), paints..path());

      rebuilt.value = true;
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(PregoNestedSelectionHighlight), paints..path());
    }

    testWidgets("a selected text in a message", (tester) async {
      await selectAcrossAndRebuild(
        tester: tester,
        lastMessage: ({required rebuilt}) => PregoReadableSelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Last message."),
              // A new widget, not an update, as a markdown block's kind changes.
              Text("Streamed text.", key: ValueKey(rebuilt)),
            ],
          ),
        ),
      );
    });

    testWidgets("a selected message", (tester) async {
      await selectAcrossAndRebuild(
        tester: tester,
        lastMessage: ({required rebuilt}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PregoReadableSelectionArea(child: Text("Middle message.")),
            if (!rebuilt) const PregoReadableSelectionArea(child: Text("Last message.")),
          ],
        ),
      );
    });
  });

  testWidgets("reading a selection in the frame a rebuild drops selected text skips that text", (tester) async {
    final outer = GlobalKey<PregoReadableSelectionAreaState>();
    final rebuilt = ValueNotifier(false);
    addTearDown(rebuilt.dispose);
    String? readInRebuildFrame;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PregoReadableSelectionArea(
            key: outer,
            child: ValueListenableBuilder(
              valueListenable: rebuilt,
              builder: (context, rebuilt, _) => CustomPaint(
                // Reads the selection while the frame paints, before the
                // dropped text unregisters.
                foregroundPainter: _OnPaint(
                  onPaint: rebuilt ? () => readInRebuildFrame = outer.currentState?.selectedText : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PregoReadableSelectionArea(child: Text("First message.")),
                    PregoReadableSelectionArea(child: Text("Last message.", key: ValueKey(rebuilt))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    outer.currentState?.selectAll();
    await tester.pump();
    final before = outer.currentState?.selectedText;
    expect(before, contains("Last message."));

    rebuilt.value = true;
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(readInRebuildFrame, isNotNull);
  });

  group("a message the selection keeps alive off screen takes streamed text", () {
    const firstKey = Key("first");
    const streamedKey = Key("streamed");

    // A list keeps a message that holds part of the selection alive when it
    // scrolls away. The message still rebuilds there, but the list lays out
    // its new text only once it scrolls back.
    Future<void> selectScrollAwayAndStream({
      required WidgetTester tester,
      required Widget Function({required bool streamed}) message,
    }) async {
      final streamed = ValueNotifier(false);
      addTearDown(streamed.dispose);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final outer = GlobalKey<PregoReadableSelectionAreaState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PregoReadableSelectionArea(
              key: outer,
              child: ListView.builder(
                controller: scroll,
                itemCount: 20,
                // Rows size to their text, as transcript rows do, so a
                // change in a row's text lays out the list, not the row alone.
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 300),
                  child: index == 0
                      ? ValueListenableBuilder(
                          valueListenable: streamed,
                          builder: (context, streamed, _) =>
                              PregoReadableSelectionArea(child: message(streamed: streamed)),
                        )
                      : PregoReadableSelectionArea(child: Text("Message $index.")),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      Future<void> drag({required Key textKey, required int from, required int to}) async {
        final paragraph = _renderParagraph(tester: tester, textKey: textKey);
        final gesture = await tester.startGesture(
          _textPosition(paragraph: paragraph, offset: from),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await gesture.moveTo(_textPosition(paragraph: paragraph, offset: to));
        await tester.pump();
        await gesture.up();
        await tester.pump();
        await gesture.removePointer();
      }

      await drag(textKey: firstKey, from: 0, to: 5);
      expect(outer.currentState?.selectedText, "First");

      scroll.jumpTo(3000);
      await tester.pump();
      streamed.value = true;
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Back on screen, the streamed text joins the selection.
      scroll.jumpTo(0);
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      final streamedText = _renderParagraph(tester: tester, textKey: streamedKey).text.toPlainText();
      await drag(textKey: streamedKey, from: 0, to: streamedText.length);
      expect(outer.currentState?.selectedText, contains("Streamed text."));
    }

    testWidgets("beside the selected text", (tester) async {
      await selectScrollAwayAndStream(
        tester: tester,
        message: ({required streamed}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("First message.", key: firstKey),
            if (streamed) const Text("Streamed text.", key: streamedKey),
          ],
        ),
      );
    });

    testWidgets("in place of the selected text", (tester) async {
      await selectScrollAwayAndStream(
        tester: tester,
        // A new widget, not an update, as a markdown block's kind changes.
        message: ({required streamed}) => streamed
            ? const Text("First message. Streamed text.", key: streamedKey)
            : const Text("First message.", key: firstKey),
      );
    });
  });

  testWidgets("a nested area still selects after it left the selection around it and joined it again", (tester) async {
    final page = GlobalKey<PregoReadableSelectionAreaState>();
    Future<void> show({required bool covered}) {
      final area = PregoReadableSelectionArea(key: page, child: const Text("Nested text"));
      return tester.pumpWidget(
        MaterialApp(
          home: PregoReadableSelectionArea(child: covered ? SelectionContainer.disabled(child: area) : area),
        ),
      );
    }

    // As a side panel's page does when another one opens over it and closes.
    for (final covered in [false, true, false]) {
      await show(covered: covered);
      // New text joins its area's selection by the next frame.
      tester.binding.scheduleFrame();
      await tester.pumpAndSettle();
      page.currentState?.selectAll();
      await tester.pumpAndSettle();
      expect(page.currentState?.selectedText, "Nested text", reason: "covered: $covered");
    }
  });

  // An exception while a dropped message unmounts stops the frame's
  // unmounting, so the rest of the message is never disposed. Its area must
  // not stay in the list's selection, where ordering new text measures it.
  testWidgets("a message left out of the tree by a failed unmount leaves the list's selection", (tester) async {
    final rows = ValueNotifier(["a", "b", "c"]);
    addTearDown(rows.dispose);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PregoReadableSelectionArea(
            child: ValueListenableBuilder(
              valueListenable: rows,
              builder: (context, rows, _) => ListView(
                controller: scroll,
                children: [
                  for (final row in rows)
                    Padding(
                      key: ValueKey(row),
                      padding: const EdgeInsets.only(bottom: 300),
                      child: PregoReadableSelectionArea(
                        child: Column(
                          children: [
                            // Unmounted before the text, which stays in the area.
                            if (row == "a") const _ThrowsOnDispose(),
                            Text("Message $row."),
                          ],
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
    await tester.pump();

    rows.value = ["b", "c"];
    await tester.pump();
    expect(tester.takeException(), isStateError);

    // New text joins the list's selection, which orders it among the rest.
    rows.value = ["b", "c", "d"];
    await tester.pump();
    scroll.jumpTo(10);
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  // A text's selection takes its new text only after the frame. An event that
  // reaches it first, as one from another selection's update after the frame
  // can, finds it empty, and it leaves its message while the event iterates
  // the message's texts.
  for (final selectAll in [false, true]) {
    testWidgets("${selectAll ? "selecting all" : "clearing"} in the frame a message's text streams in", (
      tester,
    ) async {
      final text = ValueNotifier("Message");
      addTearDown(text.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PregoReadableSelectionArea(
              child: ListView(
                children: [
                  PregoReadableSelectionArea(
                    child: Column(
                      children: [
                        ValueListenableBuilder(valueListenable: text, builder: (context, text, _) => Text(text)),
                        const Text("Footer"),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final area = tester.state<PregoReadableSelectionAreaState>(find.byType(PregoReadableSelectionArea).first);
      // Runs before the streamed text's selection takes the new text.
      SchedulerBinding.instance.addPostFrameCallback((_) => selectAll ? area.selectAll() : area.clearSelection());
      text.value = "Message streamed";
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(await _copyAll(tester: tester), "Message streamed\nFooter");
    });
  }

  testWidgets(
    "the toolbar stays at the selection's start while its end scrolls far out of view",
    (tester) async {
      // The list builds nothing beyond the screen, so the selection keeps the
      // end's message alive off screen, where it has no place.
      final scroll = ScrollController(initialScrollOffset: 416);
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PregoReadableSelectionArea(
              child: ListView.builder(
                controller: scroll,
                scrollCacheExtent: const ScrollCacheExtent.pixels(0),
                itemCount: 6,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 400),
                  child: PregoReadableSelectionArea(child: Text("Message $index.", key: ValueKey(index))),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final start = _renderParagraph(tester: tester, textKey: const ValueKey(1));
      final gesture = await tester.startGesture(
        _textPosition(paragraph: start, offset: 1),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await gesture.moveTo(
        _textPosition(
          paragraph: _renderParagraph(tester: tester, textKey: const ValueKey(2)),
          offset: 7,
        ),
      );
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      await gesture.removePointer();
      // A right-click shows the toolbar, as a long-press does on a phone.
      await tester.tapAt(
        start.localToGlobal(const Offset(30, 5)),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(find.text("Copy"), findsOneWidget);

      // Scrolling up takes the end's message below the screen.
      for (final offset in [316.0, 216.0, 116.0, 16.0]) {
        scroll.jumpTo(offset);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      expect(find.byKey(const ValueKey(2)), findsNothing);
      expect(find.text("Copy"), findsOneWidget);
      // Anchored at the start, just above it.
      final startTop = tester.getTopLeft(find.byKey(const ValueKey(1))).dy;
      expect(tester.getBottomLeft(find.text("Copy")).dy, lessThan(startTop));
      expect(tester.getTopLeft(find.text("Copy")).dy, greaterThan(startTop - 200));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    "up and down move a text field's caret on a selectable page",
    (tester) async {
      final multiLine = TextEditingController(text: "one\ntwo\nthree");
      final singleLine = TextEditingController(text: "search");
      addTearDown(multiLine.dispose);
      addTearDown(singleLine.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PregoReadableSelectionArea(
              page: true,
              child: Column(
                children: [
                  const Text("Selectable text"),
                  TextField(key: const Key("multi"), controller: multiLine, maxLines: null),
                  TextField(key: const Key("single"), controller: singleLine),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key("multi")));
      await tester.pump();
      multiLine.selection = const TextSelection.collapsed(offset: 13);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(multiLine.selection.extentOffset, 7);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(multiLine.selection.extentOffset, 13);

      // A single-line field jumps to its start or end, as on macOS.
      await tester.tap(find.byKey(const Key("single")));
      await tester.pump();
      singleLine.selection = const TextSelection.collapsed(offset: 3);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(singleLine.selection.extentOffset, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(singleLine.selection.extentOffset, 6);
    },
    variant: TargetPlatformVariant.desktop(),
  );
}

/// The middle of [paragraph]'s first line, in global coordinates.
Offset _lineCenter({required RenderParagraph paragraph}) =>
    paragraph.localToGlobal(Offset(0, paragraph.size.height / 2));

Future<String?> _copyAll({required WidgetTester tester}) async {
  final selectionArea = tester.state<SelectionAreaState>(find.byType(SelectionArea));
  selectionArea.selectableRegion.selectAll();
  await tester.pump();
  return await _copySelection(tester: tester);
}

Future<String?> _copySelection({required WidgetTester tester}) async {
  String? copiedText;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == "Clipboard.setData") {
      copiedText = (call.arguments as Map<Object?, Object?>)["text"] as String?;
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

  final selectionArea = tester.state<SelectionAreaState>(find.byType(SelectionArea));
  final copy = selectionArea.selectableRegion.contextMenuButtonItems.singleWhere(
    (item) => item.type == ContextMenuButtonType.copy,
  );
  (copy.onPressed ?? fail("the copy menu item is disabled"))();
  await tester.pump();
  return copiedText;
}

RenderParagraph _renderParagraph({required WidgetTester tester, required Key textKey}) {
  return tester.renderObject<RenderParagraph>(
    find.descendant(of: find.byKey(textKey), matching: find.byType(RichText)),
  );
}

Offset _textPosition({required RenderParagraph paragraph, required int offset}) {
  const caret = Rect.fromLTWH(0, 0, 2, 20);
  return paragraph.localToGlobal(
        paragraph.getOffsetForCaret(TextPosition(offset: offset), caret) + Offset(0, paragraph.preferredLineHeight),
      ) +
      const Offset(0, -2);
}

class const _ThrowsOnDispose() extends StatefulWidget {
  @override
  State<_ThrowsOnDispose> createState() => _ThrowsOnDisposeState();
}

class _ThrowsOnDisposeState() extends State<_ThrowsOnDispose> {
  @override
  void dispose() {
    super.dispose();
    throw StateError("failed to unmount");
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class _OnPaint({required final VoidCallback? onPaint}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => onPaint?.call();

  @override
  bool shouldRepaint(_OnPaint oldDelegate) => true;
}
