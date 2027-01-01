import "dart:async";
import "dart:math";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/sent_bubble_landing.dart";
import "package:sesori_app_ui/src/widgets/composer_or_notice.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../helpers/composer_attachment_dispatcher_fixture.dart";

class _MockVoiceInputCubit() extends MockCubit<VoiceInputState> implements VoiceInputCubit;

/// What one composer did, for the endings to assert on.
class _Composer() {
  final List<({String text, String? command})> sent = [];
  final List<AnalyticsVoiceFinish> finishes = [];
  final List<AnalyticsVoiceMode> modes = [];
  final ValueNotifier<bool> busy = ValueNotifier(false);
  int commandsCleared = 0;
  int aborts = 0;
}

/// How a hold ends: a plain release, or a slide up out of the pill first.
enum _HoldEnding() {
  send,
  cancel,
}

/// Past this, two things fading in one place both read at once.
const _visibleOverlap = 0.1;

void main() {
  late StreamController<VoiceInputState> voiceStates;
  late _MockVoiceInputCubit voiceCubit;

  setUp(() {
    voiceStates = StreamController<VoiceInputState>();
    voiceCubit = _MockVoiceInputCubit();
    whenListen(voiceCubit, voiceStates.stream, initialState: const VoiceInputState.idle());
    when(() => voiceCubit.amplitudeStream).thenAnswer((_) => const Stream<double>.empty());
    when(voiceCubit.startRecording).thenAnswer((_) async {
      voiceStates.add(const VoiceInputState.recording());
      await Future<void>.delayed(Duration.zero);
    });
    when(() => voiceCubit.stopAndTranscribe(limitReached: false)).thenAnswer((_) async {
      voiceStates.add(const VoiceInputState.transcribing(limitReached: false));
    });
    when(voiceCubit.cancel).thenAnswer((_) async {
      voiceStates.add(const VoiceInputState.idle());
    });
    when(voiceCubit.retry).thenAnswer((_) async {});
    when(() => voiceCubit.isWaiting).thenReturn(false);
    addTearDown(voiceStates.close);
    addTearDown(voiceCubit.close);
  });

  Future<void> emitVoice({required WidgetTester tester, required VoiceInputState state}) async {
    voiceStates.add(state);
    await tester.pump();
    await tester.pump();
  }

  Future<void> complete({
    required WidgetTester tester,
    required String transcript,
    required VoiceDictationOutcome outcome,
    VoiceDictationMode mode = VoiceDictationMode.afterRecording,
  }) async {
    await emitVoice(
      tester: tester,
      state: VoiceInputState.completed(transcript: transcript, outcome: outcome, mode: mode),
    );
    await emitVoice(tester: tester, state: const VoiceInputState.idle());
    // Past the transcribing presentation's bounded transitions.
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Holds past the 200 ms minimum, with the morph settled; the waveform never
  /// settles, so frames are pumped explicitly.
  Future<TestGesture> hold({required WidgetTester tester, required ChatInputMode mode}) async {
    final gesture = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return gesture;
  }

  Future<void> slideOntoPencil({required WidgetTester tester, required TestGesture gesture}) async {
    await gesture.moveTo(tester.getCenter(find.byType(PregoVoiceTarget)));
    await tester.pump();
  }

  Offset abovePill({required WidgetTester tester, required double by}) {
    final pencil = tester.getTopLeft(find.byType(PregoVoiceTarget));
    // The pill's top edge is one small spacing above the pencil.
    return Offset(tester.getCenter(find.byType(PregoVoiceWaveform)).dx, pencil.dy - PregoSpacing.sm - by);
  }

  for (final mode in ChatInputMode.values) {
    group("touch, ${mode.name}", () {
      testWidgets("releasing sends the words at once and reports sent", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        expect(find.text("Release to send · slide up to cancel"), findsOneWidget);
        expect(find.byIcon(TablerRegular.pencil), findsOneWidget);
        expect(
          tester.getCenter(find.byType(PregoVoiceTarget)).dx,
          lessThan(tester.getCenter(find.byType(PregoVoiceWaveform)).dx),
          reason: "The pencil sits to the far left in both input modes.",
        );

        await gesture.up();
        await tester.pump();
        verify(() => voiceCubit.stopAndTranscribe(limitReached: false)).called(1);
        expect(composer.sent, isEmpty, reason: "Nothing leaves until the words exist.");

        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
        expect(composer.sent, [(text: "spoken words", command: null)]);
        expect(composer.finishes, [AnalyticsVoiceFinish.sent]);
        expect(find.text("spoken words"), findsNothing, reason: "The box empties as the message leaves.");
      });

      testWidgets("releasing on the pencil puts the words in the box and reports edited", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        await slideOntoPencil(tester: tester, gesture: gesture);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text("Release to edit"), findsOneWidget);

        await gesture.up();
        await tester.pump();
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

        expect(composer.sent, isEmpty);
        expect(composer.finishes, [AnalyticsVoiceFinish.edited]);
        expect(find.text("spoken words"), findsOneWidget);
      });

      testWidgets("sliding up out of the pill cancels and keeps the box", (tester) async {
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          initialText: "Typed first",
        );

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.moveTo(abovePill(tester: tester, by: 64));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text("Release to cancel"), findsOneWidget);

        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        verify(voiceCubit.cancel).called(1);
        verifyNever(() => voiceCubit.stopAndTranscribe(limitReached: false));
        expect(find.text("Typed first"), findsOneWidget);
        expect(composer.sent, isEmpty);
        expect(composer.finishes, isEmpty);
      });

      testWidgets("sliding up and back, then releasing, still sends", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        final holdPoint = tester.getCenter(find.byType(PregoVoiceWaveform));
        await gesture.moveTo(abovePill(tester: tester, by: 64));
        await tester.pump();
        await gesture.moveTo(holdPoint);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text("Release to send · slide up to cancel"), findsOneWidget);

        await gesture.up();
        await tester.pump();
        verifyNever(voiceCubit.cancel);
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

        expect(composer.sent, [(text: "spoken words", command: null)]);
      });

      testWidgets("the wash and hint follow the finger without moving the composer", (tester) async {
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);
        final composerRect = tester.getRect(find.byType(PromptInput));

        double washOpacity() => tester
            .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
            .singleWhere((fade) => fade.duration == Duration.zero)
            .opacity;

        final gesture = await hold(tester: tester, mode: mode);
        expect(washOpacity(), 0);

        await gesture.moveTo(abovePill(tester: tester, by: 32));
        await tester.pump();
        expect(washOpacity(), 0.5);
        expect(find.text("Release to send · slide up to cancel"), findsOneWidget);
        expect(tester.getRect(find.byType(PromptInput)), composerRect);

        // Below the arm line a retreat scrubs back with no tolerance.
        await gesture.moveTo(abovePill(tester: tester, by: 16));
        await tester.pump();
        expect(washOpacity(), 0.25);

        await gesture.moveTo(abovePill(tester: tester, by: 64));
        await tester.pump();
        expect(washOpacity(), 1);
        expect(tester.getRect(find.byType(PromptInput)), composerRect);

        await gesture.up();
        await tester.pump();
      });

      testWidgets("the hint centres over the composer while a trailing control fades in place", (tester) async {
        final trailingFocus = FocusNode();
        addTearDown(trailingFocus.dispose);
        final trailing = Focus(
          focusNode: trailingFocus,
          child: const SizedBox(key: Key("trailing"), width: 90, height: 36),
        );
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode, composerTrailing: trailing);
        final trailingFinder = find.byKey(const Key("trailing"));
        final restingLeft = tester.getTopLeft(trailingFinder).dx;
        double trailingOpacity() => tester
            .widget<AnimatedOpacity>(find.ancestor(of: trailingFinder, matching: find.byType(AnimatedOpacity)).first)
            .opacity;

        final gesture = await hold(tester: tester, mode: mode);
        await tester.pump(const Duration(milliseconds: 300));
        final hint = find.text("Release to send · slide up to cancel");
        expect(tester.getCenter(hint).dx, closeTo(tester.getCenter(find.byType(PromptInput)).dx, 0.5));
        expect(trailingOpacity(), 0);
        expect(trailingFocus.canRequestFocus, isFalse, reason: "Tab must not land on a control nobody can see.");
        expect(
          tester.widget<AnimatedSize>(find.ancestor(of: hint, matching: find.byType(AnimatedSize)).first).clipBehavior,
          Clip.none,
          reason: "The hint reaches past the slot, so a slot growing for large text must not cut it off.",
        );
        expect(tester.getTopLeft(trailingFinder).dx, restingLeft, reason: "Nothing in the row moves.");

        await gesture.up();
        await tester.pump();
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
        await tester.pump(const Duration(milliseconds: 300));
        expect(trailingOpacity(), 1);
        expect(trailingFocus.canRequestFocus, isTrue);
      });

      testWidgets("at large text a taller hint leaves the fading header where it sits", (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          composerHeader: const SizedBox(key: Key("model row"), height: 44),
        );
        final header = find.byKey(const Key("model row"));
        final hint = find.textContaining("Release");
        final restingTop = tester.getTopLeft(header).dy;

        final gesture = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
        await tester.pump();
        for (var i = 0; i < 16; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          for (var copy = 0; copy < header.evaluate().length; copy++) {
            expect(tester.getTopLeft(header.at(copy)).dy, restingTop, reason: "moved holding, frame $i");
          }
        }
        await tester.pump(const Duration(milliseconds: 300));
        expect(hint, findsOneWidget);

        await gesture.up();
        await tester.pump();
        for (var i = 0; i < 16; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          for (var copy = 0; copy < header.evaluate().length; copy++) {
            expect(tester.getTopLeft(header.at(copy)).dy, restingTop, reason: "moved releasing, frame $i");
          }
        }
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
      });

      testWidgets("a quick tap turns every fade back from where it had reached", (tester) async {
        await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          composerHeader: const SizedBox(key: Key("model row"), height: 44),
          composerTrailing: const SizedBox(key: Key("trailing"), width: 90, height: 36),
        );
        final watched = <String, Finder>{
          "header": find.byKey(const Key("model row")),
          "trailing": find.byKey(const Key("trailing")),
          "accordion": find.byIcon(TablerRegular.slash),
          "idle slot": switch (mode) {
            ChatInputMode.voiceFirst => find.textContaining("Hold to talk"),
            ChatInputMode.textFirst => find.text("Follow up..."),
          },
          if (mode == ChatInputMode.voiceFirst) "keyboard": find.byIcon(TablerRegular.keyboard),
        };
        final previous = {for (final MapEntry(:key, :value) in watched.entries) key: _shownOpacity(value)};
        void expectNoSnap({required String frame}) {
          for (final MapEntry(:key, :value) in watched.entries) {
            final shown = _shownOpacity(value);
            // The steepest honest step is the house ease leaving its start.
            expect((shown - (previous[key] ?? 0)).abs(), lessThan(0.3), reason: "$key snapped at $frame");
            previous[key] = shown;
          }
        }

        final gesture = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
        await tester.pump();
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expectNoSnap(frame: "down+$i");
        }
        await gesture.up();
        await tester.pump();
        expectNoSnap(frame: "release");
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expectNoSnap(frame: "up+$i");
        }
        await tester.pump(const Duration(milliseconds: 300));
        for (final MapEntry(:key, :value) in watched.entries) {
          expect(_shownOpacity(value), 1, reason: "$key must come back");
        }
      });

      testWidgets("a settled hold's return has no step in it at 60 Hz", (tester) async {
        await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          isBusy: true,
          composerHeader: const SizedBox(key: Key("model row"), height: 44),
          composerTrailing: const SizedBox(key: Key("trailing"), width: 90, height: 36),
        );
        final watched = <String, Finder>{
          "tasks pill": find.byKey(const Key("trailing")),
          "header": find.byKey(const Key("model row")),
          "resting words": _restingWords(mode: mode),
          if (mode == ChatInputMode.voiceFirst) ...{
            "keyboard": find.byIcon(TablerRegular.keyboard),
            "stop": find.byIcon(TablerSolid.player_stop),
          },
        };

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.moveTo(abovePill(tester: tester, by: 64));
        await tester.pump();
        await gesture.up();
        await tester.pump();
        final previous = <String, double>{};
        for (var frame = 1; frame <= 16; frame++) {
          await tester.pump(const Duration(microseconds: 16667));
          for (final MapEntry(:key, :value) in watched.entries) {
            final shown = _shownOpacity(value);
            expect(shown - (previous[key] ?? 0), lessThan(0.25), reason: "$key stepped at frame $frame");
            previous[key] = shown;
          }
        }
        expect(previous.values, everyElement(1));
      });

      testWidgets("pressing again and again mid-fade holds together", (tester) async {
        await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          composerHeader: const SizedBox(key: Key("model row"), height: 44),
        );
        final target = tester.getCenter(_holdTarget(mode: mode));
        for (var press = 0; press < 3; press++) {
          final gesture = await tester.startGesture(target);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 60));
          await gesture.up();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 40));
        }
        verify(voiceCubit.startRecording).called(3);
        await tester.pump(const Duration(milliseconds: 500));
        expect(_shownOpacity(find.byKey(const Key("model row"))), 1);
      });

      for (final ending in _HoldEnding.values) {
        for (final frameMs in [8, 16]) {
          testWidgets("a press dissolves and a release clears the hint first, ${ending.name}, $frameMs ms frames", (
            tester,
          ) async {
            await _pumpComposer(
              tester: tester,
              voiceCubit: voiceCubit,
              mode: mode,
              composerHeader: const SizedBox(key: Key("model row"), height: 44),
            );
            final header = find.byKey(const Key("model row"));
            final hint = find.textContaining("Release to");
            final dots = find.byType(PregoVoiceWaveform);
            final resting = _restingWords(mode: mode);

            final gesture = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
            await tester.pump();
            for (var elapsed = frameMs; elapsed <= 220; elapsed += frameMs) {
              await tester.pump(Duration(milliseconds: frameMs));
              final arrived = elapsed / 220;
              expect(_shownOpacity(hint), closeTo(arrived, 0.01), reason: "hint at $elapsed ms");
              expect(_shownOpacity(dots), closeTo(arrived, 0.01), reason: "dots at $elapsed ms");
              expect(_shownOpacity(header), closeTo(1 - arrived, 0.01), reason: "header at $elapsed ms");
              expect(_shownOpacity(resting), closeTo(1 - arrived, 0.01), reason: "resting words at $elapsed ms");
            }
            await tester.pump(const Duration(milliseconds: 100));

            if (ending == _HoldEnding.cancel) {
              await gesture.moveTo(abovePill(tester: tester, by: 64));
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 300));
            }
            await gesture.up();
            await tester.pump();
            final incoming = switch (ending) {
              _HoldEnding.send => find.byType(PregoShimmer),
              _HoldEnding.cancel => resting,
            };
            for (var elapsed = frameMs; elapsed <= 240; elapsed += frameMs) {
              await tester.pump(Duration(milliseconds: frameMs));
              final overHeader = min(_shownOpacity(hint), _shownOpacity(header));
              expect(overHeader, lessThan(_visibleOverlap), reason: "hint over the header at $elapsed ms");
              final overDots = min(_shownOpacity(dots), _shownOpacity(incoming));
              expect(overDots, lessThan(_visibleOverlap), reason: "words over the dots at $elapsed ms");
            }
            expect(_shownOpacity(header), 1);
            expect(_shownOpacity(incoming), 1);
            expect(hint, findsNothing);

            if (ending == _HoldEnding.send) {
              await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
            }
          });
        }
      }

      for (final tapMs in [64, 112, 160, 208]) {
        testWidgets("a $tapMs ms tap dissolves back without blinking empty", (tester) async {
          await _pumpComposer(
            tester: tester,
            voiceCubit: voiceCubit,
            mode: mode,
            composerHeader: const SizedBox(key: Key("model row"), height: 44),
          );
          final watched = [find.byKey(const Key("model row")), find.textContaining("Release to")];
          final gesture = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
          await tester.pump();
          await tester.pump(Duration(milliseconds: tapMs));
          await gesture.up();
          var previous = watched.map(_shownOpacity).toList();
          for (var i = 0; i < 25; i++) {
            await tester.pump(i == 0 ? Duration.zero : const Duration(milliseconds: 16));
            final shown = watched.map(_shownOpacity).toList();
            expect(shown.reduce(max), greaterThan(0.3), reason: "empty at frame $i");
            for (var w = 0; w < watched.length; w++) {
              expect((shown[w] - previous[w]).abs(), lessThan(0.1), reason: "${watched[w]} jumped at frame $i");
            }
            previous = shown;
          }
          expect(previous.first, tapMs < 200 ? 1 : closeTo(1, 0.01));
        });
      }

      for (final pressAgainMs in [48, 96, 160, 200]) {
        testWidgets("pressing again $pressAgainMs ms into a release carries on from where it was", (tester) async {
          await _pumpComposer(
            tester: tester,
            voiceCubit: voiceCubit,
            mode: mode,
            composerHeader: const SizedBox(key: Key("model row"), height: 44),
          );
          final header = find.byKey(const Key("model row"));
          final hint = find.textContaining("Release to");
          final dots = find.byType(PregoVoiceWaveform);
          final target = tester.getCenter(_holdTarget(mode: mode));

          Future<void> slideOffAndLift(TestGesture gesture) async {
            await gesture.moveTo(abovePill(tester: tester, by: 64));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 300));
            await gesture.up();
            await tester.pump();
          }

          await slideOffAndLift(await hold(tester: tester, mode: mode));
          await tester.pump(Duration(milliseconds: pressAgainMs));
          var previous = [_shownOpacity(header), _shownOpacity(hint), _shownOpacity(dots)];
          final again = await tester.startGesture(target);
          await tester.pump();
          for (var i = 0; i < 24; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            final shown = [_shownOpacity(header), _shownOpacity(hint), _shownOpacity(dots)];
            // The header retraces its way in, whose steepest honest step is that ease leaving its start.
            expect((shown[0] - previous[0]).abs(), lessThan(0.5), reason: "header snapped at frame $i");
            expect((shown[1] - previous[1]).abs(), lessThan(0.1), reason: "hint snapped at frame $i");
            expect((shown[2] - previous[2]).abs(), lessThan(0.1), reason: "dots snapped at frame $i");
            previous = shown;
          }
          expect(previous, [0, 1, 1]);
          await slideOffAndLift(again);
          await tester.pump(const Duration(milliseconds: 300));
          expect(_shownOpacity(header), 1);
        });
      }

      for (final setting in _reducedMotionSettings) {
        testWidgets("${setting.name} fades the hint and what it covers, and moves nothing", (tester) async {
          tester.platformDispatcher.accessibilityFeaturesTestValue = setting.features;
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
          await _pumpComposer(
            tester: tester,
            voiceCubit: voiceCubit,
            mode: mode,
            composerHeader: const SizedBox(key: Key("model row"), height: 44),
          );
          final header = find.byKey(const Key("model row"));
          final hint = find.textContaining("Release to");
          final dots = find.byType(PregoVoiceWaveform);
          final resting = _restingWords(mode: mode);
          final headerTop = tester.getTopLeft(header);
          final composerHeight = tester.getSize(find.byType(PromptInput)).height;
          double progress(int ms) => (ms / setting.fadeMs).clamp(0.0, 1.0);

          final gesture = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
          await tester.pump();
          for (var ms = 16; ms <= 240; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(_shownOpacity(hint), closeTo(progress(ms), 0.01), reason: "hint at $ms ms");
            expect(_shownOpacity(dots), closeTo(progress(ms), 0.01), reason: "dots at $ms ms");
            expect(_shownOpacity(header), closeTo(1 - progress(ms), 0.01), reason: "header at $ms ms");
            expect(_shownOpacity(resting), closeTo(1 - progress(ms), 0.01), reason: "resting words at $ms ms");
            if (header.evaluate().isNotEmpty) expect(tester.getTopLeft(header), headerTop, reason: "header at $ms ms");
            expect(tester.getSize(find.byType(PromptInput)).height, composerHeight, reason: "composer at $ms ms");
          }
          expect(header, findsNothing);
          expect(resting, findsNothing);

          await gesture.moveTo(abovePill(tester: tester, by: 64));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          await gesture.up();
          await tester.pump();
          for (var ms = 16; ms <= 240; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            final leaving = 1 - Curves.easeOutCubic.transform(progress(ms));
            final returning = const Interval(0.6, 1).transform(progress(ms));
            expect(_shownOpacity(hint), closeTo(leaving, 0.01), reason: "hint at $ms ms");
            expect(_shownOpacity(header), closeTo(returning, 0.01), reason: "header at $ms ms");
            expect(_shownOpacity(resting), closeTo(returning, 0.01), reason: "resting words at $ms ms");
            expect(tester.getTopLeft(header), headerTop, reason: "header at $ms ms");
            expect(tester.getSize(find.byType(PromptInput)).height, composerHeight, reason: "composer at $ms ms");
          }
          expect(hint, findsNothing);
          expect(dots, findsNothing);
        });

        testWidgets("${setting.name} takes a taller hint's height at once and gives it back as it goes", (
          tester,
        ) async {
          tester.platformDispatcher.accessibilityFeaturesTestValue = setting.features;
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _pumpComposer(
            tester: tester,
            voiceCubit: voiceCubit,
            mode: mode,
            composerHeader: const SizedBox(key: Key("model row"), height: 44),
          );
          final composer = find.byType(PromptInput);
          final restingHeight = tester.getSize(composer).height;

          final gesture = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
          await tester.pump();
          final heldHeight = tester.getSize(composer).height;
          expect(heldHeight, greaterThan(restingHeight), reason: "The slot takes the taller hint in one frame.");
          for (var ms = 16; ms <= 240; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(tester.getSize(composer).height, heldHeight, reason: "Nothing eases on, $ms ms");
          }

          await gesture.moveTo(abovePill(tester: tester, by: 64));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          await gesture.up();
          await tester.pump();
          for (var ms = 16; ms <= 240; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            final height = tester.getSize(composer).height;
            final hintGone = find.textContaining("Release to").evaluate().isEmpty;
            expect(height, hintGone ? restingHeight : heldHeight, reason: "One step, as the hint goes, $ms ms");
          }
        });
      }

      testWidgets("at large text the composer still eases open and closed around a release", (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          composerHeader: const SizedBox(key: Key("model row"), height: 28),
        );
        final composer = find.byType(PromptInput);
        final resting = tester.getSize(composer).height;

        final gesture = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
        await tester.pump();
        final growth = <double>{};
        for (var i = 0; i < 16; i++) {
          final before = tester.getSize(composer).height;
          await tester.pump(const Duration(milliseconds: 16));
          final after = tester.getSize(composer).height;
          expect(after - before, inInclusiveRange(0, 6), reason: "jumped growing at frame $i");
          growth.add(after);
        }
        expect(growth.length, greaterThan(5), reason: "the growth eases over many frames");
        final open = tester.getSize(composer).height;
        expect(open, greaterThan(resting));

        await gesture.up();
        await tester.pump();
        for (var i = 0; i < 40; i++) {
          final before = tester.getSize(composer).height;
          await tester.pump(const Duration(milliseconds: 16));
          expect(before - tester.getSize(composer).height, inInclusiveRange(0, 6), reason: "jumped closing at $i");
        }
        expect(tester.getSize(composer).height, resting);
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
      });

      testWidgets("a hold under 200 ms sends nothing and says to hold", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        verify(voiceCubit.cancel).called(1);
        verifyNever(() => voiceCubit.stopAndTranscribe(limitReached: false));
        expect(composer.sent, isEmpty);
        expect(composer.finishes, isEmpty);
        expect(find.text("Hold the button while you speak."), findsOneWidget);
      });

      testWidgets("letting go while the microphone is still taken cancels at once, with no failure later", (
        tester,
      ) async {
        final start = Completer<void>();
        when(voiceCubit.startRecording).thenAnswer((_) {
          voiceStates.add(const VoiceInputState.starting());
          return start.future;
        });
        when(() => voiceCubit.isWaiting).thenReturn(true);
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        verify(voiceCubit.cancel).called(1);

        // The next hold does not wait for the abandoned start.
        final again = await hold(tester: tester, mode: mode);
        verify(voiceCubit.startRecording).called(2);
        await again.up();
        start.complete();
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        expect(composer.sent, isEmpty);
        expect(find.text("Recording failed. Please try again."), findsNothing);
      });

      testWidgets("an empty transcript sends nothing, not even what the box holds", (tester) async {
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          initialText: "Typed first",
        );

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.up();
        await tester.pump();
        await complete(tester: tester, transcript: "  ", outcome: VoiceDictationOutcome.finished);

        expect(composer.sent, isEmpty);
        expect(composer.finishes, isEmpty);
        expect(find.text("Typed first"), findsOneWidget);
      });

      testWidgets("words join what the box held and leave together", (tester) async {
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          initialText: "Typed first",
        );

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.up();
        await tester.pump();
        await complete(tester: tester, transcript: "and spoken", outcome: VoiceDictationOutcome.finished);

        expect(composer.sent, [(text: "Typed first and spoken", command: null)]);
      });

      testWidgets("reaching the limit lands in the box with one notice", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        await emitVoice(tester: tester, state: const VoiceInputState.transcribing(limitReached: true));
        expect(find.text("Recording limit reached (15 minutes)"), findsOneWidget);

        await complete(tester: tester, transcript: "cut off words", outcome: VoiceDictationOutcome.limitReached);
        await gesture.up();
        await tester.pump();

        expect(composer.sent, isEmpty);
        expect(composer.finishes, [AnalyticsVoiceFinish.cutOff]);
        expect(find.text("cut off words"), findsOneWidget);
        expect(find.text("Recording limit reached (15 minutes)"), findsOneWidget);
      });

      testWidgets("a release that hits the limit before the stop still lands in the box", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.up();
        await tester.pump();
        await complete(tester: tester, transcript: "cut off words", outcome: VoiceDictationOutcome.limitReached);

        expect(composer.sent, isEmpty);
        expect(composer.finishes, [AnalyticsVoiceFinish.cutOff]);
        expect(find.text("cut off words"), findsOneWidget);
      });

      group("live", () {
        const cutOffNotice = "Dictation was cut off. Check your words before sending.";

        setUp(() {
          when(voiceCubit.startRecording).thenAnswer((_) async {
            voiceStates.add(const VoiceInputState.liveRecording(words: LiveWords.none));
            await Future<void>.delayed(Duration.zero);
          });
          when(() => voiceCubit.stopAndTranscribe(limitReached: false)).thenAnswer((_) async {
            voiceStates.add(const VoiceInputState.liveFinishing(words: LiveWords.none));
          });
        });

        testWidgets("a release finishes, says so, and sends the words with no notice", (tester) async {
          final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

          final gesture = await hold(tester: tester, mode: mode);
          expect(find.text("Release to send · slide up to cancel"), findsOneWidget);

          await gesture.up();
          await tester.pump();
          await tester.pump();
          verify(() => voiceCubit.stopAndTranscribe(limitReached: false)).called(1);
          expect(find.text("Finishing..."), findsOneWidget);

          await complete(
            tester: tester,
            transcript: "live words",
            outcome: VoiceDictationOutcome.finished,
            mode: VoiceDictationMode.live,
          );

          expect(composer.sent, [(text: "live words", command: null)]);
          expect(composer.finishes, [AnalyticsVoiceFinish.sent]);
          expect(composer.modes, [AnalyticsVoiceMode.live]);
          expect(find.text(cutOffNotice), findsNothing);
          expect(find.text("Dictation limit reached"), findsNothing);
        });

        testWidgets("cut off after the release lands in the box with a notice, never sent (D20)", (tester) async {
          final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

          final gesture = await hold(tester: tester, mode: mode);
          await gesture.up();
          await tester.pump();
          await complete(
            tester: tester,
            transcript: "cut off words",
            outcome: VoiceDictationOutcome.interrupted,
            mode: VoiceDictationMode.live,
          );

          expect(composer.sent, isEmpty);
          expect(composer.finishes, [AnalyticsVoiceFinish.cutOff]);
          expect(composer.modes, [AnalyticsVoiceMode.live]);
          expect(find.text("cut off words"), findsOneWidget);
          expect(find.text(cutOffNotice), findsOneWidget);
        });

        testWidgets("a try of the new model names the engine, with a cut-off in the same notice", (tester) async {
          when(() => voiceCubit.advancedModelUse).thenReturn(AdvancedModelUse.used);
          await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

          Future<void> dictate({
            required VoiceDictationOutcome outcome,
            required VoiceDictationMode dictationMode,
          }) async {
            final gesture = await hold(tester: tester, mode: mode);
            await gesture.up();
            await tester.pump();
            await complete(tester: tester, transcript: "words", outcome: outcome, mode: dictationMode);
          }

          // The model can still answer after the dictation fell back to the server.
          await dictate(
            outcome: VoiceDictationOutcome.interrupted,
            dictationMode: VoiceDictationMode.afterRecording,
          );
          expect(find.text(cutOffNotice), findsOneWidget);

          await dictate(outcome: VoiceDictationOutcome.finished, dictationMode: VoiceDictationMode.onDeviceHidden);
          expect(find.text("Google's new model"), findsOneWidget);

          // The limit's own notice came when the recording stopped, and this one replaces it.
          await dictate(outcome: VoiceDictationOutcome.limitReached, dictationMode: VoiceDictationMode.onDeviceHidden);
          expect(find.text("Recording limit reached (15 minutes)\nGoogle's new model"), findsOneWidget);

          when(() => voiceCubit.advancedModelUse).thenReturn(AdvancedModelUse.failed);
          await dictate(outcome: VoiceDictationOutcome.interrupted, dictationMode: VoiceDictationMode.onDeviceLive);
          expect(find.text("$cutOffNotice\nToday's recognizer: the model failed"), findsOneWidget);
        });

        testWidgets("cut off with the finger down lands in the box and the release sends nothing", (tester) async {
          final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

          final gesture = await hold(tester: tester, mode: mode);
          await complete(
            tester: tester,
            transcript: "cut off words",
            outcome: VoiceDictationOutcome.interrupted,
            mode: VoiceDictationMode.live,
          );
          await gesture.up();
          await tester.pump();

          expect(composer.sent, isEmpty);
          expect(find.text("cut off words"), findsOneWidget);
          expect(find.text(cutOffNotice), findsOneWidget);
        });

        testWidgets("a fallback's recording lands in the box with the same notice, never sent (D33)", (tester) async {
          final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

          final gesture = await hold(tester: tester, mode: mode);
          await emitVoice(tester: tester, state: const VoiceInputState.recording());
          await gesture.up();
          await tester.pump();
          await emitVoice(tester: tester, state: const VoiceInputState.transcribing(limitReached: false));
          await complete(
            tester: tester,
            transcript: "recorded words",
            outcome: VoiceDictationOutcome.interrupted,
            mode: VoiceDictationMode.afterRecording,
          );

          expect(composer.sent, isEmpty);
          expect(composer.modes, [AnalyticsVoiceMode.afterRecording]);
          expect(find.text("recorded words"), findsOneWidget);
          expect(find.text(cutOffNotice), findsOneWidget);
        });

        testWidgets("the server's limit lands in the box with its own notice", (tester) async {
          final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

          final gesture = await hold(tester: tester, mode: mode);
          await complete(
            tester: tester,
            transcript: "limited words",
            outcome: VoiceDictationOutcome.limitReached,
            mode: VoiceDictationMode.live,
          );
          await gesture.up();
          await tester.pump();

          expect(composer.sent, isEmpty);
          expect(composer.finishes, [AnalyticsVoiceFinish.cutOff]);
          expect(find.text("limited words"), findsOneWidget);
          expect(find.text("Dictation limit reached"), findsOneWidget);
        });

        testWidgets("a network failure offers no retry and sends nothing", (tester) async {
          final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

          final gesture = await hold(tester: tester, mode: mode);
          await gesture.up();
          await tester.pump();
          await emitVoice(
            tester: tester,
            state: VoiceInputState.transcriptionFailed(error: VoiceTranscriptionError.networkError(innerError: null)),
          );

          expect(composer.sent, isEmpty);
          expect(find.text("Transcription failed. Record again or type instead."), findsOneWidget);
          expect(find.text("Retry"), findsNothing);
          verifyNever(voiceCubit.retry);
        });
      });

      testWidgets("a completion with the finger still down lands in the box", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
        await gesture.up();
        await tester.pump();

        expect(composer.sent, isEmpty);
        expect(composer.finishes, [AnalyticsVoiceFinish.edited]);
        expect(find.text("spoken words"), findsOneWidget);
      });

      testWidgets("words stay in the box when the composer refuses to send", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode, canSend: false);

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.up();
        await tester.pump();
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

        expect(composer.sent, isEmpty);
        expect(composer.finishes, [AnalyticsVoiceFinish.edited]);
        expect(find.text("spoken words"), findsOneWidget);
      });

      testWidgets("a retried recording lands in the box", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.up();
        await tester.pump();
        await emitVoice(
          tester: tester,
          state: VoiceInputState.retryPending(error: VoiceTranscriptionError.networkError(innerError: null)),
        );
        await tester.pump(const Duration(milliseconds: 500));

        await tester.tap(find.text("Retry"));
        await tester.pump();
        verify(voiceCubit.retry).called(1);
        await emitVoice(
          tester: tester,
          state: VoiceInputState.retrying(previousError: VoiceTranscriptionError.networkError(innerError: null)),
        );
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

        expect(composer.sent, isEmpty);
        expect(composer.finishes, [AnalyticsVoiceFinish.edited]);
        expect(find.text("spoken words"), findsOneWidget);
      });

      testWidgets("a staged command leaves with the words", (tester) async {
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          stagedCommand: const CommandInfo(
            name: "review",
            template: null,
            hints: null,
            description: null,
            agent: null,
            model: null,
            provider: null,
            source: null,
            subtask: null,
          ),
        );

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.up();
        await tester.pump();
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

        expect(composer.sent, [(text: "spoken words", command: "review")]);
        expect(composer.commandsCleared, 1);
        expect(composer.finishes, [AnalyticsVoiceFinish.sent]);
      });

      testWidgets("a hold the system cancels lands in the box instead of sending", (tester) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.cancel();
        await tester.pump();
        verify(() => voiceCubit.stopAndTranscribe(limitReached: false)).called(1);
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

        expect(composer.sent, isEmpty);
        expect(composer.finishes, [AnalyticsVoiceFinish.edited]);
        expect(find.text("spoken words"), findsOneWidget);
      });

      testWidgets("assistive technology dismisses the hold surface to cancel", (tester) async {
        final semantics = tester.ensureSemantics();
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        tester.semantics.dismiss(find.semantics.byAction(SemanticsAction.dismiss));
        await tester.pump();

        verify(voiceCubit.cancel).called(1);
        await gesture.up();
        await tester.pump();
        verifyNever(() => voiceCubit.stopAndTranscribe(limitReached: false));
        semantics.dispose();
      });

      testWidgets("a dictation that sent itself does not raise the keyboard", (tester) async {
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        final gesture = await hold(tester: tester, mode: mode);
        await gesture.up();
        await tester.pump();
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

        final field = find.byType(EditableText);
        if (field.evaluate().isNotEmpty) {
          expect(tester.widget<EditableText>(field).focusNode.hasFocus, isFalse);
        }
      });
    });
  }

  for (final isBusy in [false, true]) {
    testWidgets("the hold to talk label and shimmer fade where they stand, busy: $isBusy", (tester) async {
      await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst, isBusy: isBusy);
      final label = find.textContaining("Hold to talk");
      final shimmer = find.byType(PregoShimmer);
      final restingCentre = tester.getCenter(label).dx;
      // Centred between the actions, with or without the stop button beside the
      // keyboard one: the distance from each button's centre to the gap is equal.
      final firstAction = tester.getCenter(find.byIcon(TablerRegular.slash)).dx;
      final lastAction = tester.getCenter(find.byIcon(TablerRegular.keyboard)).dx;
      expect(restingCentre, closeTo((firstAction + lastAction) / 2, 0.5));

      void expectInPlace({required Finder finder, required String frame}) {
        for (var i = 0; i < finder.evaluate().length; i++) {
          expect(tester.getCenter(finder.at(i)).dx, closeTo(restingCentre, 0.01), reason: "moved at $frame");
        }
      }

      final gesture = await tester.startGesture(tester.getCenter(label));
      await tester.pump();
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expectInPlace(finder: label, frame: "fading out, $i");
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(label, findsNothing);

      await gesture.up();
      await tester.pump();
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(shimmer, findsOneWidget);
        expectInPlace(finder: shimmer, frame: "transcribing, $i");
      }
      await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
      expect(tester.getCenter(label).dx, restingCentre);
    });
  }

  testWidgets("text-first's hint stays in its tappable slot on touch", (tester) async {
    await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.textFirst);

    final hint = find.text("Follow up...");
    final ignoring = tester
        .widgetList<IgnorePointer>(find.ancestor(of: hint, matching: find.byType(IgnorePointer)))
        .where((widget) => widget.ignoring);
    expect(ignoring, isEmpty, reason: "the caption layer ignores touches");
    expect(find.ancestor(of: hint, matching: find.byType(GestureDetector)), findsWidgets);
  });

  group("a screen reader on the composer's icon buttons", () {
    SemanticsNode nodeNamed(String label) => find.semantics.byLabel(label).evaluate().single;
    FinderBase<SemanticsNode> tapNamed(String label) => find.semantics.byPredicate((node) {
      final data = node.getSemanticsData();
      return data.label == label && data.hasAction(SemanticsAction.tap);
    });
    final unnamedTaps = find.semantics.byPredicate((node) {
      final data = node.getSemanticsData();
      return !node.isMergedIntoParent &&
          data.hasAction(SemanticsAction.tap) &&
          data.label.isEmpty &&
          data.tooltip.isEmpty;
    });

    for (final presentation in ComposerPresentation.values) {
      for (final isBusy in [false, true]) {
        testWidgets("voice-first's pill and buttons each say their own words, ${presentation.name}, busy: $isBusy", (
          tester,
        ) async {
          final semantics = tester.ensureSemantics();
          final composer = await _pumpComposer(
            tester: tester,
            voiceCubit: voiceCubit,
            mode: ChatInputMode.voiceFirst,
            isBusy: isBusy,
            presentation: presentation,
            composerHeader: const Text("Header words"),
          );

          expect(
            nodeNamed("Hold to talk"),
            isSemantics(label: "Hold to talk", tooltip: "", isButton: true, hasTapAction: true),
          );
          expect(
            nodeNamed("Type a message"),
            isSemantics(
              label: "Type a message",
              tooltip: "",
              isButton: true,
              isEnabled: true,
              hasTapAction: true,
              hasFocusAction: true,
            ),
          );
          expect(unnamedTaps, findsNothing);
          if (isBusy) {
            expect(nodeNamed("Stop"), isSemantics(label: "Stop", isButton: true, hasTapAction: true));
            tester.semantics.tap(find.semantics.byLabel("Stop"));
            expect(composer.aborts, 1);
          } else {
            expect(find.semantics.byLabel("Stop"), findsNothing);
          }
          semantics.dispose();
        });
      }
    }

    testWidgets("voice-first's pill says what it shows with a draft in the box", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.voiceFirst,
        initialText: "draft words",
      );
      expect(find.text("Hold to talk more"), findsOneWidget);
      expect(nodeNamed("Hold to talk more"), isSemantics(label: "Hold to talk more", isButton: true));
      expect(find.semantics.byLabel("Hold to talk"), findsNothing);
      semantics.dispose();
    });

    testWidgets("a semantic tap on the keyboard button opens typing, not a recording", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);
      expect(find.byType(EditableText), findsNothing);

      tester.semantics.tap(find.semantics.byLabel("Type a message"));
      await tester.pumpAndSettle();

      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
      verifyNever(voiceCubit.startRecording);
      semantics.dispose();
    });

    testWidgets("a semantic tap on the pill still toggles recording, and the keyboard button takes none meanwhile", (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);
      expect(tapNamed("Type a message"), findsOne);

      tester.semantics.tap(find.semantics.byLabel("Hold to talk"));
      await tester.pump();
      await tester.pump();
      verify(voiceCubit.startRecording).called(1);
      expect(tapNamed("Type a message"), findsNothing);
      expect(nodeNamed("Hold to talk"), isSemantics(hasTapAction: true, hasDismissAction: true));

      // Past the recording's minimum, which a shorter one is cancelled under.
      await tester.pump(const Duration(seconds: 1));
      tester.semantics.tap(find.semantics.byLabel("Hold to talk"));
      await tester.pump();
      verify(() => voiceCubit.stopAndTranscribe(limitReached: false)).called(1);
      semantics.dispose();
    });

    testWidgets("the keyboard button takes no screen reader tap during a hold", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);

      final gesture = await tester.startGesture(tester.getCenter(find.textContaining("Hold to talk")));
      await tester.pump();
      expect(tapNamed("Type a message"), findsNothing, reason: "From the hold's first frame.");
      await tester.pump(const Duration(milliseconds: 300));
      expect(tapNamed("Type a message"), findsNothing);

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 500));
      semantics.dispose();
    });

    for (final (name, state, label) in [
      ("transcribing", const VoiceInputState.transcribing(limitReached: false), "Transcribing..."),
      ("finishing", const VoiceInputState.liveFinishing(words: LiveWords.none), "Finishing..."),
    ]) {
      testWidgets("the pill says only that it's $name, and cancelling is named", (tester) async {
        final semantics = tester.ensureSemantics();
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);

        final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
        await gesture.up();
        await tester.pump();
        await emitVoice(tester: tester, state: state);
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          nodeNamed(label),
          isSemantics(
            label: label,
            tooltip: "",
            isButton: true,
            hasEnabledState: true,
            isEnabled: false,
            hasTapAction: false,
          ),
        );
        expect(unnamedTaps, findsNothing);
        tester.semantics.tap(find.semantics.byLabel("Cancel transcription"));
        await tester.pump();
        verify(voiceCubit.cancel).called(1);
        await tester.pump(const Duration(milliseconds: 500));
        semantics.dispose();
      });
    }

    testWidgets("text-first's send and stop keep their words off the pill", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.textFirst);
      expect(find.semantics.byPredicate((node) => node.getSemanticsData().tooltip == "Send"), findsNothing);
      expect(
        nodeNamed("Send"),
        isSemantics(label: "Send", isButton: true, isEnabled: false, hasEnabledState: true, hasTapAction: false),
      );

      final composer = await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.textFirst,
        isBusy: true,
      );
      expect(find.semantics.byPredicate((node) => node.getSemanticsData().tooltip == "Stop"), findsNothing);
      tester.semantics.tap(find.semantics.byLabel("Stop"));
      expect(composer.aborts, 1);
      expect(unnamedTaps, findsNothing);
      semantics.dispose();
    });

    testWidgets("text-first's expand button and options are named buttons, off the words beside them", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.textFirst,
        initialText: "line one\nline two\nline three",
      );

      for (final label in ["Expand editor", "Slash commands"]) {
        expect(
          nodeNamed(label),
          isSemantics(label: label, tooltip: "", isButton: true, isEnabled: true, hasTapAction: true),
        );
      }
      semantics.dispose();
    });

    final holdWords = find.semantics.byPredicate((node) {
      final label = node.getSemanticsData().label;
      return label.contains("Release to") || label.contains("Put the words in the box");
    });

    for (final mode in ChatInputMode.values) {
      final holdControl = find.semantics.byPredicate((node) {
        final data = node.getSemanticsData();
        return data.hasAction(SemanticsAction.tap) && RegExp("Hold to talk|Record voice").hasMatch(data.label);
      });

      for (final (ending, slidesOut) in [("a release", false), ("a cancel", true)]) {
        testWidgets("${mode.name}: the hold's words end with the hold, on $ending", (tester) async {
          final semantics = tester.ensureSemantics();
          await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

          final gesture = await hold(tester: tester, mode: mode);
          if (slidesOut) {
            await gesture.moveTo(abovePill(tester: tester, by: 64));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 300));
          }
          expect(holdWords, findsAny);

          await gesture.up();
          await tester.pump();
          for (var ms = 0; ms <= 240; ms += 16) {
            expect(holdWords, findsNothing, reason: "$ms ms after the release");
            await tester.pump(const Duration(milliseconds: 16));
          }
          semantics.dispose();
        });
      }

      testWidgets("${mode.name}: the hold's words end with a screen reader's stop", (tester) async {
        final semantics = tester.ensureSemantics();
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);

        tester.semantics.tap(holdControl);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(holdWords, findsAny);

        tester.semantics.tap(holdControl);
        await tester.pump();
        for (var ms = 0; ms <= 240; ms += 16) {
          expect(holdWords, findsNothing, reason: "$ms ms after the stop");
          await tester.pump(const Duration(milliseconds: 16));
        }
        semantics.dispose();
      });
    }

    for (final (mode, control) in [
      (ChatInputMode.textFirst, "Record voice"),
      (ChatInputMode.voiceFirst, "Hold to talk"),
    ]) {
      testWidgets("${mode.name}: $control says when it takes a tap", (tester) async {
        final semantics = tester.ensureSemantics();
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);
        expect(
          nodeNamed(control),
          isSemantics(label: control, isButton: true, hasEnabledState: true, isEnabled: true, hasTapAction: true),
        );

        tester.semantics.tap(find.semantics.byLabel(control));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          nodeNamed(control),
          isSemantics(
            label: control,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
            hasDismissAction: true,
          ),
          reason: "A second tap stops the recording, with the hint in a node of its own.",
        );

        tester.semantics.tap(find.semantics.byLabel(control));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final whileTranscribing = switch (mode) {
          ChatInputMode.textFirst => control,
          ChatInputMode.voiceFirst => "Transcribing...",
        };
        expect(
          nodeNamed(whileTranscribing),
          isSemantics(
            label: whileTranscribing,
            isButton: true,
            hasEnabledState: true,
            isEnabled: false,
            hasTapAction: false,
          ),
          reason: "A tap does nothing until the words have arrived.",
        );

        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
        semantics.dispose();
      });
    }

    testWidgets("a pointer shell's mic is a named button that starts recording", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.textFirst,
        presentation: ComposerPresentation.pointer,
      );

      expect(
        nodeNamed("Record voice"),
        isSemantics(label: "Record voice", tooltip: "", isButton: true, isEnabled: true),
      );
      expect(unnamedTaps, findsNothing);
      tester.semantics.tap(find.semantics.byLabel("Record voice"));
      await tester.pump();
      verify(voiceCubit.startRecording).called(1);
      await tester.pump(const Duration(milliseconds: 500));
      semantics.dispose();
    });

    testWidgets("the keyboard button still shows its tooltip on long-press and hover, and still taps", (tester) async {
      await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);
      final keyboard = find.byIcon(TablerRegular.keyboard);

      await tester.longPress(keyboard);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text("Type a message"), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.text("Type a message"), findsNothing);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(keyboard));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text("Type a message"), findsOneWidget);
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.byType(EditableText), findsNothing);
      await tester.tap(keyboard);
      await tester.pumpAndSettle();
      expect(find.byType(EditableText), findsOneWidget);
    });
  });

  testWidgets("voice-first's pill says it's transcribing to a screen reader", (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst, initialText: "");
    expect(find.bySemanticsLabel("Transcribing..."), findsNothing);

    final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel("Transcribing..."), findsOneWidget);
    expect(find.bySemanticsLabel("Hold to talk"), findsNothing);

    await emitVoice(tester: tester, state: const VoiceInputState.idle());
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.bySemanticsLabel("Transcribing..."), findsNothing);
    expect(find.bySemanticsLabel("Hold to talk"), findsOneWidget);
    semantics.dispose();
  });

  for (final (layout, initialText) in [("compact", ""), ("typing", "draft words")]) {
    testWidgets("text-first's shimmer fades where it stands, $layout", (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.textFirst,
        initialText: initialText,
      );
      // Centred between the actions as they rest, with the send button back.
      final firstAction = tester.getCenter(find.byIcon(TablerRegular.slash)).dx;
      final mic = find.byIcon(TablerRegular.microphone);
      final restingCentre = (firstAction + tester.getCenter(mic).dx) / 2;
      final restingY = tester.getCenter(mic).dy;
      final shimmer = find.text("Transcribing...");

      void expectInPlace({required String frame}) {
        for (var i = 0; i < shimmer.evaluate().length; i++) {
          final centre = tester.getCenter(shimmer.at(i));
          expect(centre.dx, closeTo(restingCentre, 0.01), reason: "moved sideways at $frame");
          expect(centre.dy, closeTo(restingY, 0.5), reason: "left the row at $frame");
        }
      }

      final gesture = await hold(tester: tester, mode: ChatInputMode.textFirst);
      await gesture.up();
      await tester.pump();
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(shimmer, findsOneWidget);
        expectInPlace(frame: "fading in, $i");
      }
      expect(_shownOpacity(shimmer), 1);
      expect(
        find.bySemanticsLabel("Transcribing..."),
        findsOneWidget,
        reason: "text-first has no hold surface to speak",
      );
      semantics.dispose();

      await emitVoice(
        tester: tester,
        state: const VoiceInputState.completed(
          transcript: "spoken words",
          outcome: VoiceDictationOutcome.finished,
          mode: VoiceDictationMode.afterRecording,
        ),
      );
      await emitVoice(tester: tester, state: const VoiceInputState.idle());
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expectInPlace(frame: "fading out, $i");
      }
      await tester.pump(const Duration(milliseconds: 500));
      expect(shimmer, findsNothing);
    });
  }

  testWidgets("a notice taking the composer's place cancels the recording under it", (tester) async {
    final notice = ValueNotifier<Widget?>(null);
    addTearDown(notice.dispose);
    final composer = await _pumpComposer(
      tester: tester,
      voiceCubit: voiceCubit,
      mode: ChatInputMode.voiceFirst,
      notice: notice,
    );

    final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
    expect(find.text("Release to send · slide up to cancel"), findsOneWidget);

    notice.value = const Text("Claude Code needs a login", key: Key("blocked_notice"));
    await tester.pump();
    await tester.pump();
    verify(voiceCubit.cancel).called(1);

    // The finger lifting behind the notice sends nothing.
    await gesture.up();
    await tester.pumpAndSettle();
    verifyNever(() => voiceCubit.stopAndTranscribe(limitReached: false));

    notice.value = null;
    await tester.pumpAndSettle();
    expect(_holdTarget(mode: ChatInputMode.voiceFirst), findsOneWidget);
    expect(composer.sent, isEmpty);
  });

  testWidgets("a field that had the keyboard keeps it across a dictated send", (tester) async {
    final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.textFirst);
    await tester.tap(find.text("Follow up..."));
    await tester.pumpAndSettle();
    final focus = tester.widget<EditableText>(find.byType(EditableText)).focusNode;
    expect(focus.hasFocus, isTrue);

    final gesture = await hold(tester: tester, mode: ChatInputMode.textFirst);
    await gesture.up();
    await tester.pump();
    await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

    expect(composer.sent, [(text: "spoken words", command: null)]);
    expect(focus.hasFocus, isTrue);
  });

  testWidgets("tapping send during transcribing still sends one message", (tester) async {
    final composer = await _pumpComposer(
      tester: tester,
      voiceCubit: voiceCubit,
      mode: ChatInputMode.textFirst,
      initialText: "Typed first",
    );

    final gesture = await hold(tester: tester, mode: ChatInputMode.textFirst);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pump();
    expect(composer.sent, isEmpty, reason: "The box waits for the words on their way.");

    await complete(tester: tester, transcript: "and spoken", outcome: VoiceDictationOutcome.finished);
    expect(composer.sent, [(text: "Typed first and spoken", command: null)]);
  });

  testWidgets("the keyboard button during transcribing lands the words in the box", (tester) async {
    final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);

    final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byIcon(TablerRegular.keyboard));
    await tester.pump();
    await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

    expect(composer.sent, isEmpty);
    expect(composer.finishes, [AnalyticsVoiceFinish.edited]);
    expect(find.text("spoken words"), findsOneWidget);
  });

  testWidgets("a tap on the pencil, from a second finger, ends in the box", (tester) async {
    final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);

    final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
    await tester.tap(find.byType(PregoVoiceTarget));
    await tester.pump();
    verify(() => voiceCubit.stopAndTranscribe(limitReached: false)).called(1);
    await gesture.up();
    await tester.pump();
    await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);

    expect(composer.sent, isEmpty);
    expect(find.text("spoken words"), findsOneWidget);
  });

  group("text-first's mic stays under the finger", () {
    final mic = find.byIcon(TablerRegular.microphone);
    final send = find.byIcon(TablerRegular.arrow_up);
    final waveform = find.byType(PregoVoiceWaveform);
    final sendForScreenReader = find.semantics.byLabel("Send");

    void setPhone({required WidgetTester tester, required double width}) {
      tester.view.physicalSize = Size(width * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    for (final (layout, initialText, width, textScale) in [
      ("compact", "", 390.0, 1.0),
      ("typing", "draft words", 390.0, 1.0),
      ("compact, small and large text", "", 320.0, 2.0),
      ("typing, small and large text", "draft words", 320.0, 2.0),
    ]) {
      testWidgets("send fades where it stands, and nothing moves, $layout", (tester) async {
        setPhone(tester: tester, width: width);
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: ChatInputMode.textFirst,
          initialText: initialText,
        );
        final micLeft = tester.getTopLeft(mic).dx;
        final sendLeft = tester.getTopLeft(send).dx;
        final composerCentre = tester.getCenter(find.byType(PromptInput)).dx;

        final gesture = await tester.startGesture(tester.getCenter(mic));
        await tester.pump();
        final waveformRect = tester.getRect(waveform);
        expect(
          waveformRect.right,
          tester.getCenter(mic).dx - 22 - PregoSpacing.md,
          reason: "The waveform ends beside the mic, which never gained the send button's room.",
        );
        for (var ms = 16; ms <= 288; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          final faded = Curves.easeOutCubic.transform((ms / 220).clamp(0.0, 1.0));
          expect(_shownOpacity(send), closeTo(1 - faded, 0.01), reason: "the house fade, holding, $ms ms");
          expect(tester.getTopLeft(mic).dx, micLeft, reason: "mic moved holding, $ms ms");
          expect(tester.getTopLeft(send).dx, sendLeft, reason: "send moved holding, $ms ms");
          final rect = tester.getRect(waveform);
          expect(rect.left, waveformRect.left, reason: "waveform moved holding, $ms ms");
          expect(rect.right, waveformRect.right, reason: "waveform resized holding, $ms ms");
          expect(rect.top, closeTo(waveformRect.top, 0.01), reason: "waveform rose holding, $ms ms");
          expect(
            tester.getCenter(find.text("Release to send · slide up to cancel")).dx,
            closeTo(composerCentre, 0.5),
          );
        }
        expect(_shownOpacity(send), 0);

        await gesture.up();
        await tester.pump();
        for (var ms = 16; ms <= 288; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          final returned = Curves.easeOutCubic.transform((ms / 220).clamp(0.0, 1.0));
          // The last is the button itself: its disabled look may sit under it, mid-dissolve.
          expect(_shownOpacity(send.last), closeTo(returned, 0.01), reason: "the house fade, releasing, $ms ms");
          expect(tester.getTopLeft(mic).dx, micLeft, reason: "mic moved releasing, $ms ms");
          expect(tester.getTopLeft(send.last).dx, sendLeft, reason: "send moved releasing, $ms ms");
        }
        expect(_shownOpacity(send), 1);
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
      });
    }

    for (final setting in _reducedMotionSettings) {
      testWidgets("${setting.name} keeps send's fade, with the mic still", (tester) async {
        setPhone(tester: tester, width: 390);
        tester.platformDispatcher.accessibilityFeaturesTestValue = setting.features;
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.textFirst);
        final micLeft = tester.getTopLeft(mic).dx;
        final sendLeft = tester.getTopLeft(send).dx;
        double faded(int ms) => Curves.easeOutCubic.transform((ms / setting.fadeMs).clamp(0.0, 1.0));

        final gesture = await tester.startGesture(tester.getCenter(mic));
        await tester.pump();
        expect(_shownOpacity(send), 1, reason: "It starts to go from where it stood.");
        expect(send.hitTestable(), findsNothing, reason: "Dead from the moment it starts to go.");
        for (var ms = 16; ms <= 240; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(_shownOpacity(send), closeTo(1 - faded(ms), 0.01), reason: "holding, $ms ms");
          expect(tester.getTopLeft(mic).dx, micLeft, reason: "mic moved holding, $ms ms");
          expect(tester.getTopLeft(send).dx, sendLeft, reason: "send moved holding, $ms ms");
        }

        await gesture.up();
        await tester.pump();
        for (var ms = 16; ms <= 240; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(_shownOpacity(send), closeTo(faded(ms), 0.01), reason: "releasing, $ms ms");
          expect(tester.getTopLeft(mic).dx, micLeft, reason: "mic moved releasing, $ms ms");
        }
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
      });
    }

    testWidgets("a fading send takes no touch, focus or screen reader tap, then comes back with the text", (
      tester,
    ) async {
      setPhone(tester: tester, width: 390);
      final semantics = tester.ensureSemantics();
      final composer = await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.textFirst,
        initialText: "draft words",
      );
      final micLeft = tester.getTopLeft(mic).dx;
      bool excludesFocus() => tester
          .widgetList<ExcludeFocus>(find.ancestor(of: send, matching: find.byType(ExcludeFocus)))
          .any((exclude) => exclude.excluding);
      final sendTapForScreenReader = find.semantics.byPredicate((node) {
        final data = node.getSemanticsData();
        return data.label == "Send" && data.hasAction(SemanticsAction.tap);
      });
      expect(sendTapForScreenReader, findsOne);
      expect(excludesFocus(), isFalse);

      final gesture = await tester.startGesture(tester.getCenter(mic));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(_shownOpacity(send), greaterThan(0.5), reason: "Still mostly visible, and already dead.");
      expect(sendTapForScreenReader, findsNothing);
      expect(excludesFocus(), isTrue);
      await tester.tap(send, warnIfMissed: false);

      await tester.pump(const Duration(milliseconds: 300));
      expect(sendForScreenReader, findsNothing, reason: "Nothing to read out once it has gone.");
      await tester.tap(send, warnIfMissed: false);
      await tester.pump();
      expect(composer.sent, isEmpty);

      final waveformRect = tester.getRect(waveform);
      await gesture.moveTo(abovePill(tester: tester, by: 64));
      await tester.pump();
      expect(tester.getTopLeft(mic).dx, micLeft, reason: "The slide up moves nothing.");
      expect(tester.getRect(waveform), waveformRect);

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(_shownOpacity(send), 1);
      expect(tester.getTopLeft(mic).dx, micLeft);
      expect(sendTapForScreenReader, findsOne);
      expect(excludesFocus(), isFalse);
      expect(find.text("draft words"), findsOneWidget, reason: "A cancel keeps what the box held.");
      expect(composer.sent, isEmpty);
      semantics.dispose();
    });

    testWidgets("voice-first's send stays and fades, and still leaves its room to the waveform", (tester) async {
      setPhone(tester: tester, width: 390);
      await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.voiceFirst,
        initialText: "draft words",
      );
      final sendRect = tester.getRect(send);

      final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
      expect(tester.getRect(send), sendRect);
      expect(_shownOpacity(send), 0);
      expect(tester.getTopRight(waveform).dx, greaterThan(sendRect.right - 44));

      await gesture.up();
      await tester.pump();
      await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
    });
  });

  for (final (name, icon, draft, tooltip, offersTap)
      in <(String, IconData, String, String, bool Function(SemanticsNode))>[
        // The keyboard button's tap merges into the node it shares with the pill's
        // others, so only that node's own actions say anything about it.
        (
          "keyboard",
          TablerRegular.keyboard,
          "",
          "Type a message",
          (node) => node.getSemanticsData().hasAction(SemanticsAction.tap),
        ),
        ("send", TablerRegular.arrow_up, "draft words", "Send", _offersTap),
      ]) {
    group("voice-first's $name button fades where it rests", () {
      final action = find.byIcon(icon);
      final button = find.ancestor(of: action, matching: find.byType(Tooltip)).first;
      final stop = find.byIcon(TablerSolid.player_stop);
      final waveform = find.byType(PregoVoiceWaveform);
      final holdLabel = find.textContaining("Hold to talk");

      void setPhone({required WidgetTester tester, required double width}) {
        tester.view.physicalSize = Size(width * 3, 844 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
      }

      for (final (screen, width, textScale, isBusy) in [
        ("phone", 390.0, 1.0, false),
        ("while busy", 390.0, 1.0, true),
        ("small and large text", 320.0, 2.0, false),
      ]) {
        for (final cancels in [false, true]) {
          testWidgets("through a whole hold ending in ${cancels ? "a cancel" : "a release"}, $screen", (tester) async {
            setPhone(tester: tester, width: width);
            tester.platformDispatcher.textScaleFactorTestValue = textScale;
            addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
            await _pumpComposer(
              tester: tester,
              voiceCubit: voiceCubit,
              mode: ChatInputMode.voiceFirst,
              initialText: draft,
              isBusy: isBusy,
            );
            final rect = tester.getRect(button);
            final stopLeft = stop.evaluate().isEmpty ? null : tester.getTopLeft(stop).dx;
            final composerHeight = tester.getSize(find.byType(PromptInput)).height;

            void expectAtRest({required String frame}) {
              final now = tester.getRect(button);
              expect(now.left, rect.left, reason: "moved at $frame");
              expect(now.top, closeTo(rect.top, 0.01), reason: "rose at $frame");
              expect(
                _shownRect(tester: tester, finder: button).width,
                rect.width,
                reason: "clipped at $frame",
              );
              if (stopLeft != null) expect(tester.getTopLeft(stop).dx, stopLeft, reason: "stop moved at $frame");
            }

            final gesture = await tester.startGesture(tester.getCenter(holdLabel));
            await tester.pump();
            expectAtRest(frame: "press");
            var waveformRight = tester.getRect(waveform).right;
            final waveformRestingRight = waveformRight;
            for (var ms = 16; ms <= 288; ms += 16) {
              await tester.pump(const Duration(milliseconds: 16));
              final faded = Curves.easeOutCubic.transform((ms / 220).clamp(0.0, 1.0));
              expect(_shownOpacity(action), closeTo(1 - faded, 0.03), reason: "the house fade, holding, $ms ms");
              expectAtRest(frame: "holding, $ms ms");
              final right = tester.getRect(waveform).right;
              expect(right, greaterThanOrEqualTo(waveformRight), reason: "The waveform opens into the room.");
              waveformRight = right;
            }
            expect(_shownOpacity(action), 0);
            expect(
              waveformRight,
              greaterThan(waveformRestingRight + rect.width),
              reason: "It takes the button's room.",
            );

            if (cancels) {
              await gesture.moveTo(abovePill(tester: tester, by: 64));
              await tester.pump();
            }
            await gesture.up();
            await tester.pump();
            expectAtRest(frame: "release");
            for (var ms = 16; ms <= 288; ms += 16) {
              await tester.pump(const Duration(milliseconds: 16));
              final t = (ms / 220).clamp(0.0, 1.0);
              expect(
                // The last is the button itself: send's disabled look may sit under it, mid-dissolve.
                _shownOpacity(action.last),
                closeTo(
                  Curves.easeOutCubic.transform(t) * const Interval(0.6, 1).transform(t),
                  0.01,
                ),
                reason: "the tasks pill's return, $ms ms",
              );
              expectAtRest(frame: "releasing, $ms ms");
              if (waveform.evaluate().isEmpty) continue;
              final right = tester.getRect(waveform).right;
              expect(right, lessThanOrEqualTo(waveformRight), reason: "The waveform gives the room back.");
              waveformRight = right;
              if (right > rect.left) {
                expect(_shownOpacity(action), 0, reason: "It would show over the waveform's end, $ms ms");
              }
            }
            expect(_shownOpacity(action), 1);
            if (!cancels) {
              await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
            }
            await tester.pump(const Duration(milliseconds: 500));
            // A release sends the draft, and an empty box has no send button.
            if (draft.isEmpty || cancels) {
              expect(tester.getSize(find.byType(PromptInput)).height, composerHeight);
              expectAtRest(frame: "after");
            }
          });
        }
      }

      for (final setting in _reducedMotionSettings) {
        testWidgets("${setting.name} keeps the button's fade and gate, and moves its room at once", (tester) async {
          setPhone(tester: tester, width: 390);
          final semantics = tester.ensureSemantics();
          tester.platformDispatcher.accessibilityFeaturesTestValue = setting.features;
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
          await _pumpComposer(
            tester: tester,
            voiceCubit: voiceCubit,
            mode: ChatInputMode.voiceFirst,
            initialText: draft,
          );
          final rect = tester.getRect(button);
          bool excludesFocus() => tester
              .widgetList<ExcludeFocus>(find.ancestor(of: action, matching: find.byType(ExcludeFocus)))
              .any((exclude) => exclude.excluding);
          double progress(int ms) => (ms / setting.fadeMs).clamp(0.0, 1.0);
          double leaving(int ms) => 1 - Curves.easeOutCubic.transform(progress(ms));
          double returning(int ms) =>
              Curves.easeOutCubic.transform(progress(ms)) * const Interval(0.6, 1).transform(progress(ms));

          final gesture = await tester.startGesture(tester.getCenter(holdLabel));
          await tester.pump();
          expect(button.hitTestable(), findsNothing, reason: "Dead from the moment it starts to go.");
          expect(excludesFocus(), isTrue);
          final openRight = tester.getRect(waveform).right;
          expect(openRight, greaterThan(rect.left + rect.width / 2), reason: "The room is the waveform's already.");
          for (var ms = 16; ms <= 240; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            expect(_shownOpacity(action), closeTo(leaving(ms), 0.03), reason: "holding, $ms ms");
            expect(tester.getRect(button), rect, reason: "It fades where it stands, $ms ms");
            expect(tester.getRect(waveform).right, openRight, reason: "Nothing eases on afterwards, $ms ms");
            expect(offersTap(tester.getSemantics(action)), isFalse, reason: "holding, $ms ms");
          }

          await gesture.moveTo(abovePill(tester: tester, by: 64));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          await gesture.up();
          await tester.pump();
          expect(tester.getRect(waveform).right, lessThanOrEqualTo(rect.left), reason: "The room comes back as fast.");
          expect(_shownOpacity(action), 0);
          expect(button.hitTestable(), findsNothing, reason: "Back in its place, but nothing shows yet.");
          expect(excludesFocus(), isTrue);
          for (var ms = 16; ms <= 240; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            final shows = progress(ms) >= 0.6;
            expect(_shownOpacity(action), closeTo(returning(ms), 0.01), reason: "releasing, $ms ms");
            expect(tester.getRect(button), rect, reason: "It comes back where it stood, $ms ms");
            expect(button.hitTestable(), shows ? findsOne : findsNothing, reason: "releasing, $ms ms");
            expect(excludesFocus(), !shows, reason: "releasing, $ms ms");
            expect(offersTap(tester.getSemantics(action)), shows, reason: "releasing, $ms ms");
          }
          semantics.dispose();
        });
      }

      testWidgets("a hidden button takes no touch, focus or screen reader tap, then comes back", (tester) async {
        setPhone(tester: tester, width: 390);
        final semantics = tester.ensureSemantics();
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst, initialText: draft);
        bool excludesFocus() => tester
            .widgetList<ExcludeFocus>(find.ancestor(of: action, matching: find.byType(ExcludeFocus)))
            .any((exclude) => exclude.excluding);
        final forScreenReader = find.semantics.byPredicate(
          (node) => node.getSemanticsData().tooltip == tooltip,
        );
        bool screenReaderCanTap() => offersTap(tester.getSemantics(action));
        expect(button.hitTestable(), findsOne);
        expect(screenReaderCanTap(), isTrue);
        expect(excludesFocus(), isFalse);

        final gesture = await tester.startGesture(tester.getCenter(holdLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        expect(_shownOpacity(action), greaterThan(0.5), reason: "Still mostly visible, and already dead.");
        expect(button.hitTestable(), findsNothing);
        expect(screenReaderCanTap(), isFalse);
        expect(excludesFocus(), isTrue);

        await tester.pump(const Duration(milliseconds: 300));
        expect(forScreenReader, findsNothing, reason: "Nothing to read out once it has gone.");
        expect(button.hitTestable(), findsNothing);

        await gesture.moveTo(abovePill(tester: tester, by: 64));
        await tester.pump();
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 128));
        expect(_shownOpacity(action), 0);
        expect(button.hitTestable(), findsNothing, reason: "Back in its place, but nothing shows yet.");
        expect(screenReaderCanTap(), isFalse);
        expect(excludesFocus(), isTrue);

        await tester.pump(const Duration(milliseconds: 16));
        expect(_shownOpacity(action), greaterThan(0));
        expect(button.hitTestable(), findsOne, reason: "Tappable as soon as it shows.");
        expect(excludesFocus(), isFalse);

        await tester.pump(const Duration(milliseconds: 100));
        expect(screenReaderCanTap(), isTrue);
        semantics.dispose();
      });
    });
  }

  group("the hold words beside the open options", () {
    final words = find.text("Hold to talk");
    final options = find.byType(ComposerOptionsAccordion);

    Future<void> pumpAt({required WidgetTester tester, required double textScale, String initialText = ""}) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.voiceFirst,
        initialText: initialText,
        attachmentsSupported: true,
      );
    }

    Future<void> openOptions({required WidgetTester tester}) async {
      await tester.tap(find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == "More actions"));
      await tester.pumpAndSettle();
      expect(find.byIcon(TablerRegular.slash), findsOneWidget);
    }

    for (final textScale in const [2.0, 2.2, 2.5, 3.0]) {
      testWidgets("keep clear of them and stay centred at text scale $textScale", (tester) async {
        await pumpAt(tester: tester, textScale: textScale);
        final centre = tester.getCenter(words).dx;

        await openOptions(tester: tester);

        expect(tester.getTopLeft(words).dx, greaterThanOrEqualTo(tester.getTopRight(options).dx));
        expect(tester.getCenter(words).dx, moreOrLessEquals(centre));
      });
    }

    testWidgets("don't move when they fit", (tester) async {
      // The test font's wide letters need this to fit as the real ones do at 1.
      await pumpAt(tester: tester, textScale: 0.6);
      final closed = tester.getRect(words);

      await openOptions(tester: tester);

      expect(tester.getRect(words), closed);
    });

    testWidgets("get their room back when typing folds the options", (tester) async {
      await pumpAt(tester: tester, textScale: 2.5, initialText: "draft");
      final wordsWithDraft = find.text("Hold to talk more");
      final closed = tester.getRect(wordsWithDraft);
      await openOptions(tester: tester);
      expect(tester.getTopLeft(wordsWithDraft).dx, greaterThan(closed.left));

      final field = tester.widget<EditableText>(find.byType(EditableText));
      field.controller.text = "";
      await tester.pumpAndSettle();
      field.controller.text = "draft";
      await tester.pumpAndSettle();

      expect(tester.getRect(wordsWithDraft), closed);
    });
  });

  group("voice-first's trailing room", () {
    final room = find.byWidgetPredicate((widget) => widget is AnimatedSize && widget.child is SizedBox);
    final keyboard = find.byIcon(TablerRegular.keyboard);
    final stop = find.byIcon(TablerSolid.player_stop);
    final send = find.byIcon(TablerRegular.arrow_up);

    Rect actionRect({required WidgetTester tester, required Finder icon}) =>
        tester.getRect(find.ancestor(of: icon, matching: find.byType(Tooltip)).first);

    VoidCallback? sendCallback({required WidgetTester tester}) =>
        tester.widget<PregoButtonsSolid>(find.ancestor(of: send, matching: find.byType(PregoButtonsSolid))).onPressed;

    void expectRoomFits({required WidgetTester tester, required Finder first, required Finder last}) {
      final shown = tester.getRect(room);
      expect(shown.left, actionRect(tester: tester, icon: first).left);
      expect(shown.right, actionRect(tester: tester, icon: last).right);
    }

    for (final (screen, width, textScale) in [("phone", 390.0, 1.0), ("small and large text", 320.0, 2.0)]) {
      void setScreen({required WidgetTester tester}) {
        tester.view.physicalSize = Size(width * 3, 844 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }

      testWidgets("matches the keyboard button, $screen", (tester) async {
        setScreen(tester: tester);
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);
        expectRoomFits(tester: tester, first: keyboard, last: keyboard);
      });

      testWidgets("matches the keyboard and stop buttons, $screen", (tester) async {
        setScreen(tester: tester);
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst, isBusy: true);
        expectRoomFits(tester: tester, first: keyboard, last: stop);
      });

      for (final presentation in ComposerPresentation.values) {
        testWidgets("matches send, enabled, ${presentation.name}, $screen", (tester) async {
          setScreen(tester: tester);
          await _pumpComposer(
            tester: tester,
            voiceCubit: voiceCubit,
            mode: ChatInputMode.voiceFirst,
            initialText: "draft words",
            presentation: presentation,
          );
          expect(find.byType(PregoVoiceSendButton), findsNothing, reason: "Its wide form isn't this pill's.");
          expectRoomFits(tester: tester, first: send, last: send);
        });
      }

      testWidgets("matches send while it can't send, $screen", (tester) async {
        setScreen(tester: tester);
        await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: ChatInputMode.voiceFirst,
          initialText: "draft words",
          canSend: false,
        );
        expect(sendCallback(tester: tester), isNull);
        expectRoomFits(tester: tester, first: send, last: send);
      });

      testWidgets("matches send while it waits for dictated words, and send stays disabled, $screen", (tester) async {
        setScreen(tester: tester);
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: ChatInputMode.voiceFirst,
          initialText: "draft words",
        );
        final rect = actionRect(tester: tester, icon: send);

        final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
        await gesture.up();
        await tester.pump();
        for (final ms in [16, 128, 16, 64, 300]) {
          await tester.pump(Duration(milliseconds: ms));
          await tester.tapAt(rect.center);
          await tester.pump();
          expect(composer.sent, isEmpty, reason: "The box waits for the words on their way.");
        }
        expect(sendCallback(tester: tester), isNull);
        expect(actionRect(tester: tester, icon: send), rect);
        expectRoomFits(tester: tester, first: send, last: send);

        await complete(tester: tester, transcript: "spoken", outcome: VoiceDictationOutcome.finished);
        expect(composer.sent, [(text: "draft words spoken", command: null)]);
      });
    }
  });

  group("voice-first's actions take no tap until they start to show", () {
    final keyboard = find.byIcon(TablerRegular.keyboard);
    final stop = find.byIcon(TablerSolid.player_stop);
    final send = find.byIcon(TablerRegular.arrow_up);

    void setPhone({required WidgetTester tester}) {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    Future<void> cancelHold({required WidgetTester tester}) async {
      final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
      await gesture.moveTo(abovePill(tester: tester, by: 64));
      await tester.pump();
      await gesture.up();
      await tester.pump();
    }

    /// A tap that started a hold has only ended it once the first pump's time
    /// has passed, and the buttons' return runs from there.
    Future<void> settleAfterTap({required WidgetTester tester}) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
    }

    // 132 ms is where the fade back in starts. At 0 and 16 ms the room hasn't
    // closed, so the tap lands on the hold surface as it always has.
    for (final delay in const [0, 16, 48, 96, 128]) {
      testWidgets("send, $delay ms after a cancel, keeps the draft", (tester) async {
        setPhone(tester: tester);
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: ChatInputMode.voiceFirst,
          initialText: "draft words",
        );
        final spot = tester.getCenter(send);

        await cancelHold(tester: tester);
        await tester.pump(Duration(milliseconds: delay));
        await tester.tapAt(spot);
        await settleAfterTap(tester: tester);
        expect(composer.sent, isEmpty);
        expect(find.text("draft words"), findsOneWidget);

        await tester.tapAt(spot);
        await tester.pump();
        expect(composer.sent, [(text: "draft words", command: null)]);
      });

      testWidgets("send, $delay ms after words reach the box, keeps them there", (tester) async {
        setPhone(tester: tester);
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: ChatInputMode.voiceFirst,
          initialText: "draft words",
        );
        final spot = tester.getCenter(send);

        final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
        await slideOntoPencil(tester: tester, gesture: gesture);
        await gesture.up();
        await tester.pump();
        await emitVoice(
          tester: tester,
          state: const VoiceInputState.completed(
            transcript: "spoken",
            outcome: VoiceDictationOutcome.finished,
            mode: VoiceDictationMode.afterRecording,
          ),
        );
        await emitVoice(tester: tester, state: const VoiceInputState.idle());
        await tester.pump(Duration(milliseconds: delay));
        await tester.tapAt(spot);
        await settleAfterTap(tester: tester);
        expect(composer.sent, isEmpty);

        await tester.tapAt(spot);
        await tester.pump();
        expect(composer.sent, [(text: "draft words spoken", command: null)]);
      });

      testWidgets("stop, $delay ms after a cancel, doesn't stop the work", (tester) async {
        setPhone(tester: tester);
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: ChatInputMode.voiceFirst,
          isBusy: true,
        );
        final spot = tester.getCenter(stop);

        await cancelHold(tester: tester);
        await tester.pump(Duration(milliseconds: delay));
        await tester.tapAt(spot);
        await settleAfterTap(tester: tester);
        expect(composer.aborts, 0);

        await tester.tapAt(spot);
        await tester.pump();
        expect(composer.aborts, 1);
      });

      testWidgets("keyboard, $delay ms after a cancel, stays the resting pill", (tester) async {
        setPhone(tester: tester);
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);
        final spot = tester.getCenter(keyboard);

        await cancelHold(tester: tester);
        await tester.pump(Duration(milliseconds: delay));
        await tester.tapAt(spot);
        await settleAfterTap(tester: tester);
        expect(keyboard, findsOneWidget);

        await tester.tapAt(spot);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(keyboard, findsNothing);
      });
    }
  });

  group("voice-first's stop button fades where it rests", () {
    final keyboardIcon = find.byIcon(TablerRegular.keyboard);
    final stopIcon = find.byIcon(TablerSolid.player_stop);
    final keyboard = find.ancestor(of: keyboardIcon, matching: find.byType(Tooltip)).first;
    final stop = find.ancestor(of: stopIcon, matching: find.byType(Tooltip)).first;
    final words = find.textContaining("Hold to talk");
    final waveform = find.byType(PregoVoiceWaveform);
    final stopForScreenReader = find.semantics.byLabel("Stop");
    // The stop button and the gap before it.
    const room = 50.0;

    double progress(int ms) => (ms / 220).clamp(0.0, 1.0);
    double glided(int ms) => Curves.easeOutCubic.transform(progress(ms));
    double waited(int ms) => const Interval(0.6, 1).transform(progress(ms));
    double arrived(int ms) => glided(ms) * waited(ms);
    double leftBehind(int ms) => (1 - glided(ms)) * (1 - waited(ms));

    void setPhone({required WidgetTester tester, required double width, required double textScale}) {
      tester.view.physicalSize = Size(width * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    bool excludesFocus({required WidgetTester tester}) => tester
        .widgetList<ExcludeFocus>(find.ancestor(of: stopIcon, matching: find.byType(ExcludeFocus)))
        .any((exclude) => exclude.excluding);

    for (final (screen, width, textScale) in [("phone", 390.0, 1.0), ("small and large text", 320.0, 2.0)]) {
      for (final frameMs in [8, 16]) {
        testWidgets("arrives uncut once the keyboard button has cleared its place, $screen, $frameMs ms frames", (
          tester,
        ) async {
          setPhone(tester: tester, width: width, textScale: textScale);
          final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);
          final keyboardStart = tester.getRect(keyboard).left;
          final wordsStart = tester.getCenter(words).dx;
          final place = tester.getRect(stop);
          expect(_shownOpacity(stopIcon), 0);

          composer.busy.value = true;
          await tester.pump();
          for (var ms = frameMs; ms <= 240; ms += frameMs) {
            await tester.pump(Duration(milliseconds: frameMs));
            final reason = "at $ms ms";
            expect(tester.getRect(stop), place, reason: reason);
            expect(
              _shownRect(tester: tester, finder: stop).width,
              place.width,
              reason: "cut off $reason",
            );
            expect(_shownOpacity(stopIcon), closeTo(arrived(ms), 0.01), reason: reason);
            expect(tester.getRect(keyboard).left, closeTo(keyboardStart - room * glided(ms), 0.01), reason: reason);
            expect(
              _shownRect(tester: tester, finder: keyboard).width,
              place.width,
              reason: "cut off $reason",
            );
            expect(_shownOpacity(keyboardIcon), 1, reason: reason);
            expect(tester.getCenter(words).dx, closeTo(wordsStart - room / 2 * glided(ms), 0.01), reason: reason);
            if (_shownOpacity(stopIcon) > 0) {
              expect(tester.getRect(keyboard).right, lessThanOrEqualTo(place.left), reason: "still over it $reason");
            }
          }
          expect(_shownOpacity(stopIcon), 1);
        });

        testWidgets("leaves where it is, still a stop button, as the keyboard button glides back, $screen, "
            "$frameMs ms frames", (tester) async {
          setPhone(tester: tester, width: width, textScale: textScale);
          final composer = await _pumpComposer(
            tester: tester,
            voiceCubit: voiceCubit,
            mode: ChatInputMode.voiceFirst,
            isBusy: true,
          );
          final keyboardStart = tester.getRect(keyboard).left;
          final wordsStart = tester.getCenter(words).dx;
          final place = tester.getRect(stop);

          composer.busy.value = false;
          await tester.pump();
          for (var ms = frameMs; ms <= 240; ms += frameMs) {
            await tester.pump(Duration(milliseconds: frameMs));
            final reason = "at $ms ms";
            expect(find.byIcon(TablerRegular.arrow_up), findsNothing, reason: reason);
            expect(tester.getRect(stop), place, reason: reason);
            expect(
              _shownRect(tester: tester, finder: stop).width,
              place.width,
              reason: "cut off $reason",
            );
            expect(_shownOpacity(stopIcon), closeTo(leftBehind(ms), 0.01), reason: reason);
            expect(tester.getRect(keyboard).left, closeTo(keyboardStart + room * glided(ms), 0.01), reason: reason);
            expect(tester.getCenter(words).dx, closeTo(wordsStart + room / 2 * glided(ms), 0.01), reason: reason);
          }
          expect(_shownOpacity(stopIcon), 0);
        });
      }
    }

    testWidgets("takes no touch, focus or screen reader tap until it starts to show", (tester) async {
      final semantics = tester.ensureSemantics();
      final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);
      expect(stopForScreenReader, findsNothing);
      expect(stop.hitTestable(), findsNothing);
      expect(excludesFocus(tester: tester), isTrue);
      final spot = tester.getCenter(stop);

      composer.busy.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 112));
      expect(_shownOpacity(stopIcon), 0);
      expect(stop.hitTestable(), findsNothing);
      expect(stopForScreenReader, findsNothing);
      expect(excludesFocus(tester: tester), isTrue);
      await tester.tapAt(spot);
      await tester.pump();
      expect(composer.aborts, 0, reason: "An unseen stop stopped the work.");

      await tester.pump(const Duration(milliseconds: 32));
      expect(_shownOpacity(stopIcon), greaterThan(0));
      expect(stop.hitTestable(), findsOne);
      expect(excludesFocus(tester: tester), isFalse);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_offersTap(tester.getSemantics(stopIcon)), isTrue);
      await tester.tapAt(spot);
      await tester.pump();
      expect(composer.aborts, 1);
      semantics.dispose();
    });

    testWidgets("takes no touch, focus or screen reader tap from the moment it starts to go", (tester) async {
      final semantics = tester.ensureSemantics();
      final composer = await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.voiceFirst,
        isBusy: true,
      );
      final spot = tester.getCenter(stop);
      expect(stop.hitTestable(), findsOne);
      expect(_offersTap(tester.getSemantics(stopIcon)), isTrue);

      composer.busy.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(_shownOpacity(stopIcon), greaterThan(0.5), reason: "Still mostly visible, and already dead.");
      expect(stop.hitTestable(), findsNothing);
      expect(_offersTap(tester.getSemantics(stopIcon)), isFalse);
      expect(excludesFocus(tester: tester), isTrue);
      await tester.tapAt(spot);
      await tester.pump();
      expect(composer.aborts, 0);

      await tester.pump(const Duration(milliseconds: 300));
      expect(stopForScreenReader, findsNothing, reason: "Nothing to read out once it has gone.");
      expect(composer.aborts, 0);
      semantics.dispose();
    });

    testWidgets("the room it isn't using still takes a hold", (tester) async {
      await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);
      final keyboardRect = tester.getRect(keyboard);

      final gesture = await tester.startGesture(Offset(keyboardRect.left - room / 2, keyboardRect.center.dy));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(waveform, findsOneWidget);
      await gesture.moveTo(abovePill(tester: tester, by: 64));
      await tester.pump();
      await gesture.up();
      await tester.pump();
    });

    for (final (toward, from) in [("back to rest", false), ("back to busy", true)]) {
      testWidgets("work flipping again mid-fade turns everything back without a jump, $toward", (tester) async {
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: ChatInputMode.voiceFirst,
          isBusy: from,
        );
        final atRest = tester.getRect(keyboard).left;
        final wordsAtRest = tester.getCenter(words).dx;

        composer.busy.value = !from;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 64));
        var previousX = tester.getRect(keyboard).left;
        var previousOpacity = _shownOpacity(stopIcon);
        composer.busy.value = from;
        await tester.pump();
        for (var ms = 16; ms <= 240; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          final x = tester.getRect(keyboard).left;
          final opacity = _shownOpacity(stopIcon);
          expect((x - previousX).abs(), lessThan(12), reason: "keyboard jumped at $ms ms");
          expect((opacity - previousOpacity).abs(), lessThan(0.4), reason: "stop jumped at $ms ms");
          previousX = x;
          previousOpacity = opacity;
        }
        expect(previousX, atRest);
        expect(tester.getCenter(words).dx, wordsAtRest);
        expect(previousOpacity, from ? 1 : 0);
      });
    }

    for (final startsBusy in [false, true]) {
      testWidgets("work ${startsBusy ? "ending" : "starting"} mid-hold moves nothing, and both return in place", (
        tester,
      ) async {
        final endsBusy = !startsBusy;
        final composer = await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: ChatInputMode.voiceFirst,
          isBusy: startsBusy,
        );
        final spot = tester.getCenter(startsBusy ? stop : keyboard);
        final keyboardRest = tester.getRect(keyboard).left;
        final keyboardEnd = keyboardRest + (startsBusy ? room : -room);

        final gesture = await hold(tester: tester, mode: ChatInputMode.voiceFirst);
        final waveformRight = tester.getRect(waveform).right;
        composer.busy.value = endsBusy;
        await tester.pump();
        for (var ms = 16; ms <= 288; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.getRect(waveform).right, waveformRight, reason: "the waveform at $ms ms");
          expect(_shownOpacity(keyboardIcon), 0, reason: "keyboard at $ms ms");
          expect(_shownOpacity(stopIcon), 0, reason: "stop at $ms ms");
          expect(keyboard.hitTestable(), findsNothing);
        }
        await tester.tapAt(spot);
        await tester.pump();
        expect(composer.aborts, 0);

        await gesture.moveTo(abovePill(tester: tester, by: 64));
        await tester.pump();
        await gesture.up();
        await tester.pump();
        for (var ms = 16; ms <= 288; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(_shownOpacity(keyboardIcon), closeTo(arrived(ms), 0.01), reason: "keyboard at $ms ms");
          expect(_shownOpacity(stopIcon), closeTo(endsBusy ? arrived(ms) : 0, 0.01), reason: "stop at $ms ms");
          expect(tester.getRect(keyboard).left, keyboardEnd, reason: "keyboard at $ms ms");
        }
        expect(stop.hitTestable(), endsBusy ? findsOne : findsNothing);
      });
    }

    for (final setting in _reducedMotionSettings) {
      testWidgets("${setting.name} keeps its fade and gate, with the keyboard button and the words moving at once", (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.accessibilityFeaturesTestValue = setting.features;
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.voiceFirst);
        final keyboardRest = tester.getRect(keyboard).left;
        final wordsRest = tester.getCenter(words).dx;
        final spot = tester.getCenter(stop);
        double fadeProgress(int ms) => (ms / setting.fadeMs).clamp(0.0, 1.0);

        composer.busy.value = true;
        await tester.pump();
        expect(_shownOpacity(stopIcon), 0);
        expect(stop.hitTestable(), findsNothing, reason: "Back in its place, but nothing shows yet.");
        expect(excludesFocus(tester: tester), isTrue);
        await tester.tapAt(spot);
        expect(composer.aborts, 0, reason: "An unseen stop stopped the work.");
        for (var ms = 16; ms <= 240; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          final t = fadeProgress(ms);
          final shows = t >= 0.6;
          final arrives = Curves.easeOutCubic.transform(t) * const Interval(0.6, 1).transform(t);
          expect(_shownOpacity(stopIcon), closeTo(arrives, 0.01), reason: "arriving, $ms ms");
          expect(stop.hitTestable(), shows ? findsOne : findsNothing, reason: "arriving, $ms ms");
          expect(excludesFocus(tester: tester), !shows, reason: "arriving, $ms ms");
          if (!shows) expect(stopForScreenReader, findsNothing, reason: "arriving, $ms ms");
          expect(tester.getRect(keyboard).left, keyboardRest - room, reason: "arriving, $ms ms");
          expect(tester.getCenter(words).dx, wordsRest - room / 2, reason: "arriving, $ms ms");
        }
        expect(_offersTap(tester.getSemantics(stopIcon)), isTrue);

        composer.busy.value = false;
        await tester.pump();
        expect(stop.hitTestable(), findsNothing, reason: "Dead from the moment it starts to go.");
        expect(_offersTap(tester.getSemantics(stopIcon)), isFalse);
        for (var ms = 16; ms <= 240; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          final t = fadeProgress(ms);
          final leaves = (1 - Curves.easeOutCubic.transform(t)) * (1 - const Interval(0.6, 1).transform(t));
          expect(_shownOpacity(stopIcon), closeTo(leaves, 0.01), reason: "leaving, $ms ms");
          expect(stop.hitTestable(), findsNothing, reason: "leaving, $ms ms");
          expect(tester.getRect(keyboard).left, keyboardRest, reason: "leaving, $ms ms");
          expect(tester.getCenter(words).dx, wordsRest, reason: "leaving, $ms ms");
        }
        semantics.dispose();
      });
    }
  });

  group("a transcription's end clears its words before what rests returns", () {
    const transcribing = VoiceInputState.transcribing(limitReached: false);
    const finishing = VoiceInputState.liveFinishing(words: LiveWords.none);
    const emptyResult = VoiceInputState.completed(
      transcript: "",
      outcome: VoiceDictationOutcome.finished,
      mode: VoiceDictationMode.afterRecording,
    );
    double progress(int ms) => (ms / 220).clamp(0.0, 1.0);
    double leaving(int ms) => 1 - Curves.easeOutCubic.transform(progress(ms));
    double returning(int ms) => const Interval(0.6, 1).transform(progress(ms));

    Future<void> release({
      required WidgetTester tester,
      required ChatInputMode mode,
      required VoiceInputState state,
    }) async {
      final gesture = await hold(tester: tester, mode: mode);
      await gesture.up();
      await tester.pump();
      if (state != transcribing) await emitVoice(tester: tester, state: state);
    }

    Future<void> end({required WidgetTester tester}) async {
      await emitVoice(tester: tester, state: emptyResult);
      await emitVoice(tester: tester, state: const VoiceInputState.idle());
    }

    for (final (name, mode, draft, restingWords) in [
      ("voice-first", ChatInputMode.voiceFirst, "", "Hold to talk"),
      ("voice-first with a draft", ChatInputMode.voiceFirst, "draft words", "Hold to talk more"),
      ("text-first", ChatInputMode.textFirst, "", "Follow up..."),
      ("text-first with a draft", ChatInputMode.textFirst, "draft words", null),
    ]) {
      for (final (label, state) in [("Transcribing...", transcribing), ("Finishing...", finishing)]) {
        for (final frameMs in [8, 16]) {
          testWidgets("$label, $name, $frameMs ms frames", (tester) async {
            await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode, initialText: draft);
            final shown = find.text(label);
            final resting = find.text(restingWords ?? "nothing rests here");

            await release(tester: tester, mode: mode, state: state);
            await tester.pump(const Duration(milliseconds: 300));
            expect(_shownOpacity(shown), 1);
            final place = tester.getCenter(shown);

            await end(tester: tester);
            for (var ms = frameMs; ms <= 240; ms += frameMs) {
              await tester.pump(Duration(milliseconds: frameMs));
              final reason = "at $ms ms";
              expect(_shownOpacity(shown), closeTo(leaving(ms), 0.01), reason: reason);
              if (restingWords != null) {
                expect(_shownOpacity(resting), closeTo(returning(ms), 0.01), reason: reason);
              }
              expect(min(_shownOpacity(shown), _shownOpacity(resting)), lessThan(_visibleOverlap), reason: reason);
              if (shown.evaluate().isNotEmpty) expect(tester.getCenter(shown), place, reason: reason);
            }
            expect(shown, findsNothing);
            if (restingWords != null) expect(_shownOpacity(resting), 1);
          });
        }
      }
    }

    for (final mode in ChatInputMode.values) {
      for (final endMs in [64, 112, 160, 208]) {
        testWidgets("one ending $endMs ms in retraces with no wait, ${mode.name}", (tester) async {
          await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);
          final shown = find.text("Transcribing...");
          final resting = _restingWords(mode: mode);

          await release(tester: tester, mode: mode, state: transcribing);
          for (var ms = 16; ms <= endMs; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          var previous = _shownOpacity(shown);
          await end(tester: tester);
          for (var ms = 16; ms <= 240; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            final words = _shownOpacity(shown);
            final back = _shownOpacity(resting);
            expect(back, closeTo(progress(ms), 0.01), reason: "what rests waited, at $ms ms");
            expect(words, lessThanOrEqualTo(previous), reason: "the words turned round at $ms ms");
            // Once they have shown, the two together never leave the spot bare.
            if (endMs >= 160) expect(max(words, back), greaterThan(_visibleOverlap), reason: "bare at $ms ms");
            previous = words;
          }
          expect(_shownOpacity(resting), 1);
        });
      }

      testWidgets("a release with a trailing control still clears the hint first, ${mode.name}", (tester) async {
        await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          composerHeader: const SizedBox(key: Key("model row"), height: 44),
          composerTrailing: const SizedBox(key: Key("tasks"), width: 44, height: 44),
        );
        final header = find.byKey(const Key("model row"));
        final hint = find.textContaining("Release to");
        final shimmer = find.byType(PregoShimmer);

        await release(tester: tester, mode: mode, state: transcribing);
        for (var ms = 16; ms <= 240; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(_shownOpacity(header), closeTo(returning(ms), 0.01), reason: "header at $ms ms");
          expect(_shownOpacity(shimmer), closeTo(returning(ms), 0.01), reason: "shimmer at $ms ms");
          expect(min(_shownOpacity(hint), _shownOpacity(header)), lessThan(_visibleOverlap), reason: "at $ms ms");
        }
      });

      testWidgets("the tasks pill takes no tap until it shows again after a hold, ${mode.name}", (tester) async {
        var tapped = 0;
        await _pumpComposer(
          tester: tester,
          voiceCubit: voiceCubit,
          mode: mode,
          composerHeader: const SizedBox(key: Key("model row"), height: 44),
          composerTrailing: GestureDetector(
            key: const Key("tasks"),
            behavior: HitTestBehavior.opaque,
            onTap: () => tapped++,
            child: const SizedBox(width: 44, height: 44),
          ),
        );
        final pill = find.byKey(const Key("tasks"));
        await tester.pump(const Duration(milliseconds: 300));
        final center = tester.getCenter(pill);

        await release(tester: tester, mode: mode, state: transcribing);
        await tester.pump(const Duration(milliseconds: 64));
        expect(_shownOpacity(pill), 0);
        await tester.tapAt(center);
        expect(tapped, 0);

        await tester.pump(const Duration(milliseconds: 300));
        expect(_shownOpacity(pill), 1);
        await tester.tapAt(center);
        expect(tapped, 1);
      });

      testWidgets("a failure's Retry shows at once rather than waiting unseen, ${mode.name}", (tester) async {
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);
        final retry = find.text("Retry");
        final shown = find.text("Transcribing...");
        final resting = _restingWords(mode: mode);

        await release(tester: tester, mode: mode, state: transcribing);
        await tester.pump(const Duration(milliseconds: 300));
        await emitVoice(
          tester: tester,
          state: VoiceInputState.retryPending(error: VoiceTranscriptionError.networkError(innerError: null)),
        );
        for (var ms = 16; ms <= 240; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(_shownOpacity(retry), closeTo(progress(ms), 0.01), reason: "Retry at $ms ms");
          expect(min(_shownOpacity(shown), _shownOpacity(resting)), lessThan(_visibleOverlap), reason: "at $ms ms");
        }
      });

      testWidgets("a press after words landed in the box still dissolves, ${mode.name}", (tester) async {
        await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);
        final gesture = await hold(tester: tester, mode: mode);
        await slideOntoPencil(tester: tester, gesture: gesture);
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await complete(tester: tester, transcript: "spoken words", outcome: VoiceDictationOutcome.finished);
        expect(find.text("spoken words"), findsOneWidget);

        final again = await tester.startGesture(tester.getCenter(_holdTarget(mode: mode)));
        await tester.pump();
        final dots = find.byType(PregoVoiceWaveform);
        for (var ms = 16; ms <= 208; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(_shownOpacity(dots), closeTo(progress(ms), 0.01), reason: "dots at $ms ms");
        }
        await again.moveTo(abovePill(tester: tester, by: 64));
        await tester.pump();
        await again.up();
        await tester.pump();
      });

      for (final setting in _reducedMotionSettings) {
        testWidgets("${setting.name} keeps the fades in order, ${mode.name}", (tester) async {
          tester.platformDispatcher.accessibilityFeaturesTestValue = setting.features;
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
          await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: mode);
          final shimmer = find.byType(PregoShimmer);
          final resting = _restingWords(mode: mode);

          await release(tester: tester, mode: mode, state: transcribing);
          await tester.pump(const Duration(milliseconds: 300));
          await end(tester: tester);
          for (var ms = 16; ms <= 240; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            final t = (ms / setting.fadeMs).clamp(0.0, 1.0);
            final leaving = 1 - Curves.easeOutCubic.transform(t);
            final returning = const Interval(0.6, 1).transform(t);
            expect(_shownOpacity(shimmer), closeTo(leaving, 0.01), reason: "words at $ms ms");
            expect(_shownOpacity(resting), closeTo(returning, 0.01), reason: "resting at $ms ms");
          }
          expect(find.text("Transcribing..."), findsNothing);
        });
      }
    }
  });

  group("the primary action's send and stop", () {
    final stop = find.widgetWithIcon(PregoButtonsSolid, TablerSolid.player_stop);
    final send = find.widgetWithIcon(PregoButtonsSolid, TablerRegular.arrow_up);
    final box = find.byType(EditableText);
    const draft = "draft words";
    const touchPlatforms = TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS});

    double arrived(int ms) => Curves.easeOutCubic.transform((ms / 220).clamp(0.0, 1.0));

    double stopOpacity({required WidgetTester tester}) =>
        tester.widget<Opacity>(find.ancestor(of: stop, matching: find.byType(Opacity)).first).opacity;

    Future<_Composer> pumpBusyWithDraft({
      required WidgetTester tester,
      ChatInputMode mode = ChatInputMode.textFirst,
      ComposerPresentation presentation = ComposerPresentation.touch,
    }) async {
      final composer = await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: mode,
        presentation: presentation,
        initialText: draft,
        isBusy: true,
      );
      expect(send, findsOneWidget);
      return composer;
    }

    Future<_Composer> pumpBusyWithEmptyBox({
      required WidgetTester tester,
      ChatInputMode mode = ChatInputMode.textFirst,
      ComposerPresentation presentation = ComposerPresentation.touch,
    }) async {
      final composer = await pumpBusyWithDraft(tester: tester, mode: mode, presentation: presentation);
      await tester.enterText(box, "");
      await tester.pumpAndSettle();
      expect(stop, findsOneWidget);
      return composer;
    }

    /// Stop fades over a send that holds at full strength, in the same spot, on
    /// every frame: never both faint, never a one-frame swap.
    Future<void> expectDissolve({
      required WidgetTester tester,
      required bool stopArrives,
      required bool sendEnabled,
      int frameMs = 16,
    }) async {
      await tester.pump();
      final spot = tester.getRect(stop);
      expect(spot.size, const Size(44, 44));
      for (var ms = frameMs; ms < 220; ms += frameMs) {
        await tester.pump(Duration(milliseconds: frameMs));
        final reason = "at $ms ms";
        final shown = arrived(ms);
        expect(stopOpacity(tester: tester), closeTo(stopArrives ? shown : 1 - shown, 0.01), reason: reason);
        expect(send, findsOneWidget, reason: reason);
        expect(stop, findsOneWidget, reason: reason);
        expect(tester.getRect(send), spot, reason: reason);
        expect(tester.getRect(stop), spot, reason: reason);
        expect(tester.widget<PregoButtonsSolid>(send).onPressed != null, sendEnabled, reason: "send's look $reason");
      }
      await tester.pump(const Duration(milliseconds: 32));
      expect(stop, stopArrives ? findsOneWidget : findsNothing);
      expect(send, stopArrives ? findsNothing : findsOneWidget);
    }

    for (final (surface, mode, presentation) in [
      ("text-first", ChatInputMode.textFirst, ComposerPresentation.touch),
      ("voice-first", ChatInputMode.voiceFirst, ComposerPresentation.touch),
      ("a pointer shell", ChatInputMode.textFirst, ComposerPresentation.pointer),
    ]) {
      for (final frameMs in [8, 16]) {
        testWidgets("dissolve as typing clears and returns, $surface, $frameMs ms frames", (tester) async {
          await pumpBusyWithDraft(tester: tester, mode: mode, presentation: presentation);

          await tester.enterText(box, "");
          await expectDissolve(tester: tester, stopArrives: true, sendEnabled: true, frameMs: frameMs);
          await tester.pumpAndSettle();

          await tester.enterText(box, "a");
          await expectDissolve(tester: tester, stopArrives: false, sendEnabled: true, frameMs: frameMs);
        });
      }

      testWidgets("a tap goes nowhere until the current button shows, $surface", (tester) async {
        final composer = await pumpBusyWithDraft(tester: tester, mode: mode, presentation: presentation);
        final spot = tester.getCenter(send);

        Future<void> tapThroughTheFade({required void Function() expectNothingYet}) async {
          await tester.pump();
          for (var ms = 16; ms <= 128; ms += 16) {
            await tester.tapAt(spot);
            await tester.pump(const Duration(milliseconds: 16));
            expectNothingYet();
          }
          await tester.pump(const Duration(milliseconds: 16));
          await tester.tapAt(spot);
          await tester.pump();
        }

        await tester.enterText(box, "");
        await tapThroughTheFade(expectNothingYet: () => expect(composer.aborts, 0));
        expect(composer.aborts, 1, reason: "Stop takes a tap once it shows.");
        expect(composer.sent, isEmpty);
        await tester.pumpAndSettle();

        await tester.enterText(box, "typed");
        await tapThroughTheFade(expectNothingYet: () => expect(composer.sent, isEmpty));
        expect(composer.sent, [(text: "typed", command: null)], reason: "Send takes a tap once it shows.");
        expect(composer.aborts, 1);
        verifyNever(voiceCubit.startRecording);
      }, variant: touchPlatforms);

      testWidgets("the second tap of a double tap on send stops nothing, $surface", (tester) async {
        final composer = await pumpBusyWithDraft(tester: tester, mode: mode, presentation: presentation);
        final spot = tester.getCenter(send);

        await tester.tapAt(spot);
        await tester.pump();
        expect(composer.sent, [(text: draft, command: null)]);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tapAt(spot);
        await tester.pumpAndSettle();

        expect(composer.aborts, 0);
        expect(composer.sent, hasLength(1));
      }, variant: touchPlatforms);

      testWidgets("a press lifted after its button left does nothing, $surface", (tester) async {
        final composer = await pumpBusyWithDraft(tester: tester, mode: mode, presentation: presentation);

        final onSend = await tester.startGesture(tester.getCenter(send));
        await tester.pump();
        await tester.enterText(box, "");
        await tester.pump();
        await onSend.up();
        await tester.pumpAndSettle();
        expect(composer.aborts, 0, reason: "A press on send never stops work.");
        expect(composer.sent, isEmpty, reason: "Nor does it send, once send has gone.");

        final onStop = await tester.startGesture(tester.getCenter(stop));
        await tester.pump();
        await tester.enterText(box, "typed");
        await tester.pump();
        await onStop.up();
        await tester.pumpAndSettle();
        expect(composer.sent, isEmpty, reason: "A press on stop never sends.");
        expect(composer.aborts, 0);
      }, variant: touchPlatforms);
    }

    testWidgets("work starting and ending on an empty box dissolves without greying or brightening send", (
      tester,
    ) async {
      final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.textFirst);
      expect(find.byType(EditableText), findsNothing, reason: "The resting pill.");

      composer.busy.value = true;
      await expectDissolve(tester: tester, stopArrives: true, sendEnabled: false);
      await tester.pumpAndSettle();

      composer.busy.value = false;
      await expectDissolve(tester: tester, stopArrives: false, sendEnabled: false);
    });

    group("send's disabled and enabled looks", () {
      /// The button itself; while the looks dissolve, the disabled one sits first, under it.
      final button = send.last;
      final disabledLook = send.first;

      double enabledShown({required WidgetTester tester}) =>
          tester.widget<Opacity>(find.ancestor(of: button, matching: find.byType(Opacity)).first).opacity;

      Color fill({required WidgetTester tester, required Finder look}) {
        final boxes = tester.widgetList<DecoratedBox>(find.descendant(of: look, matching: find.byType(DecoratedBox)));
        final decorations = boxes.map((box) => box.decoration).whereType<BoxDecoration>();
        return decorations.map((decoration) => decoration.color).nonNulls.first;
      }

      Matcher sendNode({required bool enabled}) =>
          isSemantics(label: "Send", isButton: true, hasEnabledState: true, isEnabled: enabled, hasTapAction: enabled);

      Future<_Composer> pumpTypingWithEmptyBox({required WidgetTester tester}) async {
        final composer = await _pumpComposer(tester: tester, voiceCubit: voiceCubit, mode: ChatInputMode.textFirst);
        await tester.tap(find.text("Follow up..."));
        await tester.pumpAndSettle();
        expect(tester.widget<PregoButtonsSolid>(send).onPressed, isNull);
        return composer;
      }

      Future<_Composer> pumpTypingWithDraft({required WidgetTester tester}) async {
        final composer = await pumpTypingWithEmptyBox(tester: tester);
        await tester.enterText(box, draft);
        await tester.pumpAndSettle();
        expect(tester.widget<PregoButtonsSolid>(send).onPressed, isNotNull);
        return composer;
      }

      /// One dissolve per frame, the enabled look over a disabled one at full strength:
      /// one node with the current state, the same button, the same spot, and the blended
      /// colour moving one way.
      Future<void> expectLooksDissolve({required WidgetTester tester, required bool enabling}) async {
        final state = tester.state(button);
        final spot = tester.getRect(button);
        await tester.enterText(box, enabling ? "a" : "");
        await tester.pump();
        expect(enabledShown(tester: tester), enabling ? 0 : 1, reason: "Nothing moves on the frame of the change.");
        final disabledFill = fill(tester: tester, look: disabledLook);
        final enabledFill = fill(tester: tester, look: button);
        expect(disabledFill, isNot(enabledFill));
        var previous = Color.lerp(disabledFill, enabledFill, enabledShown(tester: tester));
        for (var ms = 16; ms <= 208; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          final reason = "at $ms ms";
          final shown = enabling ? arrived(ms) : 1 - arrived(ms);
          expect(enabledShown(tester: tester), closeTo(shown, 0.01), reason: reason);
          expect(send, findsNWidgets(2), reason: reason);
          expect(tester.widget<PregoButtonsSolid>(disabledLook).onPressed, isNull, reason: reason);
          expect(tester.widget<PregoButtonsSolid>(button).onPressed, isNotNull, reason: "The enabled look, $reason");
          expect(
            find.ancestor(of: disabledLook, matching: find.byType(Opacity)),
            findsNothing,
            reason: "The disabled look stays at full strength, so the spot never goes faint, $reason",
          );
          expect(tester.getRect(disabledLook), spot, reason: reason);
          expect(tester.getRect(button), spot, reason: reason);
          expect(tester.state(button), same(state), reason: reason);
          expect(find.semantics.byLabel("Send"), findsOne, reason: reason);
          expect(tester.getSemantics(button), sendNode(enabled: enabling), reason: reason);

          final blended = Color.lerp(disabledFill, enabledFill, enabledShown(tester: tester));
          expect(
            blended?.r ?? 0,
            enabling ? lessThan(previous?.r ?? 0) : greaterThan(previous?.r ?? 0),
            reason: "The colour moves one way, $reason",
          );
          previous = blended;
        }
        await tester.pump(const Duration(milliseconds: 16));
        expect(send, findsOneWidget, reason: "Settled, send is one button again.");
        expect(tester.state(send), same(state));
        expect(enabledShown(tester: tester), 1, reason: "Settled, its own look shows whole.");
        expect(tester.widget<PregoButtonsSolid>(send).onPressed != null, enabling);
        expect(find.semantics.byLabel("Send"), findsOne);
        expect(tester.getSemantics(send), sendNode(enabled: enabling));
      }

      testWidgets("a disabled send keeps its tooltip", (tester) async {
        await pumpTypingWithEmptyBox(tester: tester);
        await tester.longPress(send);
        await tester.pump();
        expect(find.text("Send"), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
      });

      testWidgets("dissolve per frame as typing starts and the box empties", (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpTypingWithEmptyBox(tester: tester);
        await expectLooksDissolve(tester: tester, enabling: true);
        await expectLooksDissolve(tester: tester, enabling: false);
        expect(stop, findsNothing);
        semantics.dispose();
      });

      testWidgets("a tap sends from the first enabled frame, and a disabled send never sends", (tester) async {
        final semantics = tester.ensureSemantics();
        final composer = await pumpTypingWithEmptyBox(tester: tester);
        final spot = tester.getCenter(send);

        await tester.tapAt(spot);
        await tester.pump();
        expect(composer.sent, isEmpty, reason: "Disabled at rest.");

        await tester.enterText(box, "typed");
        await tester.pump();
        expect(enabledShown(tester: tester), 0, reason: "The very first frame of the change.");
        expect(tester.getSemantics(button), sendNode(enabled: true));
        await tester.tapAt(spot);
        await tester.pump();
        expect(composer.sent, [(text: "typed", command: null)]);

        await tester.pumpAndSettle();
        await tester.enterText(box, "more");
        await tester.pumpAndSettle();
        await tester.enterText(box, "");
        await tester.pump();
        expect(enabledShown(tester: tester), 1, reason: "Still in the enabled look on the frame it disables.");
        expect(tester.getSemantics(button), sendNode(enabled: false));
        await tester.tapAt(spot);
        await tester.pump(const Duration(milliseconds: 16));
        expect(enabledShown(tester: tester), lessThan(1));
        await tester.tapAt(spot);
        await tester.pump();
        await tester.pumpAndSettle();
        await tester.tapAt(spot);
        await tester.pump();
        expect(composer.sent, hasLength(1), reason: "Disabled through the fade and at rest.");
        semantics.dispose();
      }, variant: touchPlatforms);

      for (final (name, flips) in [
        ("once midway", const [96]),
        ("three times", const [48, 96, 144]),
        ("early and late", const [16, 208]),
      ]) {
        testWidgets("turned back $name retraces with no restart", (tester) async {
          await pumpTypingWithEmptyBox(tester: tester);
          final state = tester.state(send);
          var enabled = true;
          await tester.enterText(box, "a");
          await tester.pump();
          var previous = enabledShown(tester: tester);
          for (var ms = 16; ms <= 480; ms += 16) {
            final flipped = flips.contains(ms);
            if (flipped) {
              enabled = !enabled;
              await tester.enterText(box, enabled ? "a" : "");
            }
            await tester.pump(const Duration(milliseconds: 16));
            final reason = "at $ms ms";
            expect(tester.state(button), same(state), reason: reason);
            final now = enabledShown(tester: tester);
            if (send.evaluate().length == 1) {
              expect(now, 1, reason: "Settled, $reason");
              previous = enabled ? 1 : 0;
              continue;
            }
            expect(send, findsNWidgets(2), reason: reason);
            // The frame of a flip ticks once more before the build turns it back.
            if (!flipped) {
              expect(now, enabled ? greaterThanOrEqualTo(previous) : lessThanOrEqualTo(previous), reason: reason);
            }
            // Never faster than a fade's own first frame: no restart from either end.
            expect((now - previous).abs(), lessThanOrEqualTo(arrived(16) + 0.01), reason: reason);
            previous = now;
          }
          expect(send, findsOneWidget);
          expect(tester.widget<PregoButtonsSolid>(send).onPressed != null, enabled);
        });
      }

      group("a press", () {
        double scale({required WidgetTester tester}) => tester
            .widget<Transform>(find.descendant(of: button, matching: find.byType(Transform)).first)
            .transform
            .getMaxScaleOnAxis();

        /// Pressed well short of the tooltip's long press, which would take the gesture.
        Future<TestGesture> holdSend({required WidgetTester tester}) async {
          final press = await tester.startGesture(tester.getCenter(button));
          await tester.pump();
          await tester.pump(kPressTimeout);
          await tester.pump(const Duration(milliseconds: 100));
          expect(scale(tester: tester), greaterThan(1.05));
          return press;
        }

        const iOS = TargetPlatformVariant({TargetPlatform.iOS});

        testWidgets("keeps its scale as send disables, and lifted then sends nothing", (tester) async {
          final composer = await pumpTypingWithDraft(tester: tester);
          final state = tester.state(button);
          final press = await holdSend(tester: tester);

          await tester.enterText(box, "");
          await tester.pump();
          for (var ms = 16; ms <= 208; ms += 16) {
            await tester.pump(const Duration(milliseconds: 16));
            // A cancelled press would be back near 1 well inside its 150 ms release.
            expect(scale(tester: tester), greaterThan(1.05), reason: "at $ms ms");
            expect(tester.state(button), same(state), reason: "at $ms ms");
          }
          await press.up();
          await tester.pumpAndSettle();
          expect(composer.sent, isEmpty);
          expect(tester.state(send), same(state));
        }, variant: iOS);

        testWidgets("turned back midway carries on, and lifted then sends", (tester) async {
          final composer = await pumpTypingWithDraft(tester: tester);
          final state = tester.state(button);
          final press = await holdSend(tester: tester);

          await tester.enterText(box, "");
          await tester.pump(const Duration(milliseconds: 96));
          await tester.enterText(box, "typed");
          await tester.pump();
          expect(scale(tester: tester), greaterThan(1.05));
          expect(tester.state(button), same(state));

          await press.up();
          await tester.pump();
          expect(composer.sent, [(text: "typed", command: null)]);
          await tester.pumpAndSettle();
        }, variant: iOS);

        testWidgets("its pulse after a send has run out by the time the disabled look takes over", (tester) async {
          final composer = await pumpTypingWithDraft(tester: tester);

          await tester.tap(button);
          await tester.pump();
          expect(composer.sent, [(text: draft, command: null)]);
          var ms = 0;
          while (send.evaluate().length > 1) {
            await tester.pump(const Duration(milliseconds: 16));
            ms += 16;
          }
          expect(ms, lessThanOrEqualTo(224));
          expect(scale(tester: tester), closeTo(1, 0.01), reason: "No visible jump as the look settles.");
          await tester.pumpAndSettle();
        }, variant: iOS);
      });

      testWidgets("a send fading out under an arriving stop carries on with no restart", (tester) async {
        final composer = await pumpTypingWithDraft(tester: tester);

        await tester.tap(button);
        await tester.pump();
        expect(composer.sent, hasLength(1));
        await tester.pump(const Duration(milliseconds: 48));
        var previous = enabledShown(tester: tester);
        expect(previous, closeTo(1 - arrived(48), 0.05));

        composer.busy.value = true;
        await tester.pump();
        expect(stop, findsOneWidget);
        expect(find.semantics.byLabel("Send"), findsNothing);
        for (var ms = 16; ms <= 144; ms += 16) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(enabledShown(tester: tester), lessThan(previous), reason: "at $ms ms");
          previous = enabledShown(tester: tester);
          expect(stopOpacity(tester: tester), closeTo(arrived(ms), 0.01), reason: "at $ms ms");
        }
        await tester.pumpAndSettle();
        expect(send, findsNothing);
        expect(stop, findsOneWidget);
      });

      for (final setting in _reducedMotionSettings) {
        testWidgets("${setting.name} keeps the dissolve", (tester) async {
          tester.platformDispatcher.accessibilityFeaturesTestValue = setting.features;
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
          await pumpTypingWithEmptyBox(tester: tester);

          await tester.enterText(box, "a");
          await tester.pump();
          final frameMs = setting.fadeMs < 220 ? 1 : 16;
          for (var ms = frameMs; ms < setting.fadeMs; ms += frameMs) {
            await tester.pump(Duration(milliseconds: frameMs));
            final shown = Curves.easeOutCubic.transform(ms / setting.fadeMs);
            expect(enabledShown(tester: tester), closeTo(shown, 0.01), reason: "at $ms ms");
          }
          await tester.pumpAndSettle();
          expect(send, findsOneWidget);
        });
      }
    });

    for (final (name, flips) in [
      ("once midway", const [112]),
      ("three times", const [48, 96, 144]),
      ("early and late", const [16, 208]),
    ]) {
      for (final typing in [false, true]) {
        testWidgets("turned back $name, by ${typing ? "typing" : "busy"}, retraces with one copy of each", (
          tester,
        ) async {
          final composer = typing
              ? await pumpBusyWithEmptyBox(tester: tester)
              : await _pumpComposer(
                  tester: tester,
                  voiceCubit: voiceCubit,
                  mode: ChatInputMode.textFirst,
                  isBusy: true,
                );
          var stopCurrent = true;
          Future<void> flip() async {
            stopCurrent = !stopCurrent;
            if (typing) {
              await tester.enterText(box, stopCurrent ? "" : "a");
            } else {
              composer.busy.value = stopCurrent;
            }
          }

          await flip();
          await tester.pump();
          var previous = stopOpacity(tester: tester);
          for (var ms = 16; ms <= 480; ms += 16) {
            if (flips.contains(ms)) await flip();
            await tester.pump(const Duration(milliseconds: 16));
            final reason = "at $ms ms";
            expect(tester.takeException(), isNull, reason: reason);
            expect(stop.evaluate().length, lessThanOrEqualTo(1), reason: reason);
            expect(send.evaluate().length, lessThanOrEqualTo(1), reason: reason);
            if (stop.evaluate().isEmpty) {
              expect(send, findsOneWidget, reason: reason);
              previous = 0;
              continue;
            }
            final now = stopOpacity(tester: tester);
            // Never faster than a fade's own first frame: no restart from nothing.
            expect((now - previous).abs(), lessThanOrEqualTo(arrived(16) + 0.01), reason: reason);
            if (now < 1) expect(send, findsOneWidget, reason: "nothing behind the fading stop $reason");
            previous = now;
          }
          expect(stop, stopCurrent ? findsOneWidget : findsNothing);
          expect(send, stopCurrent ? findsNothing : findsOneWidget);
        });
      }
    }

    testWidgets("a screen reader sees only the current button, and neither takes focus early", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpBusyWithDraft(tester: tester);
      final sendFocus = Focus.of(tester.element(find.descendant(of: send, matching: find.byType(Icon))));

      await tester.enterText(box, "");
      await tester.pump();
      expect(find.semantics.byLabel("Send"), findsNothing, reason: "From the frame of the swap.");
      expect(find.semantics.byLabel("Stop"), findsOne, reason: "From the frame of the swap.");
      expect(sendFocus.canRequestFocus, isFalse, reason: "From the frame of the swap.");
      for (var ms = 16; ms <= 128; ms += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        final reason = "at $ms ms";
        expect(find.semantics.byLabel("Send"), findsNothing, reason: reason);
        expect(find.semantics.byLabel("Stop"), findsOne, reason: reason);
        expect(_offersTap(find.semantics.byLabel("Stop").evaluate().single), isFalse, reason: reason);
        expect(sendFocus.canRequestFocus, isFalse, reason: reason);
        expect(
          Focus.of(tester.element(find.descendant(of: stop, matching: find.byType(Icon)))).canRequestFocus,
          isFalse,
          reason: reason,
        );
      }
      await tester.pump(const Duration(milliseconds: 16));
      expect(_offersTap(find.semantics.byLabel("Stop").evaluate().single), isTrue);
      expect(Focus.of(tester.element(find.descendant(of: stop, matching: find.byType(Icon)))).canRequestFocus, isTrue);
      await tester.pumpAndSettle();

      await tester.enterText(box, "a");
      await tester.pump();
      expect(find.semantics.byLabel("Stop"), findsNothing, reason: "From the frame of the swap.");
      expect(find.semantics.byLabel("Send"), findsOne);
      semantics.dispose();
    });

    testWidgets("a press's scale carries on through the swap", (tester) async {
      await pumpBusyWithDraft(tester: tester);
      double scale() => tester
          .widget<Transform>(find.descendant(of: send, matching: find.byType(Transform)).first)
          .transform
          .getMaxScaleOnAxis();

      final press = await tester.startGesture(tester.getCenter(send));
      await tester.pump();
      await tester.pump(kPressTimeout);
      await tester.pump(const Duration(milliseconds: 100));
      final pressed = scale();
      expect(pressed, greaterThan(1));

      await tester.enterText(box, "");
      await tester.pump();
      expect(scale(), closeTo(pressed, 0.02), reason: "Send holds its press as it is covered.");
      await press.up();
      await tester.pumpAndSettle();
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

    testWidgets("reduced motion keeps the fade", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpBusyWithDraft(tester: tester);

      await tester.enterText(box, "");
      await expectDissolve(tester: tester, stopArrives: true, sendEnabled: true);
    });

    testWidgets("a press on voice-first's resting stop lifted after work ended stops nothing", (tester) async {
      final composer = await _pumpComposer(
        tester: tester,
        voiceCubit: voiceCubit,
        mode: ChatInputMode.voiceFirst,
        isBusy: true,
      );

      final press = await tester.startGesture(tester.getCenter(stop));
      await tester.pump();
      composer.busy.value = false;
      await tester.pump();
      await press.up();
      await tester.pumpAndSettle();

      expect(composer.aborts, 0);
    });
  });
}

/// The settings that ask for reduced motion, and how long a 220 ms fade then
/// takes: iOS's Reduce Motion only tells the app, while Android's Remove
/// animations also runs the framework's animation controllers at 5%.
const _reducedMotionSettings = [
  (name: "iOS Reduce Motion", features: FakeAccessibilityFeatures(reduceMotion: true), fadeMs: 220),
  (name: "Android Remove animations", features: FakeAccessibilityFeatures(disableAnimations: true), fadeMs: 11),
];

/// Whether a screen reader can tap [node] or, as with a button in its tooltip, a node under it.
bool _offersTap(SemanticsNode node) {
  if (node.getSemanticsData().hasAction(SemanticsAction.tap)) return true;
  var found = false;
  node.visitChildren((child) {
    found = _offersTap(child);
    return !found;
  });
  return found;
}

/// What of [finder] shows once the clipping ancestors have had their way.
Rect _shownRect({required WidgetTester tester, required Finder finder}) {
  var shown = tester.getRect(finder);
  RenderObject? render = finder.evaluate().first.renderObject?.parent;
  while (render != null) {
    final clips = render is RenderClipRect || (render is RenderAnimatedSize && render.clipBehavior != Clip.none);
    if (clips && render is RenderBox) shown = shown.intersect(render.localToGlobal(Offset.zero) & render.size);
    render = render.parent;
  }
  return shown;
}

/// The rest of the composer's chrome differs by mode; the hold starts on the
/// pill in voice-first and on the mic in text-first.
Finder _holdTarget({required ChatInputMode mode}) => switch (mode) {
  ChatInputMode.voiceFirst => find.textContaining("Hold to talk"),
  ChatInputMode.textFirst => find.byIcon(TablerRegular.microphone),
};

/// The words at rest where the waveform shows during a hold.
Finder _restingWords({required ChatInputMode mode}) => switch (mode) {
  ChatInputMode.voiceFirst => find.textContaining("Hold to talk"),
  ChatInputMode.textFirst => find.text("Follow up..."),
};

/// How opaque [finder] looks on screen, across every copy of it still fading.
double _shownOpacity(Finder finder) {
  var hidden = 1.0;
  for (final element in finder.evaluate()) {
    var opacity = 1.0;
    RenderObject? render = element.renderObject;
    while (render != null) {
      if (render is RenderAnimatedOpacity) opacity *= render.opacity.value;
      render = render.parent;
    }
    hidden *= 1 - opacity;
  }
  return 1 - hidden;
}

Future<_Composer> _pumpComposer({
  required WidgetTester tester,
  required VoiceInputCubit voiceCubit,
  required ChatInputMode mode,
  String initialText = "",
  bool canSend = true,
  CommandInfo? stagedCommand,
  Widget? composerHeader,
  Widget? composerTrailing,
  bool isBusy = false,
  ComposerPresentation presentation = ComposerPresentation.touch,
  bool attachmentsSupported = false,

  /// When given, the composer stands in a [ComposerOrNotice] showing this.
  ValueNotifier<Widget?>? notice,
}) async {
  final composer = _Composer()..busy.value = isBusy;
  addTearDown(composer.busy.dispose);
  final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.emphasized);
  addTearDown(surfaceStyle.dispose);
  final attachmentDispatcher = composerAttachmentDispatcherForTest(
    filePicker: const NoOpComposerFilePicker(),
    downscaleBuilder: const ComposerImageDownscaleBuilder(),
    bridgeIsLocal: false,
  );
  final imageClipboard = _NoOpImageClipboard();
  Widget placed({required Widget composer}) => switch (notice) {
    null => composer,
    final notice => ValueListenableBuilder<Widget?>(
      valueListenable: notice,
      builder: (_, shown, _) => ComposerOrNotice(notice: shown, composer: composer, alignment: Alignment.bottomCenter),
    ),
  };

  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => SentBubbleLanding(child: child ?? const SizedBox.shrink()),
      home: BlocProvider<VoiceInputCubit>.value(
        value: voiceCubit,
        child: ComposerPresentationScope(
          voiceSupport: ComposerVoiceSupport.supported,
          inputMode: mode,
          isKeyboardVisible: false,
          sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
          presentation: presentation,
          attachmentDispatcher: () => attachmentDispatcher,
          imageClipboard: () => imageClipboard,
          fileClipboard: null,
          droppedPaths: null,
          attachKind: ComposerAttachKind.photosAndFiles,
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: placed(
                composer: ValueListenableBuilder<bool>(
                  valueListenable: composer.busy,
                  builder: (_, busy, _) => PromptInput(
                    initialSelection: null,
                    onBusyChanged: null,
                    onSelectionChanged: null,
                    isBusy: busy,
                    hasMessages: true,
                    canSend: canSend,
                    lockedNote: null,
                    submitAction: null,
                    onSend: ({required draft, required command, required attachments}) {
                      composer.sent.add((text: draft.text, command: command?.name));
                    },
                    onVoiceTranscriptionFinished: ({required finish, required mode}) {
                      composer.finishes.add(finish);
                      composer.modes.add(mode);
                    },
                    onDraftChanged: (_) {},
                    onDraftCleared: () {},
                    onAbort: () => composer.aborts++,
                    surfaceStyleController: surfaceStyle,
                    sideQuestion: null,
                    composerHeader: composerHeader,
                    composerTrailing: composerTrailing,
                    availableCommands: const [],
                    stagedCommand: stagedCommand,
                    onCommandSelected: (_) {},
                    onCommandCleared: () => composer.commandsCleared++,
                    attachmentsSupported: attachmentsSupported,
                    fileUploadsSupported: false,
                    draftIdentity: "touch-voice-test",
                    restorationKey: null,
                    initialDraft: ComposerDraft.typed(text: initialText),
                    initialAttachments: const [],
                    onAttachmentsChanged: null,
                    autofocus: false,
                    onInitialAttachmentsConsumed: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return composer;
}

class _NoOpImageClipboard() implements ImageClipboard {
  @override
  Future<Uint8List?> readImage() async => null;

  @override
  Future<void> writeImage({required Uint8List bytes}) async {}
}
