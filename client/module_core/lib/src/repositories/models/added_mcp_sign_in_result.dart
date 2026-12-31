import "package:sesori_shared/sesori_shared.dart";

import "plugin_management_result.dart";

/// Whether the computer prepared a sign-in page for an added MCP server.
sealed class const AddedMcpSignInStart();

final class const AddedMcpSignInStarted({
  required final PluginAuthenticationBrowserChallenge challenge,

  /// The MCP server's own host.
  required final String serverHost,
}) extends AddedMcpSignInStart;

final class const AddedMcpSignInNotStarted({required final AddedMcpServerProblem problem}) extends AddedMcpSignInStart;

/// What came of handing a sign-in page's return to the computer.
sealed class const AddedMcpSignInFinish();

final class const AddedMcpSignInFinished() extends AddedMcpSignInFinish;

/// Nothing was saved.
final class const AddedMcpSignInNotFinished({required final AddedMcpServerProblem problem})
    extends AddedMcpSignInFinish;

/// The computer's answer was lost, so it may have worked.
final class const AddedMcpSignInFinishUnconfirmed() extends AddedMcpSignInFinish;
