import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../utils/markdown_plain_text.dart";
import "../../../widgets/composer_or_notice.dart";
import "../../sesori/sesori_chat_actions.dart";
import "../../sesori/sesori_chat_placeholder.dart";
import "../../sesori/sesori_chat_search.dart";
import "../../session_prompts/chat_prompts_view.dart";
import "../../session_prompts/session_prompts_view.dart";
import "../session_auto_continuation_menu.dart";
import "../session_detail_presentation_scope.dart";
import "agent_model_buttons.dart";
import "edit_message_dialogs.dart";
import "external_action_modal.dart";
import "message_window_transcript.dart";
import "pending_form_modal.dart";
import "permission_modal.dart";
import "question_modal.dart";
import "sent_bubble_landing.dart";
import "session_auto_continuation_notice.dart";
import "session_detail_loaded_view.dart";
import "session_detail_scaffold_sections.dart";
import "session_harness_unavailable_notice.dart";
import "session_launch_submission_view.dart";
import "transcript_jump_notifier.dart";
import "transcript_motion.dart";
import "transcript_pinch_detector.dart";

typedef SessionDetailHeaderBuilder = Widget Function({
  required BuildContext context,
  required String title,
  required bool isBusy,

  /// The hydrated session, or null until the page has resolved it.
  required Session? session,

  /// Opens the Prompts screen from a button centred at [origin], in global
  /// coordinates; null until the session has loaded.
  required void Function({required Offset origin})? onShowPrompts,
});

/// The session's own actions for the glass bar's menu, built with the page so
/// More can hide when there are none. [isBusy] is whether the session works
/// right now.
typedef SessionDetailMenuEntriesBuilder = List<PregoMenuEntry> Function({
  required BuildContext context,
  required Session session,
  required bool isBusy,
});

/// A pointer surface's page frame: an opaque header above the transcript
/// instead of the floating glass bar over it, and centred reading columns.
class const SessionDetailPageChrome({
  required final SessionDetailHeaderBuilder headerBuilder,
  required final SessionDetailColumnWidths columnWidths,

  /// Whether the session is Sesori's own chat, whose Prompts screen reads the
  /// history a page at a time, since that chat only ever grows.
  required final bool isSesoriChat,

  /// The size of the chips that narrow a search of Sesori's chat.
  required final PregoFilterChipSize searchChipSize,
});

/// What a header action is drawn with, which decides how it comes and goes.
enum SessionDetailActionSurface() {
  /// Liquid glass materializes: a fading layer would pop its backdrop.
  glass,

  /// Anything else fades.
  plain,
}

/// A header action present only while [child] is non-null, such as Prompts on
/// a loaded session. It arrives and leaves with the transcript, in its time,
/// rather than popping as the page changes state.
///
/// The action brings [gapAfter], its space before the next one, so an absent
/// action costs the header nothing: place these in a row without spacing.
class const SessionDetailActionSwitcher({
  super.key,
  required final SessionDetailActionSurface surface,
  required final double gapAfter,
  required final Widget? child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: transcriptMotionDuration,
    switchInCurve: transcriptMotionCurve,
    switchOutCurve: transcriptMotionReverseCurve,
    transitionBuilder: switch (surface) {
      SessionDetailActionSurface.glass => (child, animation) => GlassMaterializeTransition(
        animation: animation,
        scaleFrom: 1,
        child: child,
      ),
      SessionDetailActionSurface.plain => (child, animation) => FadeTransition(opacity: animation, child: child),
    },
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.center,
      children: [
        for (final child in previous) _switcherEntry(key: child.key, leaving: true, child: child),
        if (current != null) _switcherEntry(key: current.key, leaving: false, child: current),
      ],
    ),
    child: switch (child) {
      final child? => Padding(
        padding: EdgeInsetsDirectional.only(end: gapAfter),
        child: child,
      ),
      null => null,
    },
  );
}

/// An [AnimatedSwitcher] child as its layout holds it. Once leaving, it takes no
/// taps or focus and drops out of semantics, so nothing acts on the state it leaves. The
/// same wrapper, keyed like the child, holds it either way, so turning from
/// current to previous does not remount it.
Widget _switcherEntry({required Key? key, required bool leaving, required Widget child}) => IgnorePointer(
  key: key,
  ignoring: leaving,
  child: ExcludeFocus(
    excluding: leaving,
    child: ExcludeSemantics(excluding: leaving, child: child),
  ),
);

class const SessionDetailBody({
  super.key,
  required final String projectId,
  required final String sessionId,
  required final String? sessionTitle,
  required final bool readOnly,
  required final Widget? banner,
  required final VoidCallback? onBack,
  required final SessionDetailBottomControlsBuilder? bottomControlsBuilder,

  /// Null keeps the floating glass bar and a full-width transcript.
  required final SessionDetailPageChrome? pageChrome,

  /// Additional glass-bar actions for a root session. Continuation controls are
  /// shared here; a page frame composes its own header and menu instead.
  required final SessionDetailMenuEntriesBuilder? menuEntriesBuilder,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => MessageWindowCubit(
      sessionRepository: SessionDetailPresentationScope.read(context).sessionRepository(),
      sessionId: sessionId,
    ),
    child: _SessionDetailPage(body: this),
  );
}

class const _SessionDetailPage({required final SessionDetailBody body}) extends StatefulWidget {
  @override
  State<_SessionDetailPage> createState() => _SessionDetailPageState();
}

/// The Prompts screen's opening and closing, as long as a session pane's.
const _kPromptsTransition = Duration(milliseconds: 220);

/// The scale the Prompts screen grows from, around where it was opened.
const double _kPromptsGrowFrom = 0.96;

/// How dark the transcript turns beneath the open Prompts screen.
const double _kPromptsDim = 0.2;

/// The Prompts screen turns opaque in the opening's first half, and clear in
/// the closing's, so its rows and the transcript's show through each other
/// only briefly; the growth runs on to the end.
const _kPromptsFade = Interval(0, 0.55, curve: Curves.easeOut);

/// The strip along the Prompts screen's left edge that an iOS swipe starts
/// in, as wide as a route's own back swipe.
const double _kEdgeSwipeWidth = 20;

/// A swipe released faster than this, in screen widths a second, closes or
/// stays by its direction rather than by how far it went.
const double _kEdgeSwipeFlingVelocity = 1;

/// The shadow the Prompts screen casts while an edge swipe moves it.
const _kEdgeSwipeShadow = [BoxShadow(color: Color(0x40000000), blurRadius: 18)];

/// The settling speed, in transitions a second, of a swipe or pinch released
/// at rest: enough to give it a direction and too little to see.
const double _kReleaseRestVelocity = 0.001;

/// How close a pinch out held by the fingers takes the transition to either
/// end. Never all the way out, since a gone screen is removed and could no
/// longer follow the fingers back; and never quite all the way in, so a
/// release that eases back always has a way to run, taking the screen's drift
/// home with it.
const double _kPinchOutMargin = 0.001;

/// How much a pinch out swells the Prompts screen at full spread.
const double _kPinchOutSwell = 0.06;

/// A pinch out leaves the Prompts screen readable for the first third of a
/// full spread, then dissolves it into the transcript over the rest.
const _kPinchOutDissolve = Interval(1 / 3, 1);

/// What moves the Prompts screen in place of the transition's own timing: a
/// finger is on it, or its release is still settling.
sealed class const _PromptsGesture();

/// The iOS edge swipe slides the screen out under the finger.
final class const _EdgeSwipe() extends _PromptsGesture;

/// A pinch out swells the screen around [focus], where the fingers began, and
/// dissolves it as they spread, drifting it as far as their midpoint has
/// [moved]. Let go short of closing, it eases back from [easesBackFrom], the
/// transition's value then, and takes the drift back in step.
final class const _PinchOut({
  required final Alignment focus,
  required final Offset moved,
  required final double? easesBackFrom,
}) extends _PromptsGesture;

/// How the Prompts screen sits at one instant: how dark the dim beneath it is
/// (0 to 1), how opaque it is, how far it is slid right in screen widths and
/// drifted in pixels, and how much it is scaled around which point.
typedef _PromptsPose = ({
  double dim,
  double opacity,
  double slide,
  Offset drift,
  double scale,
  Alignment alignment,
});

class _SessionDetailPageState() extends State<_SessionDetailPage> with SingleTickerProviderStateMixin {
  SessionDetailBody get _body => widget.body;

  StreamSubscription<SesoriQuestionAsked>? _questionSub;
  StreamSubscription<SesoriPermissionAsked>? _permissionSub;
  StreamSubscription<SessionDetailNotice>? _noticeSub;
  StreamSubscription<void>? _promptSentSub;
  StreamSubscription<SessionDetailState>? _searchOfferSub;

  /// Where this chat's search is on offer; null while it is not.
  ValueNotifier<SesoriChatSearchOpener?>? _searchHost;

  /// The prompt the transcript is on, as it last laid out.
  final _currentPromptId = ValueNotifier<String?>(null);
  final _jumpNotifier = TranscriptJumpNotifier();

  /// The list of the old part of the chat shown last.
  MessageWindowHandle? _windowHandle;
  final _composerKey = GlobalKey();

  /// How many times the unavailable notice has given way, which keys the
  /// content so each replacement fades in.
  int _shellHandoffs = 0;

  /// What the launch view showed in the last build, for the list to pick up from.
  SessionDetailLoading? _launchView;

  /// The Prompts screen while it is up: the prompts as they were when it
  /// opened or an older page last landed, so other transcript changes
  /// meanwhile cannot reshape the list under the reader, the prompt it opened
  /// on and the point it grows from. Null once it has closed.
  ({String? anchorMessageId, TranscriptPromptList list, Alignment origin})? _prompts;

  /// How far the Prompts screen is in: 0 closed, 1 open. It keeps its length
  /// when the platform removes animations, which only drops the scale.
  late final AnimationController _transition = AnimationController(
    vsync: this,
    duration: _kPromptsTransition,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// The transition's growth and dim, and its fade. Closing mirrors opening
  /// in time, so the screen starts to leave at once; a close begun midway
  /// through opening keeps the opening's curves and so never jumps.
  late final CurvedAnimation _shown = CurvedAnimation(
    parent: _transition,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeOutCubic.flipped,
  );
  late final CurvedAnimation _fade = CurvedAnimation(
    parent: _transition,
    curve: _kPromptsFade,
    reverseCurve: _kPromptsFade.flipped,
  );

  /// The gesture moving the Prompts screen, if any. The transition's value is
  /// then how much of the page the screen still covers.
  _PromptsGesture? _gesture;

  @override
  void initState() {
    super.initState();
    _transition.addStatusListener((status) {
      if (status.isDismissed) {
        setState(() {
          _prompts = null;
          _gesture = null;
        });
        context.read<SessionDetailCubit>().setPromptsOpen(isOpen: false);
        _offerSearch();
      }
    });
    final cubit = context.read<SessionDetailCubit>();
    _questionSub = cubit.questionStream.listen((question) {
      if (mounted && _opensByItself(question)) _showQuestionModal(question);
    });
    _permissionSub = cubit.permissionStream.listen((permission) => mounted ? _showPermissionModal(permission) : null);
    _noticeSub = cubit.noticeStream.listen((notice) => mounted ? _showNotice(notice) : null);
    _promptSentSub = cubit.promptSentStream.listen((_) => mounted ? _returnToLatest() : null);
    if (_isSesoriChat) {
      _searchOfferSub = cubit.stream.listen((_) => _offerSearch());
      WidgetsBinding.instance.addPostFrameCallback((_) => _offerSearch());
    }
    cubit.clearNotifications();
  }

  /// Lets the header above Sesori's chat open its search, while it can open.
  /// Only a change is told, so a chat fading out never takes the header back
  /// from the one that replaces it.
  void _offerSearch() {
    if (!mounted || !_isSesoriChat) return;
    final canOpen = _prompts == null && context.read<SessionDetailCubit>().state is SessionDetailLoaded;
    if (canOpen == (_searchHost != null)) return;
    if (!canOpen) return _withdrawSearch();
    _searchHost = SesoriChatSearchHost.maybeOf(context)?..value = _openSearch;
  }

  void _withdrawSearch() {
    final host = _searchHost;
    _searchHost = null;
    if (host?.value == _openSearch) host?.value = null;
  }

  void _openSearch({required Offset origin}) => _openPrompts(origin: origin, entry: AnalyticsPromptsEntry.search);

  @override
  void dispose() {
    _questionSub?.cancel();
    _permissionSub?.cancel();
    _noticeSub?.cancel();
    _promptSentSub?.cancel();
    _searchOfferSub?.cancel();
    // The header can't rebuild while the tree is being torn down.
    if (_searchHost != null) WidgetsBinding.instance.addPostFrameCallback((_) => _withdrawSearch());
    _currentPromptId.dispose();
    _jumpNotifier.dispose();
    _shown.dispose();
    _fade.dispose();
    _transition.dispose();
    super.dispose();
  }

  /// Opens the Prompts screen on the prompt the transcript is on, growing it
  /// from [origin], in global coordinates, and reports the [entry] it came from.
  void _openPrompts({required Offset origin, required AnalyticsPromptsEntry entry}) {
    if (!mounted) return;
    final cubit = context.read<SessionDetailCubit>();
    final state = cubit.state;
    if (_prompts != null || state is! SessionDetailLoaded) return;
    setState(
      () => _prompts = (
        anchorMessageId: switch (context.read<MessageWindowCubit>().state) {
          MessageWindowLoaded() => _windowHandle?.currentPromptId.value,
          MessageWindowClosed() => _currentPromptId.value,
        },
        list: _promptListOf(state: state),
        origin: _alignmentOf(globalPoint: origin),
      ),
    );
    _transition.forward();
    _offerSearch();
    cubit.reportPromptsOpened(entry: entry);
    if (!_isSesoriChat) cubit.setPromptsOpen(isOpen: true);
  }

  bool get _isSesoriChat => _body.pageChrome?.isSesoriChat ?? false;

  /// Where [globalPoint] lies on the page, as the transition's scale origin.
  Alignment _alignmentOf({required Offset globalPoint}) => switch (context.findRenderObject()) {
    final RenderBox box when box.hasSize && !box.size.isEmpty => FractionalOffset.fromOffsetAndSize(
      box.globalToLocal(globalPoint),
      box.size,
    ),
    _ => Alignment.center,
  };

  void _openPromptsFromBar({required Offset origin}) =>
      _openPrompts(origin: origin, entry: AnalyticsPromptsEntry.sessionBar);

  /// Grows the Prompts screen from the pinching fingers.
  void _openPromptsFromPinch({required Offset focalPoint}) =>
      _openPrompts(origin: focalPoint, entry: AnalyticsPromptsEntry.pinch);

  /// The Prompts screen over the list of every prompt.
  Widget _buildFullPromptList({
    required BuildContext context,
    required ({String? anchorMessageId, TranscriptPromptList list, Alignment origin}) prompts,
    required SessionDetailLoaded state,
  }) => SessionPromptsView(
    sessionId: _body.sessionId,
    prompts: prompts.list,
    anchorMessageId: prompts.anchorMessageId,
    maxWidth: _body.pageChrome?.columnWidths.transcript,
    // A list from the prompt index already holds every prompt.
    onLoadEarlier: state.olderMessagesCursor == null || prompts.list.isIndexed
        ? null
        : () => unawaited(context.read<SessionDetailCubit>().loadOlderMessages()),
    // The cubit ignores an older-page load while a refresh runs.
    isLoadingAll: state.isLoadingPromptIndex,
    isLoadEarlierBusy: state.isLoadingOlderMessages || state.isRefreshing,
    autofocusSearch: _body.pageChrome != null,
    onPromptTap: _returnToPrompt,
    onLoadThrough: _loadForPrompts,
    onClose: _closePrompts,
  );

  /// The prompts the transcript renders from [state]'s messages, the one before
  /// them, and every other it has not loaded once the prompt index has arrived.
  static TranscriptPromptList _promptListOf({required SessionDetailLoaded state}) {
    final messages = state.messages;
    final turns = const TranscriptTurnBuilder().build(
      messages: messages,
      hasOlderMessages: state.olderMessagesCursor != null,
      turnEndMessageIds: state.interruptedTurn.turnEndMessageIds,
    );
    return const TranscriptPromptListBuilder().build(
      messages: messages,
      turns: turns,
      userMessagesBefore: state.userMessagesBeforeOldest,
      promptBefore: state.promptBeforeOldest,
      index: state.promptIndex,
      olderMessagesCursor: state.olderMessagesCursor,
    );
  }

  /// Loads what a tap on the unloaded message [messageId] at [seq] moves to. One
  /// near the loaded messages joins them. A farther one loads as an old part
  /// of the chat, so reaching it never loads everything in between.
  Future<LoadThroughOutcome> _loadMessage({required String messageId, required int seq}) async {
    final opening = await context.read<MessageWindowCubit>().open(
      messageId: messageId,
      seq: seq,
      transcriptCursor: switch (context.read<SessionDetailCubit>().state) {
        SessionDetailLoaded(:final olderMessagesCursor) => olderMessagesCursor,
        SessionDetailLoading() || SessionDetailFailed() || SessionDetailHarnessUnavailable() => null,
      },
    );
    if (!mounted) return const LoadThroughSuperseded();
    return switch (opening) {
      MessageWindowOpening.ready => const LoadThroughLoaded(),
      MessageWindowOpening.loadThrough => await _loadThrough(messageId: messageId, seq: seq),
      MessageWindowOpening.messageGone => const LoadThroughTargetMissing(),
      MessageWindowOpening.failed => const LoadThroughFailed(),
      MessageWindowOpening.superseded => const LoadThroughSuperseded(),
    };
  }

  /// The old part of the chat to show in place of the live transcript, if any.
  MessageWindow? _windowOf({required BuildContext context}) {
    final cubit = context.watch<MessageWindowCubit>();
    return switch (cubit.state) {
      MessageWindowClosed() => null,
      final MessageWindowLoaded loaded => MessageWindow(
        loaded: loaded,
        onLoadOlder: cubit.loadOlder,
        onLoadNewer: cubit.loadNewer,
        onLoadThrough: _openPromptAbove,
        onLeave: _returnToLatest,
        onShown: (handle) => _windowHandle = handle,
      ),
    };
  }

  /// Loads for a tap on the Prompts screen. Closing the screen cancels the move.
  Future<LoadThroughOutcome> _loadForPrompts({required String messageId, required int seq}) async {
    final outcome = await _loadMessage(messageId: messageId, seq: seq);
    if (mounted && _prompts == null) context.read<MessageWindowCubit>().cancelOpening();
    return outcome;
  }

  /// Opens the part around the prompt pinned above an old part.
  Future<LoadThroughOutcome> _openPromptAbove({required String messageId, required int seq}) async {
    final outcome = await _loadMessage(messageId: messageId, seq: seq);
    if (mounted && outcome is LoadThroughLoaded) unawaited(_moveTo(messageId: messageId));
    return outcome;
  }

  /// Shows [messageId], in its old part when one has loaded for it, else in
  /// the live transcript. Completes once the transcript has landed on it.
  Future<void> _moveTo({required String messageId}) async {
    if (!context.read<MessageWindowCubit>().show(messageId: messageId)) {
      return await _jumpNotifier.jumpTo(messageId: messageId);
    }
    // Its list takes the jump once it is built.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) await _windowHandle?.jumpNotifier.jumpTo(messageId: messageId);
  }

  /// Leaves an old part, if one shows, for the newest message.
  void _returnToLatest() {
    context.read<MessageWindowCubit>().leave();
    _jumpNotifier.returnToLatest();
  }

  /// Loads the transcript up to an unloaded prompt for the Prompts screen.
  /// The range's prompts join the open screen, and a landed target is in the
  /// transcript's rows before the screen asks to move to it.
  Future<LoadThroughOutcome> _loadThrough({required String messageId, required int seq}) async {
    final cubit = context.read<SessionDetailCubit>();
    final outcome = await cubit.loadMessagesThrough(messageId: messageId, seq: seq);
    if (!mounted) return outcome;
    if (outcome case LoadThroughLoaded() || LoadThroughTargetMissing()) {
      if (cubit.state case final SessionDetailLoaded state) _relistPrompts(state: state);
      await WidgetsBinding.instance.endOfFrame;
    }
    return outcome;
  }

  /// Lists the prompts afresh once an older page or the prompt index has
  /// landed, whether the screen asked for the page or the transcript already
  /// had it loading as the screen opened, so the new prompts join the screen.
  void _relistPrompts({required SessionDetailLoaded state}) {
    final prompts = _prompts;
    if (prompts == null) return;
    setState(
      () => _prompts = (
        anchorMessageId: prompts.anchorMessageId,
        list: _promptListOf(state: state),
        origin: prompts.origin,
      ),
    );
  }

  /// Takes the Prompts screen back the way it came: the close button, Escape,
  /// back and a tapped prompt all come here. One still settling from an edge
  /// swipe slides out instead. It is removed once fully gone.
  void _closePrompts() {
    if (mounted) _transition.reverse();
  }

  /// Moves the transcript to [messageId], then closes the Prompts screen once
  /// the move has landed beneath it, so none of its jumps show.
  void _returnToPrompt({required String messageId}) {
    // A far tap's load can land while the screen is already leaving; closing
    // it cancelled the move.
    if (_transition.status == AnimationStatus.reverse) return context.read<MessageWindowCubit>().cancelOpening();
    unawaited(_moveTo(messageId: messageId).then((_) => _closePrompts()));
  }

  /// An edge swipe takes the open screen, or one still settling from the last
  /// swipe, but never one midway through opening or closing.
  void _startEdgeSwipe(DragStartDetails _) {
    if (!_transition.isCompleted && _gesture is! _EdgeSwipe) return;
    _transition.stop();
    _gesture = const _EdgeSwipe();
  }

  /// Moves the screen with the finger, pixel for pixel.
  void _updateEdgeSwipe(DragUpdateDetails details) {
    final width = context.size?.width ?? 0;
    if (_gesture is! _EdgeSwipe || width <= 0) return;
    _transition.value -= details.delta.dx / width;
  }

  /// Closes the screen when released past halfway or flung right, and springs
  /// it back otherwise, carrying the finger's [pixelsPerSecond] into either.
  void _settleEdgeSwipe({required double pixelsPerSecond}) {
    final width = context.size?.width ?? 0;
    if (_gesture is! _EdgeSwipe || width <= 0) return;
    final velocity = -pixelsPerSecond / width;
    final closes = velocity.abs() >= _kEdgeSwipeFlingVelocity ? velocity < 0 : _transition.value < 0.5;
    // A release at rest still needs a direction, so it leaves from rest.
    if (closes) {
      _transition.fling(velocity: math.min(velocity, -_kReleaseRestVelocity));
    } else {
      final settled = _transition.fling(velocity: math.max(velocity, _kReleaseRestVelocity));
      // Left to close later by the way it came; a new swipe cancels this.
      unawaited(settled.then((_) => _gesture = null));
    }
  }

  /// A pinch out takes the open screen, never one still moving. At rest the
  /// screen sits the same whether a pinch holds it or not, so taking it over
  /// needs no rebuild; the fingers' first move brings one.
  bool _startPinchOut({required Offset focalPoint}) {
    if (_prompts == null || !_transition.isCompleted) return false;
    _gesture = _PinchOut(
      focus: _alignmentOf(globalPoint: focalPoint),
      moved: Offset.zero,
      easesBackFrom: null,
    );
    return true;
  }

  /// Runs the transition as far as the fingers have spread, drifting the
  /// screen with them; the transition's change rebuilds it. Only a pinch
  /// [_startPinchOut] took reports here.
  void _followPinchOut({required double progress, required Offset moved}) {
    if (_gesture case _PinchOut(:final focus)) {
      _gesture = _PinchOut(focus: focus, moved: moved, easesBackFrom: null);
      _transition.value = (1 - progress).clamp(_kPinchOutMargin, 1 - _kPinchOutMargin);
    }
  }

  /// Finishes closing from where the fingers let go, carrying their
  /// [velocity] in, or eases back open.
  void _releasePinchOut({required bool closes, required double velocity}) {
    if (closes) {
      // A release at rest still needs a direction, so it leaves from rest.
      _transition.fling(velocity: math.min(-velocity, -_kReleaseRestVelocity));
    } else if (_gesture case _PinchOut(:final focus, :final moved)) {
      _gesture = _PinchOut(focus: focus, moved: moved, easesBackFrom: _transition.value);
      final settled = _transition.animateTo(1, duration: _kPromptsTransition, curve: Curves.easeOutCubic);
      unawaited(settled.then((_) => _gesture = null));
    }
  }

  void _showNotice(SessionDetailNotice notice) {
    if (!_isCurrentPage) return;
    final alert = switch (notice) {
      // Not an alert: the edit waits on the user's answer.
      SessionDetailEditBusy() => null,
      SessionDetailQueueCancellationFailed() => (
        context.loc.sessionDetailQueueCancellationFailed,
        null,
        PregoPopupAlertsNotificationsVariant.warning,
        const Duration(seconds: 3),
      ),
      SessionDetailQueueRemovalFailed() => (
        context.loc.sessionDetailQueueRemovalFailed,
        null,
        PregoPopupAlertsNotificationsVariant.warning,
        const Duration(seconds: 3),
      ),
      SessionDetailQueueRetryFailed() => (
        context.loc.sessionDetailSendFailed,
        null,
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 3),
      ),
      SessionDetailTakeBackRefused(:final refusal) => (
        _takeBackRefusalText(refusal: refusal),
        null,
        PregoPopupAlertsNotificationsVariant.warning,
        const Duration(seconds: 3),
      ),
      SessionDetailPromptOptionsUpdated() => (
        context.loc.sessionDetailPromptOptionsUpdated,
        null,
        PregoPopupAlertsNotificationsVariant.warning,
        const Duration(seconds: 3),
      ),
      SessionDetailPromptOptionsRecoveryFailed() => (
        context.loc.sessionDetailPromptOptionsRecoveryFailed,
        null,
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 3),
      ),
      SessionDetailAuthenticationRequired(:final actionHint) => (
        context.loc.sessionDetailAuthenticationRequired,
        // A toast shows plain text, so a command in the hint loses its backticks.
        markdownPlainText(markdown: actionHint, nameImage: null),
        PregoPopupAlertsNotificationsVariant.warning,
        const Duration(seconds: 8),
      ),
      SessionDetailAutoContinuationUnavailable() => (
        context.loc.sessionAutoContinuationUnavailable,
        null,
        PregoPopupAlertsNotificationsVariant.warning,
        const Duration(seconds: 5),
      ),
      SessionDetailAutoContinuationUpdateFailed() => (
        context.loc.sessionAutoContinuationUpdateFailed,
        null,
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 5),
      ),
      SessionDetailBackgroundCommandStopFailed(:final count, :final reason) => (
        context.loc.sessionBackgroundCommandStopFailed(count),
        reason ?? context.loc.sessionBackgroundCommandStopFailedBody(count),
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 6),
      ),
      SessionDetailWakeUpCancelFailed() => (
        context.loc.sessionWakeUpCancelFailed,
        null,
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 5),
      ),
      SessionDetailApprovalUpdateFailed() => (
        context.loc.sessionApprovalUpdateFailed,
        null,
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 5),
      ),
      SessionDetailStopAcceptingEditsFailed() => (
        context.loc.sessionStopAcceptingEditsFailed,
        null,
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 5),
      ),
      SessionDetailAutoContinuationAlreadySubmitted() => (
        context.loc.sessionAutoContinuationAlreadySubmitted,
        null,
        PregoPopupAlertsNotificationsVariant.warning,
        const Duration(seconds: 5),
      ),
      SessionDetailEditRefused(:final reason) => (
        context.loc.sessionDetailEditRefused,
        reason ?? context.loc.sessionDetailEditRefusedBody,
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 6),
      ),
      SessionDetailEditOptionsChanged() => (
        context.loc.sessionDetailEditOptionsChanged,
        null,
        PregoPopupAlertsNotificationsVariant.warning,
        const Duration(seconds: 5),
      ),
      SessionDetailEditStopFailed() => (
        context.loc.sessionDetailEditStopFailed,
        null,
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 5),
      ),
      SessionDetailEditFailed() => (
        context.loc.sessionDetailEditFailed,
        null,
        PregoPopupAlertsNotificationsVariant.error,
        const Duration(seconds: 6),
      ),
    };
    if (alert == null) {
      unawaited(_offerStopAndResend());
      return;
    }
    final (title, message, variant, duration) = alert;
    PregoPopupAlertPresenter.of(context).show(
      title: title,
      content: PregoPopupAlertContent(message: message),
      variant: variant,
      duration: duration,
    );
  }

  Future<void> _offerStopAndResend() async {
    final cubit = context.read<SessionDetailCubit>();
    if (await showEditBusyDialog(context: context) ?? false) await cubit.stopAndResendEdit();
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final state = context.watch<SessionDetailCubit>().state;
    final fallbackTitle = _body.sessionTitle ?? loc.sessionDetailTitle;
    final title = switch (state) {
      SessionDetailLoaded(:final sessionTitle) => sessionTitle ?? fallbackTitle,
      SessionDetailHarnessUnavailable(:final session) => session.title ?? fallbackTitle,
      SessionDetailLoading() || SessionDetailFailed() => fallbackTitle,
    };
    final statusWarning = switch (state) {
      SessionDetailLoaded(isArchived: true) => null,
      SessionDetailLoaded(:final SessionInteractionLegacyUnverified interaction) => interaction,
      SessionDetailLoaded(:final SessionInteractionAvailable interaction) when interaction.refreshError != null =>
        interaction,
      SessionDetailLoaded() ||
      SessionDetailLoading() ||
      SessionDetailHarnessUnavailable() ||
      SessionDetailFailed() => null,
    };
    final banner = statusWarning == null
        ? _body.banner
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ?_body.banner,
              _buildHarnessNotice(interaction: statusWarning, historyUnavailable: false),
            ],
          );
    final pageChrome = _body.pageChrome;
    // Whatever replaces the unavailable notice, a load or a failure,
    // cross-fades with it. Every other change updates the content in place.
    // The leaving notice holds still, so its Recheck keeps the spinner rather
    // than turning back as it fades, and it no longer takes taps.
    final content = AnimatedSwitcher(
      duration: transcriptMotionDuration,
      switchInCurve: transcriptMotionCurve,
      switchOutCurve: transcriptMotionReverseCurve,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.passthrough,
        children: [
          for (final child in previous)
            _switcherEntry(
              key: child.key,
              leaving: true,
              child: TickerMode(enabled: false, child: child),
            ),
          if (current != null)
            _switcherEntry(
              key: current.key,
              leaving: false,
              child: TickerMode(enabled: true, child: current),
            ),
        ],
      ),
      child: KeyedSubtree(
        key: ValueKey(_shellHandoffs),
        // Clear of a cutout or, on a foldable, the clock beside the page.
        child: SafeArea(
          top: false,
          bottom: false,
          child: _buildContent(context: context, state: state, columnWidths: pageChrome?.columnWidths),
        ),
      ),
    );
    final openPrompts = state is SessionDetailLoaded ? _openPromptsFromBar : null;
    final prompts = _prompts;
    final promptsState = state is SessionDetailLoaded ? state : null;
    final promptsOpen = prompts != null && promptsState != null;
    // The screen lies over the page, which stays built beneath it, unmoved and
    // out of reach, so closing it returns to the transcript as it was left.
    final page = PopScope(
      canPop: !promptsOpen,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : _closePrompts(),
      child: Stack(
        children: [
          ExcludeFocus(
            excluding: promptsOpen,
            child: ExcludeSemantics(
              excluding: promptsOpen,
              child: _buildPage(
                context: context,
                state: state,
                title: title,
                banner: banner,
                content: content,
                openPrompts: openPrompts,
              ),
            ),
          ),
          if (promptsOpen)
            Positioned.fill(
              child: _buildPromptsTransition(
                context: context,
                origin: prompts.origin,
                layer: Stack(
                  children: [
                    Positioned.fill(
                      child: TranscriptPinchDetector(
                        pinch: TranscriptPinchOut(
                          onStart: _startPinchOut,
                          onProgress: _followPinchOut,
                          onRelease: _releasePinchOut,
                        ),
                        child: _isSesoriChat
                            ? ChatPromptsView(
                                sessionId: _body.sessionId,
                                anchorMessageId: prompts.anchorMessageId,
                                maxWidth: pageChrome?.columnWidths.transcript,
                                filterChipSize: pageChrome?.searchChipSize ?? PregoFilterChipSize.regular,
                                autofocusSearch: pageChrome != null,
                                onLoadThrough: _loadForPrompts,
                                onMessageTap: _returnToPrompt,
                                onClose: _closePrompts,
                                onUnsupported: () => context.read<SessionDetailCubit>().setPromptsOpen(isOpen: true),
                                fullListBuilder: (context) => _buildFullPromptList(
                                  context: context,
                                  prompts: prompts,
                                  state: promptsState,
                                ),
                              )
                            : _buildFullPromptList(context: context, prompts: prompts, state: promptsState),
                      ),
                    ),
                    if (Theme.of(context).platform == TargetPlatform.iOS)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: _kEdgeSwipeWidth + MediaQuery.paddingOf(context).left,
                        // Translucent, so a tap in the strip still reaches the row under it.
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragStart: _startEdgeSwipe,
                          onHorizontalDragUpdate: _updateEdgeSwipe,
                          onHorizontalDragEnd: (details) =>
                              _settleEdgeSwipe(pixelsPerSecond: details.velocity.pixelsPerSecond.dx),
                          onHorizontalDragCancel: () => _settleEdgeSwipe(pixelsPerSecond: 0),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    // Any older page landing while the screen is up joins it, also one the
    // transcript was already loading when the screen opened, and so does the
    // prompt index once it arrives. A load and a refresh both drop the index
    // before it is fetched again, so it only ever arrives onto none. Dropping it
    // leaves the open list as it was, like any other transcript change.
    return MultiBlocListener(
      listeners: [
        BlocListener<SessionDetailCubit, SessionDetailState>(
          listenWhen: (previous, current) =>
              previous is SessionDetailLoaded &&
              current is SessionDetailLoaded &&
              ((previous.isLoadingOlderMessages && !current.isLoadingOlderMessages) ||
                  (previous.promptIndex == null && current.promptIndex != null)),
          listener: (context, state) {
            if (state is SessionDetailLoaded) _relistPrompts(state: state);
          },
        ),
        BlocListener<SessionDetailCubit, SessionDetailState>(
          listenWhen: (previous, current) =>
              previous is SessionDetailHarnessUnavailable && current is! SessionDetailHarnessUnavailable,
          listener: (context, state) => setState(() => _shellHandoffs++),
        ),
        BlocListener<MessageWindowCubit, MessageWindowState>(
          listenWhen: (previous, current) =>
              previous is MessageWindowLoaded && !previous.isStale && current is MessageWindowLoaded && current.isStale,
          listener: (context, _) => PregoPopupAlertPresenter.of(context).show(
            title: context.loc.transcriptPromptsRefreshed,
            variant: PregoPopupAlertsNotificationsVariant.error,
          ),
        ),
      ],
      child: SentBubbleLanding(child: page),
    );
  }

  /// The Prompts [layer] over a dimmed page: it fades in while growing from
  /// [origin] and reverses on the way out, a plain fade under reduced motion.
  /// It follows the finger while an edge swipe moves it. A pinch out instead
  /// swells it around the fingers and drifts it with them, readable for the
  /// first third of the spread and dissolving into the transcript over the
  /// rest, so nothing moves against the fingers. Only the dim and the layer's
  /// placement change per frame; the layer is recomposited, not repainted,
  /// and the page beneath is never touched.
  Widget _buildPromptsTransition({required BuildContext context, required Alignment origin, required Widget layer}) {
    final reducedMotion = context.isReducedMotion;
    // The transition repaints only itself each frame, never the page beneath
    // with its transcript, composer and blurred halos, and only places the
    // screen, which it never repaints.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _transition,
        child: RepaintBoundary(child: layer),
        builder: (context, layer) {
          final value = _transition.value;
          final gesture = _gesture;
          // How far a pinch out has taken the screen, and how much of it shows.
          final pinched = 1 - value;
          final pinchShown = 1 - _kPinchOutDissolve.transform(pinched);
          final _PromptsPose pose = switch (gesture) {
            null => (
              dim: _shown.value,
              opacity: _fade.value,
              slide: 0,
              drift: Offset.zero,
              scale: reducedMotion ? 1 : _kPromptsGrowFrom + (1 - _kPromptsGrowFrom) * _shown.value,
              alignment: origin,
            ),
            _EdgeSwipe() => (dim: value, opacity: 1, slide: 1 - value, drift: Offset.zero, scale: 1, alignment: origin),
            // Linear in the spread, so the screen answers the fingers evenly; a
            // release's own curve or speed takes the rest of the way.
            _PinchOut(:final focus, :final moved, :final easesBackFrom) => (
              dim: pinchShown,
              opacity: pinchShown,
              slide: 0,
              drift: easesBackFrom == null ? moved : moved * (pinched / (1 - easesBackFrom)),
              scale: reducedMotion ? 1 : 1 + _kPinchOutSwell * pinched,
              alignment: focus,
            ),
          };
          // One tree shape in every mode, so the layer keeps its state and scroll
          // when a gesture takes it over.
          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: Colors.black.withValues(alpha: _kPromptsDim * pose.dim)),
              // A leaving screen takes no more taps, so a second row tap cannot
              // move the transcript again while it fades.
              IgnorePointer(
                ignoring: _transition.status == AnimationStatus.reverse,
                child: Opacity(
                  opacity: pose.opacity,
                  child: FractionalTranslation(
                    translation: Offset(pose.slide, 0),
                    child: Transform.translate(
                      offset: pose.drift,
                      child: Transform.scale(
                        scale: pose.scale,
                        alignment: pose.alignment,
                        // The swiped screen casts a shadow on the page it uncovers. It
                        // lies beyond the screen's edge whenever the swipe starts or ends.
                        child: DecoratedBox(
                          decoration: BoxDecoration(boxShadow: gesture is _EdgeSwipe ? _kEdgeSwipeShadow : null),
                          child: layer,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPage({
    required BuildContext context,
    required SessionDetailState state,
    required String title,
    required Widget? banner,
    required Widget content,
    required void Function({required Offset origin})? openPrompts,
  }) {
    final loc = context.loc;
    final pageChrome = _body.pageChrome;
    final menuEntriesBuilder = _body.menuEntriesBuilder;
    final session = state.hydratedSession;
    final canConfigureContinuation =
        !_body.readOnly &&
        session?.time?.archived == null &&
        !(state is SessionDetailLoaded && state.isArchived) &&
        session?.autoContinuation?.followsComputerSetting != true;
    final isBusy = switch (state) {
      SessionDetailLoaded(:final shownSessionStatus, :final childStatuses) => hasActiveWork(
        sessionStatus: shownSessionStatus,
        childStatuses: childStatuses,
      ),
      SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => false,
    };
    // A shell's entries can all drop out, such as MCP for a harness without
    // it, and More must not open an empty menu. Built once per page build and
    // reused by the menu.
    final shellMenuEntries = switch ((session, menuEntriesBuilder)) {
      (final session?, final builder?) => builder(
        context: context,
        session: session,
        isBusy: isBusy,
      ),
      _ => const <PregoMenuEntry>[],
    };
    if (pageChrome != null) {
      return _PageFocus(
        child: Scaffold(
          // The transcript scrolls under the header, which fades it out there.
          body: PregoTopBarOverlay(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            bar: pageChrome.headerBuilder(
              context: context,
              title: title,
              isBusy: isBusy,
              session: session,
              onShowPrompts: openPrompts,
            ),
            child: Builder(
              builder: (context) {
                // The header's height, or what the host lays over the page's top,
                // such as Sesori's header on a phone: it insets the banner when
                // there is one, otherwise the transcript, which then scrolls under it.
                final topInset = MediaQuery.paddingOf(context).top;
                return Column(
                  children: [
                    if (banner != null)
                      Padding(
                        padding: EdgeInsetsDirectional.only(top: topInset),
                        child: banner,
                      ),
                    // Clipped, so a pinned prompt pushed out over the top edge, and
                    // its halo, slide under the header instead of painting over it.
                    Expanded(
                      child: ClipRect(
                        child: PregoTopBarInsetScope(
                          baseInset: banner == null ? topInset : 0,
                          bannerHeight: const AlwaysStoppedAnimation<double>(0),
                          child: content,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    }
    // The floating glass bar's centred title shares one row with its controls,
    // and on a phone that row runs out first: every control it carries is taken
    // out of the title. So it keeps only those the reader acts on here — Prompts
    // and the menu — and the session's progress is left to the transcript, the
    // composer and the sub-agents bar, which all report it already.
    final actions = <Widget>[
      SessionDetailActionSwitcher(
        surface: SessionDetailActionSurface.glass,
        gapAfter: PregoSpacing.md,
        child: openPrompts == null
            ? null
            : Builder(
                builder: (buttonContext) => PregoButtonsIconGlass(
                  key: const Key("session-detail-prompts"),
                  icon: TablerRegular.list_details,
                  semanticLabel: loc.transcriptPrompts,
                  onPressed: () => openPrompts(origin: buttonContext.globalCentre),
                ),
              ),
      ),
      // Shells restrict mutating menu entries to their valid session owners;
      // read-only entries can also inspect a child session.
      SessionDetailActionSwitcher(
        surface: SessionDetailActionSurface.glass,
        gapAfter: 0,
        child: session == null || (shellMenuEntries.isEmpty && !canConfigureContinuation)
            ? null
            : PregoAnchorMenu(
                flat: true,
                menuWidth: 240,
                entriesBuilder: () => [
                  if (canConfigureContinuation) sessionAutoContinuationMenuEntry(context: context, session: session),
                  ...shellMenuEntries,
                ],
                triggerBuilder: (context, openMenu) => PregoButtonsIconGlass(
                  key: const Key("session-detail-more"),
                  icon: TablerRegular.dots,
                  semanticLabel: loc.sessionDetailMoreActions,
                  onPressed: openMenu,
                ),
              ),
      ),
    ];
    return PregoGlassScaffold(
      title: title,
      // Names the added account the session runs on; the computer's own
      // login shows no subtitle.
      subtitleText: switch (state) {
        SessionDetailLoaded(:final session, account: final account?) => loc.harnessAccountName(
          PregoBrandLogo.displayNameFor(session.pluginId),
          account.label,
        ),
        SessionDetailLoaded() ||
        SessionDetailLoading() ||
        SessionDetailHarnessUnavailable() ||
        SessionDetailFailed() => null,
      },
      titleLeading: null,
      titleKeptSuffix: sessionForkTitleSuffix,
      banner: banner,
      // A chat owns its own (reversed) scroll, so there is no top-anchored
      // scroll for a large title to collapse against. Use the fixed, centred
      // inline title (Figma "Middle Title") instead.
      titleMode: PregoTopNavigationTitleMode.inline,
      // The chat owns its own scroll and insets itself, so the messages scroll
      // behind the transparent bar like every other screen. Skip the auto top
      // spacer that would otherwise confine the loaded view below the bar.
      reserveBarSpace: false,
      // The loaded view fills the viewport and the chat list owns its own
      // (reversed) scroll, so the outer page must not scroll — otherwise a drag
      // that starts on the pinned composer overscrolls/bounces the whole page.
      scrollable: false,
      // Toolbar navigation is explicit: unlike Android system back, it must
      // not be vetoed by the composer's keyboard-dismissal PopScope. A pushed
      // child detail still pops to its parent. The base compact detail uses the
      // typed parent route rather than asking go_router to derive it from
      // decoded path parameters, which would turn path-like project IDs back
      // into literal slashes and make the parent URL unmatchable.
      onBack: _body.onBack,
      automaticallyImplyLeading: _body.onBack != null,
      // One group, whose actions bring their own gaps, so the bar's spacing
      // never sees an empty slot.
      actions: [Row(mainAxisSize: MainAxisSize.min, children: actions)],
      slivers: [
        // The loaded view is a chat filling the pane with the composer floating
        // over its bottom. With reserveBarSpace: false there is no top spacer, so
        // hasScrollBody: true gives it the full viewport height behind the
        // bar — the chat scrolls behind the transparent bar and insets its
        // own content below it (composer stays anchored at the
        // bottom and rides above the keyboard). The chat owns its own
        // reversed scroll controller, so the large title can't collapse with
        // it; the inline title is used instead, as on the new-session screen.
        SliverFillRemaining(
          hasScrollBody: switch (state) {
            SessionDetailLoading(launchHandoff: _?) => true,
            // Sesori's chat placeholder fills the pane, as the chat does.
            SessionDetailLoading() when _showsSesoriPlaceholder(context: context, loading: state) => true,
            // The notice and the error view scroll within the viewport, so
            // large text never runs them past a page that does not scroll.
            SessionDetailLoaded() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => true,
            // Queued messages sit below the status, which then fills the rest.
            SessionDetailLoading(:final awaitingBridgeSubmissions, :final launchFollowUps, :final queuedMessages) =>
              _owesMessages(
                awaitingBridgeSubmissions: awaitingBridgeSubmissions,
                launchFollowUps: launchFollowUps,
                queuedMessages: queuedMessages,
              ),
          },
          child: content,
        ),
      ],
    );
  }

  Widget _buildContent({
    required BuildContext context,
    required SessionDetailState state,
    required SessionDetailColumnWidths? columnWidths,
  }) {
    final loc = context.loc;
    final launchView = _launchView;
    _launchView = switch (state) {
      SessionDetailLoading(launchHandoff: _?) => state,
      SessionDetailLoading() ||
      SessionDetailLoaded() ||
      SessionDetailHarnessUnavailable() ||
      SessionDetailFailed() => null,
    };
    return switch (state) {
      // A session this surface just created keeps showing its first message,
      // in the rect the new-session screen drew it, instead of a status.
      SessionDetailLoading(launchHandoff: final handoff?) => _buildLaunch(
        context: context,
        loading: state,
        handoff: handoff,
        columnWidths: columnWidths,
      ),
      // Sesori's chat keeps its shape while it loads, so it takes over from
      // the home's placeholder without a jump.
      final SessionDetailLoading loading when _showsSesoriPlaceholder(context: context, loading: loading) =>
        SesoriChatPlaceholder(
          blockedNote: loc.sesoriChatLoadingNote,
          status: null,
          showsRows: true,
          transcriptWidth: columnWidths?.transcript ?? double.infinity,
          composerWidth: columnWidths?.composer ?? double.infinity,
          appearDelay: Duration.zero,
        ),
      // A reload from a failed or blocked first load keeps what is still owed.
      SessionDetailLoading(
        :final awaitingBridgeSubmissions,
        :final launchFollowUps,
        :final queuedMessages,
        :final lockedPromptIds,
        :final promptTurnShapes,
      ) =>
        _withOwedMessages(
          context: context,
          status: PregoLaunchStatus(
            semanticsLabel: loc.sessionDetailLoadingSemantics,
            messages: [
              loc.newSessionLoadingMessage1,
              loc.newSessionLoadingMessage2,
              loc.newSessionLoadingMessage3,
            ],
          ),
          awaitingBridgeSubmissions: awaitingBridgeSubmissions,
          launchFollowUps: launchFollowUps,
          queuedMessages: queuedMessages,
          lockedPromptIds: lockedPromptIds,
          promptTurnShapes: promptTurnShapes,
          columnWidths: columnWidths,
          harnessName: null,
        ),
      final SessionDetailLoaded loaded =>
        _body.readOnly || loaded.isArchived
            ? SessionDetailLoadedView.readOnly(
                projectId: _body.projectId,
                sessionId: _body.sessionId,
                state: _takingOverFromLaunchView(loaded: loaded, launchView: launchView),
                onShowPendingQuestions: _showPendingQuestions,
                onShowPendingPermissions: _showPendingPermissions,
                openRequestSheet: _openRequestSheet,
                bottomControls: _buildReadOnlyControls(loaded: loaded),
                columnWidths: columnWidths,
                currentPromptId: _currentPromptId,
                jumpNotifier: _jumpNotifier,
                onPinchIn: _openPromptsFromPinch,
                window: _windowOf(context: context),
              )
            : SessionDetailLoadedView.interactive(
                projectId: _body.projectId,
                sessionId: _body.sessionId,
                state: _takingOverFromLaunchView(loaded: loaded, launchView: launchView),
                onShowPendingQuestions: _showPendingQuestions,
                onShowPendingPermissions: _showPendingPermissions,
                openRequestSheet: _openRequestSheet,
                bottomControls: _buildComposerOrNotice(context: context, loaded: loaded),
                columnWidths: columnWidths,
                currentPromptId: _currentPromptId,
                jumpNotifier: _jumpNotifier,
                onPinchIn: _openPromptsFromPinch,
                window: _windowOf(context: context),
              ),
      SessionDetailHarnessUnavailable(
        :final interaction,
        :final session,
        :final awaitingBridgeSubmissions,
        :final launchFollowUps,
        :final queuedMessages,
        :final lockedPromptIds,
        :final promptTurnShapes,
      ) =>
        _withOwedMessages(
          context: context,
          status: _scrollingStatus(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!_body.readOnly && session.time?.archived == null)
                  SessionAutoContinuationNotice(
                    view: session.autoContinuation,
                    updating: state.autoContinuationUpdatePending,
                    canInteract: interaction.canInteract,
                    onEnabledChanged: (enabled) =>
                        unawaited(context.read<SessionDetailCubit>().setAutoContinuation(enabled: enabled)),
                  ),
                _buildHarnessNotice(interaction: interaction, historyUnavailable: true),
              ],
            ),
          ),
          awaitingBridgeSubmissions: awaitingBridgeSubmissions,
          launchFollowUps: launchFollowUps,
          queuedMessages: queuedMessages,
          lockedPromptIds: lockedPromptIds,
          promptTurnShapes: promptTurnShapes,
          columnWidths: columnWidths,
          harnessName: PregoBrandLogo.displayNameFor(session.pluginId),
        ),
      SessionDetailFailed(
        :final reason,
        :final awaitingBridgeSubmissions,
        :final launchFollowUps,
        :final queuedMessages,
        :final lockedPromptIds,
        :final promptTurnShapes,
      ) =>
        _withOwedMessages(
          context: context,
          status: _scrollingStatus(
            child: SessionDetailErrorView(reason: reason, onRetry: () => context.read<SessionDetailCubit>().reload()),
          ),
          awaitingBridgeSubmissions: awaitingBridgeSubmissions,
          launchFollowUps: launchFollowUps,
          queuedMessages: queuedMessages,
          lockedPromptIds: lockedPromptIds,
          promptTurnShapes: promptTurnShapes,
          columnWidths: columnWidths,
          harnessName: null,
        ),
    };
  }

  /// Whether [loading] is Sesori's chat loading with nothing of the user's to
  /// show yet, which its placeholder stands in for.
  static bool _showsSesoriPlaceholder({required BuildContext context, required SessionDetailLoading loading}) =>
      SesoriChatActions.maybeOf(context) != null &&
      loading.launchHandoff == null &&
      !_owesMessages(
        awaitingBridgeSubmissions: loading.awaitingBridgeSubmissions,
        launchFollowUps: loading.launchFollowUps,
        queuedMessages: loading.queuedMessages,
      );

  static bool _owesMessages({
    required List<AwaitingBridgeSubmission> awaitingBridgeSubmissions,
    required List<LaunchFollowUp> launchFollowUps,
    required List<QueuedSessionSubmission> queuedMessages,
  }) => awaitingBridgeSubmissions.isNotEmpty || launchFollowUps.isNotEmpty || queuedMessages.isNotEmpty;

  /// A status centred between the bar and the bottom safe area that scrolls
  /// once it outgrows its room.
  static Widget _scrollingStatus({required Widget child}) => Center(
    child: PregoTopBarInsetBuilder(
      builder: (context, topInset, child) => Padding(
        padding: EdgeInsetsDirectional.only(top: topInset),
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: SingleChildScrollView(child: child),
        ),
      ),
      child: child,
    ),
  );

  /// A first load that failed, found the harness blocked, or is loading again,
  /// with [status] above the messages still owed. They keep the launch view's
  /// geometry (bottom-anchored, clear of the device inset, within the
  /// transcript column), so they hold still as the state changes.
  Widget _withOwedMessages({
    required BuildContext context,
    required Widget status,
    required List<AwaitingBridgeSubmission> awaitingBridgeSubmissions,
    required List<LaunchFollowUp> launchFollowUps,
    required List<QueuedSessionSubmission> queuedMessages,
    required Set<String> lockedPromptIds,
    required PromptTurnShapes promptTurnShapes,
    required String? harnessName,
    required SessionDetailColumnWidths? columnWidths,
  }) {
    if (!_owesMessages(
      awaitingBridgeSubmissions: awaitingBridgeSubmissions,
      launchFollowUps: launchFollowUps,
      queuedMessages: queuedMessages,
    )) {
      return status;
    }
    final cubit = context.read<SessionDetailCubit>();
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // The messages below already keep clear of the bottom.
        Expanded(
          child: MediaQuery.removePadding(context: context, removeBottom: true, child: status),
        ),
        Flexible(
          child: SessionLaunchSubmissionView(
            submission: null,
            harnessName: harnessName,
            sendingSince: cubit.launchStartedAt,
            transcriptWidth: columnWidths?.transcript,
            awaitingBridgeSubmissions: awaitingBridgeSubmissions,
            launchFollowUps: launchFollowUps,
            queuedMessages: queuedMessages,
            lockedPromptIds: lockedPromptIds,
            onRetryLaunchFollowUp: cubit.retryLaunchFollowUp,
            onRemoveLaunchFollowUp: cubit.removeLaunchFollowUp,
            onCancelQueuedMessage: cubit.cancelQueuedMessage,
            promptTurnShapes: promptTurnShapes,
            bottomInset: null,
          ),
        ),
      ],
    );
  }

  /// The list's first frame after the launch view shows what that view showed,
  /// then the next brings what the first load found, so all of it eases and
  /// cross-fades from there as any change in the list does, the first message's
  /// row carrying on from the launch's. The composer already has the real state.
  SessionDetailLoaded _takingOverFromLaunchView({
    required SessionDetailLoaded loaded,
    required SessionDetailLoading? launchView,
  }) {
    if (launchView == null) return loaded;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
    return loaded.copyWith(
      launchHandoff: launchView.launchHandoff,
      messages: const [],
      bridgeQueuedPrompts: const [],
      removingBridgePromptIds: const {},
      awaitingBridgeSubmissions: launchView.awaitingBridgeSubmissions,
      // The launch view's shapes, so the first message keeps its card or bubble from its first frame.
      promptTurnShapes: launchView.promptTurnShapes,
      sessionStatus: const SessionStatus.idle(),
      childStatuses: const {},
      children: const [],
      streamingText: const {},
      mainAgentRunning: false,
      backgroundCommands: const [],
    );
  }

  /// The session this surface just created, before its first load: the first
  /// message in the rect the new-session screen drew it, the messages sent
  /// after it, and the composer the launch handed over, so the transcript
  /// fills in above a composer that never moves.
  Widget _buildLaunch({
    required BuildContext context,
    required SessionDetailLoading loading,
    required SessionLaunchHandoff handoff,
    required SessionDetailColumnWidths? columnWidths,
  }) {
    final cubit = context.read<SessionDetailCubit>();
    final composer = switch (loading.seededComposer) {
      SeededComposer(:final composer, :final stagedCommand) => _buildComposer(
        context: context,
        source: LaunchSessionComposerSource(composer: composer, stagedCommand: stagedCommand),
      ),
      null => null,
    };
    final transcript = SessionLaunchSubmissionView(
      submission: handoff.submission,
      harnessName: PregoBrandLogo.displayNameFor(handoff.pluginId),
      transcriptWidth: columnWidths?.transcript,
      sendingSince: handoff.startedAt,
      awaitingBridgeSubmissions: loading.awaitingBridgeSubmissions,
      launchFollowUps: loading.launchFollowUps,
      queuedMessages: loading.queuedMessages,
      lockedPromptIds: loading.lockedPromptIds,
      onRetryLaunchFollowUp: cubit.retryLaunchFollowUp,
      onRemoveLaunchFollowUp: cubit.removeLaunchFollowUp,
      onCancelQueuedMessage: cubit.cancelQueuedMessage,
      promptTurnShapes: loading.promptTurnShapes,
      // The composer sits below rather than over it, so nothing covers it.
      bottomInset: composer == null ? null : 0,
    );
    if (composer == null) return transcript;
    Widget column({required double composerInset}) => Column(
      children: [
        Expanded(child: transcript),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: composerInset),
          child: composer,
        ),
      ],
    );
    if (columnWidths == null) return column(composerInset: 0);
    return LayoutBuilder(
      builder: (context, constraints) =>
          column(composerInset: math.max(0, (constraints.maxWidth - columnWidths.composer) / 2)),
    );
  }

  /// The session composer, under one key in every state that shows it, so the
  /// launch-seeded composer is the loaded view's: its text, attachments, focus
  /// and keyboard carry over the first load.
  Widget? _buildComposer({required BuildContext context, required SessionComposerSource source}) =>
      switch (_body.bottomControlsBuilder) {
        final builder? => KeyedSubtree(
          key: _composerKey,
          child: builder(context: context, projectId: _body.projectId, sessionId: _body.sessionId, source: source),
        ),
        null => null,
      };

  void _showPendingQuestions() {
    final state = context.read<SessionDetailCubit>().state;
    if (state case SessionDetailLoaded(:final pendingQuestions, :final interaction)
        when interaction.canInteract && !_body.readOnly && pendingQuestions.isNotEmpty) {
      _showQuestionModal(pendingQuestions.first);
    }
  }

  void _showPendingPermissions() {
    final state = context.read<SessionDetailCubit>().state;
    if (state case SessionDetailLoaded(:final pendingPermissions, :final interaction)
        when interaction.canInteract && !_body.readOnly && pendingPermissions.isNotEmpty) {
      _showPermissionModal(pendingPermissions.first);
    }
  }

  /// Whether the question's sheet opened.
  bool _showQuestionModal(SesoriQuestionAsked question) {
    if (!_isCurrentPage) return false;
    final cubit = context.read<SessionDetailCubit>();
    // An archived session is audit-only, so its requests are not answerable —
    // treating them as no longer pending both keeps the modal from opening and
    // dismisses one that was already open when the archive landed.
    bool isPending() {
      final state = cubit.state;
      return state is SessionDetailLoaded &&
          !_body.readOnly &&
          !state.isArchived &&
          state.interaction.canInteract &&
          state.pendingQuestions.any((q) => q.id == question.id);
    }

    if (!isPending()) return false;
    cubit.clearNotifications();
    if (question.interactionKind == QuestionInteractionKind.page) {
      _trackOpenSheet(
        sheet: OpenRequestSheet.question,
        isPending: isPending,
        // A page that settled while open stays read-only until closed, so the
        // card comes back for whatever else waits rather than opening it.
        onWithdrawn: _unfoldCard,
        closed: SessionDetailPresentationScope.read(context).openPage(
          context: context,
          requestId: question.id,
          sessionId: question.sessionID,
          // The page's marker carries its title, so the header has it before the lookup.
          title: question.questions.firstOrNull?.header,
        ),
      );
      return true;
    }
    if (question.interactionKind == QuestionInteractionKind.form) {
      _trackOpenSheet(
        sheet: OpenRequestSheet.question,
        isPending: isPending,
        onWithdrawn: null,
        closed: showPendingFormModal(
          context: context,
          requestId: question.id,
          sessionId: question.sessionID,
          createCubit: SessionDetailPresentationScope.read(context).createPendingFormCubit,
          isPendingStream: cubit.stream.map((_) => isPending()).distinct(),
          isPending: isPending,
          onPendingDismissed: () {
            if (mounted) _scheduleNextQuestionModal();
          },
          onCancelUnavailable: () async {
            final success = await cubit.rejectQuestion(question.id);
            if (!mounted) return;
            if (!success) return _showRequestFailure(context.loc.questionRejectFailed);
            _scheduleNextQuestionModal();
          },
          onSettled: () {
            if (!mounted) return;
            cubit.acknowledgeQuestionSettlement(requestId: question.id);
          },
        ),
      );
      return true;
    }
    if (question.interactionKind == QuestionInteractionKind.externalAction) {
      _trackOpenSheet(
        sheet: OpenRequestSheet.question,
        isPending: isPending,
        onWithdrawn: null,
        closed: showExternalActionModal(
          context: context,
          requestId: question.id,
          sessionId: question.sessionID,
          createCubit: SessionDetailPresentationScope.read(context).createExternalActionCubit,
          isPendingStream: cubit.stream.map((_) => isPending()).distinct(),
          isPending: isPending,
          onPendingDismissed: () {
            if (mounted) _scheduleNextQuestionModal();
          },
          onCancelUnavailable: () async {
            final success = await cubit.rejectQuestion(question.id);
            if (!mounted) return;
            if (!success) return _showRequestFailure(context.loc.questionRejectFailed);
            _scheduleNextQuestionModal();
          },
          onSettled: () {
            if (!mounted) return;
            cubit.acknowledgeQuestionSettlement(requestId: question.id);
          },
        ),
      );
      return true;
    }
    var answered = false;
    final draftKey = cubit.questionDraftKey(question: question);
    _trackOpenSheet(
      sheet: OpenRequestSheet.question,
      isPending: isPending,
      onWithdrawn: () => answered ? null : _scheduleNextQuestionModal(),
      closed: QuestionModal.show(
        context,
        question: question,
        initialDrafts: cubit.questionDrafts(key: draftKey),
        // A tapped notification may close the sheet with picks in it. They wait
        // here until the question is settled.
        onClosed: (drafts) {
          if (isPending()) cubit.keepQuestionDrafts(key: draftKey, drafts: drafts);
        },
        isPendingStream: cubit.stream.map((_) => isPending()).distinct(),
        isPending: isPending,
        openExternalLink: SessionDetailPresentationScope.read(context).openExternalLink,
        onReply: (requestId, answers) async {
          answered = true;
          final success = await context.read<SessionDetailCubit>().replyToQuestion(
            requestId: requestId,
            sessionId: question.sessionID,
            answers: answers,
          );
          if (!mounted) return;
          if (!success) return _showRequestFailure(context.loc.questionReplyFailed);
          _scheduleNextQuestionModal();
        },
        onReject: (requestId) async {
          answered = true;
          final success = await context.read<SessionDetailCubit>().rejectQuestion(requestId);
          if (!mounted) return;
          if (!success) return _showRequestFailure(context.loc.questionRejectFailed);
          _scheduleNextQuestionModal();
        },
      ),
    );
    return true;
  }

  /// Whether the permission's sheet opened.
  bool _showPermissionModal(SesoriPermissionAsked permission) {
    if (!_isCurrentPage) return false;
    final cubit = context.read<SessionDetailCubit>();
    bool isPending() {
      final state = cubit.state;
      return state is SessionDetailLoaded &&
          !_body.readOnly &&
          !state.isArchived &&
          state.interaction.canInteract &&
          state.pendingPermissions.any((p) => p.requestID == permission.requestID);
    }

    if (!isPending()) return false;
    cubit.clearNotifications();
    final askingSession = cubit.state.hydratedSession;
    var answered = false;
    _trackOpenSheet(
      sheet: OpenRequestSheet.permission,
      isPending: isPending,
      onWithdrawn: () => answered ? null : _scheduleNextPermissionModal(),
      closed: PermissionModal.show(
        context,
        permission: permission,
        requestedBy: switch (askingSession) {
          final session? => [
            PregoBrandLogo.displayNameFor(session.pluginId),
            ?session.title,
          ].join(" · "),
          null => null,
        },
        harnessId: askingSession?.pluginId,
        isPendingStream: cubit.stream.map((_) => isPending()).distinct(),
        isPending: isPending,
        openExternalLink: SessionDetailPresentationScope.read(context).openExternalLink,
        onReply:
            ({
              required String requestId,
              required String sessionId,
              required PermissionReply reply,
            }) async {
              answered = true;
              final result = await context.read<SessionDetailCubit>().replyToPermission(
                requestId: requestId,
                sessionId: sessionId,
                reply: reply,
              );
              if (!mounted) return;
              if (result == null) return _showRequestFailure(context.loc.permissionReplyFailed);
              final tooLate = switch (result) {
                PermissionReplyResult.settled => null,
                PermissionReplyResult.unanswered => context.loc.permissionReplyTooLate,
                PermissionReplyResult.refusedOrUnanswered => context.loc.permissionReplyTooLateOrRefused,
                PermissionReplyResult.alreadyAnswered => context.loc.sesoriApprovalAlreadyAnswered,
              };
              if (tooLate != null) _showFailureAlert(tooLate);
              _scheduleNextPermissionModal();
            },
      ),
    );
    return true;
  }

  /// The kind of request whose card is folded away: while its sheet is open,
  /// and after an answer or withdrawal until the next request of that kind
  /// opens its own sheet. Only a sheet dismissed unanswered brings it back.
  OpenRequestSheet? _openRequestSheet;

  /// [onWithdrawn] opens the next sheet after the request was withdrawn; null
  /// when the sheet schedules its successor itself.
  void _trackOpenSheet({
    required OpenRequestSheet sheet,
    required bool Function() isPending,
    required VoidCallback? onWithdrawn,
    required Future<void> closed,
  }) {
    setState(() => _openRequestSheet = sheet);
    unawaited(
      closed.whenComplete(() {
        if (!mounted) return;
        if (!isPending() && _hasPending(sheet: sheet)) return onWithdrawn?.call();
        _unfoldCard();
      }),
    );
  }

  bool _hasPending({required OpenRequestSheet sheet}) => switch (context.read<SessionDetailCubit>().state) {
    SessionDetailLoaded(:final pendingQuestions, :final pendingPermissions) => switch (sheet) {
      OpenRequestSheet.question => pendingQuestions.isNotEmpty,
      OpenRequestSheet.permission => pendingPermissions.isNotEmpty,
    },
    SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => false,
  };

  void _unfoldCard() {
    if (_openRequestSheet != null) setState(() => _openRequestSheet = null);
  }

  /// A failed reply leaves its request to the user again, so its card returns.
  void _showRequestFailure(String message) {
    _unfoldCard();
    _showFailureAlert(message);
  }

  /// Whether [question] opens without the user asking, on arrival or after
  /// the request before it. A page waits for its card's Review.
  bool _opensByItself(SesoriQuestionAsked question) => question.interactionKind != QuestionInteractionKind.page;

  void _scheduleNextQuestionModal() {
    final state = context.read<SessionDetailCubit>().state;
    if (state case SessionDetailLoaded(:final pendingQuestions, :final pendingPermissions)) {
      if (pendingQuestions.firstOrNull case final next? when _opensByItself(next)) {
        _scheduleModal(() => _showQuestionModal(next));
        return;
      }
      if (pendingPermissions.isNotEmpty) {
        _scheduleModal(() => _showPermissionModal(pendingPermissions.first));
        return;
      }
    }
    _unfoldCard();
  }

  void _scheduleNextPermissionModal() {
    final state = context.read<SessionDetailCubit>().state;
    if (state case SessionDetailLoaded(:final pendingQuestions, :final pendingPermissions)) {
      if (pendingPermissions.isNotEmpty) {
        _scheduleModal(() => _showPermissionModal(pendingPermissions.first));
        return;
      }
      if (pendingQuestions.firstOrNull case final next? when _opensByItself(next)) {
        _scheduleModal(() => _showQuestionModal(next));
        return;
      }
    }
    _unfoldCard();
  }

  /// A next sheet that cannot open, such as with another page on top, gives
  /// the card back.
  void _scheduleModal(bool Function() show) => Future.delayed(const Duration(milliseconds: 200), () {
    if (mounted && !show()) _unfoldCard();
  });

  String _takeBackRefusalText({required TakeBackRefusal refusal}) {
    final loc = context.loc;
    return switch (refusal) {
      TakeBackRefusal.failed => loc.sessionDetailTakeBackFailed,
      TakeBackRefusal.otherEditOpen => loc.sessionDetailTakeBackOtherEditOpen,
      TakeBackRefusal.alreadySent => loc.sessionDetailTakeBackAlreadySent,
      TakeBackRefusal.attachmentsOverBudget => loc.sessionDetailAttachmentBudgetExceeded,
    };
  }

  bool get _isCurrentPage =>
      context.read<SessionDetailCubit>().isRouteVisible && (ModalRoute.of(context)?.isCurrent ?? false);

  /// Where a session that cannot prompt would have its composer: what it ran
  /// with, below the harness notice while its harness is unavailable.
  Widget _buildReadOnlyControls({required SessionDetailLoaded loaded}) {
    final (:agent, :model) = loaded.ranWith;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!loaded.isArchived)
          // The pills below already keep clear of the bottom.
          MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: ComposerOrNotice(
              notice: loaded.interaction.canInteract
                  ? null
                  : _buildHarnessNotice(interaction: loaded.interaction, historyUnavailable: false),
              composer: const SizedBox.shrink(),
              alignment: Alignment.bottomCenter,
            ),
          ),
        ReadOnlyAgentModelPills(
          agents: loaded.modeChoices,
          agent: agent,
          providers: loaded.availableProviders,
          model: model,
          // A page frame marks a pointer surface, whose pills hug their labels.
          compact: _body.pageChrome != null,
        ),
      ],
    );
  }

  /// The composer, or the harness notice in its place while the harness
  /// blocks sending. They cross-fade as they trade places, so a Check setup
  /// that finds the harness ready hands over to the composer without a jump.
  Widget? _buildComposerOrNotice({required BuildContext context, required SessionDetailLoaded loaded}) {
    final notice = loaded.interaction.canInteract
        ? null
        : _buildHarnessNotice(interaction: loaded.interaction, historyUnavailable: false);
    final composer = _buildComposer(
      context: context,
      source: LoadedSessionComposerSource(state: loaded),
    );
    if (composer == null) return notice;
    return ComposerOrNotice(notice: notice, composer: composer, alignment: Alignment.bottomCenter);
  }

  Widget _buildHarnessNotice({required SessionInteractionState interaction, required bool historyUnavailable}) {
    return SessionHarnessUnavailableNotice(
      interaction: interaction,
      historyUnavailable: historyUnavailable,
      onOpenHarnessSettings: SessionDetailPresentationScope.read(context).openHarnessSettings,
      onCheckSetup: context.read<SessionDetailCubit>().checkHarnessSetup,
    );
  }

  void _showFailureAlert(String message) {
    PregoPopupAlertPresenter.of(context).show(
      title: message,
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }
}

/// Holds keyboard focus inside the page when it opens and when a click lands
/// in it, so the shortcuts the shell binds around the page, such as marking the
/// session unread, work before the composer is focused. Focus already inside
/// the page, such as the composer's, is left alone.
class const _PageFocus({required final Widget child}) extends StatefulWidget {
  @override
  State<_PageFocus> createState() => _PageFocusState();
}

class _PageFocusState() extends State<_PageFocus> {
  // Out of Tab order: the page itself is no stop, only a home for its shortcuts.
  final _node = FocusNode(debugLabel: "session page", skipTraversal: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _claim());
  }

  void _claim() {
    if (mounted && !_node.hasFocus) _node.requestFocus();
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _claim(),
    child: Focus(focusNode: _node, child: widget.child),
  );
}
