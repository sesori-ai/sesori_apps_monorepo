import "package:sesori_shared/sesori_shared.dart";

import "mcp_authentication_client_state.dart";

/// How a sign-in of one MCP server began.
sealed class const McpSignInStart();

/// The agent's session did not start, so the sign-in did not either.
/// [message] is the computer's reason, when it gave one.
final class const McpSignInSessionNotStarted({required final String? message}) extends McpSignInStart;

/// The app moved to another computer before the sign-in started.
final class const McpSignInComputerLeft() extends McpSignInStart;

/// The sign-in's start answered, or one already running is taken over. Its
/// attempt is the one on [target] for [pluginId], other than [endedAttemptId],
/// which ended before this sign-in began.
final class const McpSignInTracking({
  required final String pluginId,
  required final McpServerTarget target,
  required final String? endedAttemptId,
}) extends McpSignInStart {
  /// This sign-in's attempt in [state], or null when it has none.
  McpAuthenticationAttempt? attemptIn({required McpAuthenticationClientState state}) => switch (state.observation) {
    McpAuthenticationObserved(:final state) => switch (mcpAuthenticationAttempt(state: state)) {
      final attempt?
          when attempt.attemptId != endedAttemptId && attempt.pluginId == pluginId && attempt.target == target =>
        attempt,
      _ => null,
    },
    McpAuthenticationOffline() ||
    McpAuthenticationLoading() ||
    McpAuthenticationIdentityUnavailable() ||
    McpAuthenticationReadFailure() => null,
  };
}
