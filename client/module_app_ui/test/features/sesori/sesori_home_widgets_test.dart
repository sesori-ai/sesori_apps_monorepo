import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

Widget _app({required Widget child}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

const _codex = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true);
const _claude = SesoriEligibleHarness(pluginId: "claude", name: "Claude Code", available: true);
const _hermes = SesoriEligibleHarness(pluginId: "hermes", name: "Hermes", available: false);

void main() {
  group("SesoriTabBar", () {
    Widget bar({required InboxCounts? counts}) => _app(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SesoriTabBar(selected: SesoriTab.chat, counts: counts, onSelect: (_) {}),
      ),
    );

    testWidgets("shows a badge for waiting items without moving the labels", (tester) async {
      await tester.pumpWidget(bar(counts: null));
      final labelsBefore = [
        for (final label in ["Chat", "Questions", "To-dos"]) tester.getRect(find.text(label)),
      ];

      await tester.pumpWidget(bar(counts: const InboxCounts(profileId: "main", questions: 3, todos: 120)));
      await tester.pumpAndSettle();

      expect(find.text("3"), findsOneWidget);
      expect(find.text("99+"), findsOneWidget);
      expect([
        for (final label in ["Chat", "Questions", "To-dos"]) tester.getRect(find.text(label)),
      ], labelsBefore);
      expect(find.bySemanticsLabel("Questions, 3 waiting"), findsOneWidget);
    });

    testWidgets("reports the tapped tab", (tester) async {
      SesoriTab? tapped;
      await tester.pumpWidget(
        _app(
          child: SesoriTabBar(selected: SesoriTab.chat, counts: null, onSelect: (tab) => tapped = tab),
        ),
      );

      await tester.tap(find.text("To-dos"));

      expect(tapped, SesoriTab.todos);
    });

    testWidgets("lets screen readers switch tabs", (tester) async {
      final semantics = tester.ensureSemantics();
      SesoriTab? tapped;
      await tester.pumpWidget(
        _app(
          child: SesoriTabBar(selected: SesoriTab.chat, counts: null, onSelect: (tab) => tapped = tab),
        ),
      );

      tester.semantics.tap(find.semantics.byLabel("Questions"));

      expect(tapped, SesoriTab.questions);
      semantics.dispose();
    });
  });

  testWidgets("header actions sit at the right edge, clear of only the platform's side inset", (tester) async {
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Future<double> settingsRightGap({required double rightInset}) async {
      tester.view.padding = FakeViewPadding(right: rightInset * 3);
      await tester.pumpWidget(
        _app(
          child: SesoriHomeHeader(profileName: "Main", onAgents: () {}, onCalendar: () {}, onSettings: () {}),
        ),
      );
      return 402 - tester.getRect(find.byKey(const Key("sesori-header-settings"))).right;
    }

    final gap = await settingsRightGap(rightInset: 0);
    expect(gap, PregoSpacing.lg);
    expect(await settingsRightGap(rightInset: 84), gap + 84);
  });

  group("SesoriFirstRunView", () {
    Widget view({required SesoriFirstRunSetup setup, required void Function(String) onUse}) => _app(
      child: SesoriFirstRunView(
        harnesses: const [_claude, _codex, _hermes],
        setup: setup,
        onUse: ({required pluginId}) => onUse(pluginId),
        onOpenHarnessSettings: () {},
        onOpenSessions: () {},
      ),
    );

    testWidgets("picks an available harness, and links an unavailable one to its setup", (tester) async {
      final picks = <String>[];
      await tester.pumpWidget(view(setup: const SesoriFirstRunSetup.idle(), onUse: picks.add));

      await tester.tap(find.byKey(const Key("sesori-first-run-use-codex")));

      expect(picks, ["codex"]);
      expect(find.byKey(const Key("sesori-first-run-use-hermes")), findsNothing);
      expect(find.byKey(const Key("sesori-first-run-how-hermes")), findsOneWidget);
    });

    testWidgets("takes no other pick while one sets up", (tester) async {
      final picks = <String>[];
      await tester.pumpWidget(
        view(
          setup: const SesoriFirstRunSetup.settingUp(pluginId: "codex"),
          onUse: picks.add,
        ),
      );

      await tester.tap(find.byKey(const Key("sesori-first-run-use-claude")));

      expect(picks, isEmpty);
    });

    testWidgets("names the harness a failed pick was for", (tester) async {
      await tester.pumpWidget(
        view(
          setup: const SesoriFirstRunSetup.failed(pluginId: "codex"),
          onUse: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Couldn't start Sesori on Codex. Try again or pick another."), findsOneWidget);
    });

    testWidgets("with no AI to pick, leads to harness setup or the session list", (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        _app(
          child: SesoriFirstRunView(
            harnesses: const [],
            setup: const SesoriFirstRunSetup.idle(),
            onUse: ({required pluginId}) {},
            onOpenHarnessSettings: () => taps.add("settings"),
            onOpenSessions: () => taps.add("sessions"),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key("sesori-first-run-set-up-ai")));
      await tester.tap(find.byKey(const Key("sesori-first-run-open-sessions")));

      expect(taps, ["settings", "sessions"]);
    });
  });
}
