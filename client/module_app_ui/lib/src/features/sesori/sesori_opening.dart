import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../platform/external_link_opener.dart";
import "../../widgets/markdown_styles.dart";
import "../session_detail/session_detail_opening_scope.dart";
import "../session_detail/widgets/retry_error_message_card.dart";
import "../session_detail/widgets/sesori_notice_card.dart";
import "../session_detail/widgets/text_part_widget.dart";
import "../session_detail/widgets/transcript_laid_out_list_view.dart";
import "sesori_opening_card.dart";
import "sesori_ring_host.dart";

/// Sesori's chat [sessionId] with its opening: until the user acts, Sesori's
/// ring sits centred above its first lines, which arrive one at a time, and
/// the composer comes last.
///
/// [SesoriOpeningCubit] above says whether the chat still opens; a chat that
/// already holds the user's answers never does. The first send ends the
/// opening for good, and the chat turns into the ordinary transcript.
///
/// The shell's [SesoriRingHost] draws the ring: the opening reports where it
/// sits through [SesoriRingHost.reporterOf].
class const SesoriOpening({
  super.key,
  required final String sessionId,

  /// How wide the chat's transcript gets: Sesori's lines keep to its column.
  required final double transcriptWidth,

  /// Opens web links in Sesori's lines, which show outside the session page.
  required final ExternalLinkOpener openExternalLink,
  required final Widget child,
}) extends StatefulWidget {
  /// The ring's size while it sits above the lines.
  static const ringDiameter = SesoriRingHost.centredDiameter;

  /// The time between two lines that were already there when the opening
  /// showed, so they still read one at a time.
  static const lineInterval = PregoMotion.gentle;

  /// How long a line takes to fade in under reduced motion, with no lift.
  static const reducedFade = Duration(milliseconds: 300);

  /// The longest the composer stays hidden, whatever Sesori's first turn does.
  static const composerMaxWait = Duration(seconds: 7);

  /// How long the ring keeps speaking after Sesori's last streamed words, so
  /// the short pauses between parts never interrupt it.
  static const speakingHoldAfterLastPart = Duration(milliseconds: 500);

  @override
  State<SesoriOpening> createState() => _SesoriOpeningState();
}

class _SesoriOpeningState() extends State<SesoriOpening> {
  // A method: its tear-offs are equal, so the scope doesn't tell the chat it
  // changed on every build.
  Widget _transcript({required SessionDetailLoaded state, required Widget transcript}) => PregoSizeObserver(
    onSizeChanged: (size) => _room.value = size.height,
    child: _OpeningTranscript(
      sessionId: widget.sessionId,
      state: state,
      transcriptWidth: widget.transcriptWidth,
      openExternalLink: widget.openExternalLink,
      transcript: transcript,
    ),
  );

  /// Sesori's first-run question sits right over the composer, as a one-tap
  /// card, in the chat's height.
  Widget _composer({required SessionDetailLoaded state, required Widget composer}) => SesoriOpeningCardOverComposer(
    room: _room,
    state: state,
    composer: _OpeningComposer(state: state, composer: composer),
  );

  /// The chat's height, which the transcript fills.
  final _room = ValueNotifier<double>(double.infinity);

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SessionDetailOpeningScope(
    transcriptBuilder: _transcript,
    composerBuilder: _composer,
    child: widget.child,
  );
}

/// Whether the chat shows its opening now, for the cubit's [opening] state and
/// the chat's [state]. Until the cubit knows, a chat without the user's words
/// shows nothing rather than flashing the transcript.
enum _Presentation() {
  waiting,
  opening,
  transcript;

  /// Whether the chat is past its opening whatever the flag says: the user
  /// answered, or there is an older page, which a fresh chat never has.
  static bool isSettled({required SessionDetailLoaded state}) =>
      state.hasUserAnswer || state.olderMessagesCursor != null;

  static _Presentation of({required SesoriOpeningState opening, required SessionDetailLoaded state}) {
    // An error in Sesori's first turn reads best where the transcript explains it.
    if (isSettled(state: state) || state.messages.any((message) => message.info is MessageError)) {
      return _Presentation.transcript;
    }
    return switch (opening) {
      SesoriOpeningState.unknown => _Presentation.waiting,
      SesoriOpeningState.opening => _Presentation.opening,
      SesoriOpeningState.done => _Presentation.transcript,
    };
  }
}

class const _OpeningTranscript({
  required final String sessionId,
  required final SessionDetailLoaded state,
  required final double transcriptWidth,
  required final ExternalLinkOpener openExternalLink,
  required final Widget transcript,
}) extends StatefulWidget {
  @override
  State<_OpeningTranscript> createState() => _OpeningTranscriptState();
}

class _OpeningTranscriptState() extends State<_OpeningTranscript> {
  ({SesoriRingPlace place, bool speaking})? _reported;

  /// Runs while Sesori speaks: each change to its streamed words restarts it,
  /// so the ring speaks until [SesoriOpening.speakingHoldAfterLastPart] after
  /// the last.
  Timer? _speakingHold;

  @override
  void didUpdateWidget(_OpeningTranscript oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(widget.state.streamingText, oldWidget.state.streamingText)) return;
    final words = widget.state.agentStreamingText;
    final oldWords = oldWidget.state.agentStreamingText;
    if (!words.entries.any((part) => oldWords[part.key] != part.value)) return;
    _speakingHold?.cancel();
    _speakingHold = Timer(SesoriOpening.speakingHoldAfterLastPart, () {
      if (mounted) setState(() => _speakingHold = null);
    });
  }

  /// A chat leaving mid-hold, such as one reloading, stops the ring speaking:
  /// nothing would end it otherwise.
  @override
  void deactivate() {
    final reported = _reported;
    final reportOpening = SesoriRingHost.reporterOf(context);
    if (reported != null && reported.speaking && reportOpening != null) {
      _reported = (place: reported.place, speaking: false);
      final report = SesoriOpeningReport(sessionId: widget.sessionId, place: reported.place, speaking: false);
      WidgetsBinding.instance.addPostFrameCallback((_) => reportOpening(report: report));
    }
    super.deactivate();
  }

  @override
  void dispose() {
    _speakingHold?.cancel();
    super.dispose();
  }

  /// Tells the shell where the ring sits and whether Sesori speaks once that
  /// changes, after the frame, so the ring's last place is still drawn when it
  /// starts to fly.
  void _report({required SesoriRingPlace place, required bool speaking}) {
    if (_reported == (place: place, speaking: speaking)) return;
    _reported = (place: place, speaking: speaking);
    final reportOpening = SesoriRingHost.reporterOf(context);
    if (reportOpening == null) return;
    final report = SesoriOpeningReport(sessionId: widget.sessionId, place: place, speaking: speaking);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reportOpening(report: report);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final opening = context.select<SesoriOpeningCubit, SesoriOpeningState>((cubit) => cubit.state);
    // The user's first send, an answer from the Inbox, or an older page ends
    // the opening on this device for good, from the first state on: once done,
    // the chat stays a transcript even when a cursor later clears.
    if (_Presentation.isSettled(state: state) && opening != SesoriOpeningState.done) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) unawaited(context.read<SesoriOpeningCubit>().markDone());
      });
    }
    final presentation = _Presentation.of(opening: opening, state: state);
    _report(
      place: switch (presentation) {
        _Presentation.waiting => SesoriRingPlace.none,
        _Presentation.opening => SesoriRingPlace.centred,
        _Presentation.transcript => SesoriRingPlace.docked,
      },
      speaking: _speakingHold != null,
    );
    return AnimatedSwitcher(
      duration: context.isReducedMotion ? SesoriOpening.reducedFade : PregoMotion.gentle,
      switchInCurve: PregoMotion.standardCurve,
      switchOutCurve: PregoMotion.exitCurve,
      child: switch (presentation) {
        _Presentation.waiting => const SizedBox.expand(key: ValueKey(_Presentation.waiting)),
        _Presentation.opening => _OpeningView(
          key: const ValueKey(_Presentation.opening),
          sessionId: widget.sessionId,
          state: state,
          transcriptWidth: widget.transcriptWidth,
          openExternalLink: widget.openExternalLink,
        ),
        _Presentation.transcript => KeyedSubtree(
          key: const ValueKey(_Presentation.transcript),
          child: widget.transcript,
        ),
      },
    );
  }
}

/// One thing the opening shows under the ring.
sealed class const _OpeningLine({required final String id});

/// Sesori's harness divider, as the transcript shows it.
final class const _HarnessLine({required super.id, required final String harnessName}) extends _OpeningLine;

/// A line Sesori wrote, still streaming while [streaming].
final class const _TextLine({required super.id, required final String text, required final bool streaming})
    extends _OpeningLine;

/// What the opening shows of [state]: the harness divider and the text of
/// Sesori's own replies, in order. Its tool calls and other notices wait for
/// the full transcript once the user acts.
List<_OpeningLine> _linesOf({required SessionDetailLoaded state}) => [
  for (final message in state.messages)
    ...switch (message.info) {
      MessageAssistant(:final id, notice: SesoriNoticeHarnessSet(:final harnessName)) => [
        _HarnessLine(id: id, harnessName: harnessName),
      ],
      MessageAssistant(sender: MessageSender.agent, notice: null) => [
        for (final part in message.parts)
          if (part case MessagePartText(:final id, :final text))
            if ((state.streamingText[id] ?? text).trim().isNotEmpty)
              _TextLine(id: id, text: state.streamingText[id] ?? text, streaming: state.streamingText.containsKey(id)),
      ],
      MessageAssistant() || MessageUser() || MessageError() => const <_OpeningLine>[],
    },
];

class const _OpeningView({
  super.key,
  required final String sessionId,
  required final SessionDetailLoaded state,
  required final double transcriptWidth,
  required final ExternalLinkOpener openExternalLink,
}) extends StatefulWidget {
  @override
  State<_OpeningView> createState() => _OpeningViewState();
}

class _OpeningViewState() extends State<_OpeningView> {
  /// The lines already there when the opening showed, which enter one after
  /// another; a line arriving later enters as it arrives.
  late final Set<String> _initialIds = {for (final line in _linesOf(state: widget.state)) line.id};

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final lines = _linesOf(state: widget.state);
    final initialOrder = [
      for (final line in lines)
        if (_initialIds.contains(line.id)) line.id,
    ];
    final retryMessage = widget.state.retryErrorMessage;
    // Sesori's words are content: selectable, in their own selection as the
    // transcript's are.
    return PregoTopBarInsetBuilder(
      builder: (context, topInset, _) => SelectionContainer.disabled(
        child: PregoReadableSelectionArea(
          // Short, the lines sit under the top bar. Once they and the controls
          // floating over them (a one-tap card grows them) outgrow the chat,
          // the list holds its newest end in view: the reversed list rests
          // there, so the last line stays above the card as it shows and grows.
          child: Align(
            alignment: Alignment.topCenter,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final sideInset = math.max(0.0, (constraints.maxWidth - widget.transcriptWidth) / 2) + PregoSpacing.xl;
                return ListView(
                  reverse: true,
                  shrinkWrap: true,
                  padding: EdgeInsetsDirectional.fromSTEB(
                    sideInset,
                    topInset + PregoSpacing.x3l,
                    sideInset,
                    TranscriptBottomInset.of(context) + PregoSpacing.xl,
                  ),
                  // Reversed, the list lays out from its bottom: Sesori's newest
                  // words first, the ring last.
                  children: [
                    // The ring's glow spreads half its size beyond it, so it keeps that room.
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: SesoriOpening.ringDiameter / 2),
                      child: Center(child: SesoriRingSlot(sessionId: widget.sessionId)),
                    ),
                    for (final line in lines)
                      _PacedLine(
                        key: ValueKey(line.id),
                        delay: switch (initialOrder.indexOf(line.id)) {
                          -1 => Duration.zero,
                          final order => SesoriOpening.lineInterval * order,
                        },
                        child: switch (line) {
                          _HarnessLine(:final harnessName) => SesoriNoticeDivider(
                            label: loc.sesoriHarnessSet(harnessName),
                          ),
                          _TextLine(:final text, :final streaming) => TextPartWidget(
                            text: text,
                            isStreaming: streaming,
                            onTapLink: buildMarkdownLinkTapHandler(
                              context: context,
                              openExternalLink: widget.openExternalLink,
                            ),
                          ),
                        },
                      ),
                    // A turn that waits to retry says so, as the transcript does.
                    if (retryMessage != null) RetryErrorMessageCard(message: retryMessage),
                  ].reversed.toList(),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades [child] in after [delay] and lifts it a few pixels into place, in
/// Halo's gentle entrance; under reduced motion a short fade with no lift.
/// Taps reach it while it fades.
class const _PacedLine({super.key, required final Duration delay, required final Widget child}) extends StatefulWidget {
  @override
  State<_PacedLine> createState() => _PacedLineState();
}

class _PacedLineState() extends State<_PacedLine> with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(vsync: this);
  Timer? _start;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entrance.value > 0 || _start != null) return;
    _reduced = context.isReducedMotion;
    _entrance.duration = _reduced ? SesoriOpening.reducedFade : PregoMotion.gentle;
    _start = Timer(widget.delay, () {
      if (mounted) _entrance.forward();
    });
  }

  @override
  void dispose() {
    _start?.cancel();
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _entrance,
    child: widget.child,
    builder: (context, child) {
      final shown = PregoMotion.emphasizedCurve.transform(_entrance.value);
      return Opacity(
        opacity: _reduced ? _entrance.value : shown,
        alwaysIncludeSemantics: true,
        child: Transform.translate(offset: Offset(0, _reduced ? 0 : PregoStagger.rise * (1 - shown)), child: child),
      );
    },
  );
}

/// The composer during the opening: it fades in once Sesori's first turn is
/// done, or after [SesoriOpening.composerMaxWait], so the lines read first.
/// It always takes taps, keys and screen
/// readers, even before it shows, and any of them shows it at once, so no
/// input is ever lost.
class const _OpeningComposer({required final SessionDetailLoaded state, required final Widget composer})
    extends StatefulWidget {
  @override
  State<_OpeningComposer> createState() => _OpeningComposerState();
}

class _OpeningComposerState() extends State<_OpeningComposer> {
  /// Once shown, the composer stays.
  bool _shown = false;

  /// Whether Sesori's first turn has started, so going idle again ends it.
  bool _turnStarted = false;

  /// Shows the composer after [SesoriOpening.composerMaxWait] whatever Sesori
  /// does, so a bridge that is offline or a harness that never starts still
  /// leaves the user a way to type.
  Timer? _maxWait;

  @override
  void initState() {
    super.initState();
    _maxWait = Timer(SesoriOpening.composerMaxWait, _show);
  }

  @override
  void dispose() {
    _maxWait?.cancel();
    super.dispose();
  }

  bool _shows({required SesoriOpeningState opening, required bool hasCard}) {
    if (_shown || hasCard) return true;
    // A screen reader can't see the fade, so it gets the composer at once.
    if (MediaQuery.accessibleNavigationOf(context)) return true;
    if (_Presentation.of(opening: opening, state: widget.state) == _Presentation.transcript) return true;
    switch (widget.state.shownSessionStatus) {
      case SessionStatusBusy() || SessionStatusRetry():
        _turnStarted = true;
        return false;
      case SessionStatusIdle():
        // Sesori's first turn is over, with or without words, or it already
        // replied before this chat opened.
        return _turnStarted || _replied();
    }
  }

  bool _replied() => widget.state.messages.any(
    (message) => switch (message.info) {
      MessageAssistant(sender: MessageSender.agent, notice: null) || MessageError() => true,
      MessageAssistant() || MessageUser() => false,
    },
  );

  @override
  Widget build(BuildContext context) {
    final opening = context.select<SesoriOpeningCubit, SesoriOpeningState>((cubit) => cubit.state);
    _shown = _shows(
      opening: opening,
      hasCard: sesoriOpeningCardFor(context: context, state: widget.state) != null,
    );
    // A touch or a key press shows it at once: desktop focuses the composer
    // as the chat opens, so typing must reveal it too.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _show(),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (_, _) {
          _show();
          return KeyEventResult.ignored;
        },
        child: AnimatedOpacity(
          opacity: _shown ? 1 : 0,
          duration: context.isReducedMotion ? SesoriOpening.reducedFade : PregoMotion.gentle,
          curve: PregoMotion.standardCurve,
          // Screen readers reach it before it shows, as touches do.
          alwaysIncludeSemantics: true,
          child: widget.composer,
        ),
      ),
    );
  }

  void _show() {
    _maxWait?.cancel();
    if (!_shown && mounted) setState(() => _shown = true);
  }
}
