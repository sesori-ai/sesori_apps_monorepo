import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_shared/sesori_shared.dart" show issueReportsEnabled;
import "package:theme_prego/module_prego.dart";

void main() {
  Future<void> pumpAppInfo({
    required WidgetTester tester,
    required VoidCallback? onBookCall,
    required VoidCallback onReportIssue,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: buildPregoThemeData(brightness: Brightness.dark),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: SettingsAppInfo(
            onBookCall: onBookCall,
            onReportIssue: onReportIssue,
            openSupportLink: ({required url}) async {},
            openLegalDocument: ({required document}) async {},
            loadAppVersionInfo: () async => null,
            logo: null,
          ),
        ),
      ),
    ),
  );

  testWidgets("leads the Support section with the CEO call when it is offered", (tester) async {
    var taps = 0;
    await pumpAppInfo(tester: tester, onBookCall: () => taps++, onReportIssue: () {});

    final bookCall = find.text("Book a call with the CEO");
    expect(tester.getTopLeft(bookCall).dy, lessThan(tester.getTopLeft(find.text("Email")).dy));

    await tester.tap(bookCall);
    expect(taps, 1);
  });

  testWidgets("hides the CEO call when it is not offered", (tester) async {
    await pumpAppInfo(tester: tester, onBookCall: null, onReportIssue: () {});

    expect(find.text("Book a call with the CEO"), findsNothing);
    expect(find.text("Email"), findsOneWidget);
  });

  testWidgets("opens the issue editor from the Report an issue row", (tester) async {
    var taps = 0;
    await pumpAppInfo(tester: tester, onBookCall: null, onReportIssue: () => taps++);

    await tester.tap(find.byKey(const Key("settings_support_report_issue")));
    expect(taps, 1);
  }, skip: !issueReportsEnabled);

  testWidgets("hides the Report an issue row until the server takes issue reports", (tester) async {
    await pumpAppInfo(tester: tester, onBookCall: null, onReportIssue: () {});

    expect(find.byKey(const Key("settings_support_report_issue")), findsNothing);
    expect(find.text("Email"), findsOneWidget);
  }, skip: issueReportsEnabled);

  testWidgets("states the locked privacy wording above the Privacy policy row", (tester) async {
    await pumpAppInfo(tester: tester, onBookCall: null, onReportIssue: () {});

    final note = find.text(
      "Sesori doesn't collect or store your session histories. The AI providers you choose process what your "
      "agents send them.",
    );
    expect(note, findsOneWidget);
    expect(tester.getTopLeft(note).dy, lessThan(tester.getTopLeft(find.text("Privacy policy")).dy));
    expect(find.textContaining("nothing leaves your computer"), findsNothing);
  });
}
