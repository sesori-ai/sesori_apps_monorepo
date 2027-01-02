import "dart:async";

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

import "../../../helpers/computer_platform_fixture.dart";

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit {
  @override
  final VoiceSurface voiceSurface = VoiceSurface(
    item: "page",
    take: ({required field, required words}) => false,
    round: () => null,
  );
}

PageQuestion _question({required PageSecretForm form, required PageSecretRetention retention}) => PageQuestion(
  id: "q",
  title: "Sentry token",
  body: null,
  images: const [],
  kind: PageQuestionKind.secret(name: null, note: null, form: form, retention: retention),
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
    PageSecretRetention retention = PageSecretRetention.ephemeral,
    BridgePlatform platform = BridgePlatform.macos,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider<PendingPageCubit>.value(value: cubit),
              computerRunning(platform: platform),
            ],
            child: QuestionPageSecretField(
              question: _question(form: form, retention: retention),
              form: form,
              retention: retention,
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

  /// Fakes the clipboard: it holds [text], and every copy lands in the returned list.
  /// A [hold] keeps every read waiting until it completes.
  List<Object?> mockClipboard(WidgetTester tester, {required String? text, Completer<void>? hold}) {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case "Clipboard.setData":
          copied.add(call.arguments);
        case "Clipboard.getData":
          await hold?.future;
          return text == null ? null : {"text": text};
        case "Clipboard.hasStrings":
          return {"value": text != null};
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    return copied;
  }

  for (final (platform, text) in [
    (BridgePlatform.macos, "Goes only to your computer and is stored encrypted there. Never shown in the chat."),
    (BridgePlatform.windows, "Goes only to your computer and is stored encrypted there. Never shown in the chat."),
    (
      BridgePlatform.linux,
      "Goes only to your computer. Never shown in the chat. Kept in a file only your account can read. Not encrypted.",
    ),
    (BridgePlatform.unknown, "Goes only to your computer. Never shown in the chat."),
  ]) {
    testWidgets("a lasting secret says how a computer on ${platform.name} keeps it", (tester) async {
      await pump(tester, form: PageSecretForm.key, retention: PageSecretRetention.persistent, platform: platform);
      expect(tester.widget<Text>(find.byKey(const Key("question-page-secret-helper-q"))).data, text);
    });
  }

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

    await tester.tap(find.byKey(const Key("secret-input-eye")));
    await tester.pump();
    expect(drawn(tester, "question-page-secret-key-q"), "sk-1");
  });

  testWidgets("a multi-line key paste keeps its line breaks, masked line by line", (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, form: PageSecretForm.key);
    const pasted = "-----BEGIN TEST KEY-----\nZmFrZQ==\n-----END TEST KEY-----\n";

    await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), pasted);

    verify(() => cubit.setSecretKey(questionId: "q", key: pasted)).called(1);
    expect(
      drawn(tester, "question-page-secret-key-q"),
      "${"•" * 24}\n${"•" * 8}\n${"•" * 22}\n",
    );
    // A screen reader gets the dots too.
    await tester.pump();
    expect(
      tester.getSemantics(find.byType(EditableText)).value,
      "${"•" * 24}\n${"•" * 8}\n${"•" * 22}\n",
    );
    semantics.dispose();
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
    final copied = mockClipboard(tester, text: null);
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

    await tester.tap(find.byKey(const Key("secret-input-eye")));
    await tester.pump();
    await selectAllAnd(SemanticsAction.copy);
    expect(copied, [
      {"text": secret},
    ]);
    semantics.dispose();
  });

  group("a paste over a hidden key replaces it whole", () {
    const pasted = "NEW_ONE=1\nNEW_TWO=2";

    testWidgets("from the keyboard shortcut", (tester) async {
      mockClipboard(tester, text: pasted);
      await pump(tester, form: PageSecretForm.key);
      await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), "OLD_VALUE");

      await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
      await tester.pump();

      expect(field(tester, "question-page-secret-key-q").controller?.text, pasted);
      verify(() => cubit.setSecretKey(questionId: "q", key: pasted)).called(1);
    });

    testWidgets("from the toolbar's Paste", (tester) async {
      mockClipboard(tester, text: pasted);
      await pump(tester, form: PageSecretForm.key);
      await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), "OLD_VALUE");

      await tester.longPress(find.byKey(const Key("question-page-secret-key-q")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Paste"));
      await tester.pumpAndSettle();

      expect(field(tester, "question-page-secret-key-q").controller?.text, pasted);
      verify(() => cubit.setSecretKey(questionId: "q", key: pasted)).called(1);
    });
  });

  group("a paste changes nothing", () {
    const pasted = "NEW_ONE=1";

    Future<void> pasteShortcut(WidgetTester tester) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
      await tester.pump();
    }

    testWidgets("in a field that can't be edited", (tester) async {
      mockClipboard(tester, text: pasted);
      await pump(tester, form: PageSecretForm.key, enabled: false);
      await tester.tap(find.byKey(const Key("question-page-secret-key-q")));
      await tester.pump();

      await pasteShortcut(tester);

      expect(field(tester, "question-page-secret-key-q").controller?.text, isEmpty);
      verifyNever(
        () => cubit.setSecretKey(
          questionId: any(named: "questionId"),
          key: any(named: "key"),
        ),
      );
    });

    testWidgets("when the field closes while the clipboard is read", (tester) async {
      final hold = Completer<void>();
      mockClipboard(tester, text: pasted, hold: hold);
      await pump(tester, form: PageSecretForm.key);
      await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), "OLD_VALUE");
      await pasteShortcut(tester);

      await pump(tester, form: PageSecretForm.key, enabled: false);
      hold.complete();
      await tester.pump();

      expect(field(tester, "question-page-secret-key-q").controller?.text, isEmpty);
      verifyNever(() => cubit.setSecretKey(questionId: "q", key: pasted));
    });

    testWidgets("when it ends after a failed send gave the draft back", (tester) async {
      final hold = Completer<void>();
      mockClipboard(tester, text: pasted, hold: hold);
      await pump(tester, form: PageSecretForm.key);
      await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), "OLD_VALUE");
      await pasteShortcut(tester);

      await pump(tester, form: PageSecretForm.key, enabled: false);
      await pump(
        tester,
        form: PageSecretForm.key,
        answer: const PageAnswer(
          questionId: "q",
          value: PageSecretKeyAnswer(key: "OLD_VALUE"),
          note: null,
        ),
      );
      hold.complete();
      await tester.pump();

      expect(field(tester, "question-page-secret-key-q").controller?.text, "OLD_VALUE");
      verifyNever(() => cubit.setSecretKey(questionId: "q", key: pasted));
    });

    testWidgets("when it ends after a clear", (tester) async {
      final hold = Completer<void>();
      mockClipboard(tester, text: pasted, hold: hold);
      await pump(tester, form: PageSecretForm.key);
      await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), "OLD_VALUE");
      await pasteShortcut(tester);

      await tester.tap(find.byKey(const Key("secret-input-clear")));
      hold.complete();
      await tester.pump();

      expect(field(tester, "question-page-secret-key-q").controller?.text, isEmpty);
      verifyNever(() => cubit.setSecretKey(questionId: "q", key: pasted));
    });
  });

  testWidgets("clear empties a key and its draft, and shows only while there is a value", (tester) async {
    await pump(tester, form: PageSecretForm.key);
    expect(find.byKey(const Key("secret-input-clear")), findsNothing);
    await tester.enterText(find.byKey(const Key("question-page-secret-key-q")), "OLD_VALUE");
    await tester.pump();

    expect(find.bySemanticsLabel("Clear"), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key("secret-input-clear"))).height, greaterThanOrEqualTo(44));
    await tester.tap(find.byKey(const Key("secret-input-clear")));
    await tester.pump();

    expect(field(tester, "question-page-secret-key-q").controller?.text, isEmpty);
    verify(() => cubit.setSecretKey(questionId: "q", key: "")).called(1);
    expect(find.byKey(const Key("secret-input-clear")), findsNothing);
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
    await tester.tap(find.byKey(const Key("secret-input-eye")));
    await tester.pump();

    await pump(tester, form: PageSecretForm.key, enabled: false);

    expect(field(tester, "question-page-secret-key-q").controller?.text, isEmpty);
    expect(find.byKey(const Key("secret-input-eye")), findsNothing);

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
