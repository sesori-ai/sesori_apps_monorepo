import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop/features/sesori/desktop_file_access_setup_view.dart";
import "package:sesori_shared/sesori_shared.dart" show FullDiskAccessSteps;
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _Taps() {
  int opened = 0;
  int notNow = 0;
  int gone = 0;
}

Widget _view({
  required bool granted,
  required _Taps taps,
  bool waiting = false,
  FullDiskAccessSteps steps = FullDiskAccessSteps.turnOnInList,
  Brightness brightness = Brightness.light,
}) => PregoInteractionScope(
  mode: PregoInteractionMode.pointer,
  child: MaterialApp(
    theme: buildPregoDesktopThemeData(brightness: brightness),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: DesktopFileAccessSetupView(
        granted: granted,
        waiting: waiting,
        steps: steps,
        onOpenSettings: () => taps.opened++,
        onNotNow: () => taps.notNow++,
        onGone: () => taps.gone++,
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
    expect(
      find.text("Turn on Sesori. Not in the list? Press + and choose it. macOS may ask for your password."),
      findsOneWidget,
    );
    expect(find.text("Come back here. Sesori notices on its own."), findsOneWidget);
    expect(find.text("You can turn it on later in Settings › Bridge."), findsOneWidget);

    await tester.tap(find.byKey(const Key("desktop-file-access-setup-open")));
    await tester.ensureVisible(find.byKey(const Key("desktop-file-access-setup-not-now")));
    await tester.pump();
    await tester.tap(find.byKey(const Key("desktop-file-access-setup-not-now")));
    expect((taps.opened, taps.notNow, taps.gone), (1, 1, 0));
  });

  testWidgets("says how to add Sesori by hand, in the smallest window with large text", (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(560, 480);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_view(granted: false, steps: FullDiskAccessSteps.addByHand, taps: _Taps()));
    await tester.pumpAndSettle();

    const bypassStep =
        "Choose “Bypass System Protections”, confirm each item, then turn on Full Disk Access. "
        "The red warning is macOS's normal one for full access.";
    for (final step in [
      "Open System Settings › Privacy & Security › Full Disk Access.",
      "Press + under the list and choose Sesori in Applications.",
      bypassStep,
      "Enter your password and come back here. Sesori notices on its own.",
    ]) {
      expect(find.text(step), findsOneWidget);
    }
    expect(find.text("4."), findsOneWidget);
    expect(find.text("5."), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("says access is on, with nothing to press", (tester) async {
    final taps = _Taps();
    await tester.pumpWidget(_view(granted: true, taps: taps));
    await tester.pumpAndSettle();

    expect(find.text("You're all set"), findsOneWidget);
    expect(find.text("Agents won't stop for folder prompts any more."), findsOneWidget);
    expect(find.byKey(const Key("desktop-file-access-setup-open")), findsNothing);
    expect(find.byKey(const Key("desktop-file-access-setup-not-now")), findsNothing);
    expect(find.byType(PregoButtonsSolid), findsNothing);
  });

  testWidgets("the waiting line fades in under the button without moving anything", (tester) async {
    const waiting = "Waiting for Full Disk Access. Sesori continues by itself once it's on.";
    final semantics = tester.ensureSemantics();
    final taps = _Taps();
    await tester.pumpWidget(_view(granted: false, taps: taps));
    await tester.pumpAndSettle();
    List<Rect> places() => [
      for (final finder in [
        find.text("Keep agents going while you're away"),
        find.byKey(const Key("desktop-file-access-setup-open")),
        find.text(waiting),
        find.byKey(const Key("desktop-file-access-setup-not-now")),
        find.text("You can turn it on later in Settings › Bridge."),
      ])
        tester.getRect(finder),
    ];
    double opacity() => tester
        .widget<FadeTransition>(
          find.descendant(
            of: find.byKey(const Key("desktop-file-access-setup-waiting")),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;
    final before = places();
    expect(opacity(), 0);
    expect(find.byType(PregoActivityIndicator), findsNothing);
    expect(find.semantics.byLabel(waiting), findsNothing);

    await tester.pumpWidget(_view(granted: false, waiting: true, taps: taps));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacity(), allOf(greaterThan(0), lessThan(1)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(opacity(), 1);
    expect(find.byType(PregoActivityIndicator), findsOneWidget);
    expect(find.semantics.byLabel(waiting), findsOne);
    expect(places(), before);

    // Both buttons stay.
    await tester.tap(find.byKey(const Key("desktop-file-access-setup-open")));
    await tester.ensureVisible(find.byKey(const Key("desktop-file-access-setup-not-now")));
    await tester.pump();
    await tester.tap(find.byKey(const Key("desktop-file-access-setup-not-now")));
    expect((taps.opened, taps.notNow, taps.gone), (1, 1, 0));

    await tester.pumpWidget(const SizedBox());
    expect(taps.gone, 1);
    semantics.dispose();
  });

  for (final brightness in Brightness.values) {
    testWidgets("uses readable tokens for the later note and the granted tick (${brightness.name})", (tester) async {
      await tester.pumpWidget(_view(granted: false, taps: _Taps(), brightness: brightness));
      await tester.pumpAndSettle();
      final colors = tester.element(find.byType(DesktopFileAccessSetupView)).prego.colors;
      final note = tester.widget<Text>(find.text("You can turn it on later in Settings › Bridge."));
      expect(note.style?.color, colors.textTertiary);

      await tester.pumpWidget(_view(granted: true, taps: _Taps(), brightness: brightness));
      await tester.pumpAndSettle();
      final tick = find.byIcon(TablerRegular.circle_check);
      expect(tester.widget<Icon>(tick).color, colors.fgSuccessPrimary);
      final tile = tester.widget<DecoratedBox>(find.ancestor(of: tick, matching: find.byType(DecoratedBox)).first);
      expect(tile.decoration, isA<BoxDecoration>().having((box) => box.color, "color", colors.bgSuccessPrimary));
    });
  }
}
