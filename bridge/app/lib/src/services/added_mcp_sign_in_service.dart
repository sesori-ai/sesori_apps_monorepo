import "dart:async";
import "dart:math";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show AddedMcpServerProblem;

import "../models/added_mcp_call.dart";
import "../repositories/added_mcp_sign_in_repository.dart";
import "../repositories/mappers/added_mcp_server_mapper.dart";
import "../repositories/models/added_mcp_browser_sign_in.dart";
import "../repositories/models/added_mcp_server.dart";
import "added_mcp_server_service.dart";
import "added_mcp_setup_service.dart";

/// What a sign-in in the browser is for.
sealed class const AddedMcpSignInPurpose();

/// A server to add for every agent of the profile.
final class const AddedMcpSignInToAdd({
  required final String profileId,
  required final String name,
  required final String address,
}) extends AddedMcpSignInPurpose;

/// A server added already, whose sign-in it replaces.
final class const AddedMcpSignInToAdded({required final String serverId}) extends AddedMcpSignInPurpose;

/// An open setup request, which the user allows by signing in.
final class const AddedMcpSignInToSetUp({required final String todoId, required final String? note})
    extends AddedMcpSignInPurpose;

/// The user signs in to an added MCP server in the browser of the phone or
/// computer they use Sesori on. That app shows the page and hands back the
/// address it returned with; the bridge does the rest.
///
/// An open sign-in is held only in memory, for [_openLimit]. Only its own
/// return ends it, and only once.
///
/// It fails with [AddedMcpSignInException], [AddedMcpRefusedException] or
/// `AddedMcpException`, none of which holds an address, a code or a token.
class AddedMcpSignInService({
  required final AddedMcpSignInRepository _signIns,
  required final AddedMcpServerService _servers,
  required final AddedMcpSetupService _setup,
  required final Duration _openLimit,
}) {
  static const Duration defaultOpenLimit = Duration(minutes: 10);

  /// The ports the system doesn't hand out by itself on most devices, and that
  /// need no rights.
  static const int _firstPort = 20000;
  static const int _portCount = 12000;
  static final Random _random = Random.secure();

  final Map<String, _OpenSignIn> _open = {};

  /// Prepares the sign-in [attemptId] for [purpose]. Returns the page to show
  /// and the address it returns to, on the device that shows it, with the host
  /// of the MCP server itself.
  Future<({String serverHost, Uri page, Uri returnAddress})> start({
    required String attemptId,
    required AddedMcpSignInPurpose purpose,
  }) async {
    cancel(attemptId: attemptId);
    final open = _open[attemptId] = _OpenSignIn(purpose: purpose);
    try {
      final server = open.server = switch (purpose) {
        AddedMcpSignInToAdd(:final profileId, :final name, :final address) => await _servers.checkBrowserSignIn(
          profileId: profileId,
          name: name,
          address: address,
        ),
        AddedMcpSignInToAdded(:final serverId) => await _servers.addressToSignIn(id: serverId),
        AddedMcpSignInToSetUp(:final todoId, :final note) => await _setup.addressToSignIn(todoId: todoId, note: note),
      };
      final prepared = await _signIns.prepare(
        server: server,
        returnAddress: Uri(
          scheme: "http",
          host: "127.0.0.1",
          port: _firstPort + _random.nextInt(_portCount),
          path: "/callback",
        ),
      );
      if (!_isOpen(attemptId: attemptId, open: open)) throw _failure(problem: AddedMcpSignInProblem.expired);
      open
        ..prepared = prepared
        ..timer = Timer(_openLimit, () => cancel(attemptId: attemptId));
      return (serverHost: server.host, page: prepared.page, returnAddress: prepared.returnAddress);
    } on Object catch (error) {
      if (_isOpen(attemptId: attemptId, open: open)) _open.remove(attemptId);
      final problem = switch (error) {
        AddedMcpException(:final problem) => problem.toSignInStartProblem(),
        AddedMcpSignInException(problem: AddedMcpSignInProblem.unavailable) =>
          AddedMcpServerProblem.browserSignInUnavailable,
        _ => null,
      };
      if (purpose case AddedMcpSignInToSetUp(:final todoId) when problem != null) {
        _setup.signInFailed(todoId: todoId, problem: problem);
      }
      rethrow;
    }
  }

  /// Ends the sign-in [attemptId] with the address the browser returned with:
  /// signs in, tries the server and stores it only when that worked. Any other
  /// address is refused and leaves the sign-in open.
  Future<AddedMcpServer> finish({required String attemptId, required String returned}) async {
    final open = _open[attemptId];
    final server = open?.server;
    final prepared = open?.prepared;
    if (open == null || server == null || prepared == null) throw _failure(problem: AddedMcpSignInProblem.expired);
    final parameters = _parametersOf(returned: returned, prepared: prepared);
    // From here on it is used, whatever comes of it.
    open.prepared = null;
    open.timer?.cancel();
    try {
      return await _complete(
        attemptId: attemptId,
        open: open,
        server: server,
        prepared: prepared,
        parameters: parameters,
      );
    } finally {
      if (_isOpen(attemptId: attemptId, open: open)) _open.remove(attemptId);
    }
  }

  Future<AddedMcpServer> _complete({
    required String attemptId,
    required _OpenSignIn open,
    required Uri server,
    required AddedMcpPreparedSignIn prepared,
    required Map<String, String> parameters,
  }) async {
    if (parameters["error"] case final error?) {
      throw _failure(
        problem: error == "access_denied" ? AddedMcpSignInProblem.declined : AddedMcpSignInProblem.refused,
      );
    }
    final code = parameters["code"] ?? (throw _failure(problem: AddedMcpSignInProblem.returnRefused));
    final signIn = await _signIns.complete(server: server, prepared: prepared, code: code);
    if (!_isOpen(attemptId: attemptId, open: open)) throw _failure(problem: AddedMcpSignInProblem.expired);
    switch (open.purpose) {
      case AddedMcpSignInToAdd(:final profileId, :final name, :final address):
        return await _servers.add(
          attemptId: attemptId,
          profileId: profileId,
          name: name,
          address: address,
          signIn: signIn,
          access: const AddedMcpAllAgents(),
          purpose: null,
          allowed: null,
        );
      case AddedMcpSignInToAdded(:final serverId):
        return await _servers.replaceSignIn(attemptId: attemptId, id: serverId, address: server, signIn: signIn);
      case AddedMcpSignInToSetUp(:final todoId, :final note):
        return await _setup.allowSignedIn(attemptId: attemptId, todoId: todoId, note: note, signIn: signIn);
    }
  }

  /// Ends the sign-in [attemptId], so nothing comes of it: also a server it is
  /// just adding. Does nothing when it has ended.
  void cancel({required String attemptId}) {
    _open.remove(attemptId)?.timer?.cancel();
    _servers.cancelAdd(attemptId: attemptId);
  }

  void dispose() {
    for (final attemptId in _open.keys.toList()) {
      cancel(attemptId: attemptId);
    }
  }

  bool _isOpen({required String attemptId, required _OpenSignIn open}) => identical(_open[attemptId], open);

  /// What the browser's return says, when it is the one of [prepared]: the exact
  /// address, state and issuer.
  static Map<String, String> _parametersOf({required String returned, required AddedMcpPreparedSignIn prepared}) {
    final AddedMcpPreparedSignIn(:returnAddress, :state, :issuer, :returnsIssuer) = prepared;
    AddedMcpSignInException refused({required String what}) {
      Log.w("The return of a sign-in to an MCP server was refused: wrong $what");
      return _failure(problem: AddedMcpSignInProblem.returnRefused);
    }

    final uri = Uri.tryParse(returned);
    if (uri == null ||
        uri.hasFragment ||
        uri.userInfo.isNotEmpty ||
        uri.path != returnAddress.path ||
        !uri.isScheme(returnAddress.scheme) ||
        uri.host != returnAddress.host ||
        uri.port != returnAddress.port) {
      throw refused(what: "address");
    }
    final Map<String, List<String>> all;
    try {
      all = uri.queryParametersAll;
    } on FormatException {
      throw refused(what: "encoding");
    }
    if (all.values.any((values) => values.length != 1)) throw refused(what: "parameters");
    final parameters = uri.queryParameters;
    if (parameters["state"] != state) throw refused(what: "state");
    final returnedIssuer = parameters["iss"];
    if (returnedIssuer == null ? returnsIssuer : !AddedMcpSignInRepository.isSameIssuer(a: returnedIssuer, b: issuer)) {
      throw refused(what: "issuer");
    }
    return parameters;
  }

  static AddedMcpSignInException _failure({required AddedMcpSignInProblem problem}) =>
      AddedMcpSignInException(problem: problem);
}

class _OpenSignIn({required final AddedMcpSignInPurpose purpose}) {
  Uri? server;

  /// Null until the page is ready to show, and once its return came.
  AddedMcpPreparedSignIn? prepared;
  Timer? timer;
}
