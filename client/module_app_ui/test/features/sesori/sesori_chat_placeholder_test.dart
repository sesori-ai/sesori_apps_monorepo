import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

Widget _app({required Widget? status, Duration appearDelay = Duration.zero}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SesoriChatPlaceholder(
      blockedNote: "Waiting for your computer…",
      status: status,
      showsRows: status == null,
      transcriptWidth: double.infinity,
      composerWidth: double.infinity,
      appearDelay: appearDelay,
    ),
  ),
);

double _rowsOpacity(WidgetTester tester) => tester
    .widgetList<FadeTransition>(find.descendant(of: find.byType(PregoShimmer), matching: find.byType(FadeTransition)))
    .first
    .opacity
    .value;

void main() {
  testWidgets("the composer is there from the first frame, under the rows", (tester) async {
    await tester.pumpWidget(_app(status: null));

    final composer = find.byKey(SesoriChatPlaceholder.composerKey);
    expect(composer, findsOneWidget);
    expect(find.text("Ask anything..."), findsOneWidget);
    final gap = tester.getTopLeft(composer).dy - tester.getBottomLeft(find.byType(PregoSkeletonBar).last).dy;
    // The rows sit just above the composer, as a transcript's last turn does.
    expect(gap, inExclusiveRange(0, 80));
  });

  testWidgets("a short page clips the rows from the top instead of overflowing", (tester) async {
    tester.view.physicalSize = const Size(740, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(status: null));

    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byType(PregoSkeletonBar).first).dy, lessThan(0));
    expect(
      tester.getBottomLeft(find.byType(PregoSkeletonBar).last).dy,
      lessThan(tester.getTopLeft(find.byKey(SesoriChatPlaceholder.composerKey)).dy),
    );
  });

  testWidgets("a composer tap says why it takes no input", (tester) async {
    await tester.pumpWidget(_app(status: null));

    await tester.tap(find.byKey(SesoriChatPlaceholder.composerKey));
    await tester.pump();

    expect(find.text("Waiting for your computer…"), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets("a status takes the rows' place, cross-fading in", (tester) async {
    await tester.pumpWidget(_app(status: null));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_rowsOpacity(tester), 1);

    await tester.pumpWidget(_app(status: const Text("Bridge offline", key: ValueKey("offline"))));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text("Bridge offline"), findsOneWidget);
    expect(_rowsOpacity(tester), inExclusiveRange(0, 1));

    await tester.pump(const Duration(seconds: 1));
    expect(_rowsOpacity(tester), 0);
    expect(find.byKey(SesoriChatPlaceholder.composerKey), findsOneWidget);
  });

  testWidgets("rows wait out the appear delay before they show", (tester) async {
    await tester.pumpWidget(_app(status: null, appearDelay: const Duration(milliseconds: 300)));
    expect(_rowsOpacity(tester), 0);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_rowsOpacity(tester), 1);
  });
}
