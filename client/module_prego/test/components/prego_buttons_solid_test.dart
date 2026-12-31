import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  const hierarchies = [
    PregoButtonsSolidHierarchy.primaryAlt,
    PregoButtonsSolidHierarchy.secondary,
    PregoButtonsSolidHierarchy.tertiary,
  ];
  for (final brightness in Brightness.values) {
    testWidgets("regular action buttons match canonical Prego tokens and 44px sizing in $brightness", (tester) async {
      final prego = brightness == Brightness.light ? PregoDesignSystem.light : PregoDesignSystem.dark;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, extensions: [prego]),
          home: Scaffold(
            body: Column(
              children: [
                for (final hierarchy in hierarchies)
                  PregoButtonsSolid(
                    label: hierarchy.name,
                    hierarchy: hierarchy,
                    size: PregoButtonsSolidSize.lg,
                    leadingIcon: TablerRegular.check,
                    trailingIcon: TablerRegular.chevron_right,
                    onPressed: () {},
                  ),
                for (final hierarchy in hierarchies)
                  PregoButtonsSolid.iconOnly(
                    semanticLabel: "Icon",
                    leadingIcon: TablerRegular.check,
                    hierarchy: hierarchy,
                    size: PregoButtonsSolidSize.lg,
                    onPressed: () {},
                  ),
              ],
            ),
          ),
        ),
      );
      final expectedTokens = [
        (
          background: prego.colors.fgPrimary,
          foreground: prego.colors.textPrimaryOnWhite,
          iconOnly: prego.colors.textPrimaryOnWhite,
        ),
        (
          background: prego.colors.bgSurface4,
          foreground: prego.colors.textSecondary,
          iconOnly: prego.colors.textPrimary,
        ),
        (
          background: Colors.transparent,
          foreground: prego.colors.textTertiary,
          iconOnly: prego.colors.textTertiary,
        ),
      ];
      for (var index = 0; index < expectedTokens.length; index++) {
        final button = find.byType(PregoButtonsSolid).at(index);
        final decoration = tester.widget<DecoratedBox>(
          find.descendant(of: button, matching: find.byType(DecoratedBox)),
        );
        final text = tester.widget<Text>(find.descendant(of: button, matching: find.byType(Text)));
        final icons = tester.widgetList<Icon>(find.descendant(of: button, matching: find.byType(Icon))).toList();
        expect((decoration.decoration as BoxDecoration).color, expectedTokens[index].background);
        expect(text.style?.color, expectedTokens[index].foreground);
        // An icon beside a label takes the label's colour.
        expect(icons.map((icon) => icon.color), everyElement(expectedTokens[index].foreground));
        expect(tester.getSize(button).height, 44);

        final iconOnlyButton = find.byType(PregoButtonsSolid).at(index + hierarchies.length);
        final icon = tester.widget<Icon>(find.descendant(of: iconOnlyButton, matching: find.byType(Icon)));
        expect(icon.color, expectedTokens[index].iconOnly);
        expect(tester.getSize(iconOnlyButton), const Size(44, 44));
      }
    });

    testWidgets("secondary foregrounds keep their disabled token in $brightness", (tester) async {
      final prego = brightness == Brightness.light ? PregoDesignSystem.light : PregoDesignSystem.dark;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, extensions: [prego]),
          home: const Scaffold(
            body: Column(
              children: [
                PregoButtonsSolid(
                  label: "Disabled",
                  hierarchy: PregoButtonsSolidHierarchy.secondary,
                  size: PregoButtonsSolidSize.lg,
                  leadingIcon: TablerRegular.check,
                  trailingIcon: TablerRegular.chevron_right,
                  onPressed: null,
                ),
                PregoButtonsSolid.iconOnly(
                  semanticLabel: "Icon",
                  leadingIcon: TablerRegular.check,
                  hierarchy: PregoButtonsSolidHierarchy.secondary,
                  size: PregoButtonsSolidSize.lg,
                  onPressed: null,
                ),
              ],
            ),
          ),
        ),
      );
      expect(tester.widget<Text>(find.text("Disabled")).style?.color, prego.colors.textDisabled);
      expect(
        tester.widgetList<Icon>(find.byType(Icon)).map((icon) => icon.color),
        everyElement(prego.colors.textDisabled),
      );
    });

    for (final mode in PregoInteractionMode.values) {
      testWidgets("a secondary icon beside a label matches the label under ${mode.name} in $brightness", (
        tester,
      ) async {
        final prego = brightness == Brightness.light ? PregoDesignSystem.light : PregoDesignSystem.dark;
        Future<void> pump({required VoidCallback? onPressed}) => tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness, extensions: [prego]),
            home: PregoInteractionScope(
              mode: mode,
              child: Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PregoButtonsSolid(
                        label: "Refresh",
                        hierarchy: PregoButtonsSolidHierarchy.secondary,
                        size: PregoButtonsSolidSize.md,
                        leadingIcon: TablerRegular.refresh,
                        trailingIcon: TablerRegular.chevron_right,
                        onPressed: onPressed,
                      ),
                      PregoButtonsSolid.iconOnly(
                        semanticLabel: "Icon",
                        leadingIcon: TablerRegular.check,
                        hierarchy: PregoButtonsSolidHierarchy.secondary,
                        size: PregoButtonsSolidSize.md,
                        onPressed: onPressed,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        final labelled = find.byType(PregoButtonsSolid).first;
        void expectIconsMatchLabel() {
          final label = tester.widget<Text>(find.text("Refresh")).style?.color;
          final icons = tester.widgetList<Icon>(find.descendant(of: labelled, matching: find.byType(Icon)));
          expect(icons, hasLength(2));
          expect(icons.map((icon) => icon.color), everyElement(label));
        }

        await pump(onPressed: () {});
        expect(
          tester.widget<Text>(find.text("Refresh")).style?.color,
          mode == PregoInteractionMode.pointer ? prego.colors.textPrimary : prego.colors.textSecondary,
        );
        expectIconsMatchLabel();
        // An icon-only button has no label to match.
        expect(
          tester.widget<Icon>(find.byIcon(TablerRegular.check)).color,
          mode == PregoInteractionMode.pointer ? prego.colors.textSecondary : prego.colors.textPrimary,
        );

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: tester.getCenter(labelled));
        await tester.pump();
        expectIconsMatchLabel();

        await mouse.moveTo(Offset.zero);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expectIconsMatchLabel();

        await pump(onPressed: null);
        expect(tester.widget<Text>(find.text("Refresh")).style?.color, prego.colors.textDisabled);
        expectIconsMatchLabel();
      });
    }
  }

  testWidgets("xs buttons are 30px high with a text-xs label and a 16px icon", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PregoButtonsSolid(
                label: "Retry",
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.xs,
                leadingIcon: TablerRegular.check,
                onPressed: () {},
              ),
              PregoButtonsSolid.iconOnly(
                semanticLabel: "Icon",
                leadingIcon: TablerRegular.check,
                hierarchy: PregoButtonsSolidHierarchy.tertiary,
                size: PregoButtonsSolidSize.xs,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    final buttons = find.byType(PregoButtonsSolid);
    // The visible button is 30px; PregoTappable gives it a 44pt hit area around it.
    Size drawn(Finder button) => tester.getSize(find.descendant(of: button, matching: find.byType(DecoratedBox)).first);
    expect(drawn(buttons.first).height, 30);
    expect(drawn(buttons.last), const Size(30, 30));
    expect(tester.getSize(buttons.first).height, PregoTappable.minHitSize);
    expect(tester.getSize(buttons.last), const Size.square(PregoTappable.minHitSize));
    expect(
      tester.widget<Text>(find.text("Retry")).style?.fontSize,
      PregoDesignSystem.light.textTheme.textXs.medium.fontSize,
    );
    expect(tester.widgetList<Icon>(find.byType(Icon)).map((icon) => icon.size), everyElement(16));
  });

  testWidgets("a label too wide for its button ends in an ellipsis, or wraps when asked and the button grows", (
    tester,
  ) async {
    Widget button({required bool labelWraps}) => PregoButtonsSolid(
      label: "Use Claude Code",
      hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
      size: PregoButtonsSolidSize.lg,
      fullWidth: true,
      labelWraps: labelWraps,
      onPressed: _noop,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  button(labelWraps: false),
                  button(labelWraps: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final buttons = find.byType(PregoButtonsSolid);
    final labels = tester.renderObjectList<RenderParagraph>(
      find.descendant(of: buttons, matching: find.byType(RichText)),
    );
    expect(labels.first.didExceedMaxLines, isTrue);
    expect(labels.last.didExceedMaxLines, isFalse);
    expect(tester.getSize(buttons.last).height, greaterThan(tester.getSize(buttons.first).height));
  });

  testWidgets("a label too wide at large text wraps and the button grows; up to 1.3 times nothing changes", (
    tester,
  ) async {
    Future<({bool cut, double height})> look({required double scale}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: const Scaffold(
              body: Center(
                child: SizedBox(
                  width: 288,
                  child: PregoButtonsSolid(
                    label: "Restart when idle, please",
                    hierarchy: PregoButtonsSolidHierarchy.secondary,
                    size: PregoButtonsSolidSize.xl,
                    fullWidth: true,
                    onPressed: _noop,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final label = tester.renderObject<RenderParagraph>(find.byType(RichText));
      return (cut: label.didExceedMaxLines, height: tester.getSize(find.byType(PregoButtonsSolid)).height);
    }

    // The test font's letters are square, so the label is too wide even here.
    final normal = await look(scale: 1);
    expect(normal, (cut: true, height: 56.0));
    expect((await look(scale: 1.3)).cut, isTrue);
    final largest = await look(scale: 3.1);
    expect(largest.cut, isFalse);
    expect(largest.height, greaterThan(3 * normal.height));
  });

  testWidgets("a wrapping label breaks evenly instead of leaving one word alone", (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: const Scaffold(
          body: SizedBox(
            width: 680,
            child: PregoButtonsSolid(
              label: "Copy code to clipboard and open secure website",
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              labelWraps: true,
              onPressed: _noop,
            ),
          ),
        ),
      ),
    );
    final label = tester.renderObject<RenderParagraph>(find.byType(RichText));
    final secondLine = label.getPositionForOffset(Offset(0, label.size.height - 1)).offset;
    expect(label.text.toPlainText().substring(secondLine), "and open secure website");
  });

  testWidgets("a focused button activates on Enter and Space", (tester) async {
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: Scaffold(
          body: PregoButtonsSolid(
            label: "Go",
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.lg,
            onPressed: () => presses++,
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(presses, 2);
  });

  group("a button a parent stretches wide", () {
    Future<void> pump(WidgetTester tester, {required Widget button}) => tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.dark]),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [button],
              ),
            ),
          ),
        ),
      ),
    );

    for (final hierarchy in PregoButtonsSolidHierarchy.values) {
      testWidgets("${hierarchy.name} lights up across its whole width on hover", (tester) async {
        await pump(
          tester,
          button: PregoButtonsSolid(
            label: "Dismiss",
            hierarchy: hierarchy,
            size: PregoButtonsSolidSize.md,
            onPressed: _noop,
          ),
        );
        final button = find.byType(PregoButtonsSolid);
        final box = tester.getRect(button);
        expect(box.width, 400);
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: box.centerLeft + const Offset(4, 0));
        await tester.pump();

        final ink = find.descendant(of: button, matching: find.byType(InkWell));
        final overlay = find.descendant(
          of: find.descendant(of: button, matching: find.byType(Positioned)),
          matching: find.byType(DecoratedBox),
        );
        // Less only the border the overlay keeps clear of.
        expect(tester.getSize(ink.evaluate().isNotEmpty ? ink : overlay).width, greaterThanOrEqualTo(396));
      }, variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.android}));

      testWidgets("${hierarchy.name} answers a tap at either edge", (tester) async {
        var presses = 0;
        await pump(
          tester,
          button: PregoButtonsSolid(
            label: "Dismiss",
            hierarchy: hierarchy,
            size: PregoButtonsSolidSize.md,
            onPressed: () => presses++,
          ),
        );
        final box = tester.getRect(find.byType(PregoButtonsSolid));
        await tester.tapAt(box.centerLeft + const Offset(4, 0));
        await tester.pumpAndSettle();
        await tester.tapAt(box.centerRight - const Offset(4, 0));
        await tester.pumpAndSettle();
        expect(presses, 2);
      }, variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.android, TargetPlatform.iOS}));
    }

    testWidgets("keeps its label and an icon-only button's icon centred", (tester) async {
      await pump(
        tester,
        button: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PregoButtonsSolid(
              label: "Dismiss",
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.md,
              onPressed: _noop,
            ),
            PregoButtonsSolid.iconOnly(
              semanticLabel: "Close",
              leadingIcon: TablerRegular.x,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.md,
              onPressed: _noop,
            ),
          ],
        ),
      );
      final buttons = find.byType(PregoButtonsSolid);
      expect(tester.getCenter(find.text("Dismiss")).dx, closeTo(tester.getCenter(buttons.first).dx, 0.5));
      final icon = find.byIcon(TablerRegular.x);
      expect(tester.getCenter(icon).dx, closeTo(tester.getCenter(buttons.last).dx, 0.5));
      expect(tester.getSize(icon).width, lessThan(40));
    });
  });

  group("a screen reader", () {
    const platforms = TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS});
    SemanticsNode nodeNamed(String label) => find.semantics.byLabel(label).evaluate().single;
    final unnamedTaps = find.semantics.byPredicate((node) {
      final data = node.getSemanticsData();
      return !node.isMergedIntoParent && data.hasAction(SemanticsAction.tap) && data.label.isEmpty;
    });

    // Nothing between the button and its neighbour draws a line, so words and
    // taps that aren't held on their own node land together on the shared parent.
    Future<void> pump(WidgetTester tester, {required Widget button}) => tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: Scaffold(
          body: Center(
            child: Semantics(
              container: true,
              child: Row(children: [const Text("Beside"), button]),
            ),
          ),
        ),
      ),
    );

    testWidgets("hears an icon-only button as one named node with its tap and focus", (tester) async {
      final semantics = tester.ensureSemantics();
      var presses = 0;
      await pump(
        tester,
        button: PregoButtonsSolid.iconOnly(
          leadingIcon: TablerRegular.x,
          semanticLabel: "Close",
          showsTooltip: true,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.lg,
          onPressed: () => presses++,
        ),
      );

      expect(
        nodeNamed("Close"),
        isSemantics(
          label: "Close",
          tooltip: "",
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
        ),
      );
      expect(nodeNamed("Beside"), isSemantics(label: "Beside", isButton: false, hasTapAction: false));
      expect(unnamedTaps, findsNothing);
      tester.semantics.tap(find.semantics.byLabel("Close"));
      expect(presses, 1);
      semantics.dispose();
    }, variant: platforms);

    for (final isLoading in [false, true]) {
      testWidgets("hears a ${isLoading ? "loading" : "disabled"} icon-only button as disabled, with no tap", (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pump(
          tester,
          button: PregoButtonsSolid.iconOnly(
            leadingIcon: TablerRegular.x,
            semanticLabel: "Close",
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.lg,
            isLoading: isLoading,
            // Loading wins over a live callback.
            onPressed: isLoading ? () => fail("A loading button took a tap") : null,
          ),
        );

        expect(
          nodeNamed("Close"),
          isSemantics(label: "Close", isButton: true, hasEnabledState: true, isEnabled: false, hasTapAction: false),
        );
        semantics.dispose();
      }, variant: platforms);
    }

    testWidgets("hears a text button as one node, named by its text", (tester) async {
      final semantics = tester.ensureSemantics();
      var presses = 0;
      await pump(
        tester,
        button: PregoButtonsSolid(
          label: "Retry",
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.lg,
          onPressed: () => presses++,
        ),
      );

      expect(
        nodeNamed("Retry"),
        isSemantics(label: "Retry", isButton: true, hasEnabledState: true, isEnabled: true, hasTapAction: true),
      );
      expect(unnamedTaps, findsNothing);
      tester.semantics.tap(find.semantics.byLabel("Retry"));
      expect(presses, 1);
      semantics.dispose();
    }, variant: platforms);

    testWidgets("leaves the name to a wrapper around an icon-only button with none", (tester) async {
      final semantics = tester.ensureSemantics();
      var holds = 0;
      await pump(
        tester,
        button: Semantics(
          container: true,
          button: true,
          label: "Record",
          excludeSemantics: true,
          onTap: () => holds++,
          child: const PregoButtonsSolid.iconOnly(
            leadingIcon: TablerRegular.microphone,
            semanticLabel: null,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.lg,
            onPressed: _noop,
          ),
        ),
      );

      expect(nodeNamed("Record"), isSemantics(label: "Record", isButton: true, hasTapAction: true));
      expect(find.byType(Tooltip), findsNothing);
      tester.semantics.tap(find.semantics.byLabel("Record"));
      expect(holds, 1);
      semantics.dispose();
    });

    testWidgets("the tooltip shows on request, without adding words to the node", (tester) async {
      Widget button({required bool showsTooltip}) => PregoButtonsSolid.iconOnly(
        leadingIcon: TablerRegular.x,
        semanticLabel: "Close",
        showsTooltip: showsTooltip,
        hierarchy: PregoButtonsSolidHierarchy.secondary,
        size: PregoButtonsSolidSize.lg,
        onPressed: _noop,
      );
      await pump(tester, button: button(showsTooltip: false));
      expect(find.byType(Tooltip), findsNothing);

      await pump(tester, button: button(showsTooltip: true));
      await tester.longPress(find.byIcon(TablerRegular.x));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text("Close"), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 2));
    });
  });

  // Last in the file: the real font stays loaded for every test after it.
  group("with the real font", () {
    setUpAll(() async {
      final font = FontLoader(PregoTextTheme.fontFamily);
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-Bold.otf"));
      await font.load();
    });

    testWidgets("a cut-off label in a 132 pt button keeps its line at the start of its box", (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 132,
                child: PregoButtonsSolid(
                  label: "Use Claude Code",
                  hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                  size: PregoButtonsSolidSize.lg,
                  fullWidth: true,
                  onPressed: _noop,
                ),
              ),
            ),
          ),
        ),
      );
      final label = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.byType(PregoButtonsSolid), matching: find.byType(RichText)),
      );
      expect(label.didExceedMaxLines, isTrue);
      expect(label.getOffsetForCaret(const TextPosition(offset: 0), Rect.zero).dx, 0);
    });
  });
}

void _noop() {}
