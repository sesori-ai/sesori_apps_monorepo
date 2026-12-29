import "package:freezed_annotation/freezed_annotation.dart";

part "added_mcp_servers.freezed.dart";
part "added_mcp_servers.g.dart";

/// `GET /added-mcp-servers?profile=<id>`: the MCP servers the user added in
/// Sesori for the agents of one profile, oldest first. Never their keys:
/// those stay on the computer.
@Freezed(fromJson: true, toJson: true)
sealed class AddedMcpServerList with _$AddedMcpServerList {
  const factory({required List<AddedMcpServerSummary> servers}) = _AddedMcpServerList;

  factory fromJson(Map<String, dynamic> json) => _$AddedMcpServerListFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class AddedMcpServerSummary with _$AddedMcpServerSummary {
  const factory({
    required String id,
    required String name,
    @JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) required AddedMcpServerSignIn signIn,
    @JsonKey(unknownEnumValue: AddedMcpServerStatus.unknown) required AddedMcpServerStatus status,

    @JsonKey(unknownEnumValue: AddedMcpServerUsers.unknown) required AddedMcpServerUsers users,

    /// How many tools it offered when the bridge last asked; null when that is
    /// not known.
    required int? toolCount,
  }) = _AddedMcpServerSummary;

  factory fromJson(Map<String, dynamic> json) => _$AddedMcpServerSummaryFromJson(json);
}

/// Which of the profile's agents may use an added MCP server.
enum AddedMcpServerUsers() {
  /// Every agent of the profile, also ones that join later.
  all,

  /// Chosen ones, of which at least one is left. Sesori counts as one.
  some,

  /// Chosen ones, which have all been retired or moved since.
  none,

  /// A choice this app does not know yet.
  unknown,
}

/// How the bridge signs in to an added MCP server.
enum AddedMcpServerSignIn() {
  none,
  key,

  /// A way this app does not know yet.
  unknown,
}

enum AddedMcpServerStatus() {
  ready,

  /// The server refused the key, or asks for one it didn't need before.
  signInNeeded,

  /// A state this app does not know yet.
  unknown,
}

/// `POST /added-mcp-servers/add`: tries the MCP server at [address] and adds
/// it for every agent of [profileId] when that worked, which can take up to
/// 50 seconds. Its [toString] never shows the key.
@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class AddAddedMcpServerRequest with _$AddAddedMcpServerRequest {
  const factory({
    /// The app's own id for this try, which [CancelAddedMcpServerAddRequest]
    /// names.
    required String attemptId,
    required String profileId,
    required String name,
    required String address,

    /// Sent to the server as `Authorization: Bearer <key>`; null for a server
    /// without a sign-in.
    required String? key,
  }) = _AddAddedMcpServerRequest;

  factory fromJson(Map<String, dynamic> json) => _$AddAddedMcpServerRequestFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  copyWith: false,
  fromJson: true,
  toJson: true,
)
sealed class AddAddedMcpServerResult with _$AddAddedMcpServerResult {
  const factory unknown() = AddAddedMcpServerUnknown;
  const factory added({required AddedMcpServerSummary server}) = AddAddedMcpServerAdded;

  /// Nothing was added.
  const factory notAdded({
    @JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) required AddedMcpServerProblem problem,
  }) = AddAddedMcpServerNotAdded;

  factory fromJson(Map<String, dynamic> json) => _$AddAddedMcpServerResultFromJson(json);
}

/// Why an MCP server was not added.
enum AddedMcpServerProblem() {
  /// Empty, too long or with control characters.
  invalidName,

  /// Another server of the profile has the name.
  nameTaken,

  /// Not `https`, nor `http` on the computer itself, or with a sign-in in it.
  invalidAddress,

  /// The key holds characters that can't be sent.
  invalidKey,

  /// The computer's secret store takes no key this long.
  keyTooLong,

  /// The computer has no secret store, or it did not open on this start.
  noSecretStore,

  /// The server didn't accept the key.
  keyRefused,

  /// The server asks for a sign-in, and no key was given.
  keyNeeded,

  /// The server refused access without asking for a sign-in.
  accessRefused,
  unreachable,
  timeout,

  /// The server sends on to another address.
  redirect,

  /// The address answers, but not as an MCP server.
  notAnMcpServer,

  /// The server reported an error of its own.
  serverError,

  /// The server sends more than the bridge takes.
  tooLarge,

  /// The server sends only compressed answers.
  compressed,

  /// The user stopped the try, or the bridge is stopping.
  cancelled,

  /// A reason this app does not know yet.
  unknown,
}

/// `POST /added-mcp-servers/add/cancel`: stops the try [attemptId], so it
/// adds nothing. Does nothing when the try has ended.
@Freezed(copyWith: false, fromJson: true, toJson: true)
sealed class CancelAddedMcpServerAddRequest with _$CancelAddedMcpServerAddRequest {
  const factory({required String attemptId}) = _CancelAddedMcpServerAddRequest;

  factory fromJson(Map<String, dynamic> json) => _$CancelAddedMcpServerAddRequestFromJson(json);
}

/// `POST /added-mcp-servers/remove`: removes the server with its key.
/// Succeeds when it is already gone.
@Freezed(copyWith: false, fromJson: true, toJson: true)
sealed class RemoveAddedMcpServerRequest with _$RemoveAddedMcpServerRequest {
  const factory({required String serverId}) = _RemoveAddedMcpServerRequest;

  factory fromJson(Map<String, dynamic> json) => _$RemoveAddedMcpServerRequestFromJson(json);
}
