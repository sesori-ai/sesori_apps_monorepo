import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/features/login/account_deleted_note.dart";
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
        child: const AccountDeletedNote(
          child: SafeArea(
            child: Align(alignment: Alignment.topCenter, child: Text("sign in")),
          ),
        ),
      ),
    ),
  );

  testWidgets("the sign-in screen starts below the note, and moves back up when it goes", (tester) async {
    await pump(tester);
    expect(find.text("Account deleted"), findsNothing);
    final top = tester.getTopLeft(find.text("sign in")).dy;

    deleted.add(AppleAccess.notApplicable);
    await tester.pumpAndSettle();
    final note = tester.getRect(find.byType(PregoPopupAlertsNotifications));
    expect(find.text("Account deleted"), findsOneWidget);
    expect(tester.getTopLeft(find.text("sign in")).dy, greaterThanOrEqualTo(note.bottom));

    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text("sign in")).dy, top);
    // Nothing of it is left to see or tap.
    expect(find.text("Account deleted").hitTestable(), findsNothing);
  });

  testWidgets("Apple access that is left is said until the user closes the note", (tester) async {
    deleted.add(AppleAccess.notRemoved);
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 1));
    expect(find.textContaining("You can remove Sesori in your Apple account settings."), findsOneWidget);

    await tester.tap(find.byIcon(TablerRegular.x));
    await tester.pumpAndSettle();
    verify(service.dismissDeleted).called(1);
    expect(find.text("Account deleted").hitTestable(), findsNothing);
  });
}

class _Service() extends Mock implements AccountDeletionService;
