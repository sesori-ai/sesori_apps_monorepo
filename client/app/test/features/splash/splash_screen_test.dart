import "dart:async";

import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_mobile/core/di/injection.dart";
import "package:sesori_mobile/features/splash/splash_screen.dart";
import "package:sesori_mobile/features/splash/startup_problem_panel.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockFailureReporter() extends Mock implements FailureReporter;

void main() {
  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    final authSession = MockAuthSession();
    // The local session check never answers, so the splash stays up.
    when(authSession.hasLocallyValidSession).thenAnswer((_) => Completer<bool>().future);
    final failureReporter = _MockFailureReporter();
    when(
      () => failureReporter.recordFailure(
        error: any(named: "error"),
        stackTrace: any(named: "stackTrace"),
        uniqueIdentifier: any(named: "uniqueIdentifier"),
        fatal: any(named: "fatal"),
        reason: any(named: "reason"),
        information: any(named: "information"),
      ),
    ).thenAnswer((_) async {});
    getIt
      ..registerSingleton<AuthSession>(authSession)
      ..registerSingleton<FailureReporter>(failureReporter);
  });

  tearDown(() async => await getIt.reset());

  testWidgets("shows the presence over the Halo field with the name and pitch, in both themes", (tester) async {
    for (final theme in [PregoDesignSystem.light, PregoDesignSystem.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [theme]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SplashScreen(),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(PregoHaloField), findsOneWidget);
      expect(find.byType(PregoPresence), findsOneWidget);
      expect(find.text("Sesori"), findsOneWidget);
      expect(find.text("YOUR AGENTS, IN ONE CONVERSATION"), findsOneWidget);
      // Without a Material ancestor the text would fall back to the yellow-underlined debug style.
      expect(find.ancestor(of: find.text("Sesori"), matching: find.byType(Material)), findsWidgets);
      expect(tester.takeException(), isNull);
    }

    // A session check that never answers still ends in the retry panel.
    await tester.pump(const Duration(seconds: 10));
    expect(find.byType(StartupProblemPanel), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (name, size) in [("landscape", const Size(852, 393)), ("small portrait", const Size(375, 667))]) {
    testWidgets("after the timeout, the retry panel clears the branding and Retry works ($name, 2× text)", (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1
        ..padding = const FakeViewPadding(bottom: 21);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
            child: child ?? const SizedBox(),
          ),
          home: const SplashScreen(),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      // When space is short the panel flows below the branding, so scroll to it.
      final retry = find.text("Retry");
      await tester.scrollUntilVisible(retry, 100, scrollable: find.byType(Scrollable));
      await tester.pump();

      final brandingBottom = [
        find.text("Sesori", skipOffstage: false),
        find.text("YOUR AGENTS, IN ONE CONVERSATION", skipOffstage: false),
      ].map((finder) => tester.getRect(finder).bottom).reduce((a, b) => a > b ? a : b);
      expect(tester.getRect(find.byType(StartupProblemPanel)).top, greaterThanOrEqualTo(brandingBottom));

      final authSession = getIt<AuthSession>();
      clearInteractions(authSession);
      await tester.tap(retry);
      await tester.pump();
      verify(authSession.hasLocallyValidSession).called(1);
      expect(tester.takeException(), isNull);
      // Let the retried check time out again so no timer outlives the test.
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpWidget(const SizedBox());
    });
  }
}
