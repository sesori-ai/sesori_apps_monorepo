import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart" show Tooltip;
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/routing/app_router.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

import "ui_review_renders.dart";

/// UI review capture walk. Reads a plan (JSON list of shots) from the host
/// path `UIR_PLAN`; for each shot it optionally resets to a route, runs its
/// steps, then prints `UIR_SHOT <id>` and waits until the host wrapper
/// (capture.sh) has written `<UIR_DIR>/<id>.png` with `simctl io screenshot`.
/// A failing shot is logged as `UIR_FAIL <id>: <reason>` and the walk goes on.
///
/// Step forms: `key:<Key>`, `prefix:<key prefix>`, `text:<text>`,
/// `textc:<substring>`, `icon:<IconData codepoint hex>`, `go:<path>`,
/// `back`, `pop`, `wait:<seconds>`, `waitfor:<key:/text:...>`,
/// `type:<key>=<text>`, `scroll:<pixels>` (first scrollable), `drag:<text>=<dx>,<dy>`,
/// `longpress:<text|key form>`, `dismiss` (tap the barrier top-left), `signout-guard`.
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _plan = String.fromEnvironment("UIR_PLAN", defaultValue: "/tmp/uir/plan.json");
const _dir = String.fromEnvironment("UIR_DIR", defaultValue: "/tmp/uir/raw");

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  _binding = binding;

  testWidgets(
    "ui review walk",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restore = () => FlutterError.onError = testErrorHandler;
      final plan = (jsonDecode(File(_plan).readAsStringSync()) as List).cast<Map<String, dynamic>>();
      _useIphone(tester);
      app.main();
      await _settle(tester, seconds: 4);
      _restore();
      for (final shot in plan) {
        final id = shot["id"] as String;
        try {
          final reset = shot["reset"] as String?;
          if (reset != null) {
            await _closeOverlays(tester);
            final context = appRootNavigatorKey.currentContext;
            if (context != null) GoRouter.of(context).go(reset);
            await _settle(tester, seconds: 2);
          }
          for (final step in (shot["steps"] as List? ?? const []).cast<String>()) {
            await _run(tester, step);
          }
          await _settle(tester, seconds: (shot["settle"] as num?)?.toInt() ?? 2);
          if (shot["capture"] != false) await _capture(tester, id);
        } on Object catch (error) {
          _say("UIR_FAIL $id: ${error.toString().split("\n").first}");
          _dumpTexts(id);
        }
      }
      _say("UIR_DONE");
    },
    skip: !sesoriTestMode,
    timeout: const Timeout(Duration(minutes: 90)),
  );
}

late void Function() _restore;

Finder _finder(String target) {
  if (target.startsWith("text:")) return find.text(target.substring(5), findRichText: true);
  if (target.startsWith("textc:")) return find.textContaining(target.substring(6), findRichText: true);
  if (target.startsWith("prefix:")) return _keyed(prefix: target.substring(7));
  // find.byTooltip matches the framework's Tooltip, not material_ui's that the app uses.
  if (target.startsWith("tooltip:")) {
    final message = target.substring(8);
    return find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == message);
  }
  if (target.startsWith("semantics:")) return find.bySemanticsLabel(target.substring(10));
  if (target.startsWith("key:")) return find.byKey(Key(target.substring(4)));
  return find.byKey(Key(target));
}

Future<void> _run(WidgetTester tester, String step) async {
  if (step.startsWith("wait:")) {
    await _settle(tester, seconds: int.parse(step.substring(5)));
  } else if (step.startsWith("waitfor:")) {
    final finder = _finder(step.substring(8));
    await _pumpUntil(tester, () => _shows(finder), step, seconds: 60);
  } else if (step.startsWith("go:")) {
    final context = appRootNavigatorKey.currentContext;
    if (context == null) throw StateError("no router context");
    GoRouter.of(context).go(step.substring(3));
    await _settle(tester, seconds: 2);
  } else if (step.startsWith("push:")) {
    final context = appRootNavigatorKey.currentContext;
    if (context == null) throw StateError("no router context");
    unawaited(GoRouter.of(context).push(step.substring(5)));
    await _settle(tester, seconds: 2);
  } else if (step == "back" || step == "pop") {
    final navigator = appSignedInNavigatorKey.currentState ?? appRootNavigatorKey.currentState;
    await navigator?.maybePop();
    await _settle(tester, seconds: 1);
  } else if (step == "signin" || step == "signin:wrong") {
    final loc = AppLocalizationsEn();
    final withEmail = find.text(loc.signInWithEmail);
    if (!_shows(find.byType(EditableText)) && _shows(withEmail)) {
      await tester.tap(withEmail.first);
      await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
    }
    await tester.enterText(find.byType(EditableText).at(0), _email);
    await tester.enterText(find.byType(EditableText).at(1), step == "signin" ? _password : "wrong-password");
    await tester.tap(find.text(loc.signIn).last);
    await _settle(tester, seconds: 6);
  } else if (step == "dismiss") {
    await tester.tapAt(const Offset(20, 120));
    await _settle(tester, seconds: 1);
  } else if (step.startsWith("type:")) {
    final body = step.substring(5);
    final split = body.indexOf("=");
    final target = body.substring(0, split);
    final finder = target == "editable" ? find.byType(EditableText).first : _finder(target);
    await _pumpUntil(tester, () => _shows(finder), target);
    await tester.enterText(finder.first, body.substring(split + 1));
    await _settle(tester, seconds: 1);
  } else if (step.startsWith("scroll:")) {
    final pixels = double.parse(step.substring(7));
    final states = tester.stateList<ScrollableState>(find.byType(Scrollable)).toList();
    states.sort((a, b) => b.position.maxScrollExtent.compareTo(a.position.maxScrollExtent));
    final position = states.first.position;
    position.jumpTo((position.pixels + pixels).clamp(position.minScrollExtent, position.maxScrollExtent));
    await _settle(tester, seconds: 1);
  } else if (step.startsWith("drag:")) {
    final body = step.substring(5);
    final split = body.lastIndexOf("=");
    final offsets = body.substring(split + 1).split(",").map(double.parse).toList();
    final finder = _finder(body.substring(0, split));
    await _pumpUntil(tester, () => _shows(finder), body);
    await tester.drag(finder.first, Offset(offsets[0], offsets[1]));
    await _settle(tester, seconds: 1);
  } else if (step.startsWith("longpress:")) {
    final finder = _finder(step.substring(10));
    await _pumpUntil(tester, () => _shows(finder), step);
    await tester.longPress(finder.first);
    await _settle(tester, seconds: 2);
  } else if (step.startsWith("render:")) {
    // Presents an otherwise unreachable sheet with fixture data (kind "rendered").
    final context = appSignedInNavigatorKey.currentContext ?? appRootNavigatorKey.currentContext;
    if (context == null) throw StateError("no navigator context");
    showRendered(context: context, name: step.substring(7));
    await _settle(tester, seconds: 2);
  } else if (step.startsWith("open:")) {
    // Expands a settled section only when it is collapsed (its heading offers "Show"); the state persists.
    final show = find.descendant(of: _finder(step.substring(5)), matching: find.text("Show"));
    await _settle(tester, seconds: 1);
    if (_shows(show)) {
      await tester.tap(show.first, warnIfMissed: false);
      await _settle(tester, seconds: 1);
    }
  } else if (step.startsWith("maybe:")) {
    final finder = _finder(step.substring(6));
    await _settle(tester, seconds: 1);
    if (_shows(finder)) {
      await tester.tap(finder.first, warnIfMissed: false);
      await _settle(tester, seconds: 2);
    }
  } else {
    final finder = _finder(step);
    await _pumpUntil(tester, () => _shows(finder), step, seconds: 45);
    try {
      await tester.ensureVisible(finder.first);
    } on Object {
      // Not inside a scrollable; tap where it is.
    }
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(finder.first, warnIfMissed: false);
    await _settle(tester, seconds: 2);
  }
}

/// Pops sheets, dialogs and pushed pages so a reset starts clean.
Future<void> _closeOverlays(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    final root = appRootNavigatorKey.currentState;
    final inner = appSignedInNavigatorKey.currentState;
    var popped = false;
    if (root != null && root.canPop()) {
      root.pop();
      popped = true;
    } else if (inner != null && inner.canPop()) {
      inner.pop();
      popped = true;
    }
    if (!popped) break;
    await _settle(tester, seconds: 1);
  }
  FocusManager.instance.primaryFocus?.unfocus();
}

/// The only iOS 27 simulator type available is the iPhone Duo, whose folded
/// display is squat; lay the app out as an iPhone 17 (402x874 @3x, dynamic
/// island insets) instead, and capture the Flutter layer tree directly.
void _useIphone(WidgetTester tester) {
  const ratio = 3.0;
  final view = tester.view;
  view.devicePixelRatio = ratio;
  view.physicalSize = const Size(_width * ratio, _height * ratio);
  const padding = FakeViewPadding(top: 62 * ratio, bottom: 34 * ratio);
  view.padding = padding;
  view.viewPadding = padding;
  view.viewInsets = FakeViewPadding.zero;
  view.systemGestureInsets = FakeViewPadding.zero;
}

const _width = 402.0;
const _height = 874.0;
late IntegrationTestWidgetsFlutterBinding _binding;

Future<void> _capture(WidgetTester tester, String id) async {
  await tester.pump();
  final layer = _binding.renderViews.first.debugLayer;
  if (layer is! OffsetLayer) throw StateError("the render view has no offset layer");
  final image = await layer.toImage(const Rect.fromLTWH(0, 0, _width * 3, _height * 3));
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (bytes == null) throw StateError("no PNG bytes for $id");
  final file = File("$_dir/$id.png");
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
  _say("UIR_SHOT $id");
  _dumpTexts(id);
}

void _say(String line) {
  // ignore: avoid_print
  print(line);
}

void _dumpTexts(String label) {
  final texts = find
      .byType(Text)
      .evaluate()
      .map((element) => element.widget)
      .whereType<Text>()
      .map((text) => text.data)
      .nonNulls
      .take(80);
  final keys = find
      .byWidgetPredicate((widget) => widget.key is ValueKey<String>)
      .evaluate()
      .map((element) => element.widget.key)
      .whereType<ValueKey<String>>()
      .map((key) => key.value)
      .toSet()
      .take(80);
  final tooltips = find.byType(Tooltip).evaluate().map((element) => element.widget).whereType<Tooltip>();
  _say("UIR_TEXTS $label: ${texts.join(" | ")}");
  _say("UIR_KEYS $label: ${keys.join(" | ")}");
  _say("UIR_TIPS $label: ${tooltips.map((tip) => tip.message).nonNulls.join(" | ")}");
}

Finder _keyed({required String prefix}) => find.byWidgetPredicate(
  (widget) => switch (widget.key) {
    ValueKey<String>(:final value) => value.startsWith(prefix),
    _ => false,
  },
);

bool _shows(Finder finder) => finder.evaluate().isNotEmpty;

Future<void> _settle(WidgetTester tester, {int seconds = 2}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await tester.pump();
  }
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() condition, String what, {int seconds = 90}) async {
  final deadline = DateTime.now().add(Duration(seconds: seconds));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) throw StateError("timed out waiting for $what");
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
}
