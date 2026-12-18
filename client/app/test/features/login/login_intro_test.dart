import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/features/login/login_intro.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  Future<void> pumpIntro(WidgetTester tester, {bool reduceMotion = false}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.dark]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: const Scaffold(body: LoginIntro()),
        ),
      ),
    );
  }

  testWidgets("says Sesori runs on the user's computer and that connecting it comes next", (tester) async {
    await pumpIntro(tester);
    await tester.pump(const Duration(seconds: 2));

    expect(find.text("WELCOME TO SESORI"), findsOneWidget);
    expect(find.text("Your computer's AI,\nin your pocket.", findRichText: true), findsOneWidget);
    expect(
      find.text(
        "Sesori runs AI agents on your Mac, Linux or Windows computer, using Claude Code, Codex or another AI tool "
        "you have. You'll connect it next.",
      ),
      findsOneWidget,
    );
    expect(find.byType(PregoPresence), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("enters label, headline, then body", (tester) async {
    await pumpIntro(tester);
    final staggers = tester.widgetList<PregoStagger>(find.byType(PregoStagger)).map((stagger) => stagger.beat);
    expect(staggers, [PregoStaggerBeat.label, PregoStaggerBeat.headline, PregoStaggerBeat.body]);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets("reduced motion shows the text in place at once", (tester) async {
    await pumpIntro(tester, reduceMotion: true);
    final opacities = tester.widgetList<Opacity>(
      find.descendant(of: find.byType(PregoStagger), matching: find.byType(Opacity)),
    );
    expect(opacities.map((opacity) => opacity.opacity), everyElement(1));
  });

  testWidgets("screen readers hear the label in plain case", (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpIntro(tester, reduceMotion: true);
    expect(find.semantics.byLabel("Welcome to Sesori"), findsOne);
    semantics.dispose();
  });
}
