import "dart:convert";

import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:flutter_test/flutter_test.dart";
import "package:markdown/markdown.dart" as md;
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

class _MockUrlLauncher() extends Mock implements UrlLauncher;

void main() {
  final prego = PregoDesignSystem.light;

  setUpAll(() {
    registerFallbackValue(Uri());
    registerFallbackValue(UrlLaunchMode.externalApp);
  });

  test("buildSessionMarkdownStyleSheet applies shared code styling", () {
    final styleSheet = buildSessionMarkdownStyleSheet(prego: prego);

    expect(styleSheet.code?.fontFamily, "monospace");
    expect(styleSheet.code?.fontSize, 13);
    expect(styleSheet.code?.color, prego.colors.textPrimary);

    final decoration = styleSheet.codeblockDecoration as BoxDecoration?;
    expect(decoration?.color, prego.colors.bgSurface4);
    expect(decoration?.borderRadius, BorderRadius.circular(PregoRadius.xs));
    expect(decoration?.border, isNull);
  });

  test("tables and rules use explicit Prego lines, never the SDK's Material defaults", () {
    for (final theme in [PregoDesignSystem.light, PregoDesignSystem.dark]) {
      for (final sheet in [
        buildChatMessageMarkdownStyleSheet(prego: theme),
        buildLegalMarkdownStyleSheet(prego: theme),
      ]) {
        final line = BorderSide(color: theme.colors.borderSecondary);
        expect(sheet.tableBorder, TableBorder(horizontalInside: line));
        expect(sheet.tableHeadAlign, TextAlign.start);
        expect((sheet.horizontalRuleDecoration as BoxDecoration?)?.border, Border(top: line));
      }
    }
  });

  test("a quote is a neutral bar with no fill in both themes", () {
    for (final theme in [PregoDesignSystem.light, PregoDesignSystem.dark]) {
      final decoration = buildChatMessageMarkdownStyleSheet(prego: theme).blockquoteDecoration as BoxDecoration?;
      expect(decoration?.color, isNull);
      expect((decoration?.border as Border?)?.left.color, theme.colors.fgQuaternary);
    }
  });

  test("buildSessionMarkdownStyleSheet overrides paragraph style when provided", () {
    const paragraphStyle = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);

    final styleSheet = buildSessionMarkdownStyleSheet(prego: prego, paragraphStyle: paragraphStyle);

    expect(styleSheet.p, paragraphStyle);
    expect(styleSheet.listBullet, paragraphStyle);
  });

  for (final brightness in Brightness.values) {
    final theme = brightness == Brightness.light ? PregoDesignSystem.light : PregoDesignSystem.dark;
    test("chat Markdown uses Figma typography and neutral foreground in ${brightness.name}", () {
      final styleSheet = buildChatMessageMarkdownStyleSheet(prego: theme);

      for (final style in [
        styleSheet.p,
        styleSheet.a,
        styleSheet.strong,
        styleSheet.listBullet,
        styleSheet.tableBody,
      ]) {
        expect(style?.fontFamily, PregoTextTheme.fontFamily);
        expect(style?.fontSize, 14);
        expect(style?.height, 20 / 14);
        expect(style?.letterSpacing, 0.14);
      }
      for (final style in [styleSheet.p, styleSheet.strong, styleSheet.listBullet, styleSheet.tableBody]) {
        expect(style?.color, theme.colors.textPrimary);
      }
      expect(styleSheet.p?.fontWeight, FontWeight.w400);
      expect(styleSheet.strong?.fontWeight, FontWeight.bold);
      expect(styleSheet.a?.color, theme.colors.textBrandSecondary);
      expect(styleSheet.code?.color, theme.colors.textPrimary);
      expect(styleSheet.code?.fontFamily, "monospace");
      expect(styleSheet.code?.fontSize, 13);
    });
  }

  test("desktop chat headings keep the phone's sizes, none smaller than the prose", () {
    final phone = buildChatMessageMarkdownStyleSheet(prego: PregoDesignSystem.light);
    for (final theme in [PregoDesignSystem.desktopLight, PregoDesignSystem.desktopDark]) {
      final sheet = buildChatMessageMarkdownStyleSheet(prego: theme);
      final headings = [sheet.h1, sheet.h2, sheet.h3, sheet.h4, sheet.h5, sheet.h6];
      expect(
        [for (final h in headings) (h?.fontSize, h?.height)],
        [
          (phone.h1?.fontSize, phone.h1?.height),
          (phone.h2?.fontSize, phone.h2?.height),
          (phone.h3?.fontSize, phone.h3?.height),
          (phone.h4?.fontSize, phone.h4?.height),
          (phone.h5?.fontSize, phone.h5?.height),
          (phone.h6?.fontSize, phone.h6?.height),
        ],
      );
      for (final h in headings) {
        expect(h?.fontSize, greaterThanOrEqualTo(sheet.p?.fontSize ?? double.infinity));
        // The desktop scale's own bold, as its strong text uses.
        expect(h?.fontWeight, sheet.strong?.fontWeight);
        expect(h?.color, theme.colors.textPrimary);
      }
    }
  });

  test("inline code keeps a translucent chip so a selection highlight shows through", () {
    for (final theme in [PregoDesignSystem.light, PregoDesignSystem.dark]) {
      // A paragraph paints its selection highlight before its glyphs, so an
      // opaque run background hides it and a selection crossing inline code
      // looks like it skipped the code.
      final background = buildChatMessageMarkdownStyleSheet(prego: theme).code?.backgroundColor;
      expect(background, isNotNull);
      expect(background?.a, lessThan(0.5));
    }
  });

  test("sessionMarkdownBlockSyntaxes keeps raw HTML visible as a code block", () {
    const message =
        "Pi assistant response failed: <html>\n"
        "  <head>\n"
        "    <style>body{font-family:Arial}</style>\n"
        "  </head>\n"
        "  <body><p>Error 520</p></body>\n"
        "</html>";

    final nodes = md.Document(
      blockSyntaxes: sessionMarkdownBlockSyntaxes,
      extensionSet: md.ExtensionSet.gitHubFlavored,
      encodeHtml: false,
    ).parseLines(const LineSplitter().convert(message));

    final html = nodes.whereType<md.Element>().where((node) => node.tag == "pre").single;
    expect(html.textContent, contains("<head>"));
    expect(html.textContent, contains("Error 520"));
    expect(html.textContent, contains("</html>"));
  });

  /// The link handler, built from a context inside an app with the alert's theme and strings.
  Future<MarkdownTapLinkCallback> pumpLinkHandler(WidgetTester tester, {required _MockUrlLauncher launcher}) async {
    late MarkdownTapLinkCallback handleLink;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            handleLink = buildMarkdownLinkTapHandler(
              context: context,
              openExternalLink: ({required url, required mode}) => launcher.launch(url, mode: mode),
            );
            return const SizedBox();
          },
        ),
      ),
    );
    return handleLink;
  }

  testWidgets("Markdown links launch absolute web and email URLs", (tester) async {
    final launcher = _MockUrlLauncher();
    when(() => launcher.launch(any(), mode: UrlLaunchMode.externalApp)).thenAnswer((_) async => true);
    final handleLink = await pumpLinkHandler(tester, launcher: launcher);

    handleLink("web", "https://example.com/docs", "");
    handleLink("email", "mailto:help@example.com", "");
    await tester.pump();

    verify(() => launcher.launch(Uri.parse("https://example.com/docs"), mode: UrlLaunchMode.externalApp)).called(1);
    verify(() => launcher.launch(Uri.parse("mailto:help@example.com"), mode: UrlLaunchMode.externalApp)).called(1);
    expect(find.text("This link can't be opened"), findsNothing);
  });

  testWidgets("Markdown links reject relative and custom-scheme URLs and say so", (tester) async {
    final launcher = _MockUrlLauncher();
    final handleLink = await pumpLinkHandler(tester, launcher: launcher);

    for (final href in ["/session/local", "sesori://session/secret", null]) {
      handleLink("link", href, "");
      await tester.pump();
      expect(find.text("This link can't be opened"), findsOneWidget);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    }

    verifyNever(() => launcher.launch(any(), mode: any(named: "mode")));
  });
}
