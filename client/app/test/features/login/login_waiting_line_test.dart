import "package:flutter/rendering.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/features/login/login_waiting_line.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class MockLoginCubit() extends Mock implements LoginCubit;

void main() {
  late MockLoginCubit cubit;

  setUp(() {
    cubit = MockLoginCubit();
    when(() => cubit.stream).thenAnswer((_) => const Stream<LoginState>.empty());
    when(() => cubit.cancel()).thenAnswer((_) async {});
    when(() => cubit.reopenBrowser()).thenAnswer((_) async {});
  });

  Future<void> pumpLine(WidgetTester tester, {required LoginBrowserLaunch browser}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<LoginCubit>.value(
            value: cubit,
            child: LoginWaitingLine(browser: browser),
          ),
        ),
      ),
    );
  }

  testWidgets("asks the user to confirm in the browser and offers Cancel", (tester) async {
    await pumpLine(tester, browser: LoginBrowserLaunch.opened);

    expect(find.text("Confirm the sign-in in your browser to continue."), findsOneWidget);
    expect(find.text("Could not open browser"), findsNothing);
    await tester.tap(find.text("Cancel"));

    verify(() => cubit.cancel()).called(1);
  });

  testWidgets("opens the page again", (tester) async {
    await pumpLine(tester, browser: LoginBrowserLaunch.opened);

    await tester.tap(find.text("Open the page again"));

    verify(() => cubit.reopenBrowser()).called(1);
    verifyNever(() => cubit.cancel());
  });

  testWidgets("shows both labels in full at the largest text size", (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpLine(tester, browser: LoginBrowserLaunch.opened);

    for (final label in ["Open the page again", "Cancel"]) {
      expect(tester.renderObject<RenderParagraph>(find.text(label)).didExceedMaxLines, isFalse, reason: label);
      final button = find.ancestor(of: find.text(label), matching: find.byType(PregoButtonsSolid));
      final clip = find.descendant(of: button, matching: find.byType(ClipRRect)).first;
      final shape = tester
          .widget<ClipRRect>(clip)
          .borderRadius
          .resolve(TextDirection.ltr)
          .toRRect(tester.getRect(clip));
      final words = tester.getRect(find.text(label));
      for (final corner in [words.topLeft, words.topRight, words.bottomLeft, words.bottomRight - const Offset(1, 0)]) {
        expect(shape.contains(corner), isTrue, reason: "$label is cut at $corner");
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets("says the browser did not open and still offers Cancel", (tester) async {
    await pumpLine(tester, browser: LoginBrowserLaunch.failed);

    expect(find.text("Could not open browser"), findsOneWidget);
    await tester.tap(find.text("Cancel"));

    verify(() => cubit.cancel()).called(1);
  });
}
