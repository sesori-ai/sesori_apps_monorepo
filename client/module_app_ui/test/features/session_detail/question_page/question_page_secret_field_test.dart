import "package:bloc_test/bloc_test.dart";
import "package:flutter/semantics.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/question_page/question_page_secret_field.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit;

PageQuestion _question({required PageSecretForm form}) => PageQuestion(
  id: "q",
  title: "Sentry token",
  body: null,
  images: const [],
  kind: PageQuestionKind.secret(form: form, retention: PageSecretRetention.ephemeral),
  isRequired: false,
);

void main() {
  late _MockPendingPageCubit cubit;

  setUp(() => cubit = _MockPendingPageCubit());

  Future<void> pump(
    WidgetTester tester, {
    required PageSecretForm form,
    PageAnswer? answer,
    bool enabled = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<PendingPageCubit>.value(
            value: cubit,
            child: QuestionPageSecretField(
              question: _question(form: form),
              form: form,
              retention: PageSecretRetention.ephemeral,
              answer: answer,
              enabled: enabled,
              isFlagged: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  TextField field(WidgetTester tester, String key) =>
      tester.widget<TextField>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField)));

  /// The text the field draws, which is dots while it is masked.
  String? drawn(WidgetTester tester, String key) => field(
    tester,
    key,
  ).controller?.buildTextSpan(context: tester.element(find.byKey(Key(key))), withComposing: false).toPlainText();

  testWidgets("a key is masked, never corrected or suggested, and the eye shows it", (tester) async {
    await pump(tester, form: PageSecretForm.key);

    final key = field(tester, "question-page-secret-key-q");
    expect(key.autocorrect, isFalse);
    expect(key.enableSuggestions, isFalse);
    expect(key.enableIMEPersonalizedLearning, isFalse);
    expect(key.autofillHints, isNull);
    expect(
      find.text(
        "Goes only to your computer and is kept in its memory for a day at most. Never saved or shown in the chat.",
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), "sk-1");
    verify(() => cubit.setSecretKey(questionId: "q", key: "sk-1")).called(1);
    expect(drawn(tester, "question-page-secret-key-q"), "••••");

    await tester.tap(find.byKey(const Key("question-page-secret-eye")));
    await tester.pump();
    expect(drawn(tester, "question-page-secret-key-q"), "sk-1");
  });

  testWidgets("a multi-line key paste keeps its line breaks, masked line by line", (tester) async {
    await pump(tester, form: PageSecretForm.key);
    const pasted = "-----BEGIN TEST KEY-----\nZmFrZQ==\n-----END TEST KEY-----\n";

    await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), pasted);

    verify(() => cubit.setSecretKey(questionId: "q", key: pasted)).called(1);
    expect(
      drawn(tester, "question-page-secret-key-q"),
      "${"•" * 24}\n${"•" * 8}\n${"•" * 22}\n",
    );
  });

  testWidgets("a login sends its username and password together, the password masked", (tester) async {
    await pump(tester, form: PageSecretForm.usernamePassword);

    expect(field(tester, "question-page-secret-username-q").obscureText, isFalse);
    expect(field(tester, "question-page-secret-password-q").obscureText, isTrue);
    await tester.enterText(find.byKey(const Key("question-page-secret-username-q")), "ana");
    await tester.enterText(find.byKey(const Key("question-page-secret-password-q")), "pw");
    verify(() => cubit.setSecretLogin(questionId: "q", username: "ana", password: "pw")).called(1);
  });

  testWidgets("a hidden key offers no copy or cut, even to accessibility actions; shown, it does", (tester) async {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.setData") copied.add(call.arguments);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final semantics = tester.ensureSemantics();
    await pump(tester, form: PageSecretForm.key);
    const secret = "TEST_ONE=1\nTEST_TWO=2";
    await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), secret);
    final controller = field(tester, "question-page-secret-key-q").controller;

    Future<void> selectAllAnd(SemanticsAction action) async {
      controller?.selection = const TextSelection(baseOffset: 0, extentOffset: secret.length);
      await tester.pump();
      final node = tester.getSemantics(find.byType(EditableText));
      node.owner?.performAction(node.id, action);
      await tester.pump();
    }

    await selectAllAnd(SemanticsAction.copy);
    await selectAllAnd(SemanticsAction.cut);
    expect(copied, isEmpty);
    expect(controller?.text, secret);

    await tester.tap(find.byKey(const Key("question-page-secret-eye")));
    await tester.pump();
    await selectAllAnd(SemanticsAction.copy);
    expect(copied, [
      {"text": secret},
    ]);
    semantics.dispose();
  });

  testWidgets("an answered secret question says it was provided, without fields", (tester) async {
    await pump(
      tester,
      form: PageSecretForm.key,
      answer: const PageAnswer(
        questionId: "q",
        value: PageSecretProvided(secretId: "s1"),
        note: null,
      ),
    );

    expect(find.text("Secret provided"), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets("once the page can't be edited, the typed secret is dropped and can't be shown", (tester) async {
    await pump(tester, form: PageSecretForm.key);
    await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), "sk-1");
    await tester.tap(find.byKey(const Key("question-page-secret-eye")));
    await tester.pump();

    await pump(tester, form: PageSecretForm.key, enabled: false);

    expect(field(tester, "question-page-secret-key-q").controller?.text, isEmpty);
    expect(find.byKey(const Key("question-page-secret-eye")), findsNothing);

    await pump(
      tester,
      form: PageSecretForm.key,
      answer: const PageAnswer(
        questionId: "q",
        value: PageSecretKeyAnswer(key: "sk-1"),
        note: null,
      ),
    );
    expect(drawn(tester, "question-page-secret-key-q"), "••••");
  });

  testWidgets("a failed send gives the fields back their draft", (tester) async {
    await pump(tester, form: PageSecretForm.usernamePassword);
    await tester.enterText(find.byKey(const Key("question-page-secret-username-q")), "ana");
    await tester.enterText(find.byKey(const Key("question-page-secret-password-q")), "pw");
    await pump(tester, form: PageSecretForm.usernamePassword, enabled: false);

    await pump(
      tester,
      form: PageSecretForm.usernamePassword,
      answer: const PageAnswer(
        questionId: "q",
        value: PageSecretLoginAnswer(username: "ana", password: "pw"),
        note: null,
      ),
    );

    expect(field(tester, "question-page-secret-username-q").controller?.text, "ana");
    expect(field(tester, "question-page-secret-password-q").controller?.text, "pw");
  });
}
