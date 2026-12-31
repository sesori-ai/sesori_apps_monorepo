/// Labelled text input from the Figma "Input Field" component.
///
/// A field on `bg-surface-3` with an optional external label above it —
/// unlike Material's floating label, the label never moves into the border, so
/// the field keeps a constant height whether or not it holds text. A one-line
/// field is a pill everywhere; a field that takes more than one line is a
/// rounded rectangle, like the buttons beside it.
library;

import "dart:math" as math;

import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

import "../../theme/prego_theme.dart";
import "../../utils/text_growth.dart";

/// Horizontal padding inside the field. Between [PregoSpacing.lg] and
/// [PregoSpacing.xl]; the Figma component specifies 14 and there is no token
/// for it.
const double _inputHorizontalPadding = 14.0;

/// Vertical padding inside the field. With the `text-md` line height (24) this
/// gives the 44pt one-line field height the design specifies.
const double _inputVerticalPadding = 10.0;

/// Square trailing slot, sized to the platform minimum touch target. A 16pt
/// glyph centred in it lands exactly [_inputHorizontalPadding] + half a glyph
/// from the field's trailing edge, matching the design.
const double _trailingSlotSize = 44.0;

/// Draws over a [PregoInputField]'s box, given to [builder], in the [endRoom]
/// the text leaves free at its end. The error stays below, outside the box.
typedef PregoInputFieldOverlay = ({double endRoom, Widget Function({required PregoInputFieldBox box}) builder});

/// A text field's box with [bottomRoom] free under its text. It grows only
/// where its blank lines are not room enough.
typedef PregoInputFieldBox = Widget Function({required double bottomRoom});

/// A labelled text field.
///
/// The label sits above the field. Validation follows the standard [FormField]
/// contract: supply a [validator] and drive it from an enclosing [Form], and
/// the message renders below the field with the border switched to
/// `border-error`. With [maxLines] above one the field grows from [minLines]
/// as the text wraps, and the return key adds a line.
///
/// Usage:
/// ```dart
/// PregoInputField(
///   controller: _emailController,
///   label: loc.emailLabel,
///   keyboardType: TextInputType.emailAddress,
///   validator: _validateEmail,
/// )
/// ```
class const PregoInputField({
  super.key,

  /// Holds the field's text. The caller owns its lifecycle.
  required final TextEditingController controller,

  /// Label rendered above the field, or null where the surrounding title
  /// already says what the field is for.
  required final String? label,

  /// Placeholder shown while the field is empty.
  final String? hintText,

  /// When false the field rejects input and dims to the disabled palette.
  final bool enabled = true,

  /// Whether to hide the text (passwords). Pair with a [trailing] toggle.
  final bool obscureText = false,
  final bool autocorrect = true,
  final bool autofocus = false,
  final TextInputType? keyboardType,
  final TextInputAction? textInputAction,
  final TextCapitalization textCapitalization = TextCapitalization.none,
  final Iterable<String>? autofillHints,
  final List<TextInputFormatter>? inputFormatters,
  final FocusNode? focusNode,

  /// Lines the field shows while it holds less text.
  final int minLines = 1,

  /// Lines the field grows to before it scrolls. More than one makes the
  /// field multi-line.
  final int maxLines = 1,

  /// Returns an error message, or null when the value is valid. Runs on
  /// [FormState.validate] and re-runs as the user edits once it has failed.
  final String? Function(String? value)? validator,

  /// Invoked when the user submits from the keyboard.
  final void Function(String value)? onSubmitted,
  final void Function(String value)? onChanged,

  /// Widget in the trailing slot inside the pill, e.g. a visibility toggle.
  ///
  /// Interactive content should fill [trailingSlotSize] square and carry its own
  /// gesture handling and semantics, so the whole touch target responds rather
  /// than just the glyph.
  final Widget? trailing,

  /// Draws something over the field's box, such as a microphone in its corner.
  final PregoInputFieldOverlay? overlay,
}) extends StatelessWidget {
  /// Edge length of the [trailing] slot. Interactive trailing content should
  /// size itself to this so it meets the minimum touch target.
  static const double trailingSlotSize = _trailingSlotSize;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final labelStyle = prego.textTheme.textSm.medium.copyWith(color: colors.textSecondary);
    final label = this.label;
    final multiline = maxLines > 1;
    final radius = multiline ? PregoRadius.lg : PregoRadius.full;

    final overlay = this.overlay;
    final hintStyle = prego.textTheme.textMd.regular.copyWith(color: colors.textTertiary);
    final textStyle = prego.textTheme.textMd.regular.copyWith(color: colors.textPrimary);
    final errorStyle = prego.textTheme.textSm.regular.copyWith(color: colors.textErrorPrimary);
    final decoration = InputDecoration(
      hintText: hintText,
      hintStyle: hintStyle,
      filled: true,
      fillColor: enabled ? colors.bgSurface3 : colors.bgDisabledSubtle,
      isDense: true,
      // The desktop theme's compact density would take most of the padding
      // above and below the text.
      visualDensity: VisualDensity.standard,
      contentPadding: EdgeInsetsDirectional.fromSTEB(
        _inputHorizontalPadding,
        _inputVerticalPadding,
        _inputHorizontalPadding + (overlay?.endRoom ?? 0),
        _inputVerticalPadding,
      ),
      // Without it, the desktop theme's smaller type would shrink a one-line
      // field below 44pt.
      suffixIcon:
          trailing ?? (multiline ? null : const SizedBox(width: _inputHorizontalPadding, height: _trailingSlotSize)),
      // Reserve the full touch target rather than Material's 48pt suffix
      // minimum, which would stretch the pill past its 44pt height.
      suffixIconConstraints: BoxConstraints(
        minWidth: trailing == null ? 0 : _trailingSlotSize,
        minHeight: _trailingSlotSize,
      ),
      enabledBorder: _border(radius: radius, color: colors.borderPrimary),
      focusedBorder: _border(radius: radius, color: colors.borderBrand),
      errorBorder: _border(radius: radius, color: colors.borderError),
      focusedErrorBorder: _border(radius: radius, color: colors.borderError),
      disabledBorder: _border(radius: radius, color: colors.borderDisabled),
      errorStyle: errorStyle,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label, style: labelStyle),
          const SizedBox(height: PregoSpacing.sm),
        ],
        if (overlay == null)
          TextFormField(
            controller: controller,
            enabled: enabled,
            obscureText: obscureText,
            autocorrect: autocorrect,
            // A keyboard learns nothing from a hidden value.
            enableSuggestions: !obscureText,
            autofocus: autofocus,
            keyboardType: keyboardType ?? (multiline ? TextInputType.multiline : null),
            textInputAction: textInputAction ?? (multiline ? TextInputAction.newline : null),
            minLines: minLines,
            maxLines: maxLines,
            textCapitalization: textCapitalization,
            autofillHints: autofillHints,
            inputFormatters: inputFormatters,
            focusNode: focusNode,
            validator: validator,
            onFieldSubmitted: onSubmitted,
            onChanged: onChanged,
            // Re-validate as the user fixes a rejected value, but don't scold
            // them mid-typing before the first submit. onUserInteractionIfError
            // only auto-validates once the field already carries an error (raised
            // by the enclosing Form's submit-time validate()), so a first pass is
            // never flagged keystroke-by-keystroke.
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            style: textStyle,
            cursorColor: colors.borderBrand,
            decoration: decoration,
          )
        else
          // Not a TextFormField, which draws the error in the same box as the text.
          FormField<String>(
            enabled: enabled,
            validator: (_) => validator?.call(controller.text),
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            builder: (field) => ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                // Text put in from outside, like spoken words, can also clear the error.
                final error = field.hasError ? validator?.call(controller.text) : null;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    overlay.builder(
                      box: ({required bottomRoom}) => TextField(
                        controller: controller,
                        enabled: enabled,
                        obscureText: obscureText,
                        autocorrect: autocorrect,
                        enableSuggestions: !obscureText,
                        autofocus: autofocus,
                        keyboardType: keyboardType ?? (multiline ? TextInputType.multiline : null),
                        textInputAction: textInputAction ?? (multiline ? TextInputAction.newline : null),
                        // [_withBottomRoom] keeps the height of [minLines].
                        maxLines: maxLines,
                        minLines: 1,
                        textAlignVertical: TextAlignVertical.top,
                        textCapitalization: textCapitalization,
                        autofillHints: autofillHints,
                        inputFormatters: inputFormatters,
                        focusNode: focusNode,
                        onSubmitted: onSubmitted,
                        onChanged: (value) {
                          field.didChange(value);
                          onChanged?.call(value);
                        },
                        style: textStyle,
                        cursorColor: colors.borderBrand,
                        decoration: _withBottomRoom(
                          context: context,
                          bottomRoom: bottomRoom,
                          textStyle: textStyle,
                          endRoom: overlay.endRoom,
                          decoration: error == null
                              ? decoration
                              : decoration.copyWith(
                                  enabledBorder: decoration.errorBorder,
                                  focusedBorder: decoration.focusedErrorBorder,
                                ),
                        ),
                      ),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          _inputHorizontalPadding,
                          PregoSpacing.xs,
                          _inputHorizontalPadding,
                          0,
                        ),
                        child: Semantics(liveRegion: true, child: Text(error, style: errorStyle)),
                      ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  InputDecoration _withBottomRoom({
    required BuildContext context,
    required InputDecoration decoration,
    required TextStyle textStyle,
    required double endRoom,
    required double bottomRoom,
  }) {
    final lineHeight = MediaQuery.textScalerOf(context).lineHeightOf(style: textStyle);
    return decoration.copyWith(
      contentPadding: EdgeInsetsDirectional.fromSTEB(
        _inputHorizontalPadding,
        _inputVerticalPadding,
        _inputHorizontalPadding + endRoom,
        math.max(_inputVerticalPadding, bottomRoom),
      ),
      suffixIcon: PregoInputFieldMinHeight(
        endRoom: _inputHorizontalPadding + endRoom,
        height: minLines * lineHeight + 2 * _inputVerticalPadding,
      ),
      suffixIconConstraints: const BoxConstraints(),
    );
  }

  OutlineInputBorder _border({required double radius, required Color color}) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: color),
  );
}

/// As a decoration's suffix icon, holds the field at least [height] tall, border
/// included. The decoration's own constraints would leave the border behind.
class const PregoInputFieldMinHeight({
  super.key,
  required final double height,

  /// The decoration's padding at its end, which a suffix icon takes the place of.
  required final double endRoom,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(width: endRoom, height: height);
}
