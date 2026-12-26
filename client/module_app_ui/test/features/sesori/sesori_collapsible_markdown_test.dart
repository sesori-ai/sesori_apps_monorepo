import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/sesori/sesori_agent_parts.dart";
import "package:sesori_app_ui/src/features/sesori/sesori_collapsible_markdown.dart";
import "package:sesori_app_ui/src/widgets/chat_link.dart";
import "package:theme_prego/module_prego.dart";

Widget _app({required String data, void Function(Uri url)? onOpened}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SingleChildScrollView(
      child: SesoriCollapsibleMarkdown(
        data: data,
        fadeColor: Colors.white,
        openExternalLink: ({required url, required mode}) async {
          onOpened?.call(url);
          return true;
        },
      ),
    ),
  ),
);

/// Ten paragraphs, far more than three lines.
final _long = [for (var i = 1; i <= 10; i++) "Paragraph $i"].join("\n\n");

const _toggle = ValueKey("sesori-collapsible.toggle");

double _height(WidgetTester tester) => tester.getSize(find.byType(SesoriCollapsibleMarkdown)).height;

void main() {
  testWidgets("long text shows its first lines over Show all", (tester) async {
    await tester.pumpWidget(_app(data: _long));

    expect(find.text("Show all"), findsOneWidget);
    expect(find.text("Show less"), findsNothing);
    final bodyHeight = tester.getSize(find.byType(SesoriAgentMarkdown)).height;
    final toggleHeight = tester.getSize(find.byKey(_toggle)).height;
    expect(_height(tester), lessThan(bodyHeight));
    expect(_height(tester) - toggleHeight, lessThan(bodyHeight / 2));
    // The layout's decision reaches focus traversal on the next frame.
    await tester.pump();
    expect(Focus.of(tester.element(find.text("Show all"))).canRequestFocus, isTrue);
  });

  testWidgets("Show all expands the text in place and Show less collapses it again", (tester) async {
    await tester.pumpWidget(_app(data: _long));
    final collapsed = _height(tester);

    await tester.tap(find.byKey(_toggle));
    await tester.pump();
    await tester.pump(SesoriCollapsibleMarkdown.toggleDuration ~/ 2);

    // Mid-way, the height moves between the two rather than snapping.
    final midway = _height(tester);
    expect(midway, greaterThan(collapsed));
    expect(midway, lessThan(tester.getSize(find.byType(SesoriAgentMarkdown)).height));

    await tester.pumpAndSettle();
    expect(find.text("Show less"), findsOneWidget);
    final bodyHeight = tester.getSize(find.byType(SesoriAgentMarkdown)).height;
    final toggleHeight = tester.getSize(find.byKey(_toggle)).height;
    expect(_height(tester), bodyHeight + toggleHeight);

    await tester.tap(find.byKey(_toggle));
    await tester.pumpAndSettle();

    expect(find.text("Show all"), findsOneWidget);
    expect(_height(tester), collapsed);
  });

  for (final (name, data) in [
    ("one line", "One line of instructions."),
    ("three short paragraphs", "Paragraph 1\n\nParagraph 2\n\nParagraph 3"),
  ]) {
    testWidgets("text that fits ($name) shows whole, without a button", (tester) async {
      await tester.pumpWidget(_app(data: data));

      expect(find.byKey(_toggle).hitTestable(), findsNothing);
      expect(find.text("Show all").hitTestable(), findsNothing);
      expect(_height(tester), tester.getSize(find.byType(SesoriAgentMarkdown)).height);
      await tester.pump();
      expect(Focus.of(tester.element(find.text("Show all"))).canRequestFocus, isFalse);
    });
  }

  testWidgets("a tap on a link opens its address", (tester) async {
    final opened = <Uri>[];
    await tester.pumpWidget(_app(data: "Read [the guide](https://example.com/guide) first.", onOpened: opened.add));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ChatLink));
    await tester.pumpAndSettle();

    expect(opened, [Uri.parse("https://example.com/guide")]);
  });
}
