import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

/// Store screenshots: renders Sesori's screens at each store device size on
/// the simulator, against a running 2.0 bridge on the same account whose open
/// profile holds the store fixture data, and writes each frame as a PNG to
/// `SESORI_SHOTS_DIR` (a host path the simulator can write to).
///
/// `SESORI_SHOTS_PHASE` picks what runs: `setup` signs in and sets Sesori up
/// on `SESORI_TEST_HARNESS`; `send` sends `SESORI_SHOTS_PROMPT` to Sesori;
/// `probe` captures the current screen; `shots` walks the shot list.
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _harness = String.fromEnvironment("SESORI_TEST_HARNESS", defaultValue: "opencode");
const _phase = String.fromEnvironment("SESORI_SHOTS_PHASE", defaultValue: "probe");
const _prompt = String.fromEnvironment("SESORI_SHOTS_PROMPT");
const _dir = String.fromEnvironment("SESORI_SHOTS_DIR", defaultValue: "/tmp/sesori-shots/raw");
const _only = String.fromEnvironment("SESORI_SHOTS_ONLY");
const _taps = String.fromEnvironment("SESORI_SHOTS_TAP");

/// A store device: its logical size, pixel ratio and safe-area insets.
class const _Device({
  required final String name,
  required final double width,
  required final double height,
  required final double ratio,
  required final double top,
  required final double bottom,
});

const _devices = [
  _Device(name: "iphone65", width: 428, height: 926, ratio: 3, top: 47, bottom: 34),
  _Device(name: "duo", width: 466, height: 678, ratio: 3, top: 44, bottom: 20),
  _Device(name: "ipad", width: 2064 / 2.6, height: 2752 / 2.6, ratio: 2.6, top: 24, bottom: 20),
  _Device(name: "play", width: 1440 / 3.5, height: 2560 / 3.5, ratio: 3.5, top: 28, bottom: 16),
];

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "store screenshots: $_phase",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();
      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      final use = find.byKey(const Key("sesori-first-run-use-$_harness"));
      final chatTab = find.byKey(const Key("sesori-tab-chat"));
      final offline = find.text(loc.projectsOnboardingPcStatusWhy);
      await _pumpUntil(
        tester,
        () => _shows(signIn) || _shows(use) || _shows(chatTab) || _shows(offline),
        "login, Sesori's home or the offline bridge",
      );
      _restoreTestErrorHandler();
      if (_shows(signIn)) {
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
        await _pumpUntil(tester, () => _shows(use) || _shows(chatTab), "Sesori's home");
      }
      if (_phase == "setup" && _shows(use)) {
        await tester.tap(use);
        await _pumpUntil(tester, () => _shows(chatTab), "Sesori's chat");
      }
      if (_phase == "setup") {
        // Sesori's first turn files its setup page; start fresh.
        await tester.tap(find.byKey(const Key("sesori-tab-questions")).first);
        final card = _keyed(prefix: "sesori-question-");
        await _pumpUntil(tester, () => _shows(card), "Sesori's setup page", seconds: 300);
        await tester.tap(card.first);
        final fresh = find.text("Start fresh");
        await _pumpUntil(tester, () => _shows(fresh), "the setup options");
        await tester.tap(fresh);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.byKey(const Key("question-page-submit")));
        await _settle(tester, seconds: 4);
        await tester.tap(chatTab.first);
        await _settle(tester, seconds: 2);
      }
      await _settle(tester);
      switch (_phase) {
        case "send":
          final startTyping = find.byKey(PromptInput.startTypingKey);
          if (_shows(startTyping)) {
            await tester.tap(startTyping);
            await _pumpUntil(tester, () => _shows(find.byKey(PromptInput.textFieldKey)), "the composer");
          }
          await tester.enterText(find.byKey(PromptInput.textFieldKey), _prompt);
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tap(find.byKey(PromptInput.sendButtonKey));
          await _settle(tester, seconds: 5);
          _dumpTexts("after-send");
        case "probe" || "shots":
          final taps = _phase == "shots" ? _shotTaps[_set] ?? (throw ArgumentError("no shot '$_set'")) : _taps;
          for (final target in taps.split(",").where((target) => target.isNotEmpty)) {
            final finder = target.startsWith("text:")
                ? find.text(target.substring(5), findRichText: true)
                : target.startsWith("prefix:")
                ? _keyed(prefix: target.substring(7))
                : find.byKey(Key(target));
            await _pumpUntil(tester, () => _shows(finder), target);
            await tester.ensureVisible(finder.first);
            await tester.pump(const Duration(milliseconds: 300));
            await tester.tap(finder.first);
            await _settle(tester, seconds: 3);
          }
          _dumpTexts(_phase);
          await _captureAll(tester, binding: binding, shot: _phase == "shots" ? _set : "probe");
      }
    },
    skip: !sesoriTestMode || _email.isEmpty || _password.isEmpty,
    timeout: const Timeout(Duration(minutes: 30)),
  );
}

/// The shot `SESORI_SHOTS_SET` names, in the `shots` phase.
const _set = String.fromEnvironment("SESORI_SHOTS_SET");

/// What each shot taps from Sesori's home, in `SESORI_SHOTS_TAP`'s format: a
/// key, `text:` a text, or `prefix:` a key prefix, comma-separated. Shot 7
/// needs the bridge stopped first, so the home shows its offline state.
const _shotTaps = {
  "1": "sesori-tab-chat",
  "2": "sesori-tab-questions,text:Choose the App Store subtitle",
  "3": "sesori-tab-todos,prefix:sesori-todo-",
  "4": "sesori-header-agents,text:Growth,text:Work",
  "5": "sesori-header-calendar",
  "6": "sesori-header-profiles,sesori-profile-new",
  "7": "text:Why is this needed?",
};

/// The prompt to scroll to before each capture: the transcript stops where that
/// prompt's bubble sits at the top in its own place, just before it pins, so
/// no other message shows behind a pinned bubble.
const _scrollTo = String.fromEnvironment("SESORI_SHOTS_SCROLL_TO");

Future<void> _scrollToText(WidgetTester tester) async {
  final target = find.textContaining(_scrollTo, findRichText: true);
  // In place: no pinned copy shows (a copy sits outside the list), or the
  // bubble in the list has reached the copy's spot.
  bool inPlace() {
    final matches = target.evaluate().toList();
    double top(Element element) => tester.getRect(find.byElementPredicate((candidate) => candidate == element)).top;
    final rows = matches.where((element) => Scrollable.maybeOf(element) != null).map(top);
    final pins = matches.where((element) => Scrollable.maybeOf(element) == null).map(top);
    if (rows.isEmpty) return false;
    // ponytail: without a pinned copy, "in place" means the bubble's top meets
    // the header's bottom edge. The text box sits about 19 logical px below the
    // header buttons then (measured on the phone sizes).
    final header = tester.getRect(find.byKey(const Key("sesori-header-agents"))).bottom;
    if (pins.isEmpty) return rows.any((row) => row >= header + 19);
    return rows.any((row) => pins.every((pin) => row >= pin - 0.5));
  }

  final lists = tester.stateList<ScrollableState>(find.byType(Scrollable)).map((state) => state.position).toList();
  lists.sort((a, b) => b.maxScrollExtent.compareTo(a.maxScrollExtent));
  final transcript = lists.first;
  // The list is reversed: more pixels move older messages down into view. Page
  // back until the prompt's turn reaches the top, then step until the bubble
  // stops being pinned.
  transcript.jumpTo(0);
  await tester.pump(const Duration(milliseconds: 200));
  while (!_shows(target) && transcript.pixels < transcript.maxScrollExtent) {
    transcript.jumpTo(transcript.pixels + 200);
    await tester.pump(const Duration(milliseconds: 100));
  }
  // A page may overshoot past the pin: step back until it pins again.
  while (inPlace() && transcript.pixels > 0) {
    transcript.jumpTo(transcript.pixels - 2);
    await tester.pump();
  }
  while (!inPlace() && transcript.pixels < transcript.maxScrollExtent) {
    transcript.jumpTo(transcript.pixels + 2);
    await tester.pump();
  }
  if (!inPlace()) fail("the bubble with '$_scrollTo' never shows in place");
  // A scroll that ends away from the latest edge detaches the list and shows
  // "Jump to latest". Return to the edge so the list follows again, then move
  // the offset without a scroll notification, so the follow tracker never sees
  // a scroll and the pill stays hidden for the capture.
  final held = transcript.pixels;
  transcript.jumpTo(0);
  await _settle(tester, seconds: 2);
  // ignore: invalid_use_of_protected_member
  transcript.forcePixels(held);
  // A scroll update, with no start or end, lets the pinned-bubble overlay
  // follow the new offset; the tracker reacts only to starts and ends.
  transcript.didUpdateScrollPositionBy(held);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  if (!inPlace()) fail("the bubble with '$_scrollTo' moved after the offset was restored");
}

/// Renders the current screen at every store device size.
Future<void> _captureAll(
  WidgetTester tester, {
  required IntegrationTestWidgetsFlutterBinding binding,
  required String shot,
}) async {
  for (final device in _devices) {
    if (_only.isNotEmpty && !_only.split(",").contains(device.name)) continue;
    await _useDevice(tester, device: device);
    await _settle(tester, seconds: 3);
    if (_scrollTo.isNotEmpty) await _scrollToText(tester);
    await _capture(tester, binding: binding, device: device, name: "${shot}_${device.name}");
  }
}

Future<void> _useDevice(WidgetTester tester, {required _Device device}) async {
  final view = tester.view;
  view.devicePixelRatio = device.ratio;
  view.physicalSize = Size(device.width * device.ratio, device.height * device.ratio);
  final padding = FakeViewPadding(top: device.top * device.ratio, bottom: device.bottom * device.ratio);
  view.padding = padding;
  view.viewPadding = padding;
  view.viewInsets = FakeViewPadding.zero;
  view.systemGestureInsets = FakeViewPadding.zero;
}

Future<void> _capture(
  WidgetTester tester, {
  required IntegrationTestWidgetsFlutterBinding binding,
  required _Device device,
  required String name,
}) async {
  final renderView = binding.renderViews.first;
  final layer = renderView.debugLayer;
  if (layer is! OffsetLayer) {
    fail("the render view has no offset layer");
  }
  final bounds = Rect.fromLTWH(0, 0, device.width * device.ratio, device.height * device.ratio);
  final image = await layer.toImage(bounds);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (bytes == null) fail("no PNG bytes for $name");
  final file = File("$_dir/$name.png");
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
  // ignore: avoid_print
  print("SESORI_SHOT: ${file.path}");
}

void _dumpTexts(String label) {
  final texts = find
      .byType(Text)
      .evaluate()
      .map((element) => element.widget)
      .whereType<Text>()
      .map((text) => text.data);
  // ignore: avoid_print
  print("SESORI_TEXTS $label (${DateTime.now().timeZoneName}): ${texts.nonNulls.join(" | ")}");
}

/// Widgets whose string key starts with [prefix].
Finder _keyed({required String prefix}) => find.byWidgetPredicate(
  (widget) => switch (widget.key) {
    ValueKey<String>(:final value) => value.startsWith(prefix),
    _ => false,
  },
);

late void Function() _restoreTestErrorHandler;

bool _shows(Finder finder) => finder.evaluate().isNotEmpty;

Future<void> _settle(WidgetTester tester, {int seconds = 2}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await tester.pump();
  }
}

/// Pumps real frames until [condition] holds.
Future<void> _pumpUntil(WidgetTester tester, bool Function() condition, String what, {int seconds = 120}) async {
  final deadline = DateTime.now().add(Duration(seconds: seconds));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      _restoreTestErrorHandler();
      _dumpTexts("timeout");
      fail("timed out waiting for $what");
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
}
