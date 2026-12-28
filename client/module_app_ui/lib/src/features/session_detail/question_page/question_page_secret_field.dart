import "dart:async";

import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";

/// A secret question's fields: a key, or a username and a password. The
/// values live in this widget's controllers and the open page's draft only;
/// nothing offers to remember, correct or suggest them. Once the secret is
/// sent, the page shows "Secret provided" instead.
class const QuestionPageSecretField({
  super.key,
  required final PageQuestion question,

  /// Never [PageSecretForm.unknown]: the page shows such a question as one
  /// this app can't answer.
  required final PageSecretForm form,
  required final PageSecretRetention retention,
  required final PageAnswer? answer,
  required final bool enabled,
  required final bool isFlagged,
}) extends StatefulWidget {
  @override
  State<QuestionPageSecretField> createState() => _QuestionPageSecretFieldState();
}

class _QuestionPageSecretFieldState() extends State<QuestionPageSecretField> {
  final _SecretController _key = _SecretController();
  final _SecretController _username = _SecretController();
  final _SecretController _password = _SecretController();

  @override
  void didUpdateWidget(QuestionPageSecretField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // While the page can't be edited (sending, settled or closed), the
    // fields hold no secret. A failed send makes the page editable again with
    // its draft, which fills them back in.
    if (!widget.enabled) {
      _key.clear();
      _username.clear();
      _password.clear();
    } else if (!oldWidget.enabled) {
      switch (widget.answer?.value) {
        case PageSecretKeyAnswer(:final key):
          _key.text = key;
        case PageSecretLoginAnswer(:final username, :final password):
          _username.text = username;
          _password.text = password;
        case null ||
            PageAnswerUnknown() ||
            PageChoiceAnswer() ||
            PageChoicesAnswer() ||
            PageTextAnswer() ||
            PageSecretProvided():
          break;
      }
    }
  }

  @override
  void dispose() {
    _key.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _changed() {
    final cubit = context.read<PendingPageCubit>();
    switch (widget.form) {
      case PageSecretForm.key:
        cubit.setSecretKey(questionId: widget.question.id, key: _key.text);
      case PageSecretForm.usernamePassword:
        cubit.setSecretLogin(questionId: widget.question.id, username: _username.text, password: _password.text);
      case PageSecretForm.unknown:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    if (widget.answer?.value is PageSecretProvided) {
      return _Provided(key: Key("question-page-secret-provided-${widget.question.id}"), retention: widget.retention);
    }
    final id = widget.question.id;
    final hint = widget.enabled ? null : loc.questionPageNoAnswer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (switch (widget.retention) {
              PageSecretRetention.ephemeral => (TablerRegular.clock, loc.questionPageSecretEphemeralTag),
              PageSecretRetention.persistent => (TablerRegular.lock, loc.questionPageSecretPersistentTag),
              PageSecretRetention.unknown => null,
            }
            case (final icon, final label)) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PregoTag(icon: icon, label: label, accent: null),
          ),
          const SizedBox(height: PregoSpacing.md),
        ],
        ...switch (widget.form) {
          PageSecretForm.usernamePassword => [
            _Label(text: loc.questionPageSecretUsername),
            _SecretInput(
              key: Key("question-page-secret-username-$id"),
              controller: _username,
              hint: hint ?? loc.questionPageSecretUsernameHint,
              obscures: false,
              multiline: false,
              enabled: widget.enabled,
              isFlagged: widget.isFlagged,
              onChanged: _changed,
            ),
            const SizedBox(height: PregoSpacing.md),
            _Label(text: loc.questionPageSecretPassword),
            _SecretInput(
              key: Key("question-page-secret-password-$id"),
              controller: _password,
              hint: hint ?? loc.questionPageSecretPassword,
              obscures: true,
              multiline: false,
              enabled: widget.enabled,
              isFlagged: widget.isFlagged,
              onChanged: _changed,
            ),
          ],
          PageSecretForm.key || PageSecretForm.unknown => [
            _SecretInput(
              key: Key("question-page-secret-key-$id"),
              controller: _key,
              hint: hint ?? loc.questionPageSecretKeyHint,
              obscures: true,
              // A pasted PEM key, JSON key file or .env block keeps its lines.
              multiline: true,
              enabled: widget.enabled,
              isFlagged: widget.isFlagged,
              onChanged: _changed,
            ),
          ],
        },
        const SizedBox(height: PregoSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 1),
              child: Icon(TablerRegular.lock, size: 14, color: prego.colors.fgTertiary),
            ),
            const SizedBox(width: PregoSpacing.xs),
            Expanded(
              child: Text(
                switch (widget.retention) {
                  PageSecretRetention.ephemeral => loc.questionPageSecretEphemeralHelper,
                  PageSecretRetention.persistent => loc.questionPageSecretPersistentHelper,
                  PageSecretRetention.unknown => loc.questionPageSecretHelper,
                },
                key: Key("question-page-secret-helper-$id"),
                style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class const _Label({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xs),
    child: Text(text, style: context.prego.textTheme.textXs.medium.copyWith(color: context.prego.colors.textSecondary)),
  );
}

/// Draws its text as dots while [masked], line breaks kept. Flutter obscures
/// only a one-line field, and a one-line field drops the line breaks of a
/// paste, so a multi-line field masks this way instead.
///
/// A masked selection stays collapsed. Copy and cut, from a menu, a shortcut or
/// an accessibility action, all act on the selection, so none of them can take
/// the hidden secret.
class _SecretController() extends TextEditingController {
  bool masked = false;

  @override
  set value(TextEditingValue newValue) {
    final selection = newValue.selection;
    super.value = masked && !selection.isCollapsed
        ? newValue.copyWith(selection: TextSelection.collapsed(offset: selection.extentOffset))
        : newValue;
  }

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    if (!masked) return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    // One dot per UTF-16 unit keeps every offset, so the caret and selection
    // stay where the real text has them.
    return TextSpan(style: style, text: text.replaceAll(RegExp(r"[^\n]"), "•"));
  }
}

/// One masked or plain field. A masked, editable one has an eye that shows
/// the value while the user checks it. A [multiline] one grows up to six
/// lines, keeps the line breaks of a paste, and has a clear button while it
/// holds a value.
class const _SecretInput({
  super.key,
  required final _SecretController controller,
  required final String hint,
  required final bool obscures,
  required final bool multiline,
  required final bool enabled,
  required final bool isFlagged,
  required final VoidCallback onChanged,
}) extends StatefulWidget {
  @override
  State<_SecretInput> createState() => _SecretInputState();
}

class _SecretInputState() extends State<_SecretInput> {
  bool _shown = false;

  /// Counts edits, clears and pastes, so a paste whose clipboard read ends
  /// after a newer change drops its result.
  int _edits = 0;

  @override
  void didUpdateWidget(_SecretInput oldWidget) {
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
    widget.controller.masked = masked;
    final field = TextField(
      controller: widget.controller,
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
                  child: field,
                ),
              ),
            ),
            if (widget.multiline && widget.enabled)
              ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) => widget.controller.text.isEmpty
                    ? const SizedBox.shrink()
                    : PregoButtonsSolid.iconOnly(
                        key: const Key("question-page-secret-clear"),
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
                key: const Key("question-page-secret-eye"),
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
              const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

/// A sent secret: the page shows only that it was given.
class const _Provided({super.key, required final PageSecretRetention retention}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final detail = switch (retention) {
      PageSecretRetention.ephemeral => loc.questionPageSecretProvidedEphemeral,
      PageSecretRetention.persistent => loc.questionPageSecretProvidedPersistent,
      PageSecretRetention.unknown => null,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: prego.colors.bgSecondary,
        borderRadius: BorderRadius.circular(PregoRadius.lg),
        border: Border.all(color: prego.colors.borderSecondary),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(TablerRegular.shield_lock, size: 20, color: prego.colors.fgSuccessPrimary),
            const SizedBox(width: PregoSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.questionPageSecretProvided,
                    style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(detail, style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
