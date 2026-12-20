import "sesori_tool_argument_parser.dart" show InvalidToolArguments;
import "sesori_tool_caller.dart";
import "sesori_tool_definition.dart";
import "sesori_tool_group_id.dart";
import "sesori_tool_guide.dart";
import "sesori_tool_result.dart";

/// A set of tools with one purpose, served on Sesori's MCP server.
///
/// The bridge lists [tools] and routes each call of one of them to [call].
/// Dependencies, the bridge's `SesoriToolHost` among them, arrive through the
/// group's constructor.
abstract interface class SesoriToolGroup() {
  SesoriToolGroupId get id;

  /// The group's settings toggle label, such as "Scheduled tasks".
  String get title;

  /// One line under [title] saying what turning the group on gives agents.
  String get summary;

  /// What the group is for and when to reach for it, in a sentence or two.
  /// The server's MCP `instructions` join every group's.
  String get instructions;

  List<SesoriToolDefinition> get tools;

  /// The group's long how-to, or null when its tool descriptions say enough.
  SesoriToolGuide? get guide;

  /// Begins the group's own work, such as resuming what it stored before a
  /// restart. The bridge calls it once, after its database opens; calls may
  /// arrive before it completes.
  Future<void> start();

  /// Runs [tool], one of [tools] by name.
  ///
  /// Throws [InvalidToolArguments] for arguments that do not fit the tool's
  /// schema; the bridge answers the agent with its reason. Any other throw is
  /// logged and answered as a failure on the bridge.
  Future<SesoriToolResult> call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  });

  /// Stops the group's own work. The bridge calls it once no [call] is
  /// running, or once shutdown stopped waiting for a stuck one (which may
  /// still end or fail afterwards), before its database closes. Every host approval has ended
  /// (`dropped`) by then, but a host notice may still be waiting for its
  /// session: abandon it rather than await it.
  Future<void> dispose();
}
