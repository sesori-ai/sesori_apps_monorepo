import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/added_mcp_servers_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "models/added_mcp_sign_in_result.dart";
import "models/plugin_management_result.dart";

/// What became of adding an MCP server.
sealed class const AddedMcpServerAddOutcome();

final class const AddedMcpServerAdded() extends AddedMcpServerAddOutcome;

final class const AddedMcpServerNotAdded({required final AddedMcpServerProblem problem})
    extends AddedMcpServerAddOutcome;

/// The bridge's answer was lost or not understood, so the server may have
/// been added.
final class const AddedMcpServerAddUnconfirmed() extends AddedMcpServerAddOutcome;

@lazySingleton
class AddedMcpServersRepository({required final AddedMcpServersApi _api}) {
  /// The servers of [profileId], oldest first, or null when they could not be
  /// read.
  Future<List<AddedMcpServerSummary>?> list({required String profileId}) async {
    switch (await _api.list(profileId: profileId)) {
      case SuccessResponse(:final data):
        return data.servers;
      case ErrorResponse(:final error):
        logw("Could not load the added MCP servers", error);
        return null;
    }
  }

  /// Has the bridge try the server and add it for every agent of [profileId].
  /// A null [key] is a server without a sign-in.
  Future<AddedMcpServerAddOutcome> add({
    required OnlyComputer computer,
    required String attemptId,
    required String profileId,
    required String name,
    required String address,
    required String? key,
  }) async {
    final response = await _api.add(
      request: AddAddedMcpServerRequest(
        attemptId: attemptId,
        profileId: profileId,
        name: name,
        address: address,
        key: key,
      ),
      computer: computer,
    );
    switch (response) {
      case SuccessResponse(data: AddAddedMcpServerAdded()):
        return const AddedMcpServerAdded();
      case SuccessResponse(data: AddAddedMcpServerNotAdded(:final problem)):
        return AddedMcpServerNotAdded(problem: problem);
      case SuccessResponse(data: AddAddedMcpServerUnknown()):
        logw("The bridge answered adding an MCP server in a way this app doesn't know");
        return const AddedMcpServerAddUnconfirmed();
      case ErrorResponse(:final NonSuccessCodeError error):
        logw("The bridge refused to add an MCP server", error);
        return const AddedMcpServerNotAdded(problem: AddedMcpServerProblem.unknown);
      case ErrorResponse(:final error):
        logw("Adding an MCP server was not confirmed", error);
        return const AddedMcpServerAddUnconfirmed();
    }
  }

  /// Stops the try [attemptId]. One the bridge can't be told of ends there on
  /// its own.
  Future<void> cancelAdd({required OnlyComputer computer, required String attemptId}) async {
    if (await _api.cancelAdd(
          request: CancelAddedMcpServerAddRequest(attemptId: attemptId),
          computer: computer,
        )
        case ErrorResponse(
          :final error,
        )) {
      logw("Could not stop adding an MCP server", error);
    }
  }

  /// Has the bridge prepare the page of the sign-in [attemptId] for [target].
  Future<AddedMcpSignInStart> startSignIn({
    required OnlyComputer computer,
    required String attemptId,
    required AddedMcpSignInTarget target,
  }) async {
    const failed = AddedMcpSignInNotStarted(problem: AddedMcpServerProblem.signInRefused);
    switch (await _api.startSignIn(
      request: StartAddedMcpSignInRequest(attemptId: attemptId, target: target),
      computer: computer,
    )) {
      case SuccessResponse(
        data: StartAddedMcpSignInStarted(:final serverHost, :final authorizationUrl, :final expectedCallbackUrl),
      ):
        final challenge = _challenge(page: authorizationUrl, returnAddress: expectedCallbackUrl);
        if (challenge != null) return AddedMcpSignInStarted(challenge: challenge, serverHost: serverHost);
        logw("The bridge named a sign-in page or return address this app doesn't open");
        return failed;
      case SuccessResponse(data: StartAddedMcpSignInNotStarted(:final problem)):
        return AddedMcpSignInNotStarted(problem: problem);
      case SuccessResponse(data: StartAddedMcpSignInUnknown()):
        logw("The bridge answered starting a sign-in in a way this app doesn't know");
        return failed;
      case ErrorResponse(:final error):
        logw("Could not start signing in to an MCP server", error);
        return failed;
    }
  }

  /// Hands the address [returned] to the bridge, which signs in with it.
  Future<AddedMcpSignInFinish> finishSignIn({
    required OnlyComputer computer,
    required String attemptId,
    required Uri returned,
  }) async {
    switch (await _api.finishSignIn(
      request: FinishAddedMcpSignInRequest(attemptId: attemptId, callbackUrl: returned.toString()),
      computer: computer,
    )) {
      case SuccessResponse(data: FinishAddedMcpSignInSignedIn()):
        return const AddedMcpSignInFinished();
      case SuccessResponse(data: FinishAddedMcpSignInNotSignedIn(:final problem)):
        return AddedMcpSignInNotFinished(problem: problem);
      case SuccessResponse(data: FinishAddedMcpSignInUnknown()):
        logw("The bridge answered a sign-in in a way this app doesn't know");
        return const AddedMcpSignInFinishUnconfirmed();
      case ErrorResponse(:final NonSuccessCodeError error):
        logw("The bridge refused a sign-in", error);
        return const AddedMcpSignInNotFinished(problem: AddedMcpServerProblem.signInRefused);
      case ErrorResponse(:final error):
        logw("A sign-in to an MCP server was not confirmed", error);
        return const AddedMcpSignInFinishUnconfirmed();
    }
  }

  /// Ends the sign-in [attemptId]. One the bridge can't be told of ends there
  /// on its own.
  Future<void> cancelSignIn({required OnlyComputer computer, required String attemptId}) async {
    if (await _api.cancelSignIn(
          request: CancelAddedMcpSignInRequest(attemptId: attemptId),
          computer: computer,
        )
        case ErrorResponse(
          :final error,
        )) {
      logw("Could not stop signing in to an MCP server", error);
    }
  }

  /// Null for a page or return address this app must not open: only a server on
  /// the computer itself has a page without `https`. A host with foreign letters
  /// has to come in its real form, `xn--`, because the user is shown it.
  static PluginAuthenticationBrowserChallenge? _challenge({required String page, required String returnAddress}) {
    final authorization = Uri.tryParse(page);
    final callback = Uri.tryParse(returnAddress);
    if (authorization == null || authorization.host.isEmpty || authorization.userInfo.isNotEmpty) return null;
    if (!authorization.isScheme("https") && !(authorization.isScheme("http") && _isLoopback(uri: authorization))) {
      return null;
    }
    if (!_plainHost.hasMatch(authorization.host)) return null;
    if (callback == null || !callback.isScheme("http") || !_isLoopback(uri: callback) || callback.hasFragment) {
      return null;
    }
    return PluginAuthenticationBrowserChallenge(authorizationUri: authorization, expectedCallbackUri: callback);
  }

  static final RegExp _plainHost = RegExp(r"^[a-z0-9._:-]+$");

  static bool _isLoopback({required Uri uri}) => const {"127.0.0.1", "localhost", "::1"}.contains(uri.host);

  /// Whether the bridge removed the server, or already had.
  Future<bool> remove({required OnlyComputer computer, required String serverId}) async {
    switch (await _api.remove(
      request: RemoveAddedMcpServerRequest(serverId: serverId),
      computer: computer,
    )) {
      case SuccessResponse():
        return true;
      case ErrorResponse(:final error):
        logw("Could not remove an added MCP server", error);
        return false;
    }
  }
}
