/// Where one MCP server's sign-in, started from its To-do, stands.
sealed class const McpSignInState();

/// Starting the agent's session, then the sign-in on the computer.
final class const McpSignInPreparing() extends McpSignInState;

/// The provider's sign-in page waits for the user to approve access.
final class const McpSignInApproving({required final McpSignInBrowser browser}) extends McpSignInState;

/// The provider answered; the computer finishes the sign-in, once it is back when it is [computerAway].
final class const McpSignInFinishing({required final bool computerAway}) extends McpSignInState;

/// The server is signed in.
final class const McpSignInConnected() extends McpSignInState;

/// The sign-in ended without signing in, and nothing changed.
final class const McpSignInStopped({required final McpSignInStopReason reason}) extends McpSignInState;

/// The sign-in could not run or finish, for [problem].
final class const McpSignInFailed({required final McpSignInProblem problem}) extends McpSignInState;

/// The bridge refused to start the agent's session, saying [message].
final class const McpSignInSessionRefused({required final String message}) extends McpSignInState;

/// The sign-in page's browser, as the app sees it.
enum McpSignInBrowser() {
  /// Not open: not yet, or the user came back without finishing.
  closed,
  opening,
  open,

  /// Another sign-in page holds the browser.
  blocked,
  failed,

  /// Open, but it can no longer return to the app.
  lost,
}

enum McpSignInStopReason() {
  cancelled,
  declined,
  expired,
}

enum McpSignInProblem() {
  /// The agent's session did not start.
  sessionNotStarted,

  /// The app moved to another computer before the sign-in started.
  computerLeft,

  /// Another sign-in is running on the computer.
  otherSignInRunning,

  /// The agent's session has no server with this key.
  serverNotFound,

  /// The harness or this server cannot sign in from the app.
  notSupported,

  /// The bridge predates sign-in from the app.
  bridgeTooOld,

  /// The computer is not connected.
  offline,

  /// The harness's own sign-in failed on the computer.
  failedOnComputer,
  unknown,
}
