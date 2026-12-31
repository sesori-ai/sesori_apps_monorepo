import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "../l10n/app_localizations.dart";
import "../utils/copy_text_to_clipboard.dart";
import "top_bar_leading_clearance.dart";
import "voice_field_input.dart";

/// Gives the text fields in [child] voice input that outlives their screens.
/// Provided by the product shells above their navigator.
class const VoiceFieldsScope({
  super.key,
  required final VoiceFieldsCubit Function() createCubit,
  required final Widget child,
}) extends StatelessWidget {
  /// Null where nothing provides it, which leaves fields without a microphone.
  static VoiceFields? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_VoiceFieldsProvider>()?.fields;

  /// Like [maybeOf], for callbacks, without following its changes.
  static VoiceFields? maybeRead(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_VoiceFieldsProvider>()?.fields;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit(),
    child: _VoiceFieldsHost(child: child),
  );
}

class const _VoiceFieldsHost({required final Widget child}) extends StatefulWidget {
  @override
  State<_VoiceFieldsHost> createState() => _VoiceFieldsHostState();
}

class _VoiceFieldsHostState() extends State<_VoiceFieldsHost> {
  late final VoiceFields _fields = VoiceFields(cubit: context.read<VoiceFieldsCubit>());

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocListener<VoiceFieldsCubit, VoiceFieldsState>(
    listener: (context, state) => _fields.follow(state: state),
    child: _HomelessFrame(
      fields: _fields,
      child: _VoiceFieldsProvider(fields: _fields, child: widget.child),
    ),
  );
}

class const _VoiceFieldsProvider({required final VoiceFields fields, required super.child}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_VoiceFieldsProvider oldWidget) => fields != oldWidget.fields;
}

/// Kept free above and below a field that is scrolled to, past any bar there.
const _roomAroundField = 96.0;
const _scrollDuration = Duration(milliseconds: 300);
const _cardDuration = Duration(milliseconds: 250);

/// Brings the app's text fields and their dictations together: puts the words
/// where they belong and tells the user what became of a recording.
class VoiceFields({required final VoiceFieldsCubit _cubit}) extends ChangeNotifier {
  Map<VoiceFieldId, VoiceInputState> _followed = const {};

  /// Above every navigator, because a field can be gone by the time its words come.
  ({OverlayState overlay, AppLocalizations loc})? _app;

  /// Takes the hint to retry or discard away once the user does.
  VoidCallback? _dropRetryHint;

  /// The fields on screen, which show a failed recording themselves.
  final Map<VoiceFieldId, BuildContext> _shown = {};

  /// Before a field in [context] starts recording.
  void begin({required BuildContext context}) =>
      _app = (overlay: Overlay.of(context, rootOverlay: true), loc: context.loc);

  /// [surface] opened: words said for its item before go on here, or to the user
  /// where it is a new round.
  void open({required VoiceSurface surface}) => _cubit.open(surface: surface);

  /// Completes once nothing said for [surface] is still on its way or saved.
  Future<void> wordsIn({required VoiceSurface surface}) => _cubit.wordsIn(surface: surface);

  void show({required BuildContext context, required VoiceFieldId field}) {
    _shown[field] = context;
    _cubit.prepare();
    _notifyLater();
  }

  /// [field] left the screen: what was said so far is written out.
  void hide({required VoiceFieldId field}) {
    _shown.remove(field);
    _cubit.finish(field: field);
    _notifyLater();
  }

  /// Fields come and go while the tree is built.
  void _notifyLater() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (hasListeners) notifyListeners();
  });

  /// Whether words for a field of [surface] are still being spoken or written
  /// out, or wait for a retry, so sending it now would leave them behind. Tells
  /// the user so and brings the first such field into view.
  bool holdsBack({required BuildContext context, required VoiceSurface surface}) {
    final loc = context.loc;
    final waiting = <({String reason, RenderBox? box})>[];
    for (final MapEntry(key: field, value: state) in _cubit.state.dictations.entries) {
      if (field.surface != surface) continue;
      final reason = switch (state) {
        VoiceInputStarting() ||
        VoiceInputRecording() ||
        VoiceInputLiveRecording() ||
        VoiceInputTranscribing() ||
        VoiceInputLiveFinishing() ||
        VoiceInputRetrying() ||
        VoiceInputCompleted() => loc.voiceFinishFirst,
        VoiceInputRetryPending() => loc.voiceRetryFirst,
        VoiceInputIdle() ||
        VoiceInputRetryCancelling() ||
        VoiceInputDiscarding() ||
        VoiceInputStartFailed() ||
        VoiceInputTranscriptionFailed() ||
        VoiceInputCancelling() => null,
      };
      if (reason == null) continue;
      final box = switch (_shown[field]?.findRenderObject()) {
        final RenderBox box when box.hasSize => box,
        _ => null,
      };
      waiting.add((reason: reason, box: box));
    }
    if (waiting.isEmpty) return false;

    double top(RenderBox? box) => box?.localToGlobal(Offset.zero).dy ?? double.infinity;
    final (:reason, :box) = waiting.reduce((a, b) => top(b.box) < top(a.box) ? b : a);
    box?.showOnScreen(
      rect: (Offset.zero & box.size).inflate(_roomAroundField),
      duration: context.isReducedMotion ? Duration.zero : _scrollDuration,
      curve: Curves.easeOutCubic,
    );
    final alerts = PregoPopupAlertPresenter.of(context)..show(title: reason);
    _dropRetryHint = () => alerts.dismissTitled(title: loc.voiceRetryFirst);
    return true;
  }

  void follow({required VoiceFieldsState state}) {
    final before = _followed;
    _followed = state.dictations;
    for (final MapEntry(key: field, value: dictation) in state.dictations.entries) {
      if (identical(before[field], dictation)) continue;
      // Dropped since, with its words.
      if (!_cubit.state.dictations.containsKey(field)) continue;
      _onState(field: field, state: dictation);
    }
  }

  void _onState({required VoiceFieldId field, required VoiceInputState state}) {
    if (_app case (:final overlay, :final loc)) {
      final notice = voiceNotice(loc: loc, state: state);
      if (notice != null) {
        PregoPopupAlertPresenter.fromOverlayState(overlay).show(title: notice.message, variant: notice.variant);
      }
    }
    switch (state) {
      case VoiceInputCompleted(:final transcript):
        final words = transcript.trim();
        if (words.isNotEmpty) _cubit.deliver(field: field, words: words);
        _cubit.acknowledgeOutcome(field: field);
      case VoiceInputStartFailed() || VoiceInputTranscriptionFailed():
        _cubit.acknowledgeOutcome(field: field);
      case VoiceInputRetrying() || VoiceInputDiscarding():
        _dropRetryHint?.call();
        _dropRetryHint = null;
      case VoiceInputIdle() ||
          VoiceInputRetryPending() ||
          VoiceInputStarting() ||
          VoiceInputRecording() ||
          VoiceInputLiveRecording() ||
          VoiceInputTranscribing() ||
          VoiceInputLiveFinishing() ||
          VoiceInputRetryCancelling() ||
          VoiceInputCancelling():
        break;
    }
  }
}

/// Shows what was said for a field that is not on screen above the app: words
/// nothing takes any more, or a saved recording with its Retry and Discard. It
/// stays until the user decides, whatever alerts come and go meanwhile, and the
/// app gives way to it, so it covers no button and no field.
class const _HomelessFrame({required final VoiceFields fields, required final Widget child}) extends StatefulWidget {
  @override
  State<_HomelessFrame> createState() => _HomelessFrameState();
}

class _HomelessFrameState() extends State<_HomelessFrame> {
  /// The last card, which stays while its space closes.
  Widget? _card;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.fields,
    child: widget.child,
    builder: (context, app) {
      final card = _buildCard(context: context);
      _card = card ?? _card;
      return TweenAnimationBuilder<double>(
        tween: Tween(end: card == null ? 0 : 1),
        duration: context.isReducedMotion ? Duration.zero : _cardDuration,
        curve: Curves.easeOutCubic,
        onEnd: card == null ? null : () => WidgetsBinding.instance.addPostFrameCallback((_) => _showCursor()),
        child: app,
        builder: (context, shown, app) => Column(
          children: [
            if (shown > 0)
              ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: shown,
                  child: IgnorePointer(
                    ignoring: card == null,
                    child: _buildCardSpace(context: context),
                  ),
                ),
              ),
            Expanded(
              // Keeps the app's state as the card comes and goes.
              key: const ValueKey("app"),
              child: MediaQuery(
                data: _roomBelowCard(media: MediaQuery.of(context), shown: shown),
                child: app ?? const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _buildCardSpace({required BuildContext context}) => ColoredBox(
    color: context.prego.colors.bgSurface1,
    child: SafeArea(
      bottom: false,
      child: TopBarLeadingClearance.clear(
        context: context,
        child: Padding(
          padding: const EdgeInsets.all(PregoSpacing.xl),
          child: Center(
            heightFactor: 1,
            child: Semantics(liveRegion: true, child: _card),
          ),
        ),
      ),
    ),
  );

  /// The card takes the top safe area over from the app as it opens.
  static MediaQueryData _roomBelowCard({required MediaQueryData media, required double shown}) {
    final taken = media.padding.top * shown;
    return media.copyWith(
      padding: media.padding.copyWith(top: media.padding.top - taken),
      viewPadding: media.viewPadding.copyWith(top: math.max(0, media.viewPadding.top - taken)),
    );
  }

  /// The card took room from the text the user is typing.
  static void _showCursor() {
    final text = primaryFocus?.context?.findAncestorStateOfType<EditableTextState>();
    if (text != null) text.bringIntoView(text.textEditingValue.selection.extent);
  }

  PregoPopupAlertsNotifications? _buildCard({required BuildContext context}) {
    final loc = context.loc;
    final cubit = context.watch<VoiceFieldsCubit>();
    if (cubit.state.homelessWords.firstOrNull case final spoken?) {
      return PregoPopupAlertsNotifications(
        title: switch (spoken.reason) {
          HomelessReason.closed => loc.voiceTooLateTitle,
          HomelessReason.pageChanged => loc.voicePageChangedTitle,
          HomelessReason.todoChanged => loc.voiceTodoChangedTitle,
          HomelessReason.elsewhere => loc.voiceElsewhereTitle,
        },
        variant: PregoPopupAlertsNotificationsVariant.warning,
        primaryAction: PregoPopupAlertsNotificationsAction(
          label: loc.voiceTooLateCopy,
          onPressed: () => unawaited(_copy(cubit: cubit, spoken: spoken)),
        ),
        onClose: () => cubit.dropHomelessWords(words: spoken),
      );
    }
    final saved = cubit.state.dictations.entries
        .where((entry) => entry.value is VoiceInputRetryPending && !widget.fields._shown.containsKey(entry.key))
        .firstOrNull;
    if (saved == null) return null;
    return PregoPopupAlertsNotifications(
      title: loc.voiceRecordingSaved,
      variant: PregoPopupAlertsNotificationsVariant.error,
      primaryAction: PregoPopupAlertsNotificationsAction(
        label: loc.voiceRetry,
        onPressed: () => unawaited(cubit.retry(field: saved.key)),
      ),
      secondaryAction: PregoPopupAlertsNotificationsAction(
        label: loc.voiceDiscard,
        onPressed: () => unawaited(cubit.discard(field: saved.key)),
      ),
    );
  }

  Future<void> _copy({required VoiceFieldsCubit cubit, required HomelessWords spoken}) async {
    if (!await copyTextToClipboard(text: spoken.words, operation: "spoken words")) return;
    cubit.dropHomelessWords(words: spoken);
    if (widget.fields._app case (:final overlay, :final loc)) {
      PregoPopupAlertPresenter.fromOverlayState(overlay)
          .show(title: loc.sessionDetailMessageCopied, variant: PregoPopupAlertsNotificationsVariant.success);
    }
  }
}
