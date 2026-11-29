import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

const double _rowHeight = 80;

Widget _harness(
  List<String> items, {
  bool disableAnimations = false,
  VoidCallback? onTap,
  bool Function(String item) slidesWhenMoved = _neverSlides,
}) {
  return MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
        child: CustomScrollView(
          slivers: [
            PregoAnimatedSliverList<String>(
              items: items,
              itemKey: ValueKey<String>.new,
              slidesWhenMoved: slidesWhenMoved,
              slidesBehind: (_) => false,
              itemBuilder: (context, index, item) => GestureDetector(
                key: ValueKey("row-$item"),
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: SizedBox(
                  height: _rowHeight,
                  child: Text(item),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

bool _neverSlides(String item) => false;

void main() {
  testWidgets("rows that slide move from where they stood to their new places, keeping their rows", (tester) async {
    bool slides(String item) => item != "D";
    await tester.pumpWidget(_harness(["A", "B", "C", "D"], slidesWhenMoved: slides));
    double topOf(String item) => tester.getTopLeft(find.byKey(ValueKey("row-$item"))).dy;

    await tester.pumpWidget(_harness(["C", "A", "B", "D"], slidesWhenMoved: slides));
    // Nothing closes or opens: each row is still painted where it stood.
    expect(find.text("C"), findsOneWidget);
    expect([topOf("A"), topOf("B"), topOf("C"), topOf("D")], [0, _rowHeight, 2 * _rowHeight, 3 * _rowHeight]);

    await tester.pump(const Duration(milliseconds: 100));
    expect(topOf("C"), inExclusiveRange(0, 2 * _rowHeight));
    expect(topOf("A"), inExclusiveRange(0, _rowHeight));
    expect(topOf("D"), 3 * _rowHeight);

    await tester.pumpAndSettle();
    expect([topOf("C"), topOf("A"), topOf("B"), topOf("D")], [0, _rowHeight, 2 * _rowHeight, 3 * _rowHeight]);
  });

  testWidgets("a slide interrupted by another reorder carries on from where the rows stand", (tester) async {
    bool slides(String item) => true;
    await tester.pumpWidget(_harness(["A", "B"], slidesWhenMoved: slides));
    double topOf(String item) => tester.getTopLeft(find.byKey(ValueKey("row-$item"))).dy;

    await tester.pumpWidget(_harness(["B", "A"], slidesWhenMoved: slides));
    await tester.pump(const Duration(milliseconds: 60));
    final standing = topOf("B");

    // Put back: B turns round from where it stands instead of jumping.
    await tester.pumpWidget(_harness(["A", "B"], slidesWhenMoved: slides));
    expect(topOf("B"), moreOrLessEquals(standing));
    await tester.pumpAndSettle();
    expect([topOf("A"), topOf("B")], [0, _rowHeight]);
  });

  testWidgets("in a scrolled list, the first visible row moving among the sliding rows moves nothing else", (
    tester,
  ) async {
    bool slides(String item) => true;
    final rows = [for (var at = 0; at < 30; at++) "$at"];
    await tester.pumpWidget(_harness(rows, slidesWhenMoved: slides));
    final position = tester.state<ScrollableState>(find.byType(Scrollable)).position..jumpTo(10.5 * _rowHeight);
    await tester.pump();
    double topOf(String item) => tester.getTopLeft(find.byKey(ValueKey("row-$item"))).dy;
    final tops = {
      for (final item in ["10", "11", "12"]) item: topOf(item),
    };

    // The row under the top edge and the one below it swap, as a row dragged
    // up at the list's top edge passes another.
    await tester.pumpWidget(
      _harness(
        [...rows]
          ..insert(10, rows[11])
          ..removeAt(12),
        slidesWhenMoved: slides,
      ),
    );
    await tester.pumpAndSettle();
    expect(position.pixels, 10.5 * _rowHeight);
    expect([topOf("11"), topOf("10"), topOf("12")], [tops["10"], tops["11"], tops["12"]]);
  });

  testWidgets("in a scrolled list, a row arriving among sliding rows that moved the first visible one opens", (
    tester,
  ) async {
    bool slides(String item) => true;
    final rows = [for (var at = 0; at < 30; at++) "$at"];
    await tester.pumpWidget(_harness(rows, slidesWhenMoved: slides));
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(10.5 * _rowHeight);
    await tester.pump();

    // The first visible row and the next swap, and a row arrives between them.
    await tester.pumpWidget(
      _harness(
        [...rows.take(10), "11", "new", "10", ...rows.skip(12)],
        slidesWhenMoved: slides,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final opening = tester.getSize(
      find.ancestor(of: find.byKey(const ValueKey("row-new")), matching: find.byType(SizeTransition)),
    );
    expect(opening.height, inExclusiveRange(0, _rowHeight));
  });

  testWidgets("removed row closes while the following row moves into place", (tester) async {
    await tester.pumpWidget(_harness(["A", "B"]));
    expect(tester.getTopLeft(find.byKey(const ValueKey("row-B"))).dy, _rowHeight);

    await tester.pumpWidget(_harness(["B"]));
    expect(find.text("A"), findsOneWidget);

    // Row motions run from the frame after the update.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    final movingTop = tester.getTopLeft(find.byKey(const ValueKey("row-B"))).dy;
    expect(movingTop, greaterThan(0));
    expect(movingTop, lessThan(_rowHeight));

    await tester.pumpAndSettle();
    expect(find.text("A"), findsNothing);
    expect(tester.getTopLeft(find.byKey(const ValueKey("row-B"))).dy, 0);
  });

  testWidgets("a row that returns while it is still closing keeps one state", (tester) async {
    Widget list(List<String> items) => MaterialApp(
      home: CustomScrollView(
        slivers: [
          PregoAnimatedSliverList<String>(
            items: items,
            itemKey: ValueKey<String>.new,
            slidesWhenMoved: _neverSlides,
            slidesBehind: (_) => false,
            itemBuilder: (context, index, item) => SizedBox(
              height: _rowHeight,
              child: _Instance(label: item),
            ),
          ),
        ],
      ),
    );
    await tester.pumpWidget(list(["A", "B"]));
    await tester.pumpWidget(list(["B"]));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(list(["A", "B"]));
    final returning = _Instance.created;

    // Rebuilds while both copies of A are mounted must not swap or recreate them.
    for (var frame = 0; frame < 3; frame++) {
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpWidget(list(["A", "B"]));
      expect(_Instance.created, returning);
    }
    await tester.pumpAndSettle();

    expect(find.text("A#$returning"), findsOneWidget);
    expect(find.textContaining("A#"), findsOneWidget);
  });

  testWidgets("the last row remains mounted for its closing transition", (tester) async {
    await tester.pumpWidget(_harness(["A"]));

    await tester.pumpWidget(_harness([]));
    expect(find.text("A"), findsOneWidget);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    expect(tester.getSize(find.byType(SizeTransition)).height, inExclusiveRange(0, _rowHeight));

    await tester.pumpAndSettle();
    expect(find.text("A"), findsNothing);
  });

  testWidgets("an outgoing row is no longer interactive or exposed to semantics", (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    void onTap() => taps++;

    await tester.pumpWidget(_harness(["A"], onTap: onTap));
    expect(find.bySemanticsLabel("A"), findsOneWidget);

    await tester.pumpWidget(_harness([], onTap: onTap));
    expect(find.text("A"), findsOneWidget);
    expect(find.bySemanticsLabel("A"), findsNothing);

    await tester.tap(find.text("A"), warnIfMissed: false);
    expect(taps, 0);
    semantics.dispose();
  });

  testWidgets("an outgoing row gives up keyboard focus", (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    Widget list(List<String> items) => MaterialApp(
      home: CustomScrollView(
        slivers: [
          PregoAnimatedSliverList<String>(
            items: items,
            itemKey: ValueKey<String>.new,
            slidesWhenMoved: _neverSlides,
            slidesBehind: (_) => false,
            itemBuilder: (context, index, item) => Focus(focusNode: focus, child: Text(item)),
          ),
        ],
      ),
    );

    await tester.pumpWidget(list(["A"]));
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    await tester.pumpWidget(list([]));
    expect(find.text("A"), findsOneWidget);
    expect(focus.hasFocus, isFalse);
  });

  testWidgets("a filter change animates only the rows that land on screen", (tester) async {
    final items = [for (var i = 0; i < 100; i++) "$i"];
    Finder rowTransition(String item) => find.ancestor(of: find.text(item), matching: find.byType(SizeTransition));

    await tester.pumpWidget(_harness(["0"]));
    await tester.pumpWidget(_harness(items));

    // Animated rows start at zero height; animating all 100 built all 100.
    expect(find.byType(SizeTransition).evaluate().length, lessThan(30));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    expect(tester.getSize(rowTransition("1")).height, inExclusiveRange(0, _rowHeight));
    expect(tester.getSize(rowTransition("7")).height, inExclusiveRange(0, _rowHeight));
    expect(tester.getSize(rowTransition("13")).height, _rowHeight);
  });

  testWidgets("swapping 10,000 rows for 5 animates only the rows on screen", (tester) async {
    await tester.pumpWidget(_harness([for (var i = 0; i < 10000; i++) "row $i"]));

    await tester.pumpWidget(_harness(["A", "B", "C", "D", "E"]));
    // One ticker per animated row: the five new rows and the first 13 old
    // ones, as many as the 600 px test surface fits at 48 px or more each.
    expect(tester.binding.transientCallbackCount, 5 + 13);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    expect(find.text("A"), findsOneWidget);
    expect(find.text("row 0"), findsOneWidget);
    expect(find.text("row 20"), findsNothing);

    await tester.pumpAndSettle();
    expect(find.textContaining("row "), findsNothing);
    expect(find.byType(SizeTransition), findsNWidgets(5));
  });

  testWidgets("a row that returns while it is still closing gets a key of its own", (tester) async {
    await tester.pumpWidget(_harness(["A", "B"]));
    await tester.pumpWidget(_harness(["B"]));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.pumpWidget(_harness(["A", "B"]));
    await tester.pump(const Duration(milliseconds: 40));
    final copies = find.ancestor(of: find.text("A"), matching: find.byType(SizeTransition));
    final keys = [for (final element in copies.evaluate()) element.widget.key];
    expect(keys, hasLength(2));
    expect(keys.toSet(), hasLength(2));
  });

  testWidgets("rows appended below the viewport appear without animating", (tester) async {
    final items = [for (var i = 0; i < 20; i++) "$i"];
    await tester.pumpWidget(_harness(items));

    await tester.pumpWidget(_harness([...items, "20", "21"]));
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets("a scrolled list animates only the rows that land in view", (tester) async {
    final items = [for (var i = 0; i < 100; i++) "$i"];
    await tester.pumpWidget(_harness(items));
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(10 * _rowHeight);
    await tester.pump();

    // Rows leaving above the viewport go at once, and the row added among
    // the rows on screen opens in view.
    final next = [...items.sublist(5, 13), "new", ...items.sublist(13)];
    await tester.pumpWidget(_harness(next));
    expect(tester.binding.transientCallbackCount, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    final opening = find.ancestor(of: find.text("new"), matching: find.byType(SizeTransition));
    expect(tester.getSize(opening).height, inExclusiveRange(0, _rowHeight));

    await tester.pumpAndSettle();
    await tester.pumpWidget(_harness(["above", ...next]));
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets("rows arriving or leaving above a scrolled list move nothing on screen", (tester) async {
    final items = [for (var i = 0; i < 100; i++) "$i"];
    await tester.pumpWidget(_harness(items));
    // Row 40 straddles the top edge.
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(40.5 * _rowHeight);
    await tester.pump();
    final onScreen = ["40", "41", "42", "43", "44", "45", "46", "47"];
    double top(String item) => tester.getTopLeft(find.byKey(ValueKey("row-$item"))).dy;
    final before = {for (final item in onScreen) item: top(item)};

    // A heading and row 44 move to the top; rows leave and arrive in the
    // rows built just above the screen and far above it.
    await tester.pumpWidget(
      _harness([
        "heading",
        "44",
        ...items.sublist(0, 3),
        ...items.sublist(5, 38),
        "arrived",
        ...items.sublist(39, 44),
        ...items.sublist(45),
      ]),
    );
    // Only row 44 animates, closing where it stood.
    expect(tester.binding.transientCallbackCount, 1);
    // The frame the update lands in runs long, as a slow device's can; the
    // close still starts from the frame after it rather than ending at once.
    await tester.pump(const Duration(milliseconds: 400));
    final closing = <double>[];
    for (var frame = 0; frame <= 30; frame++) {
      for (final item in ["40", "41", "42", "43"]) {
        expect(top(item), before[item], reason: "row $item on frame $frame");
      }
      closing.add(top("45"));
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(closing.first, before["45"]);
    expect(closing, everyElement(inInclusiveRange(before["44"] ?? 0, before["45"] ?? 0)));
    for (var frame = 1; frame < closing.length; frame++) {
      expect(closing[frame - 1] - closing[frame], lessThan(_rowHeight / 4), reason: "row 45 on frame $frame");
    }
    await tester.pumpAndSettle();
    expect(top("45"), before["44"]);
    expect(top("46"), before["45"]);

    // The rows above the screen are all there when scrolled back up.
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(top("heading"), 0);
    expect(top("44"), _rowHeight);
    expect(top("0"), 2 * _rowHeight);
  });

  testWidgets("reduced motion removes a row without a transition delay", (tester) async {
    await tester.pumpWidget(_harness(["A"], disableAnimations: true));

    await tester.pumpWidget(_harness([], disableAnimations: true));
    await tester.pump();

    expect(find.text("A"), findsNothing);
  });
}

class const _Instance({required final String label}) extends StatefulWidget {
  static int created = 0;

  @override
  State<_Instance> createState() => _InstanceState();
}

class _InstanceState() extends State<_Instance> {
  final int id = ++_Instance.created;

  @override
  Widget build(BuildContext context) => Text("${widget.label}#$id");
}
