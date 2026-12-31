import "../../api/models/added_mcp_sign_in.dart" show McpClientAuthMethod;

export "../../api/models/added_mcp_sign_in.dart" show McpClientAuthMethod;

/// The bridge's registration with the sign-in server of an added MCP server:
/// what it needs to renew the sign-in, without its secret and tokens.
final class const AddedMcpRegistration({
  required final Uri tokenAddress,
  required final String clientId,
  required final McpClientAuthMethod authMethod,

  /// How the sign-in server knows the MCP server.
  required final String resource,
});

/// Fresh tokens of a sign-in. Never serialized, logged or printed: its
/// `toString` is [Object]'s.
final class const AddedMcpTokens({
  required final String access,

  /// Null when the server gave none: the sign-in then ends with [access].
  required final String? renewal,

  /// Null when the server doesn't say.
  required final DateTime? expiresAt,
});

/// A sign-in the user has yet to make on [page]. Held only in memory, never
/// logged or printed: its `toString` is [Object]'s.
final class const AddedMcpPreparedSignIn({
  required final Uri page,

  /// Where the browser returns to, on the device that shows [page].
  required final Uri returnAddress,

  /// What the return must repeat.
  required final String state,
  required final String issuer,

  /// Whether the return always names [issuer].
  required final bool returnsIssuer,

  /// Proves to the sign-in server that who began the sign-in ends it (PKCE).
  required final String verifier,
  required final AddedMcpRegistration registration,
  required final String? clientSecret,
});

/// Why a sign-in in the browser did not work, besides an unreachable server.
enum AddedMcpSignInProblem() {
  /// The server offers no sign-in that the bridge can use.
  unavailable,

  /// The server named an address that is not `https` or not public.
  addressRefused,

  /// The user refused access on the page.
  declined,

  /// The sign-in is unknown: it took too long, was used or cancelled.
  expired,

  /// The browser's return is not the one of this sign-in.
  returnRefused,

  /// The sign-in server did not accept the return.
  refused,

  /// The server was removed, or its address changed, during the sign-in.
  serverChanged,

  /// The setup request it was for is no longer open.
  setupClosed,
}

final class const AddedMcpSignInException({required final AddedMcpSignInProblem problem}) implements Exception {
  @override
  String toString() => "AddedMcpSignInException(${problem.name})";
}
