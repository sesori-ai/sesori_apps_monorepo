import "dart:async";
import "dart:convert";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PendingOperations, bridgeVersion;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, sesoriMcpServerName;
import "package:sesori_tool_interface/sesori_tool_interface.dart"
    show InvalidToolArguments, SesoriToolFailure, SesoriToolGroup, SesoriToolGroupId, SesoriToolGuide, SesoriToolResult;

import "../../foundation/sesori_mcp_server.dart";
import "../../services/sesori_mcp_access_service.dart";
import "models/sesori_mcp_rpc_request.dart";

/// Answers the JSON-RPC messages harnesses post to Sesori's MCP endpoint:
/// `initialize`, `ping`, `tools/list` and `tools/call`.
///
/// Hand-written instead of `package:dart_mcp`, whose server assumes one
/// long-lived stream per client and has no HTTP transport; here every POST is
/// independent and carries its caller's token.
///
/// Each tool belongs to one [SesoriToolGroup]; the dispatcher lists the tools
/// of the groups the caller's grant holds and routes each call to its group.
/// It answers `get_guide` itself, from those groups' guides.
class SesoriMcpRequestDispatcher({
  required final SesoriMcpAccessService _access,
  required final List<SesoriToolGroup> _groups,
  required final Duration _drainTimeout,
}) {
  this : assert(_uniqueToolNames(groups: _groups), "Two Sesori tool groups offer a tool of the same name.");

  /// The protocol versions this server speaks, oldest first. `initialize`
  /// echoes the client's when listed and offers the newest otherwise.
  static const List<String> protocolVersions = ["2024-11-05", "2025-03-26", "2025-06-18", "2025-11-25"];

  static const String _instructionsLead =
      "Sesori's tools, served by the Sesori bridge on this computer. The bridge keeps this computer awake as the "
      "user's Keep computer awake setting asks, so never run caffeinate, systemd-inhibit, powercfg or another "
      "keep-awake command yourself, not even while waiting for a duty, a wake-up or a PR. When you point the user at a "
      "file, write a Markdown link with its absolute path.";

  /// Lists and returns the granted groups' guides, for harnesses that load no
  /// Sesori skill.
  static const String getGuideTool = "get_guide";

  static const int _parseError = -32700;
  static const int _invalidRequest = -32600;
  static const int _methodNotFound = -32601;
  static const int _invalidParams = -32602;
  static const int _internalError = -32603;

  final PendingOperations _inFlight = PendingOperations();

  /// Each request not answered yet, by the completer its caller waits on,
  /// with how it parsed, for the shutdown answer. A request is in here from
  /// the moment it arrives until it is answered, so the drain's sweep sees
  /// every one, even one still waiting on a lookup.
  final Map<Completer<SesoriMcpReply>, _ParsedRequest> _pendingReplies = {};

  /// Set once the drain ends: from then on no tool starts, because shutdown
  /// is disposing the groups.
  bool _closed = false;
  Future<void>? _drainFuture;

  /// The group that answers each tool, by tool name.
  late final Map<String, SesoriToolGroup> _owners = {
    for (final group in _groups)
      for (final tool in group.tools) tool.name: group,
  };

  static bool _uniqueToolNames({required List<SesoriToolGroup> groups}) {
    final names = [
      getGuideTool,
      for (final group in groups)
        for (final tool in group.tools) tool.name,
    ];
    return names.length == names.toSet().length;
  }

  static const String _shuttingDown = "The bridge is shutting down. Try again once it is back.";

  /// For a tool call that was running: it may have done its work, such as a
  /// post through an added MCP server, so it must not just be repeated.
  static const String _shutDownMidCall =
      "The bridge is shutting down. This call may have gone through all the same: once the bridge is back, check "
      "before you repeat it.";

  /// Logged instead of a tool name no group registers, which the caller made up.
  static const String _unknownTool = "unknown tool";

  /// Answers one request. Every failure becomes a reply, so this never throws.
  Future<SesoriMcpReply> dispatch({required String token, required String body}) {
    // Parsed on arrival, so the sweep answers it by the same reading.
    final parsed = _parse(body: body);
    final answer = Completer<SesoriMcpReply>();
    _pendingReplies[answer] = parsed;
    unawaited(
      _dispatch(token: token, parsed: parsed).then((reply) {
        _pendingReplies.remove(answer);
        if (!answer.isCompleted) answer.complete(reply);
      }),
    );
    unawaited(_inFlight.track(operation: answer.future));
    return answer.future;
  }

  /// Waits up to the drain timeout for the answers in flight, so shutdown does not
  /// close the database under a tool's read. A request still unanswered then
  /// is answered at once as failed because the bridge is shutting down, so a
  /// stuck call (a `gh` that hangs) cannot hold up shutdown. No tool starts
  /// once the drain ends.
  Future<void> drain() => _drainFuture ??= _drain();

  Future<void> _drain() async {
    try {
      if (_inFlight.isEmpty) return;
      Log.i("[shutdown] waiting for ${_inFlight.length} Sesori MCP request(s)${_toolsLabel()}");
      await _inFlight.drain().timeout(_drainTimeout);
    } on TimeoutException {
      Log.i(
        "[shutdown] answered ${_pendingReplies.length} Sesori MCP request(s) still running after "
        "${_drainTimeout.inMilliseconds}ms${_toolsLabel()}",
      );
      final pending = Map.of(_pendingReplies);
      _pendingReplies.clear();
      for (final MapEntry(key: answer, value: parsed) in pending.entries) {
        answer.complete(_shutdownReply(parsed: parsed));
      }
    } finally {
      _closed = true;
    }
  }

  String _toolsLabel() {
    final tools = [for (final parsed in _pendingReplies.values) ?_toolLabel(parsed: parsed)];
    return tools.isEmpty ? "" : ", tool call(s): ${tools.join(", ")}";
  }

  /// The called tool's name for the log: only a name the bridge registers,
  /// never one the caller made up.
  String? _toolLabel({required _ParsedRequest parsed}) {
    switch (parsed) {
      case _Request(:final request) when request.method == "tools/call":
        final String name;
        try {
          name = SesoriMcpToolCall.fromJson(request.params ?? const {}).name;
        } on Object {
          return _unknownTool;
        }
        return _owners.containsKey(name) || name == getGuideTool ? name : _unknownTool;
      case _Request():
      case _Notification():
      case _Unparsable():
        return null;
    }
  }

  /// A notification gets no response, as ever. A tool call fails as a tool
  /// result, so the agent reads why; any other request as a JSON-RPC error.
  SesoriMcpReply _shutdownReply({required _ParsedRequest parsed}) {
    return switch (parsed) {
      _Unparsable(:final reply) => reply,
      _Notification() => const SesoriMcpAcceptedReply(),
      _Request(:final request) when request.method == "tools/call" => _result(
        id: request.id,
        result: _toolResult(text: _shutDownMidCall, isError: true),
      ),
      _Request(:final request) => _error(id: request.id, code: _internalError, message: _shuttingDown),
    };
  }

  _ParsedRequest _parse({required String body}) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return _Unparsable(
        reply: _error(id: null, code: _parseError, message: "The body is not JSON."),
      );
    }
    if (decoded is! Map<String, dynamic>) {
      return _Unparsable(
        reply: _error(id: null, code: _invalidRequest, message: "Expected one JSON-RPC message."),
      );
    }
    final SesoriMcpRpcRequest request;
    try {
      request = SesoriMcpRpcRequest.fromJson(decoded);
    } on Object {
      return _Unparsable(
        reply: _error(id: decoded["id"], code: _invalidRequest, message: "Not a JSON-RPC request."),
      );
    }
    if (!decoded.containsKey("id")) return const _Notification();
    return _Request(request: request);
  }

  Future<SesoriMcpReply> _dispatch({required String token, required _ParsedRequest parsed}) async {
    final Set<SesoriToolGroupId>? granted;
    try {
      granted = await _access.groupsFor(token: token);
    } on Object catch (error, stackTrace) {
      Log.w("Sesori MCP could not read a token's grant", error, stackTrace);
      // A notification gets no response, not even an error.
      if (parsed is _Notification) return const SesoriMcpAcceptedReply();
      return _error(id: null, code: _internalError, message: "The bridge could not read this session's grant.");
    }
    if (granted == null) return const SesoriMcpUnauthorizedReply();
    final groups = [
      for (final group in _groups)
        if (granted.contains(group.id)) group,
    ];
    final guides = {for (final group in groups) group.id: ?group.guide};

    final SesoriMcpRpcRequest request;
    switch (parsed) {
      case _Unparsable(:final reply):
        return reply;
      case _Notification():
        return const SesoriMcpAcceptedReply();
      case _Request(request: final parsedRequest):
        request = parsedRequest;
    }

    final id = request.id;
    switch (request.method) {
      case "initialize":
        _access.recordInitialized(token: token);
        return _result(
          id: id,
          result: _initialize(params: request.params, groups: groups, guides: guides),
        );
      case "ping":
        return _result(id: id, result: const <String, Object?>{});
      case "tools/list":
        _access.recordToolsListed(token: token);
        return _result(
          id: id,
          result: _toolList(groups: groups, guides: guides),
        );
      case "tools/call":
        final SesoriMcpToolCall call;
        try {
          call = SesoriMcpToolCall.fromJson(request.params ?? const {});
        } on Object {
          return _error(id: id, code: _invalidParams, message: "tools/call needs a tool name.");
        }
        if (call.name == getGuideTool && guides.isNotEmpty) {
          return _result(
            id: id,
            result: _guide(guides: guides, arguments: call.arguments ?? const {}),
          );
        }
        // A tool of a group outside the grant reads as one that does not exist.
        final group = _owners[call.name];
        if (group == null || !granted.contains(group.id)) {
          return _error(id: id, code: _invalidParams, message: "Unknown tool: ${call.name}");
        }
        return _result(
          id: id,
          result: await _call(token: token, group: group, tool: call.name, arguments: call.arguments ?? const {}),
        );
      default:
        return _error(id: id, code: _methodNotFound, message: "Method not found: ${request.method}");
    }
  }

  Map<String, Object?> _initialize({
    required Map<String, dynamic>? params,
    required List<SesoriToolGroup> groups,
    required Map<SesoriToolGroupId, SesoriToolGuide> guides,
  }) {
    const guideInstructions =
        "For a group's full how-to, read its Sesori skill when your skills list one; otherwise call $getGuideTool.";
    String? requested;
    try {
      requested = params == null ? null : SesoriMcpInitializeParams.fromJson(params).protocolVersion;
    } on Object {
      requested = null;
    }
    return {
      "protocolVersion": protocolVersions.contains(requested) ? requested : protocolVersions.last,
      "capabilities": {
        "tools": {"listChanged": false},
      },
      "serverInfo": {"name": sesoriMcpServerName, "version": bridgeVersion},
      "instructions": [
        _instructionsLead,
        for (final group in groups) group.instructions,
        if (guides.isNotEmpty) guideInstructions,
      ].join(" "),
    };
  }

  Map<String, Object?> _toolList({
    required List<SesoriToolGroup> groups,
    required Map<SesoriToolGroupId, SesoriToolGuide> guides,
  }) {
    return {
      "tools": [
        for (final group in groups)
          for (final tool in group.tools)
            _listedTool(
              name: tool.name,
              description: tool.description,
              inputSchema: tool.inputSchema,
              readOnly: tool.readOnly,
            ),
        if (guides.isNotEmpty)
          _listedTool(
            name: getGuideTool,
            description:
                "Read the how-to for a Sesori tool group before you first use it. Its Sesori skill "
                "(${_skillNames(guides: guides)}) holds the same text: when that skill is loaded or listed, use it "
                "and don't call this tool. Topics: ${[for (final MapEntry(:key, :value) in guides.entries) "${key.value}: ${value.whenToUse}"].join(" ")}",
            inputSchema: {
              "type": "object",
              "properties": {
                "topic": {
                  "type": "string",
                  "enum": [for (final id in guides.keys) id.value],
                  "description": "The tool group whose how-to to read.",
                },
              },
              "required": ["topic"],
              "additionalProperties": false,
            },
            readOnly: true,
          ),
      ],
    };
  }

  /// The names harnesses give the guides' skills, which differ by harness.
  static String _skillNames({required Map<SesoriToolGroupId, SesoriToolGuide> guides}) => [
    for (final guide in guides.values) "sesori-${guide.name}, sesori:${guide.name} or ${guide.name}",
  ].join("; ");

  Map<String, Object?> _listedTool({
    required String name,
    required String description,
    required Map<String, Object?> inputSchema,
    required bool readOnly,
  }) {
    return {
      "name": name,
      "description": description,
      "inputSchema": inputSchema,
      "annotations": {"readOnlyHint": readOnly},
    };
  }

  /// `get_guide`'s result: the guide of the granted group named by `topic`.
  Map<String, Object?> _guide({
    required Map<SesoriToolGroupId, SesoriToolGuide> guides,
    required Map<String, dynamic> arguments,
  }) {
    final guide = switch (arguments["topic"]) {
      final String topic => guides[SesoriToolGroupId(topic)],
      _ => null,
    };
    if (guide == null) {
      return _toolResult(
        text:
            "Invalid arguments for $getGuideTool: topic must be one of ${guides.keys.map((id) => id.value).join(", ")}.",
        isError: true,
      );
    }
    return _toolResult(text: guide.body, isError: false);
  }

  /// A tool result. Failures an agent can act on come back as `isError`
  /// results rather than protocol errors, so the agent reads them.
  Future<Map<String, Object?>> _call({
    required String token,
    required SesoriToolGroup group,
    required String tool,
    required Map<String, dynamic> arguments,
  }) async {
    final SesoriToolResult result;
    try {
      final caller = await _access.resolve(token: token);
      if (caller == null) {
        return _toolResult(
          text: "This session is not linked to a Sesori session yet. Try again in a moment.",
          isError: true,
        );
      }
      // Both lookups are behind us, and shutdown may have disposed the
      // groups meanwhile.
      if (_closed) return _toolResult(text: _shuttingDown, isError: true);
      result = await group.call(tool: tool, caller: caller, arguments: arguments);
    } on InvalidToolArguments catch (error) {
      return _toolResult(text: "Invalid arguments for $tool: ${error.reason}", isError: true);
    } on Object catch (error, stackTrace) {
      // The tool name and the error's type only: arguments, results and error
      // texts can hold transcripts or secrets.
      Log.w("Sesori MCP tool $tool failed: ${error.runtimeType}", null, stackTrace);
      return _toolResult(text: "$tool failed on the bridge.", isError: true);
    }
    return _toolResult(text: result.text, isError: result is SesoriToolFailure);
  }

  Map<String, Object?> _toolResult({required String text, required bool isError}) {
    return {
      "content": [
        {"type": "text", "text": text},
      ],
      "isError": isError,
    };
  }

  SesoriMcpReply _result({required Object? id, required Map<String, Object?> result}) {
    return SesoriMcpJsonReply(body: jsonEncode({"jsonrpc": "2.0", "id": id, "result": result}));
  }

  SesoriMcpReply _error({required Object? id, required int code, required String message}) {
    return SesoriMcpJsonReply(
      body: jsonEncode({
        "jsonrpc": "2.0",
        "id": id,
        "error": {"code": code, "message": message},
      }),
    );
  }
}

/// How a request body parsed, on arrival.
sealed class const _ParsedRequest();

/// Not a JSON-RPC request: answered with [reply] once the grant is read.
final class const _Unparsable({required final SesoriMcpReply reply}) extends _ParsedRequest;

/// A request without an id, which gets no response.
final class const _Notification() extends _ParsedRequest;

/// A request with an id.
final class const _Request({required final SesoriMcpRpcRequest request}) extends _ParsedRequest;
