import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop/features/login/account_deleted_alert.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  late BehaviorSubject<AppleAccess?> deleted;
  late _Service service;

  setUp(() {
    deleted = BehaviorSubject.seeded(null);
    service = _Service();
    when(() => service.deleted).thenAnswer((_) => deleted.stream);
    when(service.dismissDeleted).thenAnswer((_) => deleted.add(null));
  });

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: buildPregoThemeData(brightness: Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider(
        create: (_) => AccountDeletedCubit(service: service),
        child: const AccountDeletedAlert(child: Text("sign in")),
      ),
    ),
  );

  testWidgets("a deletion before the sign-in screen opened is said there, and goes by itself", (tester) async {
    deleted.add(AppleAccess.removed);
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text("Account deleted"), findsOneWidget);

    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text("Account deleted"), findsNothing);
  });

  testWidgets("Apple access that is left is said until the user closes the alert", (tester) async {
    await pump(tester);
    expect(find.text("Account deleted"), findsNothing);
    deleted.add(AppleAccess.notRemoved);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 1));
    expect(find.textContaining("You can remove Sesori in your Apple account settings."), findsOneWidget);
  });

  testWidgets("the alert doesn't stay over the app once someone signs in", (tester) async {
    deleted.add(AppleAccess.notRemoved);
    late StateSetter setState;
    var signedIn = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (_, set) {
            setState = set;
            if (signedIn) return const Text("home");
            return BlocProvider(
              create: (_) => AccountDeletedCubit(service: service),
              child: const AccountDeletedAlert(child: Text("sign in")),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Account deleted"), findsOneWidget);

    setState(() => signedIn = true);
    await tester.pumpAndSettle();
    expect(find.text("home"), findsOneWidget);
    expect(find.text("Account deleted"), findsNothing);
  });
}

class _Service() extends Mock implements AccountDeletionService;
