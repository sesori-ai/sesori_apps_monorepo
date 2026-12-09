import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/edit_message_dialogs.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

Future<void> _show(WidgetTester tester, {required MessageEditRefusal refusal}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showEditUnavailableDialog(context: context, refusal: refusal),
            child: const Text("Edit"),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text("Edit"));
  await tester.pumpAndSettle();
}

void main() {
  const ok = Key("edit_unavailable_ok");

  for (final refusal in MessageEditRefusal.values) {
    testWidgets("${refusal.name} explains why and closes on OK", (tester) async {
      await _show(tester, refusal: refusal);

      expect(find.byKey(ok), findsOneWidget);
      await tester.tap(find.byKey(ok));
      await tester.pumpAndSettle();

      expect(find.byKey(ok), findsNothing);
    });
  }
}
