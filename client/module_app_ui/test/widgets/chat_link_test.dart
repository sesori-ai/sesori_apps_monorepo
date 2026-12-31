import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/file_preview/file_reference_code_syntax.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_message_menu.dart";
import "package:sesori_app_ui/src/widgets/chat_link.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:theme_prego/module_prego.dart";

const _message =
    "PR https://github.com/acme/widgets/pull/12, site https://docs.flutter.dev/ui, "
    "[the guide](https://example.com/guide), code `lib/src/path.dart:12`, "
    "lock `lib/pubspec.lock`, [notes](</Users/me/My Project/Café.md:4>) and [mail](mailto:team@example.com).";

class _MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

Widget _bare(Widget child) => child;

void main() {
  late List<String> tapped;

  Future<void> pumpMessage({
    required WidgetTester tester,
    Widget Function(Widget child) wrap = _bare,
    String message = _message,
  }) async {
    tapped = [];
    void onTapLink(String text, String? href, String title) => tapped.add(href ?? "");
    final prego = PregoDesignSystem.light;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: wrap(
            PregoReadableSelectionArea(
              child: MarkdownBody(
                data: message,
                selectable: false,
                onTapLink: onTapLink,
                styleSheet: buildChatMessageMarkdownStyleSheet(prego: prego),
                inlineSyntaxes: sessionMarkdownInlineSyntaxes,
                builders: buildSessionMarkdownBuilders(
                  highlightEnabled: false,
                  copyTooltip: null,
                  onTapLink: onTapLink,
                  imageBuilder: (_, _, alt) => SizedBox(width: 80, height: 40, child: Text(alt ?? "")),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // The area takes its text in once the first frame is out.
    await tester.pumpAndSettle();
  }

  Finder link({required String label}) => find.byWidgetPredicate(
    (widget) => widget is ChatLink && widget.presentation.label == label,
    description: "ChatLink labelled $label",
  );

  testWidgets("each link shows its icon and short label in the link colour", (tester) async {
    await pumpMessage(tester: tester);

    final prego = PregoDesignSystem.light;
    expect(
      find.descendant(
        of: link(label: "widgets PR #12"),
        matching: find.byIcon(TablerRegular.brand_github),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: link(label: "docs.flutter.dev"),
        matching: find.byIcon(TablerRegular.world),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: link(label: "the guide"),
        matching: find.byIcon(TablerRegular.world),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: link(label: "path.dart (line 12)"),
        matching: find.text("DART"),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: link(label: "pubspec.lock"),
        matching: find.byIcon(TablerRegular.file),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: link(label: "mail"),
        matching: find.byType(Icon),
      ),
      findsNothing,
    );

    final chatLink = tester.widget<ChatLink>(link(label: "the guide"));
    expect(chatLink.style?.color, prego.colors.textBrandSecondary);
    expect(chatLink.style?.decoration, TextDecoration.none);
  });

  group("in a narrow message", () {
    const width = 360.0;
    const fileName = "image_picker_A3883905-28EE-472D-BAFC-82C4A8501772-41735-00000058381D0921.jpg";

    Future<void> pumpNarrow({
      required WidgetTester tester,
      required String markdown,
      required double? letterSpacingOverride,
    }) async {
      tapped = [];
      void onTapLink(String text, String? href, String title) => tapped.add(href ?? "");
      await tester.pumpWidget(
        MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQueryData(
                      textScaler: MediaQuery.textScalerOf(context),
                      letterSpacingOverride: letterSpacingOverride,
                    ),
                    child: MarkdownBody(
                      data: markdown,
                      selectable: false,
                      onTapLink: onTapLink,
                      styleSheet: buildChatMessageMarkdownStyleSheet(prego: PregoDesignSystem.light),
                      inlineSyntaxes: sessionMarkdownInlineSyntaxes,
                      builders: buildSessionMarkdownBuilders(
                        highlightEnabled: false,
                        copyTooltip: null,
                        onTapLink: onTapLink,
                        imageBuilder: null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    RenderParagraph drawnLink({required WidgetTester tester, required String label}) => tester.renderObject(
      find
          .descendant(
            of: link(label: label),
            matching: find.byType(RichText),
          )
          .first,
    );

    String drawnLabel(RenderParagraph paragraph) =>
        paragraph.text.toPlainText(includeSemanticsLabels: false, includePlaceholders: false);

    testWidgets("a short label is drawn whole", (tester) async {
      await pumpNarrow(tester: tester, markdown: "See `lib/src/path.dart:12`.", letterSpacingOverride: null);

      final paragraph = drawnLink(tester: tester, label: "path.dart (line 12)");
      expect(drawnLabel(paragraph), "path.dart (line 12)");
      expect(paragraph.didExceedMaxLines, isFalse);
    });

    testWidgets("a long label loses its middle, keeps its extension and fits the line", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpNarrow(
        tester: tester,
        markdown: "Attached file: `/tmp/uploads/ses_1/2026-11-08-Bwr8O1/$fileName`",
        letterSpacingOverride: null,
      );

      final paragraph = drawnLink(tester: tester, label: fileName);
      final drawn = drawnLabel(paragraph);
      expect(drawn, startsWith("image_pick"));
      expect(drawn, contains("…"));
      expect(drawn, endsWith(".jpg"));
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(tester.getSize(link(label: fileName)).width, lessThanOrEqualTo(width));
      // Screen readers, taps and the tooltip keep the whole name and path.
      expect(find.bySemanticsLabel(RegExp(RegExp.escape(fileName))), findsWidgets);
      await tester.tap(link(label: fileName));
      expect(tapped, ["/tmp/uploads/ses_1/2026-11-08-Bwr8O1/$fileName"]);
      expect(
        tester
            .widget<Tooltip>(
              find.descendant(
                of: link(label: fileName),
                matching: find.byType(Tooltip),
              ),
            )
            .message,
        "/tmp/uploads/ses_1/2026-11-08-Bwr8O1/$fileName",
      );
      semantics.dispose();
    });

    testWidgets("the cut measures the system letter spacing, as the drawn label does", (tester) async {
      await pumpNarrow(
        tester: tester,
        markdown: "Attached file: `/tmp/uploads/ses_1/2026-11-08-Bwr8O1/$fileName`",
        letterSpacingOverride: 4,
      );

      final paragraph = drawnLink(tester: tester, label: fileName);
      expect(drawnLabel(paragraph), endsWith(".jpg"));
      expect(paragraph.didExceedMaxLines, isFalse);
    });
  });

  testWidgets("a tap opens the original target", (tester) async {
    await pumpMessage(tester: tester);

    await tester.tap(link(label: "widgets PR #12"));
    await tester.tap(link(label: "path.dart (line 12)"));
    expect(tapped, ["https://github.com/acme/widgets/pull/12", "lib/src/path.dart:12"]);
  });

  testWidgets("a hovered link shows the click cursor", (tester) async {
    await pumpMessage(tester: tester);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(link(label: "the guide")));
    await tester.pump();

    expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1), SystemMouseCursors.click);
  });

  testWidgets("copying a selection copies the full targets", (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.setData") copied = (call.arguments as Map<Object?, Object?>)["text"] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpMessage(tester: tester);

    final region = tester.state<SelectableRegionState>(find.byType(SelectableRegion));
    region.selectAll(SelectionChangedCause.keyboard);
    await tester.pump();
    // ignore: deprecated_member_use, the direct way to run the region's copy action
    region.copySelection(SelectionChangedCause.keyboard);
    await tester.pump();

    expect(copied, contains("https://github.com/acme/widgets/pull/12"));
    expect(copied, contains("https://docs.flutter.dev/ui"));
    expect(copied, contains("https://example.com/guide"));
    expect(copied, contains("lib/src/path.dart:12"));
    expect(copied, isNot(contains("widgets PR #12")));
  });

  for (final (:label, :entry, :target) in [
    (label: "widgets PR #12", entry: "Copy link", target: "https://github.com/acme/widgets/pull/12"),
    (label: "the guide", entry: "Copy link", target: "https://example.com/guide"),
    (label: "path.dart (line 12)", entry: "Copy path", target: "lib/src/path.dart"),
    (label: "Café.md (line 4)", entry: "Copy path", target: "/Users/me/My Project/Café.md"),
  ]) {
    testWidgets("a right-click on $label starts the menu with $entry, which copies the target", (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == "Clipboard.setData") copied = (call.arguments as Map<Object?, Object?>)["text"] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await pumpMessage(tester: tester);

      await tester.tap(
        link(label: label),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      final toolbar = tester.widget<AdaptiveTextSelectionToolbar>(find.byType(AdaptiveTextSelectionToolbar));
      final entries = toolbar.buttonItems ?? const [];
      expect(entries.first.label, entry);
      expect(entries.last.type, ContextMenuButtonType.selectAll);

      await tester.tap(find.text(entry));
      await tester.pump();
      expect(copied, target);
      expect(find.text("Copied to clipboard"), findsOneWidget);
      expect(find.text(entry), findsNothing);
      expect(tapped, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    }, variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.windows}));
  }

  testWidgets("a right-click on a picture that is a link offers Copy link with its address", (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.setData") copied = (call.arguments as Map<Object?, Object?>)["text"] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpMessage(
      tester: tester,
      message: "[![Build status](https://example.com/badge.png)](https://example.com/builds)",
    );

    await tester.tap(find.text("Build status"), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Copy link"));
    await tester.pump();

    expect(copied, "https://example.com/builds");
    await tester.pumpAndSettle(const Duration(seconds: 5));
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.windows}));

  group("showing a file in this computer's file manager", () {
    late List<String> revealed;

    Future<void> rightClick({
      required WidgetTester tester,
      required String label,
      required bool canReveal,
      required FileRevealOutcome outcome,
      SessionDetailCubit? session,
    }) async {
      revealed = [];
      await pumpMessage(
        tester: tester,
        wrap: (child) => FileRevealScope(
          canReveal: () => canReveal,
          reveal: ({required path}) async {
            revealed.add(path);
            return outcome;
          },
          child: session == null ? child : BlocProvider.value(value: session, child: child),
        ),
      );
      await tester.tap(
        link(label: label),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
    }

    List<String?> entries({required WidgetTester tester}) => [
      for (final item
          in tester.widget<AdaptiveTextSelectionToolbar>(find.byType(AdaptiveTextSelectionToolbar)).buttonItems ??
              const <ContextMenuButtonItem>[])
        item.label ?? item.type.name,
    ];

    const names = {
      TargetPlatform.macOS: "Reveal in Finder",
      TargetPlatform.windows: "Show in File Explorer",
      TargetPlatform.linux: "Show in file manager",
    };

    testWidgets("comes after Copy path and shows the file", (tester) async {
      await rightClick(
        tester: tester,
        label: "Café.md (line 4)",
        canReveal: true,
        outcome: FileRevealOutcome.shown,
      );
      final name = names[debugDefaultTargetPlatformOverride] ?? fail("no name for this platform");
      expect(entries(tester: tester).take(2), ["Copy path", name]);
      expect(entries(tester: tester).last, "selectAll");

      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(revealed, ["/Users/me/My Project/Café.md"]);
      expect(tapped, isEmpty);
      expect(find.byType(AdaptiveTextSelectionToolbar), findsNothing);
      expect(find.text("File not found"), findsNothing);
    }, variant: TargetPlatformVariant(names.keys.toSet()));

    testWidgets("resolves a relative path in its session's directory, as a tap does", (tester) async {
      final session = _MockSessionDetailCubit();
      whenListen(
        session,
        const Stream<SessionDetailState>.empty(),
        initialState: SessionDetailState.harnessUnavailable(
          session: testSession(),
          interaction: const SessionInteractionChecking(),
        ),
      );
      await rightClick(
        tester: tester,
        label: "path.dart (line 12)",
        canReveal: true,
        outcome: FileRevealOutcome.shown,
        session: session,
      );
      await tester.tap(find.text("Reveal in Finder"));
      await tester.pumpAndSettle();
      expect(revealed, ["/home/user/my-project/lib/src/path.dart"]);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    for (final (outcome, alert) in [
      (FileRevealOutcome.missing, "File not found"),
      (FileRevealOutcome.failed, "Couldn’t show this file"),
    ]) {
      testWidgets("says $alert when it is ${outcome.name}", (tester) async {
        await rightClick(tester: tester, label: "Café.md (line 4)", canReveal: true, outcome: outcome);
        await tester.tap(find.text("Reveal in Finder"));
        await tester.pump();
        await tester.pump();
        expect(find.text(alert), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
    }

    for (final (label, canReveal, why) in [
      ("the guide", true, "a web link"),
      ("path.dart (line 12)", true, "a relative path with no session"),
      ("Café.md (line 4)", false, "a file on another computer"),
    ]) {
      testWidgets("isn't offered for $why", (tester) async {
        await rightClick(tester: tester, label: label, canReveal: canReveal, outcome: FileRevealOutcome.shown);
        expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
        expect(find.text("Reveal in Finder"), findsNothing);
      }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
    }
  });

  testWidgets("a right-click beside a link offers no Copy link", (tester) async {
    await pumpMessage(tester: tester);

    await tester.tap(
      link(label: "the guide"),
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(find.text("Copy link"), findsOneWidget);

    final message = tester.getTopLeft(find.byType(MarkdownBody));
    await tester.tapAt(message + const Offset(4, 8), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
    expect(find.text("Copy link"), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets("a ${kind.name} press on a link starts its message's menu with Copy link", (tester) async {
      await pumpMessage(
        tester: tester,
        wrap: (child) => TranscriptMessageMenu(
          anchorRect: null,
          copyText: _message,
          actions: const [],
          spotlight: const PregoMenuSpotlight(borderRadius: 0),
          builder: (_, _) => child,
        ),
      );

      final finder = link(label: "the guide");
      if (kind == PointerDeviceKind.touch) {
        await tester.longPress(finder);
      } else {
        await tester.tap(finder, buttons: kSecondaryButton, kind: kind);
      }
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text("Copy link")).dy, lessThan(tester.getTopLeft(find.text("Copy")).dy));
      expect(tapped, isEmpty);
    });
  }
}
