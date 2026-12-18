import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/composer_options_accordion.dart";
import "package:sesori_app_ui/src/l10n/app_localizations.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

/// The composer's labelled buttons keep their tooltip's words off the semantics
/// tree, which is what `find.byTooltip` reads.
Finder _tooltip(String message) => find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == message);

void main() {
  for (final showAttachImage in [true, false]) {
    testWidgets("open with the side-question action, the pill is as wide as it says (attach: $showAttachImage)", (
      tester,
    ) async {
      await _pumpAccordion(
        tester: tester,
        brightness: Brightness.light,
        alwaysOpen: true,
        actionsEnabled: true,
        showAttachImage: showAttachImage,
        attachSources: const [ComposerPickSource.photos],
        onAttach: (_) {},
        onSlashCommandsTap: () {},
        sideQuestion: const ComposerSideQuestionPending(),
      );

      expect(
        tester.getSize(find.byType(ComposerOptionsAccordion)).width,
        ComposerOptionsAccordion.openWidth(
          showAttachImage: showAttachImage,
          showCommands: true,
          showSideQuestion: true,
          pointer: false,
        ),
      );
    });
  }

  testWidgets("under a pointer the actions are plain 32 pt glyphs on the composer", (tester) async {
    await _pumpAccordion(
      tester: tester,
      brightness: Brightness.dark,
      alwaysOpen: true,
      actionsEnabled: true,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.files],
      onAttach: (_) {},
      onSlashCommandsTap: () {},
      mode: PregoInteractionMode.pointer,
    );

    final accordion = find.byType(ComposerOptionsAccordion);
    expect(tester.getSize(accordion).height, 32);
    final decoration =
        tester
                .widget<DecoratedBox>(find.descendant(of: accordion, matching: find.byType(DecoratedBox)).first)
                .decoration
            as BoxDecoration;
    expect(decoration.color, isNull);
    expect(decoration.border, isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets("${brightness.name}: actions replace the opener and collapse after selection", (tester) async {
      var attachmentPicks = 0;
      var commandPicks = 0;
      await _pumpAccordion(
        tester: tester,
        brightness: brightness,
        alwaysOpen: false,
        actionsEnabled: true,
        showAttachImage: true,
        attachSources: const [ComposerPickSource.photos],
        onAttach: (_) => attachmentPicks++,
        onSlashCommandsTap: () => commandPicks++,
      );

      final accordion = find.byType(ComposerOptionsAccordion);
      expect(tester.getSize(accordion), const Size(44, 44));
      expect(_tooltip("Attach image"), findsNothing);
      expect(find.byIcon(TablerRegular.slash), findsNothing);
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find.descendant(of: accordion, matching: find.byType(DecoratedBox)).first,
                  )
                  .decoration
              as BoxDecoration;
      final prego = tester.element(accordion).prego;
      expect(decoration.color, prego.colors.bgSurface4);
      expect(decoration.border, Border.all(color: prego.colors.borderPrimary));
      expect(decoration.boxShadow, isNull);

      await tester.tap(_tooltip("More actions"));
      await tester.pumpAndSettle();
      expect(find.byIcon(TablerRegular.chevron_right), findsNothing);
      expect(_tooltip("More actions"), findsNothing);
      expect(_tooltip("Hide actions"), findsNothing);
      expect(find.byIcon(TablerRegular.plus), findsOneWidget);
      expect(find.byIcon(TablerRegular.slash), findsOneWidget);
      expect(tester.getSize(accordion), const Size(81, 44));
      final plusCenter = tester.getCenter(find.byIcon(TablerRegular.plus));
      final slashCenter = tester.getCenter(find.byIcon(TablerRegular.slash));
      expect(slashCenter - plusCenter, const Offset(40, 0));

      await tester.tap(_tooltip("Attach image"));
      await tester.pumpAndSettle();
      expect(attachmentPicks, 1);
      expect(commandPicks, 0);
      expect(_tooltip("More actions"), findsOneWidget);
      expect(_tooltip("Attach image"), findsNothing);
      expect(tester.getSize(accordion), const Size(44, 44));

      await tester.tap(_tooltip("More actions"));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(TablerRegular.slash));
      await tester.pumpAndSettle();
      expect(attachmentPicks, 1);
      expect(commandPicks, 1);
      expect(_tooltip("More actions"), findsOneWidget);
      expect(find.byIcon(TablerRegular.slash), findsNothing);
    });
  }

  for (final (name, features) in const [
    ("iOS Reduce Motion", FakeAccessibilityFeatures(reduceMotion: true)),
    ("Android Remove animations", FakeAccessibilityFeatures(disableAnimations: true)),
  ]) {
    testWidgets("$name opens and folds the pill at once", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await _pumpAccordion(
        tester: tester,
        brightness: Brightness.dark,
        alwaysOpen: false,
        actionsEnabled: true,
        showAttachImage: true,
        attachSources: const [ComposerPickSource.photos],
        onAttach: (_) {},
        onSlashCommandsTap: () {},
      );
      final accordion = find.byType(ComposerOptionsAccordion);
      expect(tester.getSize(accordion).width, 44);

      await tester.tap(_tooltip("More actions"));
      await tester.pump();
      expect(
        tester.getSize(accordion).width,
        ComposerOptionsAccordion.openWidth(
          showAttachImage: true,
          showCommands: true,
          showSideQuestion: false,
          pointer: false,
        ),
        reason: "Nothing eases on.",
      );
      await tester.tap(_tooltip("Attach image"));
      await tester.pump();
      expect(tester.getSize(accordion).width, 44);
    });
  }

  testWidgets("a lone plus, as in Sesori's chat, shows in the chevron's place and stays after a pick", (
    tester,
  ) async {
    var attachmentPicks = 0;
    Future<void> pump({required bool isTyping}) => _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: false,
      isTyping: isTyping,
      actionsEnabled: true,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.photos],
      onAttach: (_) => attachmentPicks++,
      onSlashCommandsTap: null,
    );
    await pump(isTyping: false);
    final accordion = find.byType(ComposerOptionsAccordion);
    expect(_tooltip("More actions"), findsNothing);
    expect(find.byIcon(TablerRegular.chevron_right), findsNothing);
    expect(find.byIcon(TablerRegular.slash), findsNothing);
    expect(tester.getSize(accordion), const Size(44, 44));
    expect(
      tester.getSize(accordion).width,
      ComposerOptionsAccordion.openWidth(
        showAttachImage: true,
        showCommands: false,
        showSideQuestion: false,
        pointer: false,
      ),
    );
    expect(tester.getCenter(find.byIcon(TablerRegular.plus)), tester.getCenter(accordion));

    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();
    expect(attachmentPicks, 1);
    expect(_tooltip("Attach image"), findsOneWidget);

    // Typing folds nothing away: there is nothing to fold into.
    await pump(isTyping: true);
    expect(_tooltip("Attach image"), findsOneWidget);
    expect(_tooltip("More actions"), findsNothing);
  });

  testWidgets("command-only harnesses show the slash action directly, without a chevron", (tester) async {
    var commandPicks = 0;
    await _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: false,
      actionsEnabled: true,
      showAttachImage: false,
      attachSources: const [ComposerPickSource.photos],
      onAttach: (_) => fail("Unsupported attachment action was invoked"),
      onSlashCommandsTap: () => commandPicks++,
    );
    expect(_tooltip("More actions"), findsNothing);
    expect(_tooltip("Attach image"), findsNothing);
    expect(find.byIcon(TablerRegular.chevron_right), findsNothing);
    final accordion = find.byType(ComposerOptionsAccordion);
    expect(tester.getSize(accordion), const Size(44, 44));
    expect(tester.getCenter(find.byIcon(TablerRegular.slash)), tester.getCenter(accordion));
    await tester.tap(find.byIcon(TablerRegular.slash));
    await tester.pumpAndSettle();
    expect(commandPicks, 1);
    expect(find.byIcon(TablerRegular.slash), findsOneWidget);
    expect(_tooltip("More actions"), findsNothing);
  });

  testWidgets("a lone action shown directly stays inert while actions are disabled", (tester) async {
    await _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: false,
      actionsEnabled: false,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.photos],
      onAttach: (_) => fail("Disabled attachment action was invoked"),
      onSlashCommandsTap: null,
    );
    expect(_tooltip("More actions"), findsNothing);
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();
    expect(_tooltip("Attach image"), findsOneWidget);
  });

  testWidgets("a lone blocked side question shown directly still says why", (tester) async {
    await _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: false,
      actionsEnabled: true,
      showAttachImage: false,
      attachSources: const [],
      onAttach: (_) => fail("Unsupported attachment action was invoked"),
      onSlashCommandsTap: null,
      sideQuestion: const ComposerSideQuestionBlocked(reason: "Side questions are not available here"),
    );
    expect(_tooltip("More actions"), findsNothing);
    await tester.tap(find.byKey(ComposerOptionsAccordion.sideQuestionButtonKey));
    await tester.pump();
    expect(find.text("Side questions are not available here"), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets("an always-open pill shows its actions without an opener and keeps them after a pick", (tester) async {
    var attachmentPicks = 0;
    var commandPicks = 0;
    await _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: true,
      actionsEnabled: true,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.photos],
      onAttach: (_) => attachmentPicks++,
      onSlashCommandsTap: () => commandPicks++,
    );
    expect(find.byIcon(TablerRegular.chevron_right), findsNothing);
    expect(_tooltip("Attach image"), findsOneWidget);
    expect(find.byIcon(TablerRegular.slash), findsOneWidget);

    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(TablerRegular.slash));
    await tester.pumpAndSettle();

    expect(attachmentPicks, 1);
    expect(commandPicks, 1);
    expect(_tooltip("Attach image"), findsOneWidget);
    expect(find.byIcon(TablerRegular.slash), findsOneWidget);
    expect(find.byIcon(TablerRegular.chevron_right), findsNothing);
  });

  testWidgets("typing folds the actions away and the chevron still reopens them", (tester) async {
    Future<void> pump({required bool alwaysOpen, required bool isTyping}) => _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: alwaysOpen,
      isTyping: isTyping,
      actionsEnabled: true,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.photos],
      onAttach: (_) {},
      onSlashCommandsTap: () {},
    );

    await pump(alwaysOpen: true, isTyping: false);
    expect(_tooltip("Attach image"), findsOneWidget);
    await pump(alwaysOpen: true, isTyping: true);
    expect(_tooltip("Attach image"), findsNothing);
    expect(_tooltip("More actions"), findsOneWidget);

    await tester.tap(_tooltip("More actions"));
    await tester.pumpAndSettle();
    expect(_tooltip("Attach image"), findsOneWidget);

    // A pill opened by hand, here while typing, folds when typing starts again.
    await pump(alwaysOpen: false, isTyping: false);
    expect(_tooltip("Attach image"), findsOneWidget);
    await pump(alwaysOpen: false, isTyping: true);
    expect(_tooltip("Attach image"), findsNothing);
    expect(_tooltip("More actions"), findsOneWidget);
  });

  testWidgets("disabled actions remain inert while the opener still works", (tester) async {
    await _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: false,
      actionsEnabled: false,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.photos],
      onAttach: (_) => fail("Disabled attachment action was invoked"),
      onSlashCommandsTap: () => fail("Disabled command action was invoked"),
    );
    await tester.tap(_tooltip("More actions"));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.tap(find.byIcon(TablerRegular.slash));
    await tester.pumpAndSettle();
    expect(_tooltip("Attach image"), findsOneWidget);
    expect(find.byIcon(TablerRegular.slash), findsOneWidget);
    expect(find.byIcon(TablerRegular.chevron_right), findsNothing);
  });

  group("a screen reader", () {
    SemanticsNode nodeNamed(String label) => find.semantics.byLabel(label).evaluate().single;
    const platforms = TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS});

    testWidgets("hears the opener and its actions as named buttons that can be activated", (tester) async {
      final semantics = tester.ensureSemantics();
      var attachmentPicks = 0;
      var commandPicks = 0;
      await _pumpAccordion(
        tester: tester,
        brightness: Brightness.light,
        alwaysOpen: false,
        actionsEnabled: true,
        showAttachImage: true,
        attachSources: const [ComposerPickSource.photos],
        onAttach: (_) => attachmentPicks++,
        onSlashCommandsTap: () => commandPicks++,
      );

      expect(
        nodeNamed("More actions"),
        isSemantics(label: "More actions", tooltip: "", isButton: true, isEnabled: true, hasTapAction: true),
      );
      tester.semantics.tap(find.semantics.byLabel("More actions"));
      await tester.pumpAndSettle();

      expect(nodeNamed("Attach image"), isSemantics(label: "Attach image", isButton: true, hasTapAction: true));
      expect(nodeNamed("Slash commands"), isSemantics(label: "Slash commands", isButton: true, hasTapAction: true));
      tester.semantics.tap(find.semantics.byLabel("Slash commands"));
      await tester.pumpAndSettle();
      expect(commandPicks, 1);
      expect(attachmentPicks, 0);
      semantics.dispose();
    }, variant: platforms);

    testWidgets("hears unavailable actions as disabled, with no tap", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpAccordion(
        tester: tester,
        brightness: Brightness.light,
        alwaysOpen: true,
        actionsEnabled: false,
        showAttachImage: true,
        attachSources: const [ComposerPickSource.photos],
        onAttach: (_) => fail("Disabled attachment action was invoked"),
        onSlashCommandsTap: () => fail("Disabled command action was invoked"),
      );

      for (final label in ["Attach image", "Slash commands"]) {
        expect(
          nodeNamed(label),
          isSemantics(label: label, isButton: true, hasEnabledState: true, isEnabled: false, hasTapAction: false),
        );
      }
      semantics.dispose();
    }, variant: platforms);
  });

  testWidgets("with photos and files the plus opens a menu, and a choice picks it and folds the pill", (tester) async {
    final picked = <ComposerPickSource>[];
    await _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: false,
      actionsEnabled: true,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.photos, ComposerPickSource.files],
      onAttach: picked.add,
      onSlashCommandsTap: () {},
    );
    await tester.tap(_tooltip("More actions"));
    await tester.pumpAndSettle();

    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();
    expect(picked, isEmpty, reason: "The plus only opens the menu.");
    expect(find.text("Photos"), findsOneWidget);
    expect(find.text("Files"), findsOneWidget);
    expect(find.byIcon(TablerRegular.plus), findsOneWidget, reason: "The pill stays open under the menu.");

    await tester.tap(find.text("Files"));
    await tester.pumpAndSettle();
    expect(picked, [ComposerPickSource.files]);
    expect(find.text("Photos"), findsNothing);
    expect(_tooltip("More actions"), findsOneWidget);

    await tester.tap(_tooltip("More actions"));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Photos"));
    await tester.pumpAndSettle();
    expect(picked, [ComposerPickSource.files, ComposerPickSource.photos]);
  });

  testWidgets("an open Photos / Files menu stops picking once actions are disabled", (tester) async {
    final picked = <ComposerPickSource>[];
    Future<void> pump({required bool actionsEnabled}) => _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: true,
      actionsEnabled: actionsEnabled,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.photos, ComposerPickSource.files],
      onAttach: picked.add,
      onSlashCommandsTap: () {},
    );
    await pump(actionsEnabled: true);
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();
    expect(find.text("Files"), findsOneWidget);

    // Recording starts while the menu is open.
    await pump(actionsEnabled: false);
    await tester.tap(find.text("Files"), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(picked, isEmpty);
  });

  testWidgets("a Photos / Files choice made after the pill left the screen still picks", (tester) async {
    final picked = <ComposerPickSource>[];
    Future<void> pump({required bool showPill}) => _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: false,
      actionsEnabled: true,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.photos, ComposerPickSource.files],
      onAttach: picked.add,
      onSlashCommandsTap: () {},
      showPill: showPill,
    );
    await pump(showPill: true);
    await tester.tap(_tooltip("More actions"));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();

    // The composer rebuilds without the pill while its menu stays up.
    await pump(showPill: false);
    expect(find.byType(ComposerOptionsAccordion), findsNothing);
    await tester.tap(find.text("Files"));
    await tester.pumpAndSettle();

    expect(picked, [ComposerPickSource.files]);
    expect(find.text("Files"), findsNothing, reason: "The choice closes the menu.");
  });

  testWidgets("an attach action whose support is unknown holds its place inert", (tester) async {
    var commandPicks = 0;
    await _pumpAccordion(
      tester: tester,
      brightness: Brightness.light,
      alwaysOpen: true,
      actionsEnabled: true,
      showAttachImage: true,
      attachSources: const [],
      onAttach: (_) => fail("An attach action of unknown support was invoked"),
      onSlashCommandsTap: () => commandPicks++,
    );
    expect(_tooltip("Attach image"), findsOneWidget);

    await tester.tap(_tooltip("Attach image"));
    await tester.tap(find.byIcon(TablerRegular.slash));
    await tester.pumpAndSettle();
    expect(commandPicks, 1);
  });

  testWidgets("between two open actions, a tap opens the nearer one", (tester) async {
    final picks = <String>[];
    await _pumpAccordion(
      tester: tester,
      brightness: Brightness.dark,
      alwaysOpen: true,
      actionsEnabled: true,
      showAttachImage: true,
      attachSources: const [ComposerPickSource.photos],
      onAttach: (_) => picks.add("attach"),
      onSlashCommandsTap: () => picks.add("slash"),
      sideQuestion: ComposerSideQuestionOpen(onOpen: () => picks.add("side"), onAskInComposer: null),
    );
    final attach = tester.getCenter(find.byIcon(TablerRegular.plus));
    final slash = tester.getCenter(find.byIcon(TablerRegular.slash));
    final side = tester.getCenter(find.byIcon(TablerRegular.message_dots));
    for (final (left, right, leftName, rightName) in [
      (attach, slash, "attach", "slash"),
      (slash, side, "slash", "side"),
    ]) {
      final midpoint = Offset.lerp(left, right, 0.5) ?? left;
      for (final (dx, expected) in [(-1.5, leftName), (1.5, rightName)]) {
        picks.clear();
        await tester.tapAt(midpoint + Offset(dx, 0));
        await tester.pumpAndSettle();
        expect(picks, [expected], reason: "a tap ${dx.abs()} pt ${dx < 0 ? "before" : "after"} the midpoint");
      }
    }
  });
}

Future<void> _pumpAccordion({
  required WidgetTester tester,
  required Brightness brightness,
  required bool alwaysOpen,
  bool isTyping = false,
  required bool actionsEnabled,
  required bool showAttachImage,
  required List<ComposerPickSource> attachSources,
  required ValueChanged<ComposerPickSource> onAttach,
  required VoidCallback? onSlashCommandsTap,
  PregoInteractionMode mode = PregoInteractionMode.touch,
  ComposerSideQuestion? sideQuestion,
  bool showPill = true,
}) async {
  await tester.pumpWidget(
    PregoInteractionScope(
      mode: mode,
      child: MaterialApp(
        theme: ThemeData(
          brightness: brightness,
          extensions: [brightness == Brightness.light ? PregoDesignSystem.light : PregoDesignSystem.dark],
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: !showPill
                ? const SizedBox.shrink()
                : ComposerOptionsAccordion(
                    actionsEnabled: actionsEnabled,
                    showAttachImage: showAttachImage,
                    attachTooltip: "Attach image",
                    alwaysOpen: alwaysOpen,
                    isTyping: isTyping,
                    attachSources: attachSources,
                    onAttach: onAttach,
                    onSlashCommandsTap: onSlashCommandsTap,
                    sideQuestion: sideQuestion,
                    onOpenChanged: (_) {},
                  ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
