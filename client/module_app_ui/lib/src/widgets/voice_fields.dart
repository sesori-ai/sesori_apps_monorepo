import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "../l10n/app_localizations.dart";
import "../utils/copy_text_to_clipboard.dart";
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
    child: _VoiceFieldsProvider(fields: _fields, child: widget.child),
  );
}

class const _VoiceFieldsProvider({required final VoiceFields fields, required super.child}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_VoiceFieldsProvider oldWidget) => fields != oldWidget.fields;
}

/// Kept free above and below a field that is scrolled to, past any bar there.
const _roomAroundField = 96.0;
const _scrollDuration = Duration(milliseconds: 300);

/// Brings the app's text fields and their dictations together: puts the words
/// where they belong and tells the user what became of a recording.
class VoiceFields({required final VoiceFieldsCubit _cubit}) extends ChangeNotifier {
  Map<VoiceFieldId, VoiceInputState> _followed = const {};

  /// Above every navigator, because a field can be gone by the time its words come.
  ({OverlayState overlay, OverlayEntry card, AppLocalizations loc})? _app;

  /// The fields on screen, which show a failed recording themselves.
  final Map<VoiceFieldId, BuildContext> _shown = {};

  /// Before a field in [context] starts recording.
  void begin({required BuildContext context}) {
    final overlay = Overlay.of(context, rootOverlay: true);
    if (_app?.overlay == overlay) return;
    _app?.card.remove();
    final card = OverlayEntry(builder: (_) => _HomelessCard(fields: this));
    _app = (overlay: overlay, card: card, loc: context.loc);
    overlay.insert(card);
  }

  @override
  void dispose() {
    _app?.card.remove();
    super.dispose();
  }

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
    if (_app?.card.mounted ?? false) notifyListeners();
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
    PregoPopupAlertPresenter.of(context).show(title: reason);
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
    if (_app case (:final overlay, :final loc, card: _)) {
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
      case VoiceInputIdle() ||
          VoiceInputRetryPending() ||
          VoiceInputStarting() ||
          VoiceInputRecording() ||
          VoiceInputLiveRecording() ||
          VoiceInputTranscribing() ||
          VoiceInputLiveFinishing() ||
          VoiceInputRetrying() ||
          VoiceInputRetryCancelling() ||
          VoiceInputDiscarding() ||
          VoiceInputCancelling():
        break;
    }
  }
}

/// What was said for a field that is not on screen: words nothing takes any
/// more, or a saved recording with its Retry and Discard. It stays until the
/// user decides, whatever alerts come and go meanwhile.
class const _HomelessCard({required final VoiceFields fields}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: fields,
    builder: (context, _) {
      final loc = context.loc;
      final cubit = context.watch<VoiceFieldsCubit>();
      final saved = cubit.state.dictations.entries
          .where((entry) => entry.value is VoiceInputRetryPending && !fields._shown.containsKey(entry.key))
          .firstOrNull;
      final PregoPopupAlertsNotifications card;
      if (cubit.state.homelessWords.firstOrNull case final words?) {
        card = PregoPopupAlertsNotifications(
          title: loc.voiceTooLateTitle,
          variant: PregoPopupAlertsNotificationsVariant.warning,
          primaryAction: PregoPopupAlertsNotificationsAction(
            label: loc.voiceTooLateCopy,
            onPressed: () => unawaited(_copy(context: context, words: words)),
          ),
          onClose: () => cubit.dropHomelessWords(words: words),
        );
      } else if (saved != null) {
        card = PregoPopupAlertsNotifications(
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
      } else {
        return const SizedBox.shrink();
      }
      return PregoTopBarInsetBuilder(
        builder: (context, topInset, child) => Padding(
          padding: EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, topInset + PregoSpacing.xl, PregoSpacing.xl, 0),
          child: child,
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: Semantics(liveRegion: true, child: card),
        ),
      );
    },
  );

  static Future<void> _copy({required BuildContext context, required String words}) async {
    final cubit = context.read<VoiceFieldsCubit>();
    final alerts = PregoPopupAlertPresenter.of(context);
    final copied = context.loc.sessionDetailMessageCopied;
    if (!await copyTextToClipboard(text: words, operation: "spoken words")) return;
    cubit.dropHomelessWords(words: words);
    alerts.show(title: copied, variant: PregoPopupAlertsNotificationsVariant.success);
  }
}
