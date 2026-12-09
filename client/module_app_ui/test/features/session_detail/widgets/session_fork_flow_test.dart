import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/session_fork_flow.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  late int forks;
  late List<String> opened;

  setUp(() {
    forks = 0;
    opened = [];
  });

  Future<void> tapForkAndContinue(WidgetTester tester, {required bool stillHeld}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => runForkAndContinue(
                context: context,
                stillHeld: stillHeld,
                fork: ({required recreateFromBase}) async {
                  forks++;
                  return SessionForked(session: testSession(id: "fork-1"));
                },
                open: ({required fork}) => opened.add(fork.id),
              ),
              child: const Text("Fork and continue here"),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text("Fork and continue here"));
    await tester.pump();
  }

  testWidgets("a message still held forks and opens the fork", (tester) async {
    await tapForkAndContinue(tester, stillHeld: true);

    expect(forks, 1);
    expect(opened, ["fork-1"]);
    expect(find.text(AppLocalizationsEn().sessionDetailForkAndContinueSettled), findsNothing);
  });

  testWidgets("a message sent or removed meanwhile answers the tap instead of forking", (tester) async {
    await tapForkAndContinue(tester, stillHeld: false);
    await tester.pump(const Duration(milliseconds: 500));

    expect(forks, 0);
    expect(opened, isEmpty);
    expect(find.text(AppLocalizationsEn().sessionDetailForkAndContinueSettled), findsOneWidget);
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await tester.pumpAndSettle();
  });
}
