import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "voice_field_input.dart";
import "voice_fields.dart";

/// What a field leaves free at its end for the microphone in its corner.
const double voiceFieldEndRoom = 40;

/// Inside the field's border.
const _borderInset = 1.0;
const _rowHeight = 44.0;

/// A text field's [box] with a microphone in its bottom corner. While it
/// records or transcribes, its row covers the box, which keeps its text.
/// Needs a [VoiceFieldsScope].
class const VoiceTextField({
  super.key,
  required final VoiceFieldId field,
  required final bool enabled,

  /// Takes words that arrive once the field's surface has closed.
  required final VoiceWordsReceiver whenClosed,

  /// The box's own background.
  required final Color fill,
  required final Widget box,
}) extends StatefulWidget {
  @override
  State<VoiceTextField> createState() => _VoiceTextFieldState();
}

class _VoiceTextFieldState() extends State<VoiceTextField> {
  VoiceFields? _fields;
  _FieldVoice? _voice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fields = VoiceFieldsScope.maybeOf(context);
    _followField();
    if (widget.enabled) _fields?.show(context: context, field: widget.field);
  }

  void _followField() {
    _voice = _fields == null ? null : _FieldVoice(cubit: context.read<VoiceFieldsCubit>(), field: widget.field);
  }

  @override
  void didUpdateWidget(VoiceTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled == widget.enabled && oldWidget.field == widget.field) return;
    if (oldWidget.field != widget.field) _followField();
    if (oldWidget.enabled) _fields?.hide(field: oldWidget.field);
    if (widget.enabled) _fields?.show(context: context, field: widget.field);
  }

  @override
  void dispose() {
    if (widget.enabled) _fields?.hide(field: widget.field);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (fields, voice) = (_fields, _voice);
    if (fields == null || voice == null) return widget.box;
    final state = context.select((VoiceFieldsCubit cubit) => cubit.state.of(field: widget.field));
    final phase = switch (state) {
      VoiceInputRetryPending() || VoiceInputRetryCancelling() || VoiceInputDiscarding() => _Phase.recordingSaved,
      VoiceInputTranscribing() || VoiceInputLiveFinishing() || VoiceInputRetrying() => _Phase.transcribing,
      VoiceInputIdle() ||
      VoiceInputStarting() ||
      VoiceInputRecording() ||
      VoiceInputLiveRecording() ||
      VoiceInputCompleted() ||
      VoiceInputStartFailed() ||
      VoiceInputTranscriptionFailed() ||
      VoiceInputCancelling() => _Phase.takesSpeech,
    };
    return VoiceFieldInput(
      voice: voice,
      state: state,
      enabled: widget.enabled && phase == _Phase.takesSpeech,
      look: VoiceFieldLook.corner,
      onStart: () => fields.begin(context: context, field: widget.field, whenClosed: widget.whenClosed),
      builder: ({required microphone, required status}) => Stack(
        alignment: AlignmentDirectional.bottomStart,
        children: [
          widget.box,
          // A disabled field shows only its text; a recording under way finishes unseen.
          if (widget.enabled && (status != null || phase == _Phase.recordingSaved))
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(_borderInset),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: widget.fill,
                    borderRadius: BorderRadius.circular(PregoRadius.lg),
                  ),
                ),
              ),
            ),
          if (widget.enabled && phase == _Phase.recordingSaved)
            _SavedRecording(field: widget.field, state: state)
          else if (widget.enabled)
            PositionedDirectional(
              key: const ValueKey("voice-text-field-row"),
              start: status == null ? null : _borderInset,
              end: _borderInset,
              bottom: _borderInset,
              height: _rowHeight,
              child: Row(
                mainAxisSize: status == null ? MainAxisSize.min : MainAxisSize.max,
                children: [
                  if (status != null) ...[
                    Expanded(child: status),
                    const SizedBox(width: PregoSpacing.md),
                  ],
                  // Keyed, because it holds the press while the row around it changes.
                  KeyedSubtree(key: const ValueKey("microphone"), child: microphone),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The voice input of one [field] among those of the app.
class const _FieldVoice({
  required final VoiceFieldsCubit _cubit,
  required final VoiceFieldId _field,
}) implements VoiceInput {
  @override
  VoiceInputState get state => _cubit.state.of(field: _field);

  @override
  Stream<VoiceInputState> get stream => _cubit.stream.map((state) => state.of(field: _field)).distinct();

  @override
  Stream<double> get amplitudeStream => _cubit.amplitudeStream(field: _field);

  @override
  bool get isWaiting => _cubit.isWaiting(field: _field);

  @override
  Future<void> startRecording() => _cubit.startRecording(field: _field);

  @override
  Future<void> stopAndTranscribe({required bool limitReached}) =>
      _cubit.stopAndTranscribe(field: _field, limitReached: limitReached);

  @override
  Future<void> cancel() => _cubit.cancel(field: _field);
}

enum _Phase() {
  takesSpeech,
  transcribing,
  recordingSaved,
}

/// Puts a microphone in the corner of a [PregoInputField] for [field]. Null,
/// for a field that is only typed, where no [VoiceFieldsScope] is around.
PregoInputFieldOverlay? voiceInputFieldOverlay({
  required BuildContext context,
  required VoiceFieldId field,
  required bool enabled,
  required VoiceWordsReceiver whenClosed,
}) => VoiceFieldsScope.maybeOf(context) == null
    ? null
    : (
        endRoom: voiceFieldEndRoom,
        builder: ({required box}) => VoiceTextField(
          field: field,
          enabled: enabled,
          whenClosed: whenClosed,
          fill: context.prego.colors.bgSurface3,
          box: box,
        ),
      );

/// A recording that could not be written out, kept until the user retries or
/// discards it. The field grows where the buttons need a line of their own.
class const _SavedRecording({
  required final VoiceFieldId field,
  required final VoiceInputState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final voice = context.read<VoiceFieldsCubit>();
    var text = loc.voiceRecordingSaved;
    if (state case VoiceInputRetryPending(
      error: RetryableServerVoiceError(statusCode: 429),
    )) {
      text = loc.voiceErrorTooMany;
    }
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.lg, PregoSpacing.xs, PregoSpacing.xs, PregoSpacing.xs),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: PregoSpacing.md,
        children: [
          Text(
            text,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
          Wrap(
            spacing: PregoSpacing.xs,
            children: [
              PregoButtonsSolid(
                key: const ValueKey("voice-text-field-discard"),
                label: loc.voiceDiscard,
                hierarchy: PregoButtonsSolidHierarchy.tertiary,
                size: PregoButtonsSolidSize.sm,
                onPressed: () => unawaited(voice.discard(field: field)),
              ),
              PregoButtonsSolid(
                key: const ValueKey("voice-text-field-retry"),
                label: loc.voiceRetry,
                leadingIcon: TablerRegular.refresh,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.sm,
                onPressed: () => unawaited(voice.retry(field: field)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
