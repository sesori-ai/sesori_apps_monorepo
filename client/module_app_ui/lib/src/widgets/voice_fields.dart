import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "../l10n/app_localizations.dart";
import "../utils/copy_text_to_clipboard.dart";
import "voice_field_input.dart";

/// Puts [words] spoken for [field] into it. False once it takes none any more,
/// because what it is sent with has closed.
typedef VoiceWordsReceiver = bool Function({required VoiceFieldId field, required String words});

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
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The microphone stops in the background, so what was said so far is kept.
    // A desktop window is only hidden, also when another one covers it.
    _lifecycle = AppLifecycleListener(onPause: context.read<VoiceFieldsCubit>().finishAll);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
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

/// What a field leaves behind for the time its screen has closed.
typedef _Origin = ({
  /// Takes the words once the field's surface has closed. Null for a surface
  /// that never opens again, so nothing said there can wait for it.
  VoiceWordsReceiver? whenClosed,
  PregoPopupAlertPresenter alerts,
  AppLocalizations loc,
});

/// Kept free above and below a field that is scrolled to, past any bar there.
const _roomAroundField = 96.0;
const _scrollDuration = Duration(milliseconds: 300);

/// Brings the app's text fields and their dictations together: puts the words
/// where they belong and tells the user what became of a recording.
class VoiceFields({required final VoiceFieldsCubit _cubit}) {
  final Map<VoiceFieldId, _Origin> _origins = {};
  final Map<String, VoiceWordsReceiver> _openSurfaces = {};
  Map<VoiceFieldId, VoiceInputState> _followed = const {};

  /// The fields on screen, which show a failed recording themselves.
  final Map<VoiceFieldId, BuildContext> _shown = {};

  /// Before [field] starts recording.
  void begin({
    required BuildContext context,
    required VoiceFieldId field,
    required VoiceWordsReceiver? whenClosed,
  }) => _origins[field] = (
    whenClosed: whenClosed,
    // Above every navigator, because the field can be gone by then.
    alerts: PregoPopupAlertPresenter.fromOverlayState(Overlay.of(context, rootOverlay: true)),
    loc: context.loc,
  );

  void show({required BuildContext context, required VoiceFieldId field}) {
    _shown[field] = context;
    _cubit.prepare();
  }

  /// [field] left the screen: what was said so far is written out.
  void hide({required VoiceFieldId field}) {
    _shown.remove(field);
    final origin = _origins[field];
    if (_cubit.state.of(field: field) is VoiceInputRetryPending && origin != null && origin.whenClosed == null) {
      unawaited(_dropSaved(field: field, origin: origin));
    } else {
      _cubit.finish(field: field);
    }
  }

  /// While [surface] is open, [receiver] takes the words for its fields.
  void open({required String surface, required VoiceWordsReceiver receiver}) => _openSurfaces[surface] = receiver;

  void close({required String surface, required VoiceWordsReceiver receiver}) {
    // It may have opened again before this one was gone.
    if (_openSurfaces[surface] == receiver) _openSurfaces.remove(surface);
  }

  /// Whether words for a field of [surface] are still being spoken or written
  /// out, or wait for a retry, so sending it now would leave them behind. Tells
  /// the user so and brings the first such field into view.
  bool holdsBack({required BuildContext context, required String surface}) {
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
        // Its buttons are out of reach once an update took the question away.
        VoiceInputRetryPending() when _shown.containsKey(field) => loc.voiceRetryFirst,
        VoiceInputRetryPending() ||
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
    for (final field in before.keys) {
      if (!state.dictations.containsKey(field)) _origins.remove(field);
    }
    for (final MapEntry(key: field, value: dictation) in state.dictations.entries) {
      if (identical(before[field], dictation)) continue;
      // Dropped since, with its words.
      if (!_cubit.state.dictations.containsKey(field)) continue;
      if (_origins[field] case final origin?) _onState(field: field, origin: origin, state: dictation);
    }
  }

  void _onState({required VoiceFieldId field, required _Origin origin, required VoiceInputState state}) {
    final notice = voiceNotice(loc: origin.loc, state: state);
    if (notice != null) origin.alerts.show(title: notice.message, variant: notice.variant);
    switch (state) {
      case VoiceInputCompleted(:final transcript):
        final words = transcript.trim();
        if (words.isNotEmpty) {
          final receiver = _openSurfaces[field.surface] ?? origin.whenClosed;
          if (receiver == null || !receiver(field: field, words: words)) _offer(origin: origin, words: words);
        }
        _cubit.acknowledgeOutcome(field: field);
      case VoiceInputStartFailed() || VoiceInputTranscriptionFailed():
        _cubit.acknowledgeOutcome(field: field);
      case VoiceInputRetryPending() when !_shown.containsKey(field) && origin.whenClosed == null:
        unawaited(_dropSaved(field: field, origin: origin));
      case VoiceInputRetryPending() when !_shown.containsKey(field):
        // It waits with Retry and Discard for the field to be opened again.
        origin.alerts.show(
          title: origin.loc.voiceSavedNotice,
          variant: PregoPopupAlertsNotificationsVariant.error,
        );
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

  /// Drops a saved recording whose Retry and Discard nobody can reach any more.
  Future<void> _dropSaved({required VoiceFieldId field, required _Origin origin}) async {
    await _cubit.discard(field: field);
    origin.alerts.show(
      title: origin.loc.voiceErrorTranscription,
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }

  /// Offers [words] that no longer have a field, such as those for a question
  /// page answered elsewhere while the user spoke.
  static void _offer({required _Origin origin, required String words}) => origin.alerts.show(
    title: origin.loc.voiceTooLateTitle,
    variant: PregoPopupAlertsNotificationsVariant.warning,
    content: PregoPopupAlertContent(
      primaryAction: PregoPopupAlertsNotificationsAction(
        label: origin.loc.voiceTooLateCopy,
        onPressed: () => unawaited(_copy(origin: origin, words: words)),
      ),
    ),
    // Until the user copies it or closes it: nothing else holds the words.
    duration: null,
  );

  static Future<void> _copy({required _Origin origin, required String words}) async {
    if (!await copyTextToClipboard(text: words, operation: "spoken words")) return;
    origin.alerts.show(
      title: origin.loc.sessionDetailMessageCopied,
      variant: PregoPopupAlertsNotificationsVariant.success,
    );
  }
}
