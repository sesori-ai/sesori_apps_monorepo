import "dart:async";
import "dart:math" as math;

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
const _minRowHeight = 44.0;

/// A text field's [box] with a microphone in its bottom corner. While it
/// records, transcribes or keeps a recording, its row sits under the text.
/// Needs a [VoiceFieldsScope].
class const VoiceTextField({
  super.key,
  required final VoiceFieldId field,
  required final bool enabled,
  required final PregoInputFieldBox box,
}) extends StatefulWidget {
  @override
  State<VoiceTextField> createState() => _VoiceTextFieldState();
}

class _VoiceTextFieldState() extends State<VoiceTextField> {
  VoiceFields? _fields;
  _FieldVoice? _voice;

  /// How tall [_SavedRecording] is, whose buttons can need a line of their own.
  double _savedHeight = _minRowHeight;

  /// The last row under the text and the room it had, to fade out with.
  ({Widget content, bool isSaved, double room})? _lastRow;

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
    if (fields == null || voice == null) return widget.box(bottomRoom: 0);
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
    final statusHeight = math.max(
      _minRowHeight,
      MediaQuery.textScalerOf(context).lineHeightOf(style: context.prego.textTheme.textSm.regular),
    );
    return VoiceFieldInput(
      voice: voice,
      state: state,
      enabled: widget.enabled && phase == _Phase.takesSpeech,
      look: VoiceFieldLook.corner,
      onStart: () => fields.begin(context: context),
      builder: ({required microphone, required status}) {
        // A disabled field shows only its text; a recording under way finishes unseen.
        final row = switch (status) {
          _ when !widget.enabled => null,
          _ when phase == _Phase.recordingSaved => (
            content: PregoSizeObserver(
              onSizeChanged: (size) {
                if (mounted) setState(() => _savedHeight = size.height);
              },
              child: _SavedRecording(field: widget.field, state: state),
            ),
            isSaved: true,
            room: _savedHeight + _borderInset,
          ),
          final status? => (content: status, isSaved: false, room: statusHeight + _borderInset),
          null => null,
        };
        if (row != null) _lastRow = row;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: row?.room ?? 0),
          duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          builder: (context, room, _) {
            final shown = row ?? (widget.enabled && room > 0 ? _lastRow : null);
            final opacity = shown == null ? 0.0 : (room / shown.room).clamp(0.0, 1.0);
            // Shows only in the room there is, so it never covers the text.
            Widget reveal({required Widget child}) => IgnorePointer(
              ignoring: row == null,
              child: ExcludeSemantics(
                excluding: row == null,
                child: Opacity(
                  opacity: opacity,
                  child: ClipRect(
                    clipper: _BottomClipper(height: room - _borderInset),
                    child: child,
                  ),
                ),
              ),
            );
            return Stack(
              alignment: AlignmentDirectional.bottomStart,
              children: [
                widget.box(bottomRoom: room),
                // Positioned, so it never holds the box taller than its room.
                if (shown case (:final content, isSaved: true, room: _))
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Align(
                      alignment: AlignmentDirectional.bottomStart,
                      heightFactor: 1,
                      child: reveal(child: content),
                    ),
                  ),
                if (widget.enabled && phase != _Phase.recordingSaved)
                  PositionedDirectional(
                    key: const ValueKey("voice-text-field-row"),
                    start: shown == null ? null : _borderInset,
                    end: _borderInset,
                    bottom: _borderInset,
                    height: statusHeight,
                    child: Row(
                      mainAxisSize: shown == null ? MainAxisSize.min : MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (shown case (:final content, isSaved: false, room: _)) ...[
                          Expanded(child: reveal(child: content)),
                          const SizedBox(width: PregoSpacing.md),
                        ],
                        // Keyed, because it holds the press while the row around it changes.
                        KeyedSubtree(
                          key: const ValueKey("microphone"),
                          // Comes back as the saved recording's buttons leave its corner.
                          child: Opacity(
                            opacity: row == null && (shown?.isSaved ?? false) ? 1 - opacity : 1,
                            child: microphone,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Keeps the lowest [height] of its child.
class const _BottomClipper({required final double height}) extends CustomClipper<Rect> {
  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, size.height - math.max(0, height), size.width, size.height);

  @override
  bool shouldReclip(_BottomClipper oldClipper) => height != oldClipper.height;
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
}) => VoiceFieldsScope.maybeOf(context) == null
    ? null
    : (
        endRoom: voiceFieldEndRoom,
        builder: ({required box}) => VoiceTextField(
          field: field,
          enabled: enabled,
          box: box,
        ),
      );

/// A recording that could not be written out, kept until the user retries or
/// discards it. The buttons move to a line of their own where they need one.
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
