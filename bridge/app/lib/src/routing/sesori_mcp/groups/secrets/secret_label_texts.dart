import "package:sesori_shared/sesori_shared.dart" show UpdateSecretRequest;

import "../../../../services/secret_label.dart";
import "secret_tool_group.dart";

/// How an agent names a secret, in every tool that takes a name.
const String secretNameAdvice =
    "Name the service, the account and the purpose, so the user still knows the secret months later without the page, "
    "for example “Gmail app password: name@example.com (mail clean-up)”. Never write “that”, “the new” or only its "
    "format, and never any part of the value.";

/// What a secret's note is for, in every tool that takes one.
const String secretNoteAdvice =
    "an optional note kept with the secret: one short sentence on what it is for, up to $maxAgentSecretNoteLength "
    "characters. Never permission rules, history or any part of the value. The user sees and can change it.";

/// Why a secret's name or note, given as [nameField] and [noteField], was
/// refused.
String secretLabelProblemText({
  required SecretLabelProblem problem,
  required String nameField,
  required String noteField,
}) => switch (problem) {
  SecretLabelProblem.emptyName => "$nameField is empty.",
  SecretLabelProblem.nameTooLong => "$nameField is longer than ${UpdateSecretRequest.maxTitleLength} characters.",
  SecretLabelProblem.hiddenCharactersInName => "$nameField must be one line of visible characters.",
  SecretLabelProblem.nameTaken =>
    "Another secret already has the $nameField you gave. The user tells secrets apart by it when approving runs, so "
        "say what is different about this one. If the other secret is your own (list_secrets shows its id), you can "
        "instead rename that one first with update_secret.",
  SecretLabelProblem.noteTooLong =>
    "$noteField is longer than $maxAgentSecretNoteLength characters. Say in one short sentence what the secret is for.",
  SecretLabelProblem.hiddenCharactersInNote => SecretToolGroup.hiddenCharactersText(field: noteField),
};
