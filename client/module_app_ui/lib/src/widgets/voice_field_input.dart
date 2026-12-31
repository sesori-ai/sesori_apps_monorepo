import "dart:async";

import "package:flutter/gestures.dart" show kPrimaryButton;
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "../l10n/app_localizations.dart";

/// A shorter hold is a tap, not speech, and is discarded like the session
/// composer's.
const _minimumRecordingDuration = Duration(milliseconds: 200);

/// Drag-to-cancel geometry around the cancel target's centre: the drag starts
/// engaging it within the reach radius and commits within the commit radius.
const _cancelReachRadius = 170.0;
const _cancelCommitRadius = 44.0;

/// Wider than the commit radius, so a finger resting on the boundary does not
/// flicker the target or repeat its haptic.
const _cancelDisengageRadius = 56.0;

/// Lays out a [VoiceFieldInput]: [microphone] must stay mounted throughout,
/// because it owns the hold. [status] is the row that replaces the field's idle
/// content while it records or transcribes, null when it does neither.
typedef VoiceFieldBuilder = Widget Function({required Widget microphone, required Widget? status});

/// Where a [VoiceFieldInput] sits.
enum VoiceFieldLook() {
  /// In a composer's row of buttons.
  composer,

  /// Over a text field, in its corner.
  corner,
}

/// The microphone of one text field, and its row while it records: hold to
/// speak, release to have the words written out, or drag onto the X to
/// discard. With a mouse, a click starts and the next one stops. Whoever owns
/// [voice] puts the words in.
class const VoiceFieldInput({
  super.key,
  required final VoiceInput voice,

  /// What [voice] is in now.
  required final VoiceInputState state,

  /// Whether the field takes words now.
  required final bool enabled,

  required final VoiceFieldLook look,

  /// Runs before a recording starts.
  required final VoidCallback? onStart,
  required final VoiceFieldBuilder builder,
}) extends StatefulWidget {
  @override
  State<VoiceFieldInput> createState() => _VoiceFieldInputState();
}

class _VoiceFieldInputState() extends State<VoiceFieldInput> {
  /// Replaced per recording, because the previous recording row may still be
  /// fading out when the next one mounts.
  var _cancelTargetKey = GlobalKey();

  /// 0 at rest, 1 with the holding finger on the cancel target.
  final _cancelProgress = ValueNotifier<double>(0);

  /// True from a press on the microphone (or an assistive-technology toggle)
  /// until its release.
  bool _holding = false;

  /// The pointer holding the microphone; null for an assistive toggle.
  int? _holdPointer;
  Timer? _minimumDurationTimer;
  bool _minimumDurationReached = false;

  VoiceInput get _voice => widget.voice;

  bool get _isRecording => switch (_voice.state) {
    VoiceInputRecording() || VoiceInputLiveRecording() => true,
    VoiceInputIdle() ||
    VoiceInputStarting() ||
    VoiceInputTranscribing() ||
    VoiceInputLiveFinishing() ||
    VoiceInputRetryPending() ||
    VoiceInputRetrying() ||
    VoiceInputRetryCancelling() ||
    VoiceInputDiscarding() ||
    VoiceInputCompleted() ||
    VoiceInputStartFailed() ||
    VoiceInputTranscriptionFailed() ||
    VoiceInputCancelling() => false,
  };

  @override
  void dispose() {
    _minimumDurationTimer?.cancel();
    _cancelProgress.dispose();
    super.dispose();
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (_holding || (event.buttons & kPrimaryButton) == 0) return;
    _holdPointer = event.pointer;
    unawaited(_startRecording());
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (event.pointer == _holdPointer) _trackCancelDrag(position: event.position);
  }

  void _trackCancelDrag({required Offset position}) {
    final target = _cancelTargetKey.currentContext?.findRenderObject();
    if (target is! RenderBox || !target.hasSize) return;
    final distance = (position - target.localToGlobal(target.size.center(Offset.zero))).distance;
    final threshold = _cancelProgress.value >= 1 ? _cancelDisengageRadius : _cancelCommitRadius;
    final progress = (1 - (distance - threshold) / (_cancelReachRadius - threshold)).clamp(0.0, 1.0);
    if ((progress >= 1) != (_cancelProgress.value >= 1)) unawaited(_playHaptic(play: HapticFeedback.selectionClick));
    _cancelProgress.value = progress;
  }

  void _handlePointerUp(PointerUpEvent event) {
    // The field can leave the screen under the finger.
    if (!mounted || event.pointer != _holdPointer) return;
    // The lift can be the first sample inside the cancel target.
    _trackCancelDrag(position: event.position);
    if (_holding && !_minimumDurationReached && _cancelProgress.value < 1) {
      _showNotice(
        message: context.loc.voiceHoldToSpeak,
        variant: PregoPopupAlertsNotificationsVariant.info,
      );
    }
    unawaited(_release());
  }

  /// The system took the touch, for example when a sheet closes under the
  /// finger or the app leaves the screen.
  void _handlePointerCancel(PointerCancelEvent event) {
    if (!mounted || event.pointer != _holdPointer) return;
    switch (widget.look) {
      // Its words go with the composer.
      case VoiceFieldLook.composer:
        _cancelVoice();
      // The field outlives its screen, so what was said so far is kept.
      case VoiceFieldLook.corner:
        unawaited(_release());
    }
  }

  /// A mouse clicks, and assistive technologies cannot express the hold, so
  /// activation toggles.
  void _toggle() {
    if (_holding) {
      unawaited(_release());
    } else {
      unawaited(_startRecording());
    }
  }

  Future<void> _startRecording() async {
    final voice = _voice;
    if (voice.state is! VoiceInputIdle) {
      _holdPointer = null;
      return;
    }
    _holding = true;
    widget.onStart?.call();
    _minimumDurationReached = false;
    _cancelProgress.value = 0;
    _cancelTargetKey = GlobalKey();
    // Before the recorder starts, so touch-down feels immediate.
    unawaited(_playHaptic(play: HapticFeedback.lightImpact));
    await voice.startRecording();
    if (!mounted || !_isRecording) return;
    if (!_holding) {
      // Released while the recorder was starting: nothing worth transcribing.
      await voice.cancel();
      return;
    }
    _minimumDurationTimer = Timer(_minimumRecordingDuration, () => _minimumDurationReached = true);
  }

  Future<void> _release() async {
    if (!_holding) return;
    final discard = _cancelProgress.value >= 1 || !_minimumDurationReached;
    _endHold();
    // Still starting: _startRecording cancels once the recorder is up.
    if (!_isRecording && !_voice.isWaiting) return;
    if (discard) {
      await _voice.cancel();
    } else {
      await _voice.stopAndTranscribe(limitReached: false);
    }
  }

  /// Cancels the recording or transcription; the field stays as it is.
  void _cancelVoice() {
    _endHold();
    // Still starting: _startRecording cancels once the recorder is up.
    if (_voice.state is VoiceInputStarting && !_voice.isWaiting) return;
    unawaited(_voice.cancel());
  }

  void _endHold() {
    _holding = false;
    _holdPointer = null;
    _minimumDurationTimer?.cancel();
    _cancelProgress.value = 0;
  }

  void _handleVoiceState({required VoiceInputState state}) {
    switch (state) {
      case VoiceInputStarting() || VoiceInputRecording() || VoiceInputLiveRecording():
        break;
      // It can end without a release: at the limit, or when another field starts.
      case VoiceInputCompleted(:final transcript):
        _endHold();
        if (transcript.trim().isNotEmpty) unawaited(_playHaptic(play: HapticFeedback.lightImpact));
      case VoiceInputIdle() ||
          VoiceInputTranscribing() ||
          VoiceInputLiveFinishing() ||
          VoiceInputRetryPending() ||
          VoiceInputRetrying() ||
          VoiceInputRetryCancelling() ||
          VoiceInputDiscarding() ||
          VoiceInputStartFailed() ||
          VoiceInputTranscriptionFailed() ||
          VoiceInputCancelling():
        _endHold();
    }
  }

  void _showNotice({required String message, required PregoPopupAlertsNotificationsVariant variant}) =>
      PregoPopupAlertPresenter.of(context).show(title: message, variant: variant);

  static Future<void> _playHaptic({required Future<void> Function() play}) async {
    try {
      await play();
    } on Object catch (error, stackTrace) {
      logw("Failed to play voice haptics", error, stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<VoiceInput, VoiceInputState>(
    bloc: _voice,
    listener: (context, state) => _handleVoiceState(state: state),
    child: widget.builder(
      microphone: _buildMicrophone(),
      status: switch (widget.state) {
        VoiceInputStarting() || VoiceInputRecording() || VoiceInputLiveRecording() => _buildRecording(),
        VoiceInputTranscribing() || VoiceInputLiveFinishing() || VoiceInputRetrying() => _buildTranscribing(),
        VoiceInputIdle() ||
        VoiceInputRetryPending() ||
        VoiceInputRetryCancelling() ||
        VoiceInputDiscarding() ||
        VoiceInputCompleted() ||
        VoiceInputStartFailed() ||
        VoiceInputTranscriptionFailed() ||
        VoiceInputCancelling() => null,
      },
    ),
  );

  Widget _buildRecording() {
    final prego = context.prego;
    final target = PregoVoiceTarget(
      key: _cancelTargetKey,
      icon: TablerRegular.x,
      tone: PregoVoiceTargetTone.destructive,
      semanticLabel: context.loc.voiceCancelRecording,
      progress: _cancelProgress,
      onTap: _cancelVoice,
    );
    return Row(
      key: const ValueKey("voice-field-recording"),
      children: [
        switch (widget.look) {
          VoiceFieldLook.composer => target,
          // Clear of the field's border.
          VoiceFieldLook.corner => Transform.scale(scale: 0.8, child: target),
        },
        const SizedBox(width: PregoSpacing.md),
        Expanded(
          child: PregoVoiceWaveform(
            amplitudeStream: _voice.amplitudeStream,
            barColor: prego.colors.textPrimary,
            dotColor: prego.colors.fgQuaternary,
            flattenProgress: _cancelProgress,
          ),
        ),
      ],
    );
  }

  Widget _buildTranscribing() {
    final prego = context.prego;
    final loc = context.loc;
    return Row(
      key: const ValueKey("voice-field-transcribing"),
      children: [
        PregoButtonsSolid.iconOnly(
          leadingIcon: TablerRegular.x,
          semanticLabel: loc.voiceCancelTranscription,
          showsTooltip: true,
          hierarchy: switch (widget.look) {
            VoiceFieldLook.composer => PregoButtonsSolidHierarchy.secondary,
            VoiceFieldLook.corner => PregoButtonsSolidHierarchy.tertiary,
          },
          size: _buttonSize,
          onPressed: _cancelVoice,
        ),
        const SizedBox(width: PregoSpacing.md),
        Flexible(
          child: PregoShimmer(
            appearDelay: Duration.zero,
            highlightColor: prego.colors.textPlaceholderSubtle,
            semanticLabel: loc.voiceTranscribing,
            child: Text(
              loc.voiceTranscribing,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: switch (widget.look) {
                VoiceFieldLook.composer => prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary),
                VoiceFieldLook.corner => prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
              },
            ),
          ),
        ),
      ],
    );
  }

  PregoButtonsSolidSize get _buttonSize => switch (widget.look) {
    VoiceFieldLook.composer => PregoButtonsSolidSize.lg,
    VoiceFieldLook.corner => PregoButtonsSolidSize.md,
  };

  Widget _buildMicrophone() {
    final recording = switch (widget.state) {
      VoiceInputStarting() || VoiceInputRecording() || VoiceInputLiveRecording() => true,
      VoiceInputIdle() ||
      VoiceInputTranscribing() ||
      VoiceInputLiveFinishing() ||
      VoiceInputRetryPending() ||
      VoiceInputRetrying() ||
      VoiceInputRetryCancelling() ||
      VoiceInputDiscarding() ||
      VoiceInputCompleted() ||
      VoiceInputStartFailed() ||
      VoiceInputTranscriptionFailed() ||
      VoiceInputCancelling() => false,
    };
    final enabled = widget.enabled;
    final hierarchy = switch (widget.look) {
      VoiceFieldLook.composer => PregoButtonsSolidHierarchy.secondary,
      VoiceFieldLook.corner when recording => PregoButtonsSolidHierarchy.primaryAlt,
      VoiceFieldLook.corner => PregoButtonsSolidHierarchy.tertiary,
    };
    final loc = context.loc;
    return PregoHoldOrClick(
      enabled: enabled,
      semanticLabel: recording ? loc.voiceStopRecording : loc.voiceRecord,
      onToggle: _toggle,
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerUp: _handlePointerUp,
      onPointerCancel: _handlePointerCancel,
      clicked: PregoButtonsSolid.iconOnly(
        key: const ValueKey("voice-field-microphone"),
        leadingIcon: recording ? TablerRegular.check : TablerRegular.microphone,
        semanticLabel: recording ? loc.voiceStopRecording : loc.voiceRecord,
        showsTooltip: true,
        hierarchy: hierarchy,
        size: _buttonSize,
        onPressed: enabled ? _toggle : null,
      ),
      held: PregoButtonsSolid.iconOnly(
        key: const ValueKey("voice-field-microphone"),
        leadingIcon: TablerRegular.microphone,
        semanticLabel: null,
        hierarchy: hierarchy,
        size: _buttonSize,
        // Keeps the enabled look; the holding finger drives the recording.
        onPressed: enabled ? _ignoreTap : null,
      ),
    );
  }

  static void _ignoreTap() {}
}

/// What a dictation that is now in [state] has to tell the user, null for
/// nothing. A failure that kept its recording says so where that is offered.
({String message, PregoPopupAlertsNotificationsVariant variant})? voiceNotice({
  required AppLocalizations loc,
  required VoiceInputState state,
}) => switch (state) {
  VoiceInputTranscribing(limitReached: true) => (
    message: loc.voiceRecordingLimitReached,
    variant: PregoPopupAlertsNotificationsVariant.warning,
  ),
  VoiceInputCompleted(outcome: VoiceDictationOutcome.interrupted) => (
    message: loc.voiceDictationCutOff,
    variant: PregoPopupAlertsNotificationsVariant.warning,
  ),
  VoiceInputCompleted(
    outcome: VoiceDictationOutcome.limitReached,
    mode: VoiceDictationMode.live || VoiceDictationMode.onDeviceLive,
  ) =>
    (message: loc.voiceDictationLimitReached, variant: PregoPopupAlertsNotificationsVariant.warning),
  VoiceInputStartFailed(error: MicrophonePermissionDeniedError()) => (
    message: loc.voiceErrorPermission,
    variant: PregoPopupAlertsNotificationsVariant.warning,
  ),
  VoiceInputStartFailed() => (
    message: loc.voiceErrorRecording,
    variant: PregoPopupAlertsNotificationsVariant.error,
  ),
  VoiceInputTranscriptionFailed(:final error) => (
    message: voiceFailureMessage(loc: loc, error: error),
    variant: PregoPopupAlertsNotificationsVariant.error,
  ),
  // After recording, the limit's notice came when the recording stopped.
  VoiceInputCompleted() ||
  VoiceInputTranscribing() ||
  VoiceInputIdle() ||
  VoiceInputStarting() ||
  VoiceInputRecording() ||
  VoiceInputLiveRecording() ||
  VoiceInputLiveFinishing() ||
  VoiceInputRetryPending() ||
  VoiceInputRetrying() ||
  VoiceInputRetryCancelling() ||
  VoiceInputDiscarding() ||
  VoiceInputCancelling() => null,
};

/// Why a recording could not be written out.
String voiceFailureMessage({required AppLocalizations loc, required VoiceTranscriptionError error}) => switch (error) {
  NotAuthenticatedVoiceError() => loc.voiceErrorNotAuthenticated,
  ServerVoiceError(statusCode: 429) || RetryableServerVoiceError(statusCode: 429) => loc.voiceErrorTooMany,
  MissingRecordingArtifactError() => loc.voiceErrorSavedRecordingMissing,
  NetworkVoiceError() ||
  RetryableServerVoiceError() ||
  MicrophonePermissionDeniedError() ||
  RecordingFailedError() ||
  NotRecordingError() ||
  ServerVoiceError() ||
  EmptyTranscriptError() ||
  TranscriptionCancelledError() => loc.voiceErrorTranscription,
};

/// [value] with the spoken [words] put in at its cursor, or at its end when it
/// has none, spaced from the text around them. Selected text stays, with the
/// words after it. [maxLength] in characters, null for none, cuts only the words.
TextEditingValue insertSpokenWords({
  required TextEditingValue value,
  required String words,
  required int? maxLength,
}) {
  final text = value.text;
  final offset = value.selection.isValid ? value.selection.end : text.length;
  final before = text.substring(0, offset);
  final after = text.substring(offset);
  final lead = before.isEmpty || RegExp(r"\s$").hasMatch(before) ? "" : " ";
  // Punctuation right after the cursor closes the spoken words.
  final trail = after.isEmpty || RegExp(r"^[\s.,;:!?)\]}]").hasMatch(after) ? "" : " ";
  var inserted = "$lead$words$trail";
  if (maxLength != null) {
    final room = maxLength - text.characters.length;
    inserted = inserted.characters.take(room < 0 ? 0 : room).toString();
  }
  return TextEditingValue(
    text: "$before$inserted$after",
    selection: TextSelection.collapsed(offset: offset + inserted.length),
  );
}
