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
  late _MockVoiceFieldsCubit cubit;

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
    cubit = _MockVoiceFieldsCubit();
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

    testWidgets("the row of $where never covers the text while the room opens and closes", (tester) async {
      await pumpField(tester, inSheet: inSheet, text: long);
      // What the last row shows, and how strongly.
      (Rect, double) shownRow() {
        final clip = find.descendant(
          of: box,
          matching: find.byWidgetPredicate((w) => w is ClipRect && w.clipper != null),
        );
        final clipper = tester.widget<ClipRect>(clip).clipper;
        final rect = clipper?.getClip(tester.getSize(clip)) ?? Rect.zero;
        final opacity = tester.widget<Opacity>(find.ancestor(of: clip, matching: find.byType(Opacity)).first);
        return (rect.shift(tester.getTopLeft(clip)), opacity.opacity);
      }

      for (final voice in rows.values) {
        await show(tester, voice: voice);
        final opening = <double>[];
        for (var i = 0; i <= 25; i++) {
          final (rect, opacity) = shownRow();
          expect(
            rect.top,
            greaterThan(tester.getRect(find.byType(EditableText)).bottom - 1),
            reason: "opening, frame $i",
          );
          opening.add(opacity);
          await tester.pump(const Duration(milliseconds: 10));
        }
        expect(opening.first, 0);
        expect(opening, orderedEquals([...opening]..sort()));
        expect(opening.last, 1);

        await show(tester, voice: const VoiceInputState.idle());
        final closing = <double>[];
        for (var i = 0; i < 19; i++) {
          final (rect, opacity) = shownRow();
          expect(
            rect.top,
            greaterThan(tester.getRect(find.byType(EditableText)).bottom - 1),
            reason: "closing, frame $i",
          );
          closing.add(opacity);
          await tester.pump(const Duration(milliseconds: 10));
        }
        expect(closing.first, 1);
        expect(closing.last, lessThan(0.1));
        await settle(tester);
        expect(find.byKey(const ValueKey("voice-field-recording")), findsNothing);
        expect(find.byKey(const ValueKey("voice-field-transcribing")), findsNothing);
        expect(find.text("Recording saved"), findsNothing);
      }
    });

    for (final textScale in [1.0, 2.0, 3.12]) {
      testWidgets("the text of $where stays in place while rows open and close at text size $textScale", (
        tester,
      ) async {
        for (final MapEntry(key: length, value: text) in {"empty": "", "short": "Bread", "full": long}.entries) {
          for (final MapEntry(key: name, value: voice) in rows.entries) {
            await tester.pumpWidget(const SizedBox());
            await pumpField(tester, inSheet: inSheet, text: text, textScale: textScale);
            final top = tester.getTopLeft(find.byType(EditableText)).dy;
            for (final isOpening in [true, false]) {
              var height = tester.getSize(box).height;
              await show(tester, voice: isOpening ? voice : const VoiceInputState.idle());
              for (var i = 0; i <= 30; i++) {
                final reason = "$length field, $name, ${isOpening ? "opening" : "closing"}, frame $i";
                // The hint's baseline can move the text by part of a pixel.
                expect(
                  tester.getTopLeft(find.byType(EditableText)).dy,
                  moreOrLessEquals(top, epsilon: 1),
                  reason: reason,
                );
                final next = tester.getSize(box).height;
                expect(next, isOpening ? greaterThanOrEqualTo(height) : lessThanOrEqualTo(height), reason: reason);
                // No step of the easing is this tall, so a taller one is a jump.
                expect((next - height).abs(), lessThan(40), reason: reason);
                height = next;
                await tester.pump(const Duration(milliseconds: 10));
              }
            }
          }
        }
      });
    }

    testWidgets("holding the microphone of $where records from the first touch", (tester) async {
      await pumpField(tester, inSheet: inSheet, text: long);
      final started = Completer<void>();
      when(() => cubit.startRecording(field: field)).thenAnswer((_) => started.future);
      when(() => cubit.stopAndTranscribe(field: field, limitReached: false)).thenAnswer((_) async {});
      final hold = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey("voice-field-microphone"))));
      verify(() => cubit.startRecording(field: field)).called(1);
      await show(tester, voice: const VoiceInputState.recording());
      started.complete();
      await settle(tester);
      await settle(tester);
      await hold.up();
      await tester.pump();
      verify(() => cubit.stopAndTranscribe(field: field, limitReached: false)).called(1);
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
    final status = find.byKey(const ValueKey("voice-field-recording"));
    expect(tester.widget<Opacity>(find.ancestor(of: status, matching: find.byType(Opacity)).first).opacity, 1);
    await settle(tester);
    expect(tester.getSize(box).height, height);

    await show(tester, voice: const VoiceInputState.idle());
    expect(status, findsNothing);
    expect(tester.getSize(box).height, lessThan(height));
  });
}
