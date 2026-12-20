import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop/features/sesori/desktop_file_access_setup_view.dart";
import "package:theme_prego/module_prego.dart";

class _Taps() {
  int opened = 0;
  int notNow = 0;
  int continued = 0;
}

Widget _view({required bool granted, required _Taps taps}) => PregoInteractionScope(
  mode: PregoInteractionMode.pointer,
  child: MaterialApp(
    theme: buildPregoDesktopThemeData(brightness: Brightness.light),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: DesktopFileAccessSetupView(
        granted: granted,
        onOpenSettings: () => taps.opened++,
        onNotNow: () => taps.notNow++,
        onContinue: () => taps.continued++,
      ),
    ),
  ),
);

void main() {
  testWidgets("asks for Full Disk Access with the steps, Open System Settings and Not now", (tester) async {
    final taps = _Taps();
    await tester.pumpWidget(_view(granted: false, taps: taps));
    await tester.pumpAndSettle();

    expect(find.text("Keep agents going while you're away"), findsOneWidget);
    expect(find.textContaining("If you're on your phone, nobody can answer"), findsOneWidget);
    expect(find.text("Open System Settings › Privacy & Security › Full Disk Access."), findsOneWidget);
    expect(find.text("Turn on Sesori. macOS may ask for your password."), findsOneWidget);
    expect(find.text("Come back here. Sesori notices on its own."), findsOneWidget);
    expect(find.text("You can turn it on later in Settings › Bridge."), findsOneWidget);
    expect(find.byKey(const Key("desktop-file-access-setup-continue")), findsNothing);

    await tester.tap(find.byKey(const Key("desktop-file-access-setup-open")));
    await tester.tap(find.byKey(const Key("desktop-file-access-setup-not-now")));
    expect((taps.opened, taps.notNow, taps.continued), (1, 1, 0));
  });

  testWidgets("says access is on and continues", (tester) async {
    final taps = _Taps();
    await tester.pumpWidget(_view(granted: true, taps: taps));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key("desktop-file-access-setup-granted")), findsOneWidget);
    expect(find.text("You're all set"), findsOneWidget);
    expect(find.text("Agents won't stop for folder prompts any more."), findsOneWidget);
    expect(find.byKey(const Key("desktop-file-access-setup-open")), findsNothing);
    expect(find.byKey(const Key("desktop-file-access-setup-not-now")), findsNothing);

    await tester.tap(find.byKey(const Key("desktop-file-access-setup-continue")));
    expect((taps.opened, taps.notNow, taps.continued), (0, 0, 1));
  });
}
