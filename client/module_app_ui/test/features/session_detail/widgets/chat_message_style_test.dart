import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/sent_bubble_landing.dart";
import "package:sesori_app_ui/src/widgets/chat_link.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  for (final brightness in Brightness.values) {
    final prego = brightness == Brightness.light ? PregoDesignSystem.light : PregoDesignSystem.dark;

    for (final paneWidth in [402.0, 600.0]) {
      testWidgets("${brightness.name} user bubble fits a $paneWidth transcript pane", (tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final outlined in [false, true]) {
          await tester.pumpWidget(
            _app(
              brightness: brightness,
              child: Center(
                child: SizedBox(
                  key: const Key("pane"),
                  width: paneWidth,
                  child: UserMessageBubble(
                    selectionArea: null,
                    markdown:
                        "Search codebase for relevant files, checking type definitions and resolving import paths.",
                    attachments: const [],
                    outlined: outlined,
                    transitionDuration: Duration.zero,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final surface = tester.widget<AnimatedContainer>(find.byType(AnimatedContainer));
          final decoration = surface.decoration as BoxDecoration?;
          final foreground = surface.foregroundDecoration as BoxDecoration?;
          expect(decoration?.color, prego.colors.bgSurface2);
          expect(decoration?.borderRadius, BorderRadius.circular(12));
          expect(surface.padding, const EdgeInsets.all(10));
          expect(foreground?.borderRadius, decoration?.borderRadius);
          expect(
            foreground?.border?.top.color,
            prego.colors.borderBrand.withValues(alpha: outlined ? 0.55 : 0),
          );

          final bubbleRect = tester.getRect(
            find.byWidgetPredicate((widget) => widget is DecoratedBox && widget.decoration == decoration),
          );
          final paneRect = tester.getRect(find.byKey(const Key("pane")));
          expect(bubbleRect.width, closeTo((paneWidth - 32) * 0.76, 0.01));
          expect(bubbleRect.right, closeTo(paneRect.right - 16, 0.01));
          final markdown = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
          expect(markdown.styleSheet?.p?.color, prego.colors.textPrimary);
          expect(markdown.styleSheet?.p?.letterSpacing, 0.14);
          expect(tester.takeException(), isNull);
        }
      });
    }

    testWidgets("${brightness.name} user bubble keeps a long file link inside it", (tester) async {
      tester.view.physicalSize = const Size(402, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const name = "image_picker_A3883905-28EE-472D-BAFC-82C4A8501772-41735-00000058381D0921.jpg";

      await tester.pumpWidget(
        _app(
          brightness: brightness,
          child: const Column(
            children: [
              UserMessageBubble(
                selectionArea: null,
                markdown: "Attached file: `/tmp/uploads/ses_1/2026-11-08-Bwr8O1/$name`",
                attachments: [],
                outlined: false,
                transitionDuration: Duration.zero,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bubbleRect = tester.getRect(find.byType(AnimatedContainer));
      final linkRect = tester.getRect(find.byType(ChatLink));
      expect(bubbleRect.contains(linkRect.topLeft), isTrue, reason: "link $linkRect, bubble $bubbleRect");
      expect(bubbleRect.contains(linkRect.bottomRight), isTrue, reason: "link $linkRect, bubble $bubbleRect");
      expect(tester.takeException(), isNull);
    });

    testWidgets("${brightness.name} assistant keeps chat typography while streaming and settled", (tester) async {
      for (final streaming in [true, false]) {
        await tester.pumpWidget(
          _app(
            brightness: brightness,
            child: TextPartWidget(
              text: "A **response** with a [link](https://example.com).\n\n- First item\n- Second item",
              isStreaming: streaming,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final markdown = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
        final expected = buildChatMessageMarkdownStyleSheet(prego: prego);
        expect(markdown.styleSheet?.p, expected.p);
        expect(markdown.styleSheet?.listBullet, expected.listBullet);
        expect(markdown.styleSheet?.a, expected.a);
        expect(tester.takeException(), isNull);
      }
    });
  }

  test("inline code sits on the same translucent chip on phone and desktop", () {
    for (final prego in [
      PregoDesignSystem.light,
      PregoDesignSystem.dark,
      PregoDesignSystem.desktopLight,
      PregoDesignSystem.desktopDark,
    ]) {
      expect(buildChatMessageMarkdownStyleSheet(prego: prego).code?.backgroundColor, prego.colors.alphaBlack10);
    }
  });

  // The bridge writes these lines (page_answer_text_builder_test.dart).
  for (final (line, shown) in [
    (r"You wrote “use https\://example.com/my\_page\*”.", "You wrote “use https://example.com/my_page*”."),
    (
      r"You wrote “see HTTPS\://example.com/a\_(b)?a=1\&b=2 please”.",
      "You wrote “see HTTPS://example.com/a_(b)?a=1&b=2 please”.",
    ),
    (r"You wrote “WWW\.example.com or me\@example.com”.", "You wrote “WWW.example.com or me@example.com”."),
    (
      "You wrote “https\\://example.com/${"a" * 140}…”.",
      "You wrote “https://example.com/${"a" * 140}…”.",
    ),
    (
      r"You closed “Which \*plan\* \#2 \& why: A or B?” without answering.",
      "You closed “Which *plan* #2 & why: A or B?” without answering.",
    ),
  ]) {
    testWidgets("the chat shows $shown as plain text", (tester) async {
      await tester.pumpWidget(
        _app(
          brightness: Brightness.light,
          child: TextPartWidget(text: line),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(shown, findRichText: true), findsOneWidget);
      expect(find.byType(ChatLink), findsNothing);
    });
  }
}

Widget _app({required Brightness brightness, required Widget child}) => MaterialApp(
  theme: buildPregoThemeData(brightness: brightness),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: SentBubbleLanding(child: Scaffold(body: child)),
);
