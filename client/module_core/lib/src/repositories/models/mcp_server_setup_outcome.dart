import "package:sesori_shared/sesori_shared.dart";

/// What became of the user's answer to an MCP server setup request.
sealed class const McpServerSetupOutcome();

/// The answer counts: the request is allowed or declined.
final class const McpServerSetupAnswered() extends McpServerSetupOutcome;

/// The request was answered elsewhere, replaced or withdrawn before.
final class const McpServerSetupNotOpen() extends McpServerSetupOutcome;

/// The answer did not count, as far as this app knows.
sealed class const McpServerSetupNotCounted() extends McpServerSetupOutcome;

/// Nothing changed, and the request still waits.
final class const McpServerSetupTryFailed({required final AddedMcpServerProblem problem})
    extends McpServerSetupNotCounted;

/// The bridge's answer was lost or not understood, so the user's may count.
final class const McpServerSetupUnconfirmed() extends McpServerSetupNotCounted;
