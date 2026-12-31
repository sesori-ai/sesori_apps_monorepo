import "dart:async";

import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

class _MockUrlLauncher() extends Mock implements UrlLauncher;

void main() {
  final url = Uri.parse("https://private-user@example.com/private-path?token=private-token");
  final originalLevel = logLevel;
  late GlobalKey<NavigatorState> navigatorKey;
  late _MockUrlLauncher launcher;

  setUpAll(() {
    registerFallbackValue(Uri());
    registerFallbackValue(UrlLaunchMode.externalApp);
  });
  setUp(() {
    navigatorKey = GlobalKey<NavigatorState>();
    launcher = _MockUrlLauncher();
    setLogLevel(LogLevel.warning);
  });
  tearDown(() => setLogLevel(originalLevel));

  Future<bool> open() => launchExternalLink(
    launcher: launcher,
    navigatorKey: navigatorKey,
    url: url,
    mode: UrlLaunchMode.externalApp,
  );

  Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      theme: buildPregoThemeData(brightness: Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(),
    ),
  );

  for (final (name, answer) in <(String, Future<bool> Function())>[
    ("is refused", () async => false),
    ("throws", () async => throw StateError("cannot open $url")),
  ]) {
    testWidgets("a link that $name is answered and logged without its address", (tester) async {
      when(() => launcher.launch(url, mode: UrlLaunchMode.externalApp)).thenAnswer((_) => answer());
      await pumpApp(tester);
      final logs = <String>[];

      final opened = await runZoned(
        open,
        zoneSpecification: ZoneSpecification(print: (_, _, _, message) => logs.add(message)),
      );
      await tester.pump();

      expect(opened, isFalse);
      expect(find.text("Could not open the link"), findsOneWidget);
      expect(logs.join("\n"), contains("example.com"));
      expect(logs.join("\n"), isNot(contains("private-")));
      await tester.pumpAndSettle(const Duration(seconds: 4));
    });
  }

  testWidgets("a link that opens shows nothing", (tester) async {
    when(() => launcher.launch(url, mode: UrlLaunchMode.externalApp)).thenAnswer((_) async => true);
    await pumpApp(tester);

    expect(await open(), isTrue);
    await tester.pump();

    expect(find.byType(PregoPopupAlertsNotifications), findsNothing);
  });
}
