import "package:sesori_shared/sesori_shared.dart";

import "../../api/database/tables/waiting_prompts_table.dart" show WaitingPromptState;

export "../../api/database/tables/waiting_prompts_table.dart" show WaitingPromptState;

/// A user's prompt the bridge keeps until its harness shows taking it.
///
/// [request] holds what the user wrote and attached: never log it.
final class const WaitingPrompt({
  required final String promptId,
  required final int createdAt,
  required final WaitingPromptState state,
  required final SendPromptRequest request,
}) {
  String get sessionId => request.sessionId;
}
