import "../../services/models/added_mcp_sign_in_outcome.dart";
import "../../services/models/added_mcp_sign_in_phase.dart";

sealed class const McpServerSignInState();

final class const McpServerSignInReady({
  /// Why the last sign-in did not work, or null.
  required final AddedMcpSignInFailure? failure,
}) extends McpServerSignInState;

final class const McpServerSignInRunning({
  required final String attemptId,

  /// Null while the computer prepares the page.
  required final AddedMcpSignInPhase? phase,
}) extends McpServerSignInState;

final class const McpServerSignInDone() extends McpServerSignInState;
