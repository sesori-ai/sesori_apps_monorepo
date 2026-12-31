import "../../../../repositories/models/added_mcp_server.dart";
import "../../../../repositories/models/todo.dart";
import "../../../../services/added_mcp_server_service.dart";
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

  String requested({required Todo todo}) =>
      "Asked the user: “${todo.title}” waits in their inbox (To-do id: ${todo.id}). Nothing changes until they allow "
      "it, and you get a notice with the outcome. Calling again with the same name replaces it.";

  /// Why a server like this can't be stored.
  String notStorable({required AddedMcpRefusal refusal}) => switch (refusal) {
    AddedMcpRefusal.invalidName => "name must be one line of up to ${AddedMcpServerService.maxNameLength} characters.",
    AddedMcpRefusal.nameTaken =>
      "Your profile has an added service of that name already. Pick another name, or pass change_address to ask for a "
          "new address for it.",
    AddedMcpRefusal.invalidAddress =>
      "address must be a full https web address, without a user name, password or # part. http works only for this "
          "computer. A program can't be added yet.",
    AddedMcpRefusal.noSecretStore =>
      "This computer has no open secret store to keep a key in, so only a service without a sign-in can be added.",
    AddedMcpRefusal.unknownAgent ||
    AddedMcpRefusal.unknownServer => "The service or an agent went away meanwhile, so nothing changed. Try again.",
    AddedMcpRefusal.invalidKey ||
    AddedMcpRefusal.keyTooLong ||
    AddedMcpRefusal.signInTooLong ||
    AddedMcpRefusal.keyNeeded ||
    AddedMcpRefusal.keyMissing => throw StateError("Sesori gives no key, yet it was refused with ${refusal.name}"),
  };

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
    AddedMcpSetupInvalidWhy() => "why must be one line of up to ${AddedMcpSetupService.maxWhyLength} characters.",
    AddedMcpSetupSameAddress() =>
      "The service has that address already. For a new key, the user has to remove the server in Settings and add it "
          "again.",
  };
}
