import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/session_notice.dart";
import "markdown_fence.dart";
import "page_answer_text_builder.dart";

/// Why a setup request no longer fits when the user allows it.
enum AddedMcpSetupOutdated({required final String reason}) {
  nameTaken(reason: "a service of that name was added meanwhile"),
  agentLeft(reason: "an agent chosen for it has left your profile"),
  serverRemoved(reason: "the service was removed meanwhile"),
  serverChanged(reason: "the service's address was changed meanwhile"),
}

/// The texts of a request to set up an added MCP server. None holds a key.
class const AddedMcpSetupTextBuilder({required final PageAnswerTextBuilder _text}) {
  static const String replacedReason = "Sesori asked again.";
  static const String outdatedReason = "Something changed after Sesori asked, so nothing was added or changed.";

  String title({required String serverName, required bool isChange}) =>
      isChange ? "Change $serverName" : "Set up $serverName";

  /// What the request shows, for an app that doesn't know it.
  String details({required SesoriApprovalMcpServerSetup setup}) {
    final SesoriApprovalMcpServerSetup(:connection, :replaces, :access, :why) = setup;
    final oldConnection = replaces?.connection;
    return [
      "Sesori: ${_text.markdownQuoted(text: why)}",
      if (oldConnection != null) ..._address(label: "Old web address", connection: oldConnection),
      ..._address(label: oldConnection == null ? "Web address" : "New web address", connection: connection),
      ...switch (access) {
        McpServerSetupAllAgents() => ["Who can use it: All agents"],
        // An address change of a server that no one may use at the moment.
        McpServerSetupChosenAgents(agents: []) => const <String>[],
        McpServerSetupChosenAgents(:final agents) => [
          "Who can use it: ${_text.markdownEscaped(text: agents.map((agent) => agent.name).join(", "))}",
        ],
        McpServerSetupAccessUnknown() => throw StateError("Sesori asked for an unknown access"),
      },
      "Tools: All its tools run without asking",
      if (_needsKey(connection: connection))
        if (oldConnection != null && _needsKey(connection: oldConnection))
          "Needs a key. You'll need to enter the key again."
        else
          "Needs a key",
      "Update the Sesori app to answer this.",
    ].join("\n\n");
  }

  /// Tells Sesori that its request [title], which the user allowed, no longer
  /// fits.
  SessionNotice outdated({required String title, required String todoId, required AddedMcpSetupOutdated outdated}) =>
      SessionNotice(
        summary:
            "${_text.plainText(text: title)} no longer fits.\n\n"
            "Nothing was added or changed, because ${outdated.reason}.",
        guidance:
            "The user allowed your request ${_text.plainText(text: title)} (id: $todoId), but nothing was added or "
            "changed, because ${outdated.reason}. The request is closed. If the service is still needed, call "
            "request_added_server again with what fits now; the user needn't be asked first.",
        reference: null,
        detail: const SesoriNotice.failure(),
      );

  static List<String> _address({required String label, required McpServerSetupConnection connection}) =>
      switch (connection) {
        McpServerSetupWeb(:final address) => ["$label:", markdownFenced(text: address)],
        McpServerSetupConnectionUnknown() => throw StateError("Sesori asked for an unknown connection"),
      };

  static bool _needsKey({required McpServerSetupConnection connection}) => switch (connection) {
    McpServerSetupWeb(signIn: AddedMcpServerSignIn.key) => true,
    McpServerSetupWeb() || McpServerSetupConnectionUnknown() => false,
  };
}
