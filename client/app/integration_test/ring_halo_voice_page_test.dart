// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Renders the ring-halo-voice review clips on a headless simulator, with
// fixture data only: the real `SesoriOpening`, twice on one screen from the
// same clock. Above, today's ring, which never speaks: its lines arrive as
// finished text, so nothing streams. Below, the proposal: the same lines
// stream in, and the ring speaks until 500 ms after the last part.
//
// The script repeats every [_loop]; a wrapper records the simulator
// between SESORI_REC_START and SESORI_REC_STOP and cuts one whole loop.
import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockRepository() extends Mock implements SesoriOpeningRepository;

enum _Variant(final String name, final Brightness brightness, final bool reduced) {
  light("light", Brightness.light, false),
  dark("dark", Brightness.dark, false),
  reducedLight("reduced-light", Brightness.light, true),
  reducedDark("reduced-dark", Brightness.dark, true),
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets("ring halo voice clips", (tester) async {
    final repository = _MockRepository();
    when(() => repository.isDone(sessionId: any(named: "sessionId"))).thenAnswer((_) async => false);
    when(() => repository.markDone(sessionId: any(named: "sessionId"))).thenAnswer((_) async {});
    _mark(line: "SESORI_SIZE: ${tester.view.physicalSize} @${tester.view.devicePixelRatio} ${tester.view.padding}");
    for (final variant in _Variant.values) {
      _mark(line: "SESORI_APPEARANCE: ${variant.brightness.name}");
      await _hold(seconds: 1.5);
      await tester.pumpWidget(_Compare(key: UniqueKey(), variant: variant, repository: repository));
      await _hold(seconds: 1);
      _mark(line: "SESORI_REC_START: ${variant.name}");
      await _hold(seconds: _loop.inMilliseconds / 1000 * 2 + 1.5);
      _mark(line: "SESORI_REC_STOP: ${variant.name}");
      await _hold(seconds: 1.5);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}

void _mark({required String line}) {
  // ignore: avoid_print, the wrapper script reads these markers
  print(line);
}

Future<void> _hold({required double seconds}) => Future<void>.delayed(Duration(milliseconds: (seconds * 1000).round()));

/// One beat of the script: from [at] into the loop, Sesori has written [text]
/// (still streaming unless [done]), and the caption reads [caption].
class const _Beat({
  required final Duration at,
  required final String text,
  required final bool done,
  required final String caption,
});

/// Sesori's first words, streamed a word at a time with two pauses: one
/// shorter than the hold, one longer.
const _loop = Duration(seconds: 9);
const _wordGap = Duration(milliseconds: 95);

const _a = "Hi, I'm Sesori. I work from your computer, with the tools you already use.";
const _b = " Claude Code and Codex are ready on Studio Mac.";
const _c = "\n\nWant a quick recap of where you left off?";

List<_Beat> _scriptBeats() {
  final beats = <_Beat>[const _Beat(at: Duration.zero, text: "", done: false, caption: "Resting")];
  final text = StringBuffer();
  void stream({required Duration from, required String words, required String caption}) {
    final parts = RegExp(r"\s*\S+").allMatches(words).map((match) => match.group(0) ?? "").toList();
    for (final (index, part) in parts.indexed) {
      text.write(part);
      beats.add(_Beat(at: from + _wordGap * index, text: text.toString(), done: false, caption: caption));
    }
  }

  stream(from: const Duration(milliseconds: 600), words: _a, caption: "Streaming");
  // The last word of _a lands at 0.6 + 14 * 0.095 = 1.93 s.
  beats.add(_Beat(at: const Duration(milliseconds: 2030), text: text.toString(), done: false, caption: "Pause 350 ms"));
  stream(from: const Duration(milliseconds: 2280), words: _b, caption: "Streaming");
  // The last word of _b lands at 2.28 + 8 * 0.095 = 3.04 s.
  beats.add(_Beat(at: const Duration(milliseconds: 3140), text: text.toString(), done: false, caption: "Pause 1.6 s"));
  stream(from: const Duration(milliseconds: 4640), words: _c, caption: "Streaming");
  // The last word of _c lands at 4.64 + 8 * 0.095 = 5.40 s.
  beats.add(_Beat(at: const Duration(milliseconds: 5500), text: text.toString(), done: true, caption: "Done"));
  return beats;
}

/// Today's opening above the proposal's, both driven by one script clock.
class const _Compare({super.key, required final _Variant variant, required final SesoriOpeningRepository repository})
    extends StatefulWidget {
  @override
  State<_Compare> createState() => _CompareState();
}

class _CompareState() extends State<_Compare> {
  final _beats = _scriptBeats();
  final _timers = <Timer>[];
  late Timer _repeat;
  int _cycle = 0;
  _Beat _beat = const _Beat(at: Duration.zero, text: "", done: false, caption: "Resting");

  @override
  void initState() {
    super.initState();
    _runCycle();
    _repeat = Timer.periodic(_loop, (_) {
      _cycle++;
      _runCycle();
    });
  }

  void _runCycle() {
    for (final beat in _beats) {
      _timers.add(
        Timer(beat.at, () {
          if (mounted) setState(() => _beat = beat);
        }),
      );
    }
  }

  @override
  void dispose() {
    _repeat.cancel();
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final variant = widget.variant;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPregoThemeData(brightness: variant.brightness),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        // A phone-shaped layout: the simulator's foldable reports a side inset
        // for its camera cutout, which no regular iPhone has.
        data: MediaQuery.of(
          context,
        ).removePadding(removeLeft: true, removeRight: true).copyWith(disableAnimations: variant.reduced),
        child: child ?? const SizedBox.shrink(),
      ),
      home: Builder(
        builder: (context) {
          final prego = context.prego;
          final caption = prego.textTheme.textXs.medium.copyWith(color: prego.colors.textSecondary);
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: _Pane(
                      label: "Today (main): the ring doesn't speak",
                      beat: _beat,
                      streams: false,
                      cycle: _cycle,
                      repository: widget.repository,
                    ),
                  ),
                  Divider(height: 1, color: prego.colors.borderSecondary),
                  Expanded(
                    child: _Pane(
                      label: "Proposal: halo and colour while speaking",
                      beat: _beat,
                      streams: true,
                      cycle: _cycle,
                      repository: widget.repository,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: PregoSpacing.sm),
                    child: Text(
                      "${_beat.caption}${variant.reduced ? " · reduced motion" : ""}",
                      style: caption,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One real opening, showing [beat]: as streamed text when [streams], or as
/// finished text otherwise, so today's ring never sees a stream. Each [cycle]
/// is a new reply, so its line enters again under the same ring.
class const _Pane({
  required final String label,
  required final _Beat beat,
  required final bool streams,
  required final int cycle,
  required final SesoriOpeningRepository repository,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final streaming = streams && !beat.done;
    final messageId = "a$cycle";
    final partId = "$messageId-text";
    final state = _state(
      messageId: messageId,
      partId: partId,
      text: streaming ? "" : beat.text,
      streamingText: streaming && beat.text.isNotEmpty ? {partId: beat.text} : const {},
      busy: !beat.done && beat.text.isNotEmpty,
    );
    return Stack(
      children: [
        BlocProvider(
          create: (_) => SesoriOpeningCubit(repository: repository, sessionId: "ses-1"),
          child: SesoriOpening(
            child: Builder(
              builder: (context) {
                final scope = SessionDetailOpeningScope.maybeOf(context);
                if (scope == null) return const SizedBox.shrink();
                return scope.transcriptBuilder(state: state, transcript: const SizedBox.shrink());
              },
            ),
          ),
        ),
        Positioned(
          left: PregoSpacing.xl,
          top: PregoSpacing.sm,
          child: Text(label, style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textSecondary)),
        ),
      ],
    );
  }

  static SessionDetailLoaded _state({
    required String messageId,
    required String partId,
    required String text,
    required Map<String, String> streamingText,
    required bool busy,
  }) => SessionDetailLoaded(
    launchHandoff: null,
    interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
    messages: [
      MessageWithParts(
        info: Message.assistant(
          id: messageId,
          sessionID: "ses-1",
          agent: null,
          modelID: null,
          providerID: null,
          time: null,
          notice: null,
        ),
        parts: [MessagePart.text(id: partId, sessionID: "ses-1", messageID: messageId, text: text)],
      ),
    ],
    olderMessagesCursor: null,
    userMessagesBeforeOldest: 0,
    promptIndex: null,
    streamingText: streamingText,
    sessionStatus: busy ? const SessionStatus.busy(since: null) : const SessionStatus.idle(),
    pendingQuestions: const [],
    pendingPermissions: const [],
    sessionTitle: null,
    session: testConstSession,
    pluginId: "claude",
    supportsPromptAttachments: false,
    supportsFileUploads: false,
    offersSessionMcp: true,
    sideQuestions: SideQuestionAvailability.unresolved,
    assistantAgentModel: null,
    children: const [],
    childStatuses: const {},
    isRootSession: true,
    isArchived: false,
    queuedMessages: const [],
    bridgePromptAttachments: const {},
    localSend: const LocalSendPhase.idle(),
    availableAgents: const [],
    availableProviders: const [],
    availableCommands: const [],
    selectedAgent: "build",
    selectedAgentModel: null,
    promptDefaults: null,
    fastMode: false,
    stagedCommand: null,
    isRefreshing: false,
    cannotContinueMessage: null,
    namesCommandInvocations: false,
  );
}
