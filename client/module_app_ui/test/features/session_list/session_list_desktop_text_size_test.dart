import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_list/session_list_headings.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:theme_prego/module_prego.dart";

/// The desktop sidebar at its largest text size (Larger, 130%): rows and
/// headings grow with their text rather than overflowing or cropping a line.
void main() {
  final now = DateTime.now().millisecondsSinceEpoch;

  // The real face: the test font draws every glyph a full em wide, which
  // would overflow lines that fit in the app.
  setUpAll(() async {
    final font = FontLoader(PregoTextTheme.fontFamily);
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
  });

  SessionTile tile({
    required String title,
    String? projectLabel,
    bool isRunning = false,
    bool unseen = false,
    bool awaitingInput = false,
    bool isRetrying = false,
    int backgroundTaskCount = 0,
  }) => SessionTile(
    sending: null,
    scheduledMark: const SessionScheduledMark.none(),
    session: testSession(title: title, updatedAt: now),
    projectLabel: projectLabel,
    isArchived: false,
    isRunning: isRunning,
    unseen: unseen,
    selected: false,
    awaitingInput: awaitingInput,
    isRetrying: isRetrying,
    backgroundTaskCount: backgroundTaskCount,
    onTap: () {},
    menuEntries: () => const [],
    onArchive: () {},
    onDelete: () {},
    onToggleUnread: () {},
    isInterrupted: false,
  );

  testWidgets("sidebar rows and headings hold their text at 130% under a pointer", (tester) async {
    tester.view.physicalSize = const Size(280, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.desktopLight]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(
          child: PregoInteractionScope(
            mode: PregoInteractionMode.pointer,
            child: Column(
              children: [
                const SessionListHeading(heading: "Today", isFirst: true, action: null, accent: null),
                tile(title: "Refactor the bridge supervisor", isRunning: true, projectLabel: "sesori"),
                tile(title: "Answer the migration question", awaitingInput: true, projectLabel: "sesori"),
                tile(title: "Unread reply", unseen: true),
                tile(title: "Flaky upload", isRetrying: true, backgroundTaskCount: 2, projectLabel: "relay"),
                const SessionListHeading(heading: "Yesterday", isFirst: false, action: null, accent: null),
                tile(title: "Quiet session"),
              ],
            ),
          ),
        ),
      ),
    );
    // A running row twinkles forever, so fixed pumps rather than pumpAndSettle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    final cropped = [
      for (final paragraph in tester.renderObjectList<RenderParagraph>(find.byType(RichText)))
        if (paragraph.getMinIntrinsicHeight(paragraph.size.width) > paragraph.size.height + 0.01)
          paragraph.text.toPlainText(),
    ];
    expect(cropped, isEmpty, reason: "these lines are shorter than their text");
    // The scale really reached them: a meta line is taller than at 1x.
    expect(tester.getSize(find.text("Today")).height, greaterThan(16));
  });

  Future<void> pumpAt(
    WidgetTester tester, {
    PregoInteractionMode mode = PregoInteractionMode.pointer,
    required double scale,
    required double width,
    bool spacingOverrides = false,
    required Widget child,
  }) {
    tester.view.physicalSize = Size(width, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    return tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: [
            if (mode == PregoInteractionMode.pointer) PregoDesignSystem.desktopLight else PregoDesignSystem.light,
          ],
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(
          child: PregoInteractionScope(
            mode: mode,
            child: spacingOverrides
                ? Builder(
                    builder: (context) => MediaQuery(
                      // The accessibility line height and bold text, which [Text] applies.
                      data: MediaQueryData(
                        size: MediaQuery.sizeOf(context),
                        textScaler: MediaQuery.textScalerOf(context),
                        lineHeightScaleFactorOverride: 2,
                        boldText: true,
                      ),
                      child: child,
                    ),
                  )
                : child,
          ),
        ),
      ),
    );
  }

  testWidgets("a status too long for its line ellipsizes, and the project gives way first", (tester) async {
    await pumpAt(
      tester,
      scale: 1.3,
      width: 150,
      child: Column(
        children: [tile(title: "Flaky upload", isRetrying: true, projectLabel: "relay")],
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    final status = tester.renderObject<RenderParagraph>(find.text("Running (retrying)"));
    expect(status.didExceedMaxLines, isTrue, reason: "the status shortens to its line");
  });

  for (final scale in [0.9, 1.0, 1.3]) {
    testWidgets("the status mark sits centred on the title's line at $scale", (tester) async {
      await pumpAt(
        tester,
        scale: scale,
        width: 280,
        child: Column(
          children: [
            tile(title: "Running", isRunning: true),
            tile(title: "Asks a question", awaitingInput: true),
            tile(title: "Unread", unseen: true),
          ],
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      for (final (title, mark) in [
        ("Running", find.byType(PregoAiLoader).first),
        (
          "Asks a question",
          find.byWidgetPredicate(
            (widget) => switch (widget) {
              Container(decoration: BoxDecoration(shape: BoxShape.circle)) => true,
              _ => false,
            },
          ),
        ),
        ("Unread", find.byType(PregoAiLoader).last),
      ]) {
        expect(tester.getCenter(mark).dy, closeTo(tester.getCenter(find.text(title)).dy, 0.5), reason: title);
      }
    });
  }

  for (final mode in PregoInteractionMode.values) {
    for (final (scale, spacingOverrides) in [(0.9, false), (1.15, false), (1.3, false), (1.15, true)]) {
      final overridden = spacingOverrides ? ", spacing overrides" : "";
      testWidgets(
        "placeholders stand as tall as the rows and headings they hold the place of (${mode.name}, $scale$overridden)",
        (
          tester,
        ) async {
          await pumpAt(
            tester,
            mode: mode,
            scale: scale,
            width: 280,
            spacingOverrides: spacingOverrides,
            child: Column(
              children: [
                const SessionListHeading(heading: "Today", isFirst: true, action: null, accent: null),
                const SessionListHeadingSkeleton(isFirst: true, width: 40),
                const SessionListHeading(heading: "Yesterday", isFirst: false, action: null, accent: null),
                const SessionListHeadingSkeleton(isFirst: false, width: 64),
                tile(title: "With a project", projectLabel: "sesori"),
                tile(title: "Without one"),
                const SessionTileSkeleton(titleWidthFraction: 0.5, detailsWidth: 64),
              ],
            ),
          );

          double heightOf(Finder finder) => tester.getSize(finder.first).height;
          final skeletonRow = find.byType(SessionTileSkeleton);
          final rowHeight = heightOf(find.byType(SessionTile));
          expect(heightOf(find.byType(SessionTile).last), rowHeight, reason: "a row without words is as tall");
          expect(heightOf(skeletonRow), rowHeight);
          expect(SessionTileSkeleton.heightOf(context: tester.element(skeletonRow)), heightOf(skeletonRow));
          for (final (index, heading) in ["Today", "Yesterday"].indexed) {
            final skeleton = find.byType(SessionListHeadingSkeleton).at(index);
            expect(heightOf(skeleton), heightOf(find.widgetWithText(SessionListHeading, heading)));
            expect(
              SessionListHeadingSkeleton.heightOf(context: tester.element(skeleton), isFirst: index == 0),
              heightOf(skeleton),
            );
          }
        },
      );
    }
  }

  testWidgets("in a desktop page, a heading's action and a session row show the hand and stay out of a copy", (
    tester,
  ) async {
    var actions = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.desktopLight]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Material(
          child: PregoInteractionScope(
            mode: PregoInteractionMode.pointer,
            child: PregoReadableSelectionArea(
              page: true,
              child: Column(
                children: [
                  SessionListHeading(
                    heading: "Today",
                    isFirst: true,
                    action: (label: "Clear", onTap: () => actions++),
                    accent: null,
                  ),
                  tile(title: "Refactor the bridge supervisor"),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    Future<MouseCursor?> cursorOver(Finder finder) async {
      await mouse.moveTo(tester.getCenter(finder));
      await tester.pump();
      return RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
    }

    expect(await cursorOver(find.text("Clear")), SystemMouseCursors.click);
    expect(await cursorOver(find.text("Refactor the bridge supervisor")), SystemMouseCursors.click);
    expect(await cursorOver(find.text("Today")), SystemMouseCursors.text);
    await mouse.down(tester.getCenter(find.text("Clear")));
    await mouse.up();
    await tester.pump();
    expect(actions, 1);

    final page = tester.state<PregoReadableSelectionAreaState>(find.byType(PregoReadableSelectionArea));
    page.selectAll();
    await tester.pump();
    expect(page.selectedText, "Today");
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
