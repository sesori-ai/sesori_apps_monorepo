import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/settings/widgets/account_row.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  for (final onTap in <VoidCallback?>[null, () {}]) {
    testWidgets("shows the whole name and sign-in line at the largest text${onTap == null ? "" : ", with a chevron"}", (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 568), textScaler: TextScaler.linear(3.12)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: AccountRow(
                  account: const AuthUser(
                    id: "u1",
                    provider: AuthProvider.github,
                    providerUserId: "1",
                    providerUsername: "mara-lind",
                    email: null,
                  ),
                  onTap: onTap,
                ),
              ),
            ),
          ),
        ),
      );

      for (final text in ["mara-lind", "Signed in with GitHub"]) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        expect(paragraph.maxLines, isNull, reason: text);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
