import "package:sesori_shared/sesori_shared.dart" show PageSecretForm, PageSecretRetention, SesoriSecretSummary;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../repositories/models/stored_secret.dart" show LockedSecret;
import "../../../../services/secret_label.dart";
import "../../../../services/secret_run_service.dart";
import "../../../../services/secret_run_text_builder.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "../in_app_tool_texts.dart";
import "secret_label_texts.dart";
import "secret_tool.dart";

/// `run_with_secret`, `save_secret_from_command`, `list_secrets`,
/// `update_secret`, `forget_secret` and `withdraw_secret_run`: agents run commands with the secrets users gave
/// them, and save a command's output as a secret, after the user approves.
class SecretToolGroup({required final SecretRunService _runs}) implements SesoriToolGroup {
  /// Why [field], run with a secret, was refused for its hidden characters.
  static String hiddenCharactersText({required String field}) =>
      "$field holds control, bidi or zero-width characters that could hide part of it from the user. "
      "Use only visible characters, tabs and newlines.";

  static const SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(nestedPlaces: {}, kindFields: {});

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.secrets;

  @override
  String get title => "Secrets";

  @override
  String get summary =>
      "Agents run commands with keys and logins you gave them, and save a command's output as a secret, once you "
      "approve.";

  @override
  String get instructions =>
      "run_with_secret runs a command with a secret the user gave you on a secret question; the command reads it "
      "from its environment, so you never see it. It returns at once and Sesori messages this session with the "
      "result, so don't poll for it; withdraw a run you no longer need while it waits for approval with "
      "withdraw_secret_run. save_secret_from_command saves what a command prints, such as a value sops decrypts, "
      "as a new secret for you without you seeing it; prefer it to asking the user for a value you can read "
      "yourself. list_secrets shows the secrets you have; give one with an unclear name a better one with "
      "update_secret. Otherwise ask the user for a secret only with a secret question on a question page "
      "(file_question_page, kind secret; an agent asks Sesori to file one for it), never in chat, a text question "
      "or a To-do.";

  @override
  List<SesoriToolDefinition> get tools => [for (final tool in SecretTool.values) tool.definition];

  /// None: the tool descriptions say enough.
  @override
  SesoriToolGuide? get guide => null;

  /// Nothing to start: the orchestrator starts and stops [SecretRunService].
  @override
  Future<void> start() async {}

  @override
  Future<void> dispose() async {}

  static String _line(SesoriSecretSummary secret) =>
      "- ${secret.title} (id: ${secret.id}, "
      "${switch (secret.form) {
        PageSecretForm.key => "key, in SESORI_SECRET",
        PageSecretForm.usernamePassword => "login, in SESORI_USERNAME and SESORI_PASSWORD",
        PageSecretForm.unknown => "unknown form",
      }}, ${secret.expiresAt == null ? "persistent" : "ephemeral"}, "
      "asked by ${secret.askedBy ?? "an agent that is gone"})"
      "${switch (secret.note) {
        final note? => "\n  note: ${note.replaceAll("\n", "\n  ")}",
        null => "",
      }}";

  @override
  Future<SesoriToolResult> call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    try {
      switch (SecretTool.values.firstWhere((candidate) => candidate.wireName == tool)) {
        case SecretTool.runWithSecret:
          final args = _arguments.parse(json: arguments, fromJson: RunWithSecretArguments.fromJson);
          final start = await _runs.run(
            caller: caller,
            secretId: args.secretId,
            command: args.command,
            allowForMinutes: args.allowForMinutes,
            reason: optionalToolText(value: args.reason),
          );
          return SesoriToolSuccess(
            text: switch (start) {
              SecretRunStarted() =>
                "The user lets you use this secret without asking, so the command is running. Sesori will message this session "
                    "with its result.",
              SecretRunWaiting(:final runId) =>
                "The user was asked to approve run $runId. Sesori will message this session with its result, or "
                    "with their denial. If you no longer need it before they answer, withdraw it with "
                    "withdraw_secret_run.",
            },
          );
        case SecretTool.saveSecretFromCommand:
          final args = _arguments.parse(json: arguments, fromJson: SaveSecretFromCommandArguments.fromJson);
          final runId = await _runs.saveFromCommand(
            caller: caller,
            command: args.command,
            title: args.name.trim(),
            note: optionalToolText(value: args.note),
            retention: switch (args.retention) {
              PageSecretRetentionArgument.ephemeral => PageSecretRetention.ephemeral,
              PageSecretRetentionArgument.persistent => PageSecretRetention.persistent,
            },
          );
          return SesoriToolSuccess(
            text:
                "The user was asked to approve run $runId. Sesori will message this session with the new secret's "
                "id, or with why nothing was saved. If you no longer need it before they answer, withdraw it with "
                "withdraw_secret_run.",
          );
        case SecretTool.listSecrets:
          final (:usable, :locked) = await _runs.listFor(caller: caller);
          final lines = [
            ...usable.map(_line),
            for (final LockedSecret(:id, :title) in locked)
              "- $title (id: $id): ${const SecretRunTextBuilder().locked(secretTitle: title)}",
          ];
          return SesoriToolSuccess(text: lines.isEmpty ? "No secrets." : lines.join("\n"));
        case SecretTool.updateSecret:
          final args = _arguments.parse(json: arguments, fromJson: UpdateSecretArguments.fromJson);
          final name = optionalToolText(value: args.name);
          final note = optionalToolText(value: args.note);
          if (name == null && note == null) return const SesoriToolFailure(text: "Give a name, a note or both.");
          await _runs.updateFor(
            caller: caller,
            secretId: args.secretId,
            title: name,
            note: switch (note) {
              null => null,
              "none" => (text: null),
              final text => (text: text),
            },
          );
          return const SesoriToolSuccess(text: "Updated the secret. The user sees it in Settings › Secrets.");
        case SecretTool.forgetSecret:
          final args = _arguments.parse(json: arguments, fromJson: ForgetSecretArguments.fromJson);
          final cancelled = await _runs.forget(caller: caller, secretId: args.secretId);
          return SesoriToolSuccess(
            text: switch (cancelled) {
              0 => "Forgot the secret.",
              1 => "Forgot the secret and cancelled its run waiting for the user.",
              _ => "Forgot the secret and cancelled its $cancelled runs waiting for the user.",
            },
          );
        case SecretTool.withdrawSecretRun:
          final args = _arguments.parse(json: arguments, fromJson: WithdrawSecretRunArguments.fromJson);
          await _runs.withdraw(caller: caller, runId: args.runId);
          return const SesoriToolSuccess(
            text: "Withdrew the run: its approval left the user's inbox, and it will not run.",
          );
      }
    } on SecretRunRefusedException catch (error) {
      return SesoriToolFailure(
        text: switch (error.reason) {
          SecretRunRefusal.notSesori => "Only Sesori and its agents use secrets.",
          SecretRunRefusal.unknownSecret =>
            "No secret of that id is available to this session. It may have expired, been forgotten, or been "
                "given to another session; ask the user again on a secret question if you need it.",
          SecretRunRefusal.emptyCommand => "command is empty.",
          SecretRunRefusal.commandTooLong =>
            "command is longer than ${SecretRunService.maxCommandLength} characters; put the work in a script "
                "and run that.",
          SecretRunRefusal.hiddenCharacters => hiddenCharactersText(field: "command"),
          SecretRunRefusal.sessionGone => callerGoneText,
          SecretRunRefusal.invalidTime =>
            "allow_for_minutes is from ${SecretRunService.minAskedMinutes} minutes to "
                "${SecretRunService.maxAskedMinutes} (7 days).",
          SecretRunRefusal.missingReason => "Say in reason why you need the secret for that long.",
          SecretRunRefusal.invalidReason =>
            "reason is one line of visible characters, at most ${SecretRunService.maxReasonLength}.",
          SecretRunRefusal.persistentSecret =>
            "This secret is persistent: only the user removes it, in Settings › Secrets. If it seems stale, say so.",
          SecretRunRefusal.persistentUnavailable =>
            "This computer can't keep secrets past a day: use retention ephemeral (kept 1 day in memory, lost when "
                "the bridge restarts).",
          SecretRunRefusal.notWaitingRun =>
            "No run of that id from this session waits for the user's approval. It may have started, ended, been "
                "answered or been withdrawn already; nothing changed.",
        },
      );
    } on SecretLabelRefusedException catch (error) {
      return SesoriToolFailure(
        text: secretLabelProblemText(problem: error.problem, nameField: "name", noteField: "note"),
      );
    } on SecretStoreLockedException catch (error) {
      return SesoriToolFailure(text: const SecretRunTextBuilder().locked(secretTitle: error.secretTitle));
    }
  }
}
