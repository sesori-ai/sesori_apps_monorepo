import "dart:io" show IOException;

/// Why an added MCP server could not be used. Holds only what may be shown
/// and logged: never an address, a key or the server's own text.
sealed class const AddedMcpProblem() {
  /// Whether a tool call that ended this way may still have run.
  bool get callMayHaveRun;
}

/// The server answered with the HTTP [status], which no use of it expects.
final class const AddedMcpHttpStatusProblem({required final int status}) extends AddedMcpProblem {
  /// A 4xx refuses the request before the tool.
  @override
  bool get callMayHaveRun => status >= 500;

  @override
  String toString() => "HTTP $status";
}

final class const AddedMcpConnectionProblem({required final AddedMcpProblemKind kind}) extends AddedMcpProblem {
  @override
  bool get callMayHaveRun => kind.callMayHaveRun;

  @override
  String toString() => kind.name;
}

enum AddedMcpProblemKind({required final bool callMayHaveRun}) {
  /// No connection, or it was lost.
  unreachable(callMayHaveRun: true),

  /// The whole use, connecting included, took longer than its limit.
  timeout(callMayHaveRun: true),

  /// The server sent the bridge on to another address, as it also may after
  /// carrying a request out.
  redirect(callMayHaveRun: true),

  /// A request for another address than the added one. Never sent.
  otherAddress(callMayHaveRun: false),
  tooLarge(callMayHaveRun: true),
  compressed(callMayHaveRun: true),

  /// Not what an MCP server answers.
  invalidAnswer(callMayHaveRun: true),

  /// The server reported an error of its own for the request.
  serverError(callMayHaveRun: true),

  /// The connection was closed because the server was changed or removed, or
  /// the bridge stops.
  closed(callMayHaveRun: true),
}

/// Using an added MCP server failed with [problem].
final class const AddedMcpException({
  required final AddedMcpProblem problem,

  /// Whether it was the tool call itself that failed, not what comes before
  /// one: connecting and listing the tools.
  required final bool callSent,

  /// What went wrong below it, if that is known. Never log its own text: it can
  /// quote the whole address.
  required final IOException? cause,
}) implements Exception {
  /// Whether the tool call may have run all the same, so it must not just be
  /// repeated.
  bool get callMayHaveRun => callSent && problem.callMayHaveRun;

  @override
  String toString() => "AddedMcpException($problem)";
}

/// A tool as its server describes it. Every text is the server's own.
final class const AddedMcpTool({
  required final String name,
  required final String? description,

  /// The JSON schema of its arguments.
  required final Map<String, dynamic> inputSchema,
});

/// What came of calling a tool, unless it threw an [AddedMcpException].
sealed class const AddedMcpCallOutcome();

/// The server has no such tool, so nothing was called.
final class const AddedMcpUnknownTool({
  /// The tools it does have, whatever their settings.
  required final List<String> toolNames,
}) extends AddedMcpCallOutcome;

/// [tool] doesn't take the arguments, so nothing was called.
final class const AddedMcpWrongInputs({
  required final AddedMcpTool tool,
  required final AddedMcpInputProblem problem,
}) extends AddedMcpCallOutcome;

/// What is wrong with a call's arguments. `field` is the path of the wrong
/// one, empty for the arguments as a whole. Both can quote the server's text.
typedef AddedMcpInputProblem = ({String field, String message});

/// What a tool call answered.
final class const AddedMcpCallResult({
  required final String text,

  /// Whether the server says the tool failed; [text] then says why.
  required final bool isError,

  /// Whether [text] was cut at the size limit.
  required final bool isCut,

  /// How many images and other parts that are not text were left out.
  required final int omittedParts,
}) extends AddedMcpCallOutcome;
