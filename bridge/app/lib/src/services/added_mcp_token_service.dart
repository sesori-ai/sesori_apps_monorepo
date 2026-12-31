import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/added_mcp_server_repository.dart";
import "../repositories/added_mcp_sign_in_repository.dart";
import "../repositories/models/added_mcp_server.dart";

/// Keeps the sign-ins in the browser to added MCP servers going: it renews one
/// that is about to end, or that the server no longer takes. One at a time per
/// server, as a renewal token may work only once.
class AddedMcpTokenService({
  required final AddedMcpServerRepository _servers,
  required final AddedMcpSignInRepository _signIns,
  required final Clock _clock,
}) {
  /// So that a token doesn't end during the use it was read for.
  static const Duration _early = Duration(minutes: 1);

  final Map<String, Future<AddedMcpServer>> _renewals = {};

  /// [server] with a sign-in that hasn't ended as far as its server told, or
  /// can't be renewed.
  Future<AddedMcpServer> current({required AddedMcpServer server}) async {
    final expiresAt = switch (server.signIn) {
      AddedMcpBrowserSignIn(:final expiresAt) => expiresAt,
      AddedMcpNoSignIn() || AddedMcpKeySignIn() => null,
    };
    if (expiresAt == null || _clock.now().isBefore(expiresAt.subtract(_early))) return server;
    return await renewed(server: server) ?? server;
  }

  /// [server] with another access token than the one it has here; null when
  /// its sign-in can't be renewed. Throws [AddedMcpRefusedException] with
  /// [AddedMcpRefusal.keyMissing] when the sign-in has ended, and
  /// `AddedMcpException` when that isn't known; a later use then tries again.
  Future<AddedMcpServer?> renewed({required AddedMcpServer server}) async {
    final signIn = server.signIn;
    if (signIn is! AddedMcpBrowserSignIn || signIn.renewalTokenId == null) return null;
    return await (_renewals[server.id] ??= _renew(serverId: server.id, usedTokenId: signIn.accessTokenId).whenComplete(
      () => unawaited(_renewals.remove(server.id)),
    ));
  }

  Future<AddedMcpServer> _renew({required String serverId, required String usedTokenId}) async {
    final server =
        await _servers.serverById(id: serverId) ??
        (throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.unknownServer));
    final signIn = server.signIn;
    // Renewed or replaced since the caller read it.
    if (signIn is! AddedMcpBrowserSignIn || signIn.accessTokenId != usedTokenId) return server;
    final secrets = await _servers.renewalSecrets(server: server, signIn: signIn);
    final tokens = await _signIns.renew(
      server: server.address,
      registration: signIn.registration,
      clientSecret: secrets.clientSecret,
      renewalToken: secrets.renewalToken,
    );
    if (tokens == null) throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.keyMissing);
    Log.i("Renewed the sign-in to the added MCP server $serverId");
    return await _servers.storeRenewed(server: server, signIn: signIn, tokens: tokens);
  }
}
