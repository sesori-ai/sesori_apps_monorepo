/// Where a running sign-in stands, once its page is ready.
sealed class const AddedMcpSignInPhase();

/// The page is not on the MCP server's own host, so the user sees both before
/// it opens.
final class const AddedMcpSignInElsewhere({
  /// Where the user signs in.
  required final String signInHost,

  /// The server that gets the access.
  required final String serverHost,
}) extends AddedMcpSignInPhase;

/// The page waits for the user in the browser.
final class const AddedMcpSignInInBrowser() extends AddedMcpSignInPhase;

/// The page returned, and the computer signs in and tries the server.
final class const AddedMcpSignInFinishing() extends AddedMcpSignInPhase;
