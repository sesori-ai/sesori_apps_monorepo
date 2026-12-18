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
}
