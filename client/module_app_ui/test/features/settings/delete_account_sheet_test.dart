import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

AuthUser _account({required AuthProvider provider}) => AuthUser(
  id: "user-1",
  provider: provider,
  providerUserId: "1",
  providerUsername: provider == AuthProvider.email ? null : "mara-lind",
  email: "mara@example.com",
);

void main() {
  late _Service service;

  setUp(() {
    service = _Service();
    when(service.isOffered).thenAnswer((_) async => true);
    when(() => service.mayBeDeleted).thenReturn(false);
  });

  Future<void> open(
    WidgetTester tester, {
    required AuthProvider provider,
    AppleSheetLauncher? showAppleSheet,
    VoidCallback? onBlockedTap,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: "/",
          builder: (context, _) => TextButton(onPressed: () => context.push("/account"), child: const Text("Account")),
        ),
        GoRoute(
          path: "/account",
          builder: (_, _) => Scaffold(
            body: BlocProvider(
              create: (_) => DeleteAccountCubit(service: service, onDeleted: ({required userId}) async {}),
              child: DeleteAccountRow(
                account: _account(provider: provider),
                showAppleSheet: showAppleSheet,
                onBlockedTap: onBlockedTap,
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Account"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Delete account"));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(PregoButtonsSolid, label));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Finder closeButton() => find.byIcon(TablerRegular.x);

  testWidgets("confirm, another account, sign in, a failure and Try again", (tester) async {
    final proofs = <Completer<AccountProof>>[];
    when(() => service.proveInBrowser(isCancelled: any(named: "isCancelled"))).thenAnswer((_) {
      final proof = Completer<AccountProof>();
      proofs.add(proof);
      return proof.future;
    });
    final deletion = Completer<AccountDeletionOutcome>();
    when(() => service.deleteAccount(deletionPass: "pass-1")).thenAnswer((_) => deletion.future);
    await open(tester, provider: AuthProvider.github);

    expect(find.text("This signs you out on all devices and computers. You can't undo it."), findsOneWidget);
    expect(find.text("Feedback"), findsOneWidget);
    expect(find.text("Chats, projects and agents"), findsOneWidget);

    await tap(tester, "Continue");
    expect(find.text("Confirm it's you. Your account is deleted right after."), findsOneWidget);
    expect(find.text("mara-lind"), findsOneWidget);
    expect(find.text("GitHub account"), findsOneWidget);

    await tap(tester, "Sign in and delete");
    proofs.single.complete(const AccountProofDifferentAccount());
    await tester.pumpAndSettle();
    expect(find.text("That's a different account. Sign in with this one:"), findsOneWidget);

    await tap(tester, "Sign in and delete");
    expect(closeButton(), findsOneWidget);
    proofs.last.complete(const AccountProofPassed(deletionPass: "pass-1"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Deleting account"), findsOneWidget);
    expect(find.text("This takes a few seconds."), findsOneWidget);
    expect(closeButton(), findsNothing);

    deletion.complete(const AccountDeletionFailed());
    await tester.pumpAndSettle();
    expect(find.text("Not deleted"), findsOneWidget);
    expect(find.text("Something went wrong. Your account is still there."), findsOneWidget);

    await tap(tester, "Try again");
    await tester.pumpAndSettle();
    verify(() => service.deleteAccount(deletionPass: "pass-1")).called(2);

    await tap(tester, "Close");
    await tester.pumpAndSettle();
    expect(find.text("Not deleted"), findsNothing);
  });

  testWidgets("Cancel while the browser waits deletes nothing, and the next opening starts over", (tester) async {
    final proof = Completer<AccountProof>();
    when(
      () => service.proveInBrowser(isCancelled: any(named: "isCancelled")),
    ).thenAnswer((_) => proof.future);
    await open(tester, provider: AuthProvider.google);
    await tap(tester, "Continue");
    await tap(tester, "Sign in and delete");

    await tap(tester, "Cancel");
    proof.complete(const AccountProofPassed(deletionPass: "pass-1"));
    await tester.pumpAndSettle();
    verifyNever(() => service.deleteAccount(deletionPass: any(named: "deletionPass")));

    await tester.tap(find.text("Delete account"));
    await tester.pumpAndSettle();
    expect(find.text("What gets deleted"), findsOneWidget);
  });

  testWidgets("a sheet closed while deleting comes back when that fails", (tester) async {
    when(
      () => service.proveInBrowser(isCancelled: any(named: "isCancelled")),
    ).thenAnswer((_) async => const AccountProofPassed(deletionPass: "pass-1"));
    final deletion = Completer<AccountDeletionOutcome>();
    when(() => service.deleteAccount(deletionPass: "pass-1")).thenAnswer((_) => deletion.future);
    await open(tester, provider: AuthProvider.github);
    await tap(tester, "Continue");
    await tap(tester, "Sign in and delete");
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text("Deleting account"), findsNothing);

    deletion.complete(const AccountDeletionFailed());
    await tester.pumpAndSettle();
    expect(find.text("Not deleted"), findsOneWidget);
  });

  testWidgets("when no answer came back, it doesn't say that the account is still there", (tester) async {
    when(
      () => service.proveInBrowser(isCancelled: any(named: "isCancelled")),
    ).thenAnswer((_) async => const AccountProofPassed(deletionPass: "pass-1"));
    when(
      () => service.deleteAccount(deletionPass: "pass-1"),
    ).thenAnswer((_) async => const AccountDeletionFailed());
    when(() => service.mayBeDeleted).thenReturn(true);
    await open(tester, provider: AuthProvider.github);
    await tap(tester, "Continue");
    await tap(tester, "Sign in and delete");
    await tester.pumpAndSettle();

    expect(find.text("We couldn't reach Sesori"), findsOneWidget);
    expect(find.text("Your account may already be deleted. Try again to find out."), findsOneWidget);
    expect(find.textContaining("still there"), findsNothing);
    expect(find.widgetWithText(PregoButtonsSolid, "Try again"), findsOneWidget);
    expect(find.widgetWithText(PregoButtonsSolid, "Close"), findsOneWidget);
  });

  testWidgets("leaving the page while a deletion runs that then fails leaves Delete account as before", (tester) async {
    when(
      () => service.proveInBrowser(isCancelled: any(named: "isCancelled")),
    ).thenAnswer((_) async => const AccountProofPassed(deletionPass: "pass-1"));
    final deletion = Completer<AccountDeletionOutcome>();
    when(() => service.deleteAccount(deletionPass: "pass-1")).thenAnswer((_) => deletion.future);
    await open(tester, provider: AuthProvider.github);
    await tap(tester, "Continue");
    await tap(tester, "Sign in and delete");
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    tester.element(find.byType(DeleteAccountRow)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(DeleteAccountRow), findsNothing);

    deletion.complete(const AccountDeletionFailed());
    await tester.pumpAndSettle();
    expect(find.text("Account"), findsOneWidget);

    await tester.tap(find.text("Account"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Delete account"));
    await tester.pumpAndSettle();
    expect(find.text("What gets deleted"), findsOneWidget);
  });

  testWidgets("an email account types its password", (tester) async {
    when(
      () => service.proveWithPassword(password: "wrong"),
    ).thenAnswer((_) async => const AccountProofWrongPassword());
    await open(tester, provider: AuthProvider.email);
    await tap(tester, "Continue");
    expect(find.text("mara@example.com"), findsOneWidget);
    expect(find.text("Email account"), findsOneWidget);

    await tap(tester, "Sign in and delete");
    verifyNever(() => service.proveWithPassword(password: any(named: "password")));

    await tester.enterText(find.byType(EditableText), "wrong");
    await tap(tester, "Sign in and delete");
    await tester.pumpAndSettle();
    expect(find.text("That email and password don't match."), findsOneWidget);
  });

  testWidgets("an Apple account uses Apple's sheet where there is one", (tester) async {
    var sheets = 0;
    await open(
      tester,
      provider: AuthProvider.apple,
      showAppleSheet: () async {
        sheets++;
        return null;
      },
    );
    await tap(tester, "Continue");
    await tap(tester, "Sign in and delete");
    await tester.pumpAndSettle();
    expect(sheets, 1);
    expect(find.text("Confirm it's you. Your account is deleted right after."), findsOneWidget);
    verifyNever(() => service.proveInBrowser(isCancelled: any(named: "isCancelled")));
  });

  testWidgets("a tap while the page signs out is answered, not started", (tester) async {
    var blocked = 0;
    await open(tester, provider: AuthProvider.github, onBlockedTap: () => blocked++);
    expect(blocked, 1);
    expect(find.text("What gets deleted"), findsNothing);
  });
}

class _Service() extends Mock implements AccountDeletionService;
