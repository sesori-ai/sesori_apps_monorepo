import "package:sesori_shared/sesori_shared.dart" show PageSecretRetention;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../services/secret_run_service.dart";
import "../../../../services/secret_run_text_builder.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "../in_app_tool_texts.dart";
import "secret_tool.dart";

/// `run_with_secret`, `save_secret_from_command`, `forget_secret` and
/// `withdraw_secret_run`: agents run commands with the secrets users gave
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
      "yourself. Otherwise ask the user for a secret only with a secret question on a question page "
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
          final start = await _runs.run(caller: caller, secretId: args.secretId, command: args.command);
          return SesoriToolSuccess(
            text: switch (start) {
              SecretRunStarted() =>
                "The user always allows this secret, so the command is running. Sesori will message this session "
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
            title: args.title,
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
          SecretRunRefusal.persistentSecret =>
            "This secret is persistent: only the user removes it, in Settings › Secrets. If it seems stale, say so.",
          SecretRunRefusal.emptyTitle => "title is empty.",
          SecretRunRefusal.titleTooLong => "title is longer than ${SecretRunService.maxSecretTitleLength} characters.",
          SecretRunRefusal.hiddenCharactersInTitle => hiddenCharactersText(field: "title"),
          SecretRunRefusal.persistentUnavailable =>
            "This computer can't keep secrets past a day: use retention ephemeral (kept 1 day in memory, lost when "
                "the bridge restarts).",
          SecretRunRefusal.notWaitingRun =>
            "No run of that id from this session waits for the user's approval. It may have started, ended, been "
                "answered or been withdrawn already; nothing changed.",
        },
      );
    } on SecretStoreLockedException catch (error) {
      return SesoriToolFailure(text: const SecretRunTextBuilder().locked(secretTitle: error.secretTitle));
    }
  }
}
