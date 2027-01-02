import "dart:async";

import "package:flutter/services.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

const _command = "dart run build_runner build --delete-conflicting-outputs";

const _permission = SesoriPermissionAsked(
  requestID: "permission-1",
  sessionID: "child-session-1",
  displaySessionId: "root-session-1",
  tool: "bash",
  description: _command,
  allowAlways: true,
);

Future<bool> _ignoreExternalLink({required Uri url, required UrlLaunchMode mode}) async => true;

class _ReplyCapture() {
  String? requestId;
  String? sessionId;
  PermissionReply? reply;
  bool isPending = true;
  final pending = StreamController<bool>();

  void onReply({
    required String requestId,
    required String sessionId,
    required PermissionReply reply,
  }) {
    this.requestId = requestId;
    this.sessionId = sessionId;
    this.reply = reply;
  }
}

GoRouter _createRouter({
  required SesoriPermissionAsked permission,
  required _ReplyCapture capture,
  String? harnessId,
  ExternalLinkOpener openExternalLink = _ignoreExternalLink,
}) {
  addTearDown(capture.pending.close);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: "/",
        builder: (context, state) {
          return Scaffold(
            body: Center(
              child: FilledButton(
                key: const Key("open-permission-modal"),
                onPressed: () {
                  PermissionModal.show(
                    context,
                    permission: permission,
                    requestedBy: null,
                    harnessId: harnessId,
                    onReply: capture.onReply,
                    isPendingStream: capture.pending.stream,
                    isPending: () => capture.isPending,
                    openExternalLink: openExternalLink,
                  );
                },
                child: const Text("Open permission modal"),
              ),
            ),
          );
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  return router;
}

Widget _buildApp({required GoRouter router}) {
  return MaterialApp.router(
    routerConfig: router,
    theme: ThemeData(extensions: [PregoDesignSystem.light]),
    darkTheme: ThemeData(extensions: [PregoDesignSystem.dark]),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
  );
}

Future<void> _openPermissionModal(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key("open-permission-modal")));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("a list number in the description keeps to one line", (tester) async {
    final router = _createRouter(
      permission: _permission.copyWith(description: "100. Hundred"),
      capture: _ReplyCapture(),
    );
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);

    expect(tester.getSize(find.text("100.")).height, tester.getSize(find.text("Hundred")).height);
  });

  testWidgets("a long command fades at the lower edge until its end is reached", (tester) async {
    const more = Key("action-sheet-more-below");
    final router = _createRouter(
      permission: _permission.copyWith(description: [for (var i = 0; i < 200; i++) "    echo $i"].join("\n")),
      capture: _ReplyCapture(),
    );
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);
    expect(find.byKey(more), findsOneWidget);
    expect(find.byType(Scrollbar), findsOneWidget);

    await tester.drag(find.byType(Scrollbar), const Offset(0, -20000));
    await tester.pumpAndSettle();
    expect(find.byKey(more), findsNothing);
  });

  testWidgets("a short command has no fade", (tester) async {
    final router = _createRouter(permission: _permission, capture: _ReplyCapture());
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);
    expect(find.byKey(const Key("action-sheet-more-below")), findsNothing);
  });

  testWidgets("sets the command in the code typeface and the words around it in the normal one", (tester) async {
    final router = _createRouter(
      permission: _permission.copyWith(description: "    $_command\n\nClaude's description: Build it"),
      capture: _ReplyCapture(),
    );
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);

    final prego = PregoDesignSystem.light;
    final command = tester.widget<SelectableText>(
      find.byWidgetPredicate((widget) => widget is SelectableText && widget.data == _command),
    );
    final words = tester.widget<MarkdownBody>(find.byType(MarkdownBody)).styleSheet?.p;
    expect(command.style?.fontFamily, prego.textTheme.code.fontFamily);
    expect(words?.fontFamily, prego.textTheme.textSm.regular.fontFamily);
    expect(prego.textTheme.code.fontFamily, isNot(prego.textTheme.textSm.regular.fontFamily));
  });

  testWidgets("uses the floating Prego sheet and preserves complete request details", (tester) async {
    final router = _createRouter(permission: _permission, capture: _ReplyCapture());
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);

    expect(find.byType(PregoActionSheet), findsOneWidget);
    expect(find.byType(PregoTopNavigationSheets), findsNothing);
    expect(find.text("Allow this action?"), findsOneWidget);
    expect(find.text("bash"), findsOneWidget);
    expect(find.text(_command), findsOneWidget);
    expect(find.byIcon(TablerRegular.terminal), findsNothing);

    final colors = PregoDesignSystem.light.colors;
    final detail = tester.widget<Container>(find.byKey(const Key("permission-request-detail")));
    final decoration = detail.decoration;
    if (decoration is! BoxDecoration) fail("The detail has no box decoration.");
    expect(decoration.color, colors.bgSurface2);
    expect((decoration.border as Border?)?.top.color, colors.borderPrimary);
    expect(decoration.borderRadius, BorderRadius.circular(PregoRadius.xl));

    final markdown = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
    expect(markdown.data, _command);
    expect(markdown.selectable, isTrue);
    expect(markdown.styleSheet?.p?.fontSize, 14);
    final codeBlockDecoration = markdown.styleSheet?.codeblockDecoration;
    if (codeBlockDecoration is! BoxDecoration) fail("The markdown has no code block box decoration.");
    expect(codeBlockDecoration.color, isNot(decoration.color));
    expect(find.byType(PregoCopyIconButton), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets("stacks full-width Allow, Always approve and Don't allow in Figma order", (tester) async {
    final router = _createRouter(permission: _permission, capture: _ReplyCapture());
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);

    final buttons = tester.widgetList<PregoButtonsSolid>(find.byType(PregoButtonsSolid)).toList();
    expect(buttons.map((button) => button.label), ["Allow", "Always approve", "Don’t allow"]);
    expect(buttons.map((button) => button.hierarchy), [
      PregoButtonsSolidHierarchy.primaryAlt,
      PregoButtonsSolidHierarchy.secondary,
      PregoButtonsSolidHierarchy.tertiary,
    ]);
    expect(buttons.every((button) => button.fullWidth && button.size == PregoButtonsSolidSize.lg), isTrue);
    final rects = List.generate(3, (index) => tester.getRect(find.byType(PregoButtonsSolid).at(index)));
    expect(rects[1].top - rects[0].bottom, PregoSpacing.xl);
    expect(rects[2].top - rects[1].bottom, PregoSpacing.xl);
    expect(rects.map((rect) => rect.width).toSet(), hasLength(1));
    expect(rects.map((rect) => rect.height).toSet(), {44.0});
  });

  testWidgets("uses the presenting route's link opener inside the bottom sheet", (tester) async {
    Uri? openedUrl;
    UrlLaunchMode? openedMode;
    final router = _createRouter(
      permission: _permission.copyWith(description: "Read [the docs](https://example.com/docs)"),
      capture: _ReplyCapture(),
      openExternalLink: ({required url, required mode}) async {
        openedUrl = url;
        openedMode = mode;
        return true;
      },
    );
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);
    final markdown = tester.widget<MarkdownBody>(find.byType(MarkdownBody));
    (markdown.onTapLink ?? fail("The markdown has no link handler."))(
      "the docs",
      "https://example.com/docs",
      "the docs",
    );
    await tester.pump();

    expect(openedUrl, Uri.parse("https://example.com/docs"));
    expect(openedMode, UrlLaunchMode.externalApp);
    expect(tester.takeException(), isNull);
  });

  // Taps by the keys integration tests use, so the touch layout keeps them.
  for (final replyCase in const [
    (label: "Don’t allow", key: Key("permission-reject"), reply: PermissionReply.reject),
    (label: "Allow", key: Key("permission-allow"), reply: PermissionReply.once),
    (label: "Always approve", key: Key("permission-always"), reply: PermissionReply.always),
  ]) {
    testWidgets("forwards ${replyCase.label} to the owning child without changing scope", (tester) async {
      final capture = _ReplyCapture();
      final router = _createRouter(permission: _permission, capture: capture);
      await tester.pumpWidget(_buildApp(router: router));
      await _openPermissionModal(tester);
      expect(tester.widget<PregoButtonsSolid>(find.byKey(replyCase.key)).label, replyCase.label);
      await tester.tap(find.byKey(replyCase.key));
      await tester.pumpAndSettle();

      expect(capture.requestId, _permission.requestID);
      expect(capture.sessionId, _permission.sessionID);
      expect(capture.reply, replyCase.reply);
      expect(find.byType(PermissionModal), findsNothing);
    });
  }

  testWidgets("keeps actions tappable while long Markdown scrolls", (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final capture = _ReplyCapture();
    final router = _createRouter(
      permission: _permission.copyWith(description: "${List.filled(80, 'Request detail\n').join()}\nLast detail"),
      capture: capture,
    );
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);

    final rejectBefore = tester.getRect(find.text("Don’t allow"));
    await tester.drag(find.byType(PregoSingleChildScrollView).first, const Offset(0, -5000));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text("Don’t allow")), rejectBefore);
    expect(find.widgetWithText(PregoButtonsSolid, "Don’t allow").hitTestable(), findsOneWidget);
    expect(find.widgetWithText(PregoButtonsSolid, "Allow").hitTestable(), findsOneWidget);
    expect(find.widgetWithText(PregoButtonsSolid, "Always approve").hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.widgetWithText(PregoButtonsSolid, "Don’t allow"));
    await tester.pumpAndSettle();
    expect(capture.reply, PermissionReply.reject);
  });

  testWidgets("wraps a long command code block instead of side-scrolling it", (tester) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final longCommand = "touch ${List.filled(40, "segment").join("/")}; rm -rf build";
    final router = _createRouter(
      permission: _permission.copyWith(description: "    $longCommand\n\nWorking directory: `/work`\n\nWhy"),
      capture: _ReplyCapture(),
    );
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);

    final command = find.byWidgetPredicate((widget) => widget is SelectableText && widget.data == longCommand);
    expect(command, findsOneWidget);
    final detail = tester.getRect(find.byKey(const Key("permission-request-detail")));
    expect(tester.getRect(command).right, lessThanOrEqualTo(detail.right));
    expect(tester.getSize(command).height, greaterThan(40));
    expect(
      find.descendant(
        of: find.byKey(const Key("permission-request-detail")),
        matching: find.byWidgetPredicate(
          (widget) => widget is SingleChildScrollView && widget.scrollDirection == Axis.horizontal,
        ),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets("shows a command block character for character", (tester) async {
    const command =
        "echo *a* _b_ `c` ~~d~~ [x](y) <b> &amp; \\* https://example.com\n"
        "-⟨U+007C⟩\n"
        "```\n"
        "-|\n"
        "\n"
        "# e\n"
        "\tif | f |⟨U+202E⟩\n"
        "~~~";
    final router = _createRouter(
      permission: _permission.copyWith(description: command.split("\n").map((line) => "    $line").join("\n")),
      capture: _ReplyCapture(),
    );
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);

    expect(find.byWidgetPredicate((widget) => widget is SelectableText && widget.data == command), findsOneWidget);

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call case MethodCall(method: "Clipboard.setData", arguments: {"text": final String text})) copied = text;
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(find.byType(PregoCopyIconButton));
    await tester.pumpAndSettle();
    expect(copied, command);
  });

  testWidgets("tints a diff block's removed and added lines, and their changed words more strongly", (tester) async {
    final router = _createRouter(
      permission: _permission.copyWith(
        tool: "Sesori: update task",
        description: [
          "Prompt changes:",
          "```diff words=2:0-3;3:0-3\n@@ 2 unchanged lines @@\n Keep\n-Old line\n+New line\n```",
        ].join("\n\n"),
      ),
      capture: _ReplyCapture(),
    );
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);

    Color? tintOf(String text) => tester
        .widgetList<DecoratedBox>(find.ancestor(of: find.text(text), matching: find.byType(DecoratedBox)))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .first
        .color;
    Map<String, Color?> wordTintsOf(String text) {
      final tints = <String, Color?>{};
      tester.widget<Text>(find.text(text)).textSpan?.visitChildren((span) {
        if (span is TextSpan && span.text != null) tints[span.text ?? ""] = span.style?.backgroundColor;
        return true;
      });
      return tints;
    }

    final prego = PregoDesignSystem.light.colors;
    expect(tintOf("Old line"), prego.fgErrorPrimary.withValues(alpha: 0.1));
    expect(tintOf("New line"), prego.fgSuccessPrimary.withValues(alpha: 0.1));
    expect(tintOf("Keep"), Colors.transparent);
    expect(find.text("@@ 2 unchanged lines @@"), findsOneWidget);
    expect(wordTintsOf("Old line"), {"Old": prego.fgErrorPrimary.withValues(alpha: 0.3), " line": null});
    expect(wordTintsOf("New line"), {"New": prego.fgSuccessPrimary.withValues(alpha: 0.3), " line": null});
    expect(tester.takeException(), isNull);
  });

  testWidgets("shows a changed field as a labelled row with its old value struck through above the new", (
    tester,
  ) async {
    final router = _createRouter(
      permission: _permission.copyWith(
        tool: "Sesori: update task",
        description: [
          "Schedule: ~~daily at 02:00 (UTC)~~ → Monday to Friday at 08:30 (UTC)",
          r"Agent: ~~Harness default~~ → plan\_mode",
        ].join("\n\n"),
      ),
      capture: _ReplyCapture(),
    );
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);

    final prego = PregoDesignSystem.light.colors;
    final old = tester.widget<Text>(find.text("daily at 02:00 (UTC)")).style;
    expect(old?.decoration, TextDecoration.lineThrough);
    expect(old?.decorationColor, prego.fgErrorPrimary);
    expect(find.text("Schedule"), findsOneWidget);
    expect(find.text("Monday to Friday at 08:30 (UTC)"), findsOneWidget);
    expect(
      tester.getTopLeft(find.text("Monday to Friday at 08:30 (UTC)")).dy,
      greaterThan(tester.getTopLeft(find.text("daily at 02:00 (UTC)")).dy),
    );
    // Escaped values show as written.
    expect(find.text("plan_mode"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (harnessId, hint) in [
    (Harness.claude.name, "What counts as matching depends on Claude Code. It lasts for this chat."),
    (Harness.codex.name, "What counts as matching depends on Codex."),
    (
      Harness.copilot.name,
      "What counts as matching depends on GitHub Copilot. You can change it in GitHub Copilot's settings.",
    ),
    (null, "What counts as matching depends on the harness. You can change it in the harness's own settings."),
  ]) {
    testWidgets("the desktop step before Always approve says how long it lasts for $harnessId", (tester) async {
      final router = _createRouter(permission: _permission, capture: _ReplyCapture(), harnessId: harnessId);
      await tester.pumpWidget(
        PregoInteractionScope(
          mode: PregoInteractionMode.pointer,
          child: _buildApp(router: router),
        ),
      );
      await _openPermissionModal(tester);
      await tester.tap(find.byKey(const Key("permission-always")));
      await tester.pumpAndSettle();
      expect(find.text(hint), findsOneWidget);
    });
  }

  testWidgets("hides always approve when the backend forbids it", (tester) async {
    final router = _createRouter(permission: _permission.copyWith(allowAlways: false), capture: _ReplyCapture());
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);
    expect(find.text("Don’t allow"), findsOneWidget);
    expect(find.text("Allow"), findsOneWidget);
    expect(find.text("Always approve"), findsNothing);
  });

  for (final dismissBySwipe in [false, true]) {
    testWidgets("${dismissBySwipe ? 'swipe' : 'scrim'} dismissal does not answer the request", (tester) async {
      final capture = _ReplyCapture();
      final router = _createRouter(permission: _permission, capture: capture);
      await tester.pumpWidget(_buildApp(router: router));
      await _openPermissionModal(tester);
      if (dismissBySwipe) {
        await tester.drag(find.text("Allow this action?"), const Offset(0, 600));
      } else {
        await tester.tapAt(const Offset(10, 10));
      }
      await tester.pumpAndSettle();
      expect(find.byType(PermissionModal), findsNothing);
      expect(capture.reply, isNull);
    });
  }

  testWidgets("external settlement dismisses without replying again", (tester) async {
    final capture = _ReplyCapture();
    final router = _createRouter(permission: _permission, capture: capture);
    await tester.pumpWidget(_buildApp(router: router));
    await _openPermissionModal(tester);
    capture.isPending = false;
    capture.pending.add(false);
    await tester.pumpAndSettle();
    expect(find.byType(PermissionModal), findsNothing);
    expect(capture.reply, isNull);
  });
}
