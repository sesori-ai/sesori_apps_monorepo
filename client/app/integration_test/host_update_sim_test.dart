import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/routing/app_router.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

import "host_update_sim_output.dart";

/// Simulator check for the computer's update row in Settings (plan
/// `phone-host-updates`). Needs a running bridge on the same account; the
/// bridge's setup decides what the row can show, so a wrapping script picks
/// the scenario with `--dart-define=HOST_UPDATE_SCENARIO=<name>`:
///
/// - `install`: a managed bridge with a newer release out. Check, a busy tap,
///   then installed, and the restart-only sheet.
/// - `up_to_date`: a managed bridge on the newest release.
/// - `cannot_update`: a source run. The tap opens the manual steps sheet.
/// - `desktop_ready` / `desktop_failed`: a bridge under a fake Desktop control
///   peer that answers the check with a ready update or a failure.
/// - `offline`: the script stops the bridge after `HOST_UPDATE_STEP: row`;
///   a tap then shows the offline toast.
/// - `too_old`: a bridge without `/host-update`. The tap opens the manual sheet.
///
/// Each `HOST_UPDATE_STEP:` line is a screenshot cue for the script. Cues
/// start only after the signed-in account is checked; earlier lines are
/// `HOST_UPDATE_DIAG:` diagnostics (see [hostUpdateSimLine]).
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _scenario = String.fromEnvironment("HOST_UPDATE_SCENARIO");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "host update row: $_scenario",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();

      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      // Chat has the three-dot button, the "Update Sesori on this computer"
      // home (a bridge older than 2.0) the gear; first-run harness setup has a
      // Settings label.
      final more = find.byType(HomeMoreButton);
      final gear = find.byType(SettingsGearButton);
      final settingsLabel = find.text(loc.settingsTitle);
      bool home() => _shows(more) || _shows(gear) || _shows(settingsLabel);
      await _pumpUntil(tester, () => _shows(signIn) || home(), "the login or home screen");
      _restoreTestErrorHandler();
      if (_shows(signIn)) {
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
        await _pumpUntil(tester, home, "home");
      }

      _report(switch ((_shows(more), _shows(gear))) {
        (true, _) => "Sesori's chat",
        (false, true) => "home with the gear",
        (false, false) => "home with a Settings label",
      });
      appRouter.go("/settings");
      final row = find.byKey(const Key("host_update_setting"));
      final desktopRow = find.byKey(const Key("desktop_restart_setting"));
      await _pumpUntil(tester, () => _shows(row) || _shows(desktopRow), "the update row");
      // A reused simulator can be signed in to another account; never act on
      // its computer. The account row shows the signed-in email.
      if (!_shows(find.text(_email))) fail("The simulator is signed in to another account. Sign it out first.");
      _accountVerified = true;
      // Centered, so the glass app bar never covers the row a tap aims at.
      await Scrollable.ensureVisible((row.evaluate().isEmpty ? desktopRow : row).evaluate().first, alignment: 0.5);
      await _waitForSubtitle(tester, (s) => s != loc.settingsHostUpdateChecking, "a settled row");
      await _step("row (${_subtitle()})");

      switch (_scenario) {
        case "install":
          await _waitForSubtitle(tester, (s) => s == loc.settingsHostUpdateIdle, "Check for updates");
          await tester.tap(row);
          await _waitForSubtitle(tester, (s) => s == loc.settingsHostUpdateChecking, "Checking");
          await tester.tap(row);
          await _pumpUntil(tester, () => _shows(find.text(loc.settingsHostUpdateBusy)), "the busy toast");
          await _step("checking, busy toast");
          await _waitForSubtitle(
            tester,
            (s) => s.startsWith("Sesori Bridge ") && s.contains("installed"),
            "installed",
            timeout: const Duration(minutes: 6),
          );
          await _step("installed (${_subtitle()})");
          await tester.tap(row);
          await _pumpUntil(tester, () => _shows(find.text(loc.settingsHostRestartSheetTitle)), "the restart sheet");
          await _step("restart sheet");
        case "up_to_date":
          await tester.tap(row);
          await _waitForSubtitle(
            tester,
            (s) => s == loc.settingsHostUpdateUpToDate,
            "Up to date",
            timeout: const Duration(minutes: 3),
          );
          await _step("up to date");
        case "cannot_update":
          await _waitForSubtitle(tester, (s) => s == loc.settingsHostUpdateNotManagedInstall, "cannot update");
          await tester.tap(row);
          await _pumpUntil(tester, () => _shows(find.text(loc.bridgeUpdateTitle)), "the manual steps sheet");
          await _step("manual sheet");
        case "desktop_ready":
          await tester.tap(row);
          await _pumpUntil(tester, () => _shows(desktopRow), "the Desktop restart row");
          await _step("desktop restart row");
        case "desktop_failed":
          await tester.tap(row);
          // The peer's own failed answer, not a lost control channel.
          final peerFailed = loc.settingsHostUpdateFailed("Sesori Desktop couldn't check for updates");
          await _waitForSubtitle(tester, (s) => s == peerFailed, "the peer's failed answer");
          await _step("desktop failed (${_subtitle()})");
        case "offline":
          final toast = find.text(loc.settingsHostUpdateOffline);
          final deadline = DateTime.now().add(const Duration(seconds: 90));
          while (!_shows(toast)) {
            if (DateTime.now().isAfter(deadline)) fail("no offline toast");
            await tester.tap(row, warnIfMissed: false);
            await _pumpFor(tester, const Duration(seconds: 2));
          }
          await _step("offline toast");
        case "too_old":
          await _waitForSubtitle(tester, (s) => s == loc.settingsHostUpdateBridgeTooOld, "bridge too old");
          await tester.tap(row);
          await _pumpUntil(tester, () => _shows(find.text(loc.bridgeUpdateTitle)), "the manual steps sheet");
          await _step("manual sheet");
        default:
          fail("unknown HOST_UPDATE_SCENARIO '$_scenario'");
      }
    },
    skip: !sesoriTestMode || _email.isEmpty || _password.isEmpty || _scenario.isEmpty,
  );
}

String _subtitle() {
  final widget = find.byKey(const Key("host_update_subtitle")).evaluate().firstOrNull?.widget;
  return widget is Text ? widget.data ?? "" : "";
}

Future<void> _waitForSubtitle(
  WidgetTester tester,
  bool Function(String subtitle) matches,
  String what, {
  Duration timeout = const Duration(seconds: 60),
}) => _pumpUntil(tester, () => matches(_subtitle()), what, timeout: timeout);

/// Whether the signed-in account is the requested dev account. Until it is,
/// nothing cues a screenshot.
bool _accountVerified = false;

void _report(String message) {
  // ignore: avoid_print
  print(hostUpdateSimLine(message: message, accountVerified: _accountVerified));
}

/// Cues a screenshot (once the account is verified) and holds the screen
/// still long enough for it.
Future<void> _step(String name) async {
  _report(name);
  if (_accountVerified) await Future<void>.delayed(const Duration(seconds: 3));
}

late void Function() _restoreTestErrorHandler;

bool _shows(Finder finder) => finder.evaluate().isNotEmpty;

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final end = DateTime.now().add(duration);
  while (DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition,
  String what, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      _restoreTestErrorHandler();
      // Never prints screen contents: they can hold another account's data.
      _report("timed out waiting for $what");
      fail("timed out waiting for $what");
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
}
