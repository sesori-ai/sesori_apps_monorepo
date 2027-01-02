import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../widgets/secret_input.dart";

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
  final SecretInputController _key = SecretInputController();
  final SecretInputController _username = SecretInputController();
  final SecretInputController _password = SecretInputController();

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
            SecretInput(
              key: Key("question-page-secret-username-$id"),
              controller: _username,
              focusNode: null,
              label: null,
              hint: hint ?? loc.questionPageSecretUsernameHint,
              obscures: false,
              multiline: false,
              enabled: widget.enabled,
              isFlagged: widget.isFlagged,
              onChanged: _changed,
              textInputAction: null,
              onSubmitted: null,
            ),
            const SizedBox(height: PregoSpacing.md),
            _Label(text: loc.questionPageSecretPassword),
            SecretInput(
              key: Key("question-page-secret-password-$id"),
              controller: _password,
              focusNode: null,
              label: null,
              hint: hint ?? loc.questionPageSecretPassword,
              obscures: true,
              multiline: false,
              enabled: widget.enabled,
              isFlagged: widget.isFlagged,
              onChanged: _changed,
              textInputAction: null,
              onSubmitted: null,
            ),
          ],
          PageSecretForm.key || PageSecretForm.unknown => [
            SecretInput(
              key: Key("question-page-secret-key-$id"),
              controller: _key,
              focusNode: null,
              label: null,
              hint: hint ?? loc.questionPageSecretKeyHint,
              obscures: true,
              // A pasted PEM key, JSON key file or .env block keeps its lines.
              multiline: true,
              enabled: widget.enabled,
              isFlagged: widget.isFlagged,
              onChanged: _changed,
              textInputAction: null,
              onSubmitted: null,
            ),
          ],
        },
        const SizedBox(height: PregoSpacing.sm),
        SecretHelperLine(
          textKey: Key("question-page-secret-helper-$id"),
          text: switch (widget.retention) {
            PageSecretRetention.ephemeral => loc.questionPageSecretEphemeralHelper,
            PageSecretRetention.persistent => switch (watchComputerPlatform(context: context)) {
              BridgePlatform.linux => "${loc.questionPageSecretHelper} ${loc.secretStorageLinux}",
              BridgePlatform.macos || BridgePlatform.windows => loc.questionPageSecretPersistentHelper,
              BridgePlatform.unknown => loc.questionPageSecretHelper,
            },
            PageSecretRetention.unknown => loc.questionPageSecretHelper,
          },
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
