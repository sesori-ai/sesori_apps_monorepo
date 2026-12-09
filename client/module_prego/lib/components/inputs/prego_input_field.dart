/// Labelled text input from the Figma "Input Field" component.
///
/// A field on `bg-surface-3` with an optional external label above it —
/// unlike Material's floating label, the label never moves into the border, so
/// the field keeps a constant height whether or not it holds text. A one-line
/// field is a pill under a finger; under a pointer, and whenever it takes more
/// than one line, it is a rounded rectangle, like the buttons beside it.
library;

import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

import "../../interactions/prego_interaction_scope.dart";
import "../../theme/prego_theme.dart";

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
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: metrics
    final pointer = PregoInteractionScope.of(context) == PregoInteractionMode.pointer;
    // Matches PregoButtonsSolid: a pill under a finger, a rounded rectangle
    // under a pointer. A pill can't hold several lines.
    final radius = switch ((pointer, multiline)) {
      (true, _) => PregoRadius.md,
      (false, true) => PregoRadius.lg,
      (false, false) => PregoRadius.full,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label, style: labelStyle),
          const SizedBox(height: PregoSpacing.sm),
        ],
        TextFormField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          autocorrect: autocorrect,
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
          style: prego.textTheme.textMd.regular.copyWith(color: colors.textPrimary),
          cursorColor: colors.borderBrand,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: prego.textTheme.textMd.regular.copyWith(
              color: colors.textTertiary,
            ),
            filled: true,
            fillColor: enabled ? colors.bgSurface3 : colors.bgDisabledSubtle,
            isDense: true,
            contentPadding: const EdgeInsetsDirectional.symmetric(
              horizontal: _inputHorizontalPadding,
              vertical: _inputVerticalPadding,
            ),
            suffixIcon: trailing,
            // Reserve the full touch target rather than Material's 48pt suffix
            // minimum, which would stretch the pill past its 44pt height.
            suffixIconConstraints: const BoxConstraints(
              minWidth: _trailingSlotSize,
              minHeight: _trailingSlotSize,
            ),
            enabledBorder: _border(radius: radius, color: colors.borderPrimary),
            focusedBorder: _border(radius: radius, color: colors.borderBrand),
            errorBorder: _border(radius: radius, color: colors.borderError),
            focusedErrorBorder: _border(radius: radius, color: colors.borderError),
            disabledBorder: _border(radius: radius, color: colors.borderDisabled),
            errorStyle: prego.textTheme.textSm.regular.copyWith(
              color: colors.textErrorPrimary,
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border({required double radius, required Color color}) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: color),
  );
}
