import "../../../../repositories/models/added_mcp_server.dart";
import "../../../../services/added_mcp_setup_service.dart";

/// What Sesori reads when it manages the added MCP servers of its profile.
class const AddedServerTextBuilder() {
  String use({required AddedMcpServerUse use}) {
    final AddedMcpServerUse(:server, :sesoriMayUse, :agentNames) = use;
    final who = switch (server.access) {
      AddedMcpAllAgents() => "you and all your agents may use it",
      AddedMcpChosenAgents() => switch ([if (sesoriMayUse) "you", ...agentNames]) {
        [] => "nobody may use it",
        final names => "only ${names.join(", ")} may use it",
      },
    };
    return [
      "${server.name}: $who.",
      if (server.purpose case final purpose?) "In briefs: “${server.name}: $purpose”.",
    ].join(" ");
  }

  String refusal({required AddedMcpSetupRefusal refusal}) => switch (refusal) {
    AddedMcpSetupNotSesori() => "Only Sesori manages the added services.",
    AddedMcpSetupOrchestratorOnly() =>
      "Only Sesori, the orchestrator, can do this. Ask it with message_sesori and say what you need the service for.",
    AddedMcpSetupUnknownServer(serverNames: []) => "Your profile has no added services.",
    AddedMcpSetupUnknownServer(:final serverNames) =>
      "Your profile has no added service of that name. It has: ${serverNames.join(", ")}.",
    AddedMcpSetupUnknownAgent(:final agentId) =>
      "Your profile has no agent of the id “$agentId”. Find ids with list_agents; "
          "“${AddedMcpSetupService.sesoriId}” is you.",
    AddedMcpSetupInvalidPurpose() =>
      "purpose must be one line of up to ${AddedMcpSetupService.maxPurposeLength} characters.",
  };
}
