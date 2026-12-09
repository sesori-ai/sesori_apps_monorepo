import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  late List<String> picked;

  setUp(() => picked = []);

  Future<void> pumpList({required WidgetTester tester, required PregoInteractionMode mode}) async {
    tester.view.physicalSize = const Size(390, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PregoInteractionScope(
        mode: mode,
        child: MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          home: Scaffold(
            body: PregoPickerSearchList(
              searchHint: "Search",
              onQueryChanged: (_) {},
              rows: [
                for (final name in ["first", "second"])
                  PregoPickerSearchOption(isSelected: false, onPick: () => picked.add(name), child: Text(name)),
              ],
              emptyText: null,
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool highlighted({required WidgetTester tester, required String label}) {
    final row = find.ancestor(of: find.text(label), matching: find.byType(DecoratedBox)).first;
    return (tester.widget<DecoratedBox>(row).decoration as BoxDecoration).color != null;
  }

  Future<void> press({required WidgetTester tester, required LogicalKeyboardKey key}) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  testWidgets("a heading is in spaced capitals on phone and desktop", (tester) async {
    for (final mode in PregoInteractionMode.values) {
      await tester.pumpWidget(
        PregoInteractionScope(
          mode: mode,
          child: MaterialApp(
            theme: buildPregoThemeData(brightness: Brightness.light),
            home: Scaffold(
              body: PregoPickerSearchList(
                searchHint: "Search",
                onQueryChanged: (_) {},
                rows: [
                  const PregoPickerSearchHeading(text: "Recent"),
                  PregoPickerSearchOption(isSelected: false, onPick: () {}, child: const Text("first")),
                ],
                emptyText: null,
                onClose: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Recent"), findsNothing, reason: "$mode");
      expect(tester.widget<Text>(find.text("RECENT")).style?.letterSpacing, 0.8, reason: "$mode");
    }
  });

  testWidgets("under a pointer Down stops on the last option and Up goes back, for Enter to pick", (tester) async {
    await pumpList(tester: tester, mode: PregoInteractionMode.pointer);
    expect(highlighted(tester: tester, label: "first"), isTrue);

    await press(tester: tester, key: LogicalKeyboardKey.arrowDown);
    await press(tester: tester, key: LogicalKeyboardKey.arrowDown);
    expect(highlighted(tester: tester, label: "second"), isTrue);
    expect(highlighted(tester: tester, label: "first"), isFalse);
    await press(tester: tester, key: LogicalKeyboardKey.enter);
    expect(picked, ["second"]);

    await press(tester: tester, key: LogicalKeyboardKey.arrowUp);
    expect(highlighted(tester: tester, label: "first"), isTrue);
    await press(tester: tester, key: LogicalKeyboardKey.enter);
    expect(picked, ["second", "first"]);
  });

  testWidgets("rows added for the same query keep the option the user moved to; a new query starts from the top", (
    tester,
  ) async {
    final names = ValueNotifier(["first", "second"]);
    addTearDown(names.dispose);
    await tester.pumpWidget(
      PregoInteractionScope(
        mode: PregoInteractionMode.pointer,
        child: MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: names,
              builder: (context, names, _) => PregoPickerSearchList(
                searchHint: "Search",
                onQueryChanged: (_) {},
                rows: [
                  for (final name in names)
                    PregoPickerSearchOption(isSelected: false, onPick: () => picked.add(name), child: Text(name)),
                ],
                emptyText: null,
                onClose: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await press(tester: tester, key: LogicalKeyboardKey.arrowDown);
    names.value = ["first", "second", "third"];
    await tester.pumpAndSettle();
    await press(tester: tester, key: LogicalKeyboardKey.enter);
    expect(picked, ["second"]);

    await tester.enterText(find.byType(TextField), "s");
    names.value = ["first", "second"];
    await tester.pumpAndSettle();
    await press(tester: tester, key: LogicalKeyboardKey.enter);
    expect(picked, ["second", "first"]);
  });
}
