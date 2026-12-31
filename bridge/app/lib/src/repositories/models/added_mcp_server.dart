import "../../api/database/tables/added_mcp_servers_table.dart";
import "../../api/database/tables/added_mcp_tool_settings_table.dart";
import "added_mcp_browser_sign_in.dart";

export "../../api/database/tables/added_mcp_servers_table.dart" show AddedMcpServerState;
export "../../api/database/tables/added_mcp_tool_settings_table.dart" show AddedMcpToolSetting;

/// An MCP server the user added in Sesori for the agents of one profile.
final class const AddedMcpServer({
  required final String id,
  required final String profileId,

  /// Unique in the profile, whatever its upper and lower case.
  required final String name,
  required final Uri address,
  required final AddedMcpSignIn signIn,
  required final AddedMcpAccess access,
  required final AddedMcpServerState state,

  /// How many tools it offered when it was last asked, whatever their
  /// settings; null when it never was.
  required final int? toolCount,

  /// One line on what it is for, by Sesori, which agents read after its name;
  /// null when it wrote none.
  required final String? purpose,

  /// The tools set to something else than [AddedMcpToolSetting.alwaysAllow].
  required final Map<String, AddedMcpToolSetting> toolSettings,
  required final DateTime createdAt,
}) {
  bool get hasSignIn => switch (signIn) {
    AddedMcpKeySignIn() || AddedMcpBrowserSignIn() => true,
    AddedMcpNoSignIn() => false,
  };

  AddedMcpToolSetting settingOf({required String tool}) => toolSettings[tool] ?? AddedMcpToolSetting.alwaysAllow;
}

/// Whether a profile takes [name] and [other] for the same server's. Only A to
/// Z ignore case, as in the database's NOCASE: it takes "É" and "é" for two
/// names.
bool isSameAddedMcpServerName({required String name, required String other}) =>
    _folded(name: name) == _folded(name: other);

String _folded({required String name}) =>
    name.replaceAllMapped(RegExp("[A-Z]"), (match) => "${match[0]}".toLowerCase());

/// How the bridge signs in to an added MCP server, without the key or tokens
/// themselves.
sealed class const AddedMcpSignIn() {
  /// Tells this sign-in from any other the server has or had; null for none.
  String? get id;

  /// The ids of everything it keeps in the secret store.
  Set<String> get secretIds;
}

final class const AddedMcpNoSignIn() extends AddedMcpSignIn {
  @override
  String? get id => null;

  @override
  Set<String> get secretIds => const {};
}

final class const AddedMcpKeySignIn({
  required final String header,

  /// The key's id in the secret store. Each key has its own.
  required final String keyId,
}) extends AddedMcpSignIn {
  @override
  String get id => keyId;

  @override
  Set<String> get secretIds => {keyId};
}

/// The user signed in on a page in the browser.
final class const AddedMcpBrowserSignIn({
  @override required final String id,
  required final AddedMcpRegistration registration,

  /// The ids of its values in the secret store, each a new one for each value.
  required final String? clientSecretId,
  required final String accessTokenId,
  required final String? renewalTokenId,

  /// When the access token ends; null when the server didn't say.
  required final DateTime? expiresAt,

  /// The To-do that asks the user to sign in again, once this one ended.
  required final String? todoId,
}) extends AddedMcpSignIn {
  @override
  Set<String> get secretIds => {?clientSecretId, accessTokenId, ?renewalTokenId};
}

/// A sign-in the user just gave, with its key. Never serialized, logged or
/// printed: its `toString` is [Object]'s.
sealed class const AddedMcpNewSignIn();

final class const AddedMcpNewNoSignIn() extends AddedMcpNewSignIn;

final class const AddedMcpNewKeySignIn({
  required final String header,

  /// The header's whole value, so with its scheme, as in `Bearer …`.
  required final String key,
}) extends AddedMcpNewSignIn;

final class const AddedMcpNewBrowserSignIn({
  required final AddedMcpRegistration registration,
  required final String? clientSecret,
  required final AddedMcpTokens tokens,
}) extends AddedMcpNewSignIn;

/// Which agents of its profile may use an added MCP server.
sealed class const AddedMcpAccess() {
  /// Whether the agent [agentId] of the server's profile may use it.
  bool allows({required String agentId}) => switch (this) {
    AddedMcpAllAgents() => true,
    AddedMcpChosenAgents(:final agentIds) => agentIds.contains(agentId),
  };
}

/// Every agent and the orchestrator, also ones that join later.
final class const AddedMcpAllAgents() extends AddedMcpAccess;

final class const AddedMcpChosenAgents({required final Set<String> agentIds}) extends AddedMcpAccess;

/// Why an added MCP server was not stored, changed or used. Nothing was
/// stored.
enum AddedMcpRefusal() {
  /// No such server; it may just have been removed.
  unknownServer,

  /// Empty, too long or with control characters.
  invalidName,
  nameTaken,

  /// Not `https`, nor `http` on this computer, or with a sign-in in it.
  invalidAddress,

  /// A header name or key that an HTTP header can't hold, or that belongs to
  /// the protocol.
  invalidKey,

  /// The computer's secret store takes no value this long.
  keyTooLong,

  /// The computer's secret store doesn't take the sign-in's tokens, which are
  /// too long.
  signInTooLong,

  /// This computer has no secret store, or it did not open on this start.
  noSecretStore,

  /// The address changed, so its key or sign-in must be given anew.
  keyNeeded,

  /// The key or token is gone from the secret store, or the server ended the
  /// sign-in, so it must be given anew.
  keyMissing,

  /// A chosen agent is not on the profile's roster.
  unknownAgent,
}

final class const AddedMcpRefusedException({required final AddedMcpRefusal refusal}) implements Exception {
  @override
  String toString() => "AddedMcpRefusedException(${refusal.name})";
}

/// The open setup request [todoId], which the user allowed with an optional
/// [note].
final class const AddedMcpSetupAllowed({required final String todoId, required final String? note});

/// The setup request was answered, replaced or withdrawn meanwhile.
final class const AddedMcpSetupClosedException() implements Exception;
