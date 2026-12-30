import "dart:async";

import "package:flutter/gestures.dart" show kPrimaryButton;
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";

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

/// Dictation for one text field: hold the microphone to speak, release to have
/// the words written out, or drag onto the X to discard. Reads the
/// [VoiceInputCubit] provided around it.
class const VoiceFieldInput({
  super.key,

  /// Whether the field takes words now.
  required final bool enabled,

  /// Receives the spoken words, trimmed and never empty, to put in the field.
  required final ValueChanged<String> onWords,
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

  VoiceInputCubit get _voice => context.read<VoiceInputCubit>();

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
  /// finger, so nothing was meant to be sent for transcription.
  void _handlePointerCancel(PointerCancelEvent event) {
    if (mounted && event.pointer == _holdPointer) _cancelVoice();
  }

  /// Assistive technologies cannot express the hold, so activation toggles.
  void _handleSemanticToggle() {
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
    final loc = context.loc;
    switch (state) {
      case VoiceInputTranscribing(:final limitReached):
        // The recording may have stopped by itself, so an assistive toggle must not wait for a release.
        _endHold();
        if (limitReached) {
          _showNotice(message: loc.voiceRecordingLimitReached, variant: PregoPopupAlertsNotificationsVariant.warning);
        }
      // Cancelled from elsewhere, as by a recording that starts in another field.
      case VoiceInputLiveFinishing() || VoiceInputCancelling():
        _endHold();
      case VoiceInputCompleted(:final transcript, :final outcome, :final mode):
        _endHold();
        _showOutcomeNotice(outcome: outcome, mode: mode);
        final words = transcript.trim();
        if (words.isNotEmpty) {
          widget.onWords(words);
          unawaited(_playHaptic(play: HapticFeedback.lightImpact));
        }
        _voice.acknowledgeOutcome();
      case VoiceInputStartFailed(:final error):
        _endHold();
        if (error is MicrophonePermissionDeniedError) {
          _showNotice(message: loc.voiceErrorPermission, variant: PregoPopupAlertsNotificationsVariant.warning);
        } else {
          _showNotice(message: loc.voiceErrorRecording, variant: PregoPopupAlertsNotificationsVariant.error);
        }
        _voice.acknowledgeOutcome();
      case VoiceInputTranscriptionFailed(:final error):
        _endHold();
        _showFailure(error: error);
        _voice.acknowledgeOutcome();
      case VoiceInputRetryPending(:final error):
        // The approved flow drops a recording that could not be transcribed
        // and invites a fresh one; the field stays as it is.
        _showFailure(error: error);
        unawaited(_voice.discard());
      case VoiceInputIdle() ||
          VoiceInputStarting() ||
          VoiceInputRecording() ||
          VoiceInputLiveRecording() ||
          VoiceInputRetrying() ||
          VoiceInputRetryCancelling() ||
          VoiceInputDiscarding():
        break;
    }
  }

  /// After recording, the limit's notice came when the recording stopped.
  void _showOutcomeNotice({required VoiceDictationOutcome outcome, required VoiceDictationMode mode}) {
    final message = switch ((outcome, mode)) {
      (VoiceDictationOutcome.interrupted, _) => context.loc.voiceDictationCutOff,
      (VoiceDictationOutcome.limitReached, VoiceDictationMode.live || VoiceDictationMode.onDeviceLive) =>
        context.loc.voiceDictationLimitReached,
      (VoiceDictationOutcome.limitReached, VoiceDictationMode.afterRecording || VoiceDictationMode.onDeviceHidden) ||
      (VoiceDictationOutcome.finished, _) => null,
    };
    if (message != null) _showNotice(message: message, variant: PregoPopupAlertsNotificationsVariant.warning);
  }

  void _showFailure({required VoiceTranscriptionError error}) {
    final loc = context.loc;
    _showNotice(
      message: switch (error) {
        NotAuthenticatedVoiceError() => loc.voiceErrorNotAuthenticated,
        ServerVoiceError(statusCode: 429) || RetryableServerVoiceError(statusCode: 429) => loc.voiceErrorTooMany,
        NetworkVoiceError() ||
        RetryableServerVoiceError() ||
        MicrophonePermissionDeniedError() ||
        RecordingFailedError() ||
        NotRecordingError() ||
        ServerVoiceError() ||
        EmptyTranscriptError() ||
        MissingRecordingArtifactError() ||
        TranscriptionCancelledError() => loc.voiceErrorTranscription,
      },
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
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
  Widget build(BuildContext context) => BlocListener<VoiceInputCubit, VoiceInputState>(
    listener: (context, state) => _handleVoiceState(state: state),
    child: widget.builder(
      microphone: _buildMicrophone(),
      status: switch (context.watch<VoiceInputCubit>().state) {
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
    return Row(
      key: const ValueKey("voice-field-recording"),
      children: [
        PregoVoiceTarget(
          key: _cancelTargetKey,
          icon: TablerRegular.x,
          tone: PregoVoiceTargetTone.destructive,
          semanticLabel: context.loc.voiceCancelRecording,
          progress: _cancelProgress,
          onTap: _cancelVoice,
        ),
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
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.lg,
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
              style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMicrophone() {
    final enabled = widget.enabled;
    return Semantics(
      button: true,
      label: context.loc.voiceRecord,
      enabled: enabled,
      excludeSemantics: true,
      onTap: enabled ? _handleSemanticToggle : null,
      // Claims vertical drags that start on the microphone, so a hold that
      // drifts neither scrolls nor dismisses what the field is on.
      child: GestureDetector(
        onVerticalDragStart: (_) {},
        child: Listener(
          onPointerDown: enabled ? _handlePointerDown : null,
          onPointerMove: _handlePointerMove,
          onPointerUp: _handlePointerUp,
          onPointerCancel: _handlePointerCancel,
          child: PregoButtonsSolid.iconOnly(
            key: const ValueKey("voice-field-microphone"),
            leadingIcon: TablerRegular.microphone,
            semanticLabel: null,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.lg,
            // Keeps the enabled look; the listener drives recording.
            onPressed: enabled ? _ignoreTap : null,
          ),
        ),
      ),
    );
  }

  static void _ignoreTap() {}
}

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
