import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/side_chat_merged_row.dart";
import "package:theme_prego/module_prego.dart";

const _summary = "The user asked where the cache lives: **the store module**.";

Widget _app({required int exchanges}) => MaterialApp(
  theme: buildPregoThemeData(brightness: Brightness.light),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: SessionDetailPresentationScope(
    messageImageRepository: () => throw UnimplementedError(),
    imageSaver: () => throw UnimplementedError(),
    imageClipboard: () => throw UnimplementedError(),
    imageSharer: () => throw UnimplementedError(),
    sessionRepository: () => throw UnimplementedError("Prompt search is not under test"),
    createPendingPageCubit: ({required requestId, required sessionId}) => throw StateError("Unused fixture page"),
    createPendingFormCubit: ({required requestId, required sessionId}) => throw StateError("Unused fixture form"),
    createFilePreviewCubit: ({required reference}) => throw UnimplementedError("File previews are not under test"),
    createExternalActionCubit: ({required requestId, required sessionId}) =>
        throw UnimplementedError("External actions are not under test"),
    canShareImages: false,
    openExternalLink: ({required url, required mode}) async => false,
    openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
    returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
    openHarnessSettings: () {},
    openBridgeSettings: () {},
    openSideChat: null,
    child: Scaffold(
      body: ListView(
        children: [SideChatMergedRow(exchanges: exchanges, summary: _summary)],
      ),
    ),
  ),
);

void main() {
  testWidgets("folds to one line that names the exchanges, singular or plural", (tester) async {
    await tester.pumpWidget(_app(exchanges: 1));
    expect(find.textContaining("Side chat merged · 1 exchange", findRichText: true), findsOneWidget);
    expect(find.textContaining("exchanges", findRichText: true), findsNothing);

    await tester.pumpWidget(_app(exchanges: 3));
    expect(find.textContaining("Side chat merged · 3 exchanges", findRichText: true), findsOneWidget);
    expect(find.byType(MarkdownBody), findsNothing, reason: "the summary stays folded");
  });

  testWidgets("a tap eases the summary open in place, selectable, and another folds it", (tester) async {
    await tester.pumpWidget(_app(exchanges: 2));

    await tester.tap(find.byKey(SideChatMergedRow.toggleKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final opening = tester.getSize(find.byType(SizeTransition)).height;
    await tester.pumpAndSettle();

    expect(find.byType(MarkdownBody), findsOneWidget);
    expect(find.textContaining("the store module", findRichText: true), findsOneWidget);
    expect(
      find.ancestor(of: find.byType(MarkdownBody), matching: find.byType(PregoReadableSelectionArea)),
      findsOneWidget,
    );
    expect(opening, lessThan(tester.getSize(find.byType(SizeTransition)).height), reason: "the panel eases open");

    await tester.tap(find.byKey(SideChatMergedRow.toggleKey));
    await tester.pumpAndSettle();
    expect(find.byType(MarkdownBody), findsNothing);
  });
}
