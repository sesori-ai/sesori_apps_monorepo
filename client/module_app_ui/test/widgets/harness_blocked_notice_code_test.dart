import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/widgets/harness_blocked_notice.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  testWidgets("a blocked harness notice shows its hint's command as code", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: HarnessBlockedNotice(
            title: "Grok needs sign-in",
            details: "Run `grok login` on this machine, then retry setup detection.",
            onOpenHarnessSettings: null,
            onShowBridgeUpdate: null,
            recheck: null,
          ),
        ),
      ),
    );

    expect(find.textContaining("`"), findsNothing);
    final spans = <TextSpan>[];
    tester
        .widget<RichText>(find.descendant(of: find.byType(PregoInlineCodeText), matching: find.byType(RichText)))
        .text
        .visitChildren((span) {
          if (span is TextSpan && span.text != null) spans.add(span);
          return true;
        });
    expect(spans.singleWhere((span) => span.text == "grok login").style?.fontFamily, PregoTextTheme.monoFontFamily);
  });
}
