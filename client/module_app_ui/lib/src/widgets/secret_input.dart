import "dart:async";

import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";

/// Draws its text as dots while [masked], line breaks kept. Flutter obscures
/// only a one-line field, and a one-line field drops the line breaks of a
/// paste, so a multi-line field masks this way instead.
///
/// A masked selection stays collapsed. Copy and cut, from a menu, a shortcut or
/// an accessibility action, all act on the selection, so none of them can take
/// the hidden secret.
class SecretInputController() extends TextEditingController {
  bool _masked = false;

  @override
  set value(TextEditingValue newValue) {
    final selection = newValue.selection;
    super.value = _masked && !selection.isCollapsed
        ? newValue.copyWith(selection: TextSelection.collapsed(offset: selection.extentOffset))
        : newValue;
  }

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    if (!_masked) return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    // One dot per UTF-16 unit keeps every offset, so the caret and selection
    // stay where the real text has them.
    return TextSpan(style: style, text: text.replaceAll(RegExp(r"[^\n]"), "•"));
  }
}

/// One masked or plain field. A masked, editable one has an eye that shows
/// the value while the user checks it. A [multiline] one grows up to six
/// lines, keeps the line breaks of a paste, and has a clear button while it
/// holds a value.
class const SecretInput({
  super.key,
  required final SecretInputController controller,

  /// Null for a field nothing else moves the focus to.
  required final FocusNode? focusNode,

  /// What the field is to a screen reader, null when its [hint] says it.
  required final String? label,
  required final String hint,
  required final bool obscures,
  required final bool multiline,
  required final bool enabled,
  required final bool isFlagged,
  required final VoidCallback onChanged,

  /// The keyboard's action key; null for the platform's own.
  required final TextInputAction? textInputAction,
  required final VoidCallback? onSubmitted,
}) extends StatefulWidget {
  @override
  State<SecretInput> createState() => _SecretInputState();
}

class _SecretInputState() extends State<SecretInput> {
  bool _shown = false;

  /// Counts edits, clears and pastes, so a paste whose clipboard read ends
  /// after a newer change drops its result.
  int _edits = 0;

  @override
  void didUpdateWidget(SecretInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _shown = false;
    // A field that closes drops the pastes still reading the clipboard, so
    // one can't overwrite the draft a failed send gives back.
    if (oldWidget.enabled && !widget.enabled) _edits++;
  }

  /// While masked, a paste replaces the whole value: a secret is pasted whole,
  /// and a masked field holds no selection to paste over.
  Future<void> _pasteWhole() async {
    if (!widget.enabled) return;
    final edit = ++_edits;
    final pasted = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    // The field may have closed, or been edited, cleared or pasted into, while
    // the clipboard was read.
    if (pasted == null || pasted.isEmpty || !mounted || !widget.enabled || edit != _edits) return;
    widget.controller.value = TextEditingValue(
      text: pasted,
      selection: TextSelection.collapsed(offset: pasted.length),
    );
    widget.onChanged();
  }

  void _clear() {
    _edits++;
    widget.controller.clear();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final hidden = widget.obscures && !_shown;
    final masked = hidden && widget.multiline;
    widget.controller._masked = masked;
    final field = TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      textInputAction: widget.textInputAction,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      readOnly: !widget.enabled,
      obscureText: hidden && !widget.multiline,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      keyboardType: TextInputType.visiblePassword,
      autofillHints: null,
      minLines: 1,
      maxLines: widget.multiline ? 6 : 1,
      style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textPrimary),
      decoration: InputDecoration(hintText: widget.hint, border: InputBorder.none, isCollapsed: true),
      // A masked field can't hold a selection, so its menu offers paste
      // only, and that paste replaces the whole value.
      contextMenuBuilder: (context, state) => AdaptiveTextSelectionToolbar.buttonItems(
        anchors: state.contextMenuAnchors,
        buttonItems: [
          for (final item in state.contextMenuButtonItems)
            if (!masked)
              item
            else if (item.type == ContextMenuButtonType.paste)
              item.copyWith(
                onPressed: () {
                  state.hideToolbar();
                  unawaited(_pasteWhole());
                },
              ),
        ],
      ),
      onChanged: (_) {
        _edits++;
        widget.onChanged();
      },
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: prego.colors.bgSecondary,
        borderRadius: BorderRadius.circular(PregoRadius.lg),
        border: Border.all(color: widget.isFlagged ? prego.colors.borderError : prego.colors.borderSecondary),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                // A secret is typed fresh each time: no autocorrect,
                // suggestions, autofill or clipboard history hints.
                child: Actions(
                  actions: {
                    if (masked) PasteTextIntent: CallbackAction<PasteTextIntent>(onInvoke: (_) => _pasteWhole()),
                  },
                  child: Semantics(label: widget.label, child: field),
                ),
              ),
            ),
            if (widget.multiline && widget.enabled)
              ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) => widget.controller.text.isEmpty
                    ? const SizedBox.shrink()
                    : PregoButtonsSolid.iconOnly(
                        key: const Key("secret-input-clear"),
                        leadingIcon: TablerRegular.x,
                        semanticLabel: loc.questionPageSecretClear,
                        showsTooltip: true,
                        hierarchy: PregoButtonsSolidHierarchy.tertiary,
                        size: PregoButtonsSolidSize.sm,
                        onPressed: _clear,
                      ),
              ),
            if (widget.obscures && widget.enabled)
              PregoButtonsSolid.iconOnly(
                key: const Key("secret-input-eye"),
                leadingIcon: _shown ? TablerRegular.eye_off : TablerRegular.eye,
                semanticLabel: _shown ? loc.questionPageSecretHide : loc.questionPageSecretShow,
                showsTooltip: true,
                hierarchy: PregoButtonsSolidHierarchy.tertiary,
                size: PregoButtonsSolidSize.sm,
                onPressed: () => setState(() {
                  _shown = !_shown;
                  // Hiding drops the selection, so nothing hidden stays copyable.
                  if (!_shown) {
                    widget.controller.selection = TextSelection.collapsed(
                      offset: widget.controller.selection.extentOffset,
                    );
                  }
                }),
              )
            else
              // The eye's height, so that nothing moves when it goes.
              const SizedBox(height: 44),
          ],
        ),
      ),
    );
  }
}

/// Where a secret goes, with a lock, below its [SecretInput].
class const SecretHelperLine({super.key, required final Key textKey, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 1),
          child: Icon(TablerRegular.lock, size: 14, color: prego.colors.fgTertiary),
        ),
        const SizedBox(width: PregoSpacing.xs),
        Expanded(
          child: Text(
            text,
            key: textKey,
            style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
          ),
        ),
      ],
    );
  }
}

/// The system of the computer the app works on. Needs a [BridgeIdentityCubit]
/// above [context].
BridgePlatform watchComputerPlatform({required BuildContext context}) =>
    switch (context.watch<BridgeIdentityCubit>().state) {
      BridgeIdentityNamed(:final bridge) => bridge.platform,
      BridgeIdentityPending() || BridgeIdentityUnnamed() => BridgePlatform.unknown,
    };

/// Where the computer keeps a secret. [safe] says it is kept safely or
/// encrypted, which holds on macOS and Windows; [plain] says neither. On Linux
/// how it is kept follows [plain].
String secretStorageText({required BuildContext context, required String safe, required String plain}) =>
    switch (watchComputerPlatform(context: context)) {
      BridgePlatform.macos || BridgePlatform.windows => safe,
      BridgePlatform.linux => "$plain ${context.loc.secretStorageLinux}",
      BridgePlatform.unknown => plain,
    };
