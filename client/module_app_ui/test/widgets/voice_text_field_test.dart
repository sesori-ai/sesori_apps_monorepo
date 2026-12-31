import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/question_page/question_page_question.dart";
import "package:sesori_app_ui/src/widgets/voice_text_field.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

class _MockVoiceFieldsCubit() extends MockCubit<VoiceFieldsState> implements VoiceFieldsCubit;

void main() {
  final VoiceFieldId field = (
    surface: VoiceSurface(item: "page", take: ({required field, required words}) => false, round: () => null),
    kind: VoiceFieldKind.answer,
    id: "sign",
  );
  final rows = {
    "recording": const VoiceInputState.recording(),
    "live words": const VoiceInputState.liveRecording(words: LiveWords.none),
    "transcribing": const VoiceInputState.transcribing(limitReached: false),
    "a saved recording": VoiceInputState.retryPending(
      error: VoiceTranscriptionError.networkError(innerError: null),
    ),
  };
  final long = List.filled(12, "Fresh bread every day.").join(" ");
  final box = find.byKey(const Key("box"));
  late StreamController<VoiceFieldsState> states;

  setUpAll(() async {
    registerFallbackValue(field);
    // The test font is wider than the app's, which the rows are made for.
    final font = FontLoader(PregoTextTheme.fontFamily);
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
  });

  VoiceFieldsState stateOf({required VoiceInputState voice}) =>
      VoiceFieldsState(dictations: {field: voice}, homelessWords: const []);

  Future<void> pumpField(
    WidgetTester tester, {
    required bool inSheet,
    required String text,
    double textScale = 1,
    bool onDesktop = false,
    bool reducedMotion = false,
  }) async {
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = _MockVoiceFieldsCubit();
    states = StreamController<VoiceFieldsState>.broadcast();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: stateOf(voice: const VoiceInputState.idle()));
    when(() => cubit.amplitudeStream(field: any(named: "field"))).thenAnswer((_) => const Stream.empty());
    when(() => cubit.isWaiting(field: any(named: "field"))).thenReturn(false);
    final controller = TextEditingController(text: text);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: onDesktop
            ? buildPregoDesktopThemeData(brightness: Brightness.light)
            : buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: reducedMotion),
          child: VoiceFieldsScope(createCubit: () => cubit, child: child ?? const SizedBox()),
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: KeyedSubtree(
              key: const Key("box"),
              child: Builder(
                builder: (context) => inSheet
                    ? PregoInputField(
                        controller: controller,
                        label: null,
                        minLines: 2,
                        maxLines: 6,
                        overlay: voiceInputFieldOverlay(context: context, field: field, enabled: true),
                      )
                    : QuestionPageTextField(
                        controller: controller,
                        hint: "",
                        enabled: true,
                        isFlagged: false,
                        minLines: 3,
                        onChanged: (_) {},
                        voiceField: field,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> show(WidgetTester tester, {required VoiceInputState voice}) async {
    states.add(stateOf(voice: voice));
    await tester.pump();
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester) async {
    // The waveform and the shimmer never settle.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  for (final inSheet in [false, true]) {
    final where = inSheet ? "a sheet's note" : "an answer";
    for (final MapEntry(key: name, value: voice) in rows.entries) {
      for (final (textScale, onDesktop) in [(1.0, false), (2.0, false), (3.12, false), (1.0, true)]) {
        final device = onDesktop ? "a computer" : "a phone with text size $textScale";
        testWidgets("the text of $where stays above the row for $name on $device", (tester) async {
          for (final text in ["Bread", long]) {
            await tester.pumpWidget(const SizedBox());
            await pumpField(tester, inSheet: inSheet, text: text, textScale: textScale, onDesktop: onDesktop);
            final width = tester.getSize(find.byType(EditableText)).width;
            await show(tester, voice: voice);
            await settle(tester);

            final editable = tester.getRect(find.byType(EditableText));
            expect(editable.width, width);
            final row = voice is VoiceInputRetryPending
                ? find.text("Recording saved")
                : find.byKey(const ValueKey("voice-text-field-row"));
            // The hint's baseline can move the text by part of a pixel.
            expect(editable.bottom, lessThan(tester.getRect(row).top + 1));
            expect(tester.getRect(row).bottom, lessThanOrEqualTo(tester.getRect(box).bottom));
          }
        });
      }
    }

    testWidgets("$where grows smoothly for the row, and shrinks back", (tester) async {
      await pumpField(tester, inSheet: inSheet, text: long);
      double height() => tester.getSize(box).height;
      final before = height();
      await show(tester, voice: const VoiceInputState.recording());
      expect(height(), before);
      await tester.pump(const Duration(milliseconds: 60));
      final during = height();
      await settle(tester);
      expect(during, allOf(greaterThan(before), lessThan(height())));

      await show(tester, voice: const VoiceInputState.idle());
      expect(height(), greaterThan(before));
      await settle(tester);
      expect(height(), before);
    });
  }

  testWidgets("a sheet's note keeps its space above and below the text on a computer", (tester) async {
    await pumpField(tester, inSheet: true, text: long, onDesktop: true);
    final text = tester.getRect(find.byType(EditableText));
    expect(text.top - tester.getRect(box).top, moreOrLessEquals(10, epsilon: 1));
    expect(tester.getRect(box).bottom - text.bottom, moreOrLessEquals(10, epsilon: 1));
  });

  testWidgets("an answer with room for the row keeps its height", (tester) async {
    await pumpField(tester, inSheet: false, text: "Bread");
    final before = tester.getSize(box).height;
    for (final voice in rows.values) {
      await show(tester, voice: voice);
      await settle(tester);
      expect(tester.getSize(box).height, before);
    }
  });

  testWidgets("the room for the row comes at once with reduced motion", (tester) async {
    await pumpField(tester, inSheet: false, text: long, reducedMotion: true);
    await show(tester, voice: const VoiceInputState.recording());
    final height = tester.getSize(box).height;
    await settle(tester);
    expect(tester.getSize(box).height, height);
  });
}
