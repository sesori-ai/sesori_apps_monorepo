import "package:freezed_annotation/freezed_annotation.dart";

import "command_info.dart";
import "plugin_identity.dart";
import "send_prompt_request.dart";
import "session_variant.dart";

part "create_session_request.freezed.dart";

part "create_session_request.g.dart";

@Freezed(fromJson: true, toJson: true)
sealed class CreateSessionRequest with _$CreateSessionRequest {
  const factory({
    required String projectId,
    // COMPATIBILITY 2026-07-13 (v1.5.0): Old create requests omit pluginId and mean OpenCode. Remove the default and
    // require pluginId once public apps older than v1.5.1 are unsupported.
    @Default(legacyMissingPluginId) String pluginId,
    required List<PromptPart> parts,
    required String? agent,
    required PromptModel? model,
    required String? command,

    /// Source of [command] as the command picker listed it. Null for a plain
    /// prompt and from clients that predate it; the bridge then records the
    /// invocation as [CommandSource.unknown].
    @JsonKey(unknownEnumValue: CommandSource.unknown) required CommandSource? commandSource,
    required SessionVariant? variant,
    // COMPATIBILITY 2026-09-23 (v1.9.0): Apps before fast mode omit fastMode and cannot select it, so the session starts at normal speed. Remove @Default and require the field once the minimum supported app always sends it.
    @Default(false) bool fastMode,
    required bool dedicatedWorktree,

    /// The added harness account the session runs on, or null for the
    /// computer's own login.
    // COMPATIBILITY 2026-12-14 (v2.0.0): Apps before harness accounts omit
    // accountId, which reads as null: their sessions run on the computer's own
    // login, as before. Nothing to remove, since null keeps that meaning.
    required String? accountId,
  }) = _CreateSessionRequest;

  factory fromJson(Map<String, dynamic> json) => _$CreateSessionRequestFromJson(json);
}
