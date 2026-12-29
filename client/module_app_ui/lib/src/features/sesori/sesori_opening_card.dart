import "dart:async";
import "dart:math";

import "package:flutter/foundation.dart" show ValueListenable;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../widgets/markdown_styles.dart";
import "../session_detail/session_detail_activity_owner.dart";
import "../session_detail/widgets/transcript_motion.dart";
import "sesori_chat_actions.dart";

/// Sesori's first-run question in chat [state], as a one-tap card right over
/// [composer]: the past-sessions question, then the first offer. It shows
/// while the user hasn't written in the chat, opening or not, since the offer
/// comes after the first answer has ended the opening. Every other page stays
/// in the Inbox.
///
/// The card never grows past the chat's [room] above the composer, with the
/// shell's top bar taken off: at large text, or with the keyboard up, it
/// scrolls, so its question, its answers and the composer all stay in reach.
class const SesoriOpeningCardOverComposer({
  super.key,
  required final ValueListenable<double> room,
  required final SessionDetailLoaded state,
  required final Widget composer,
}) extends StatefulWidget {
  @override
  State<SesoriOpeningCardOverComposer> createState() => _SesoriOpeningCardOverComposerState();
}

class _SesoriOpeningCardOverComposerState() extends State<SesoriOpeningCardOverComposer> {
  double _composerHeight = 0;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.room,
    builder: (context, room, _) => PregoTopBarInsetBuilder(
      builder: (context, topInset, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardSlot(
            state: widget.state,
            maxHeight: max(
              0,
              room - topInset - _composerHeight - _cardGap - PregoSpacing.md - _lastLineRoom(context: context),
            ),
          ),
          PregoSizeObserver(
            onSizeChanged: (size) {
              if (mounted && size.height != _composerHeight) setState(() => _composerHeight = size.height);
            },
            child: widget.composer,
          ),
        ],
      ),
    ),
  );
}

class const _CardSlot({required final SessionDetailLoaded state, required final double maxHeight})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = SesoriChatActions.maybeOf(context);
    final card = sesoriOpeningCardFor(context: context, state: state);
    // Opening the page freezes it and reads it, so a chat out of view, such
    // as behind the Inbox tab, leaves it be until the user sees the card.
    final inView = SessionDetailRouteVisibility.isVisibleOf(context: context);
    return TranscriptPresenceColumn(
      risesFromBottom: true,
      children: [
        if ((card, actions) case (final card?, final actions?) when inView)
          BlocProvider(
            key: ValueKey("sesori-opening-card-${card.page.page.id}"),
            create: (_) => actions.createPendingPageCubit(pageId: card.page.page.id),
            child: SesoriOpeningCardView(card: card, maxHeight: maxHeight),
          ),
      ],
    );
  }
}

const _cardGap = PregoSpacing.md;

/// The room the card leaves for the last line of Sesori's words above it, at
/// the user's text size, with the gap the opening keeps around its lines. Past
/// it, the card scrolls, so a tall card never hides everything Sesori said.
/// With the keyboard up the user is writing, and the card's answers need all
/// the room left. The page's scaffold takes the keyboard out of its
/// MediaQuery, so this reads the view's; the keyboard also changes the room,
/// which rebuilds the card.
double _lastLineRoom({required BuildContext context}) {
  if (View.of(context).viewInsets.bottom > 0) return 0;
  final painter = TextPainter(
    text: TextSpan(
      text: " ",
      style: buildChatMessageMarkdownStyleSheet(prego: context.prego).p,
    ),
    textScaler: MediaQuery.textScalerOf(context),
    textDirection: Directionality.of(context),
  )..layout();
  final line = painter.height;
  painter.dispose();
  return line + PregoSpacing.x3l;
}

/// The card chat [state] shows, if any; call it from a build, which it makes
/// depend on the Inbox.
SesoriOpeningCard? sesoriOpeningCardFor({required BuildContext context, required SessionDetailLoaded state}) {
  // A chat no shell gives actions to, such as an ordinary session's, has no Inbox.
  if (SesoriChatActions.maybeOf(context) == null) return null;
  final sessionId = state.session.id;
  final shows = !state.hasUserMessage;
  return context.select<InboxCubit, SesoriOpeningCard?>(
    (inbox) => shows ? sesoriOpeningCardIn(inbox: inbox.state, sessionId: sessionId) : null,
  );
}

/// One first-run question: its title, its body, the suggested answer as the
/// one filled button, and the other answers behind "Other ideas". A tap
/// answers it at once and ends the chat's opening. It is at most [maxHeight]
/// tall, and scrolls past that.
///
/// A tap answers the page as opened. If Sesori changed it since the Inbox
/// listed it into anything but one choice, there is no card: the page stays
/// in the Inbox, and the mismatch is reported.
class const SesoriOpeningCardView({
  super.key,
  required final SesoriOpeningCard card,
  required final double maxHeight,
}) extends StatefulWidget {
  @override
  State<SesoriOpeningCardView> createState() => _SesoriOpeningCardViewState();
}

class _SesoriOpeningCardViewState() extends State<SesoriOpeningCardView> {
  bool _othersOpen = false;

  /// The answer the user tapped, which shows the wait while it sends.
  String? _picked;

  @override
  void initState() {
    super.initState();
    _reportIfNotOneChoice(context.read<PendingPageCubit>().state);
  }

  void _reportIfNotOneChoice(PendingPageState state) {
    if (_opened(state) case final opened? when sesoriOpeningQuestionOf(page: opened) == null) {
      context.read<InboxCubit>().reportInvalidOpeningPage(
        pageId: opened.id,
        opening: widget.card.page.opening,
        reason: "the opened page isn't one single-choice question with options",
      );
    }
  }

  void _pick({required SesoriOpeningQuestion shown, required PageOption option}) {
    final page = context.read<PendingPageCubit>();
    switch (page.state) {
      case PageEditing():
        setState(() => _picked = option.id);
        page.setChoice(questionId: shown.question.id, optionId: option.id);
        unawaited(page.submit());
        unawaited(context.read<SesoriOpeningCubit>().markDone());
      case PageLoadFailed():
        unawaited(page.retry());
      // The button already shows it is busy; the page settles or the Inbox
      // reloads it.
      case PageLoading() ||
          PageSubmitting() ||
          PageSettledHere() ||
          PageReadOnly() ||
          PageMissing() ||
          PageUnsupported():
        break;
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<PendingPageCubit, PendingPageState>(
    listener: (context, state) => _reportIfNotOneChoice(state),
    child: _card(context),
  );

  Widget _card(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final pageState = context.watch<PendingPageCubit>().state;
    final (busy, problem) = switch (pageState) {
      PageEditing(:final feedback) => (
        false,
        switch (feedback) {
          PageFeedbackNone() => null,
          // Sesori changed the question while it shows, or just before the tap.
          // The card keeps no answer, unlike a question page.
          PageFeedbackChanged() => loc.sesoriOpeningCardChanged,
          // The page went back to Sesori from another device first.
          PageFeedbackWithSesori() => loc.questionPageAlreadyWithSesori,
          // Only sending part of a page says this, and the card sends all of it.
          PageFeedbackNothingAnswered() => null,
          PageFeedbackDecisionOnly() ||
          PageFeedbackFailed() ||
          PageFeedbackInvalid() ||
          PageFeedbackUnknownResult() ||
          PageFeedbackSecretNotKept() ||
          PageFeedbackSecretTooLong() => loc.sesoriOpeningCardSendFailed,
        },
      ),
      PageLoadFailed() => (false, loc.sesoriOpeningCardLoadFailed),
      PageLoading() ||
      PageSubmitting() ||
      PageSettledHere() ||
      PageReadOnly() ||
      PageMissing() ||
      PageUnsupported() => (
        true,
        null,
      ),
    };
    final shown = switch (_opened(pageState)) {
      null => widget.card.question,
      final opened => sesoriOpeningQuestionOf(page: opened),
    };
    if (shown == null) return const SizedBox.shrink();
    final SesoriOpeningQuestion(:question, :suggested, :others) = shown;
    final body = question.body;
    final card = DecoratedBox(
      key: const Key("sesori-opening-card"),
      decoration: BoxDecoration(
        color: prego.colors.bgSurface2,
        borderRadius: BorderRadius.circular(PregoRadius.x3l),
        border: Border.all(color: prego.colors.borderPrimary),
      ),
      // Bounded by the room over the composer, it scrolls; it starts at its
      // answers, and the question is a scroll up.
      child: SingleChildScrollView(
        reverse: true,
        padding: const EdgeInsets.all(PregoSpacing.lg + PregoSpacing.xxs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sesori's words can be copied; the answers below are controls.
            PregoReadableSelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(question.title, style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary)),
                  if (body != null) ...[
                    const SizedBox(height: PregoSpacing.xs),
                    Text(body, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
                  ],
                ],
              ),
            ),
            if (problem != null) ...[
              const SizedBox(height: PregoSpacing.sm),
              Text(problem, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textErrorPrimary)),
            ],
            const SizedBox(height: PregoSpacing.lg),
            PregoButtonsSolid(
              key: const Key("sesori-opening-card-suggested"),
              label: suggested.label,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.lg,
              fullWidth: true,
              // An answer reads in full at any text size: it wraps, and the button grows.
              labelWraps: true,
              // Until the page opens, and while the suggested answer sends.
              isLoading: busy && (_picked ?? suggested.id) == suggested.id,
              onPressed: () => _pick(shown: shown, option: suggested),
            ),
            if (others.isNotEmpty) ...[
              const SizedBox(height: PregoSpacing.xs),
              _Disclosure(open: _othersOpen, onTap: () => setState(() => _othersOpen = !_othersOpen)),
              _Unfolding(
                open: _othersOpen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final option in others)
                      _OtherIdea(
                        option: option,
                        sending: busy && _picked == option.id,
                        onTap: () => _pick(shown: shown, option: option),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: _cardGap),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        child: card,
      ),
    );
  }
}

/// The page as opened, at the revision a tap answers: Sesori may have changed
/// it since the Inbox listed it.
PendingPage? _opened(PendingPageState state) => switch (state) {
  PageEditing(:final page) ||
  PageSubmitting(:final page) ||
  PageSettledHere(:final page) ||
  PageReadOnly(:final page) => page,
  PageLoading() || PageLoadFailed() || PageMissing() || PageUnsupported() => null,
};

/// The quiet "Other ideas" line that unfolds the other answers in place.
class const _Disclosure({required final bool open, required final VoidCallback onTap}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Center(
      child: PregoTappable(
        key: const Key("sesori-opening-card-other-ideas"),
        onTap: onTap,
        borderRadius: BorderRadius.circular(PregoRadius.full),
        containerBuilder: (child) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minTapTarget),
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg, vertical: PregoSpacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  context.loc.sesoriOpeningCardOtherIdeas,
                  style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                ),
              ),
              const SizedBox(width: PregoSpacing.xxs),
              Icon(
                open ? TablerRegular.chevron_up : TablerRegular.chevron_down,
                size: 15,
                color: prego.colors.fgQuaternary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [child] while [open], growing into place; under reduced motion it shows
/// at once, since a zero-length [AnimatedSize] relayouts itself mid-layout.
class const _Unfolding({required final bool open, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shown = open ? child : const SizedBox(width: double.infinity);
    if (context.isReducedMotion) return shown;
    return AnimatedSize(
      duration: PregoMotion.quick,
      curve: PregoMotion.standardCurve,
      alignment: Alignment.topCenter,
      child: shown,
    );
  }
}

/// One of the other answers, as a row that answers with it.
class const _OtherIdea({
  required final PageOption option,
  required final bool sending,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final description = option.description;
    return PregoTappable(
      key: Key("sesori-opening-card-option-${option.id}"),
      onTap: onTap,
      borderRadius: BorderRadius.circular(PregoRadius.lg),
      containerBuilder: (child) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minTapTarget),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.md, vertical: PregoSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(option.label, style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary)),
                  if (description != null)
                    Text(
                      description,
                      style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
                    ),
                ],
              ),
            ),
            if (sending) const SizedBox.square(dimension: 16, child: PregoActivityIndicator(color: null)),
          ],
        ),
      ),
    );
  }
}

const _minTapTarget = 44.0;
