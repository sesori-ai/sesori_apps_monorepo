import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/src/features/session_prompts/widgets/fitted_excerpt_lead.dart";

void main() {
  const style = TextStyle(fontSize: 14);
  const before = "Plan the bread morning, the cake evening and the ";

  /// The words shown before "tasting" in two lines of a 700 px row.
  Future<String> leadAt(WidgetTester tester, {required double textScale}) async {
    late String lead;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Builder(
            builder: (context) {
              lead = excerptLeadWithin(
                context: context,
                before: before,
                match: "tasting",
                style: style,
                matchStyle: style,
                maxWidth: 700,
                maxLines: 2,
              );
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return lead;
  }

  testWidgets("the words before a match stay whole where the match shows after them", (tester) async {
    expect(await leadAt(tester, textScale: 1), before);
  });

  testWidgets("at a large text size they begin at a later word, so the match still shows", (tester) async {
    // A line holds 25 of the test font's square characters.
    expect(await leadAt(tester, textScale: 2), "…cake evening and the ");
  });
}
