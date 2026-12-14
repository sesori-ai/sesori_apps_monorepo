import "dart:async";
import "dart:io";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show BridgeKind, BridgeSummary;

import "auth_api.dart";
import "bridge_id_provider.dart";
import "bridge_id_storage.dart";
import "bridge_registration_repository.dart";
import "token_refresher.dart";

/// How a registration gets this bridge's identity key into the auth server's
/// key directory.
sealed class const BridgeIdentityKeyDelivery();

/// A standalone (CLI) bridge writes [identityKey] itself with its own refresh
/// token whenever the registered record holds a different key.
final class const RefreshTokenIdentityKeyDelivery({
  required final String identityKey,
  required final Future<String> Function() readRefreshToken,
}) extends BridgeIdentityKeyDelivery;

/// A desktop-hosted bridge holds only an access token. The ControlStatusNotifier
/// sends its key on every `registered` control message, and the desktop app
/// registers it with the app's own refresh token.
final class const ControlChannelIdentityKeyDelivery() extends BridgeIdentityKeyDelivery;

/// Registers this bridge with the auth server and tracks the assigned
/// bridge id across reconnects.
///
/// Registration is memoized per process: once [ensureRegistered] succeeds it
/// returns immediately on subsequent calls until [handleBridgeRevoked]
/// resets it (relay close code 4006 — bridge revoked).
///
/// The persisted bridge id is read from [BridgeIdStorage].
class BridgeRegistrationService({
  required final BridgeRegistrationRepository _repository,
  required final TokenRefresher _tokenRefresher,
  required final BridgeIdStorage _bridgeIdStorage,
  required String hostName,
  required final String _platform,
  required final BridgeKind _kind,
  required final BridgeIdentityKeyDelivery _identityKeyDelivery,
}) implements BridgeIdProvider {
  static const fallbackName = "sesori-bridge";

  /// How long a failed identity-key write waits before it is tried again.
  static const identityKeyRetryDelay = Duration(minutes: 1);

  final String _hostName = sanitizeBridgeName(name: hostName);
  bool _registered = false;
  String? _bridgeId;
  final StreamController<String> _registrations = StreamController<String>.broadcast();
  Timer? _identityKeyRetry;

  /// The bridge platform name reported to the auth server.
  static String currentPlatformName() {
    if (Platform.isMacOS) return "macos";
    if (Platform.isWindows) return "windows";
    if (Platform.isLinux) return "linux";
    throw UnsupportedError("Unsupported platform: ${Platform.operatingSystem}");
  }

  /// Clamps a bridge name to the auth server's 1-120 character contract so an
  /// exotic hostname can never fail registration with a 400.
  static String sanitizeBridgeName({required String name}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return fallbackName;
    return trimmed.length <= 120 ? trimmed : trimmed.substring(0, 120);
  }

  /// The machine name the bridge registers with; null when it is only the
  /// generic [fallbackName].
  String? get machineName => _hostName == fallbackName ? null : _hostName;

  @override
  String? get bridgeId => _bridgeId;

  /// Emits the assigned bridge id each time a registration round-trip
  /// actually succeeds: the first [ensureRegistered] of the process and any
  /// post-revocation re-registration. Memoized [ensureRegistered] calls
  /// (every reconnect) do NOT emit, so listeners see one event per real
  /// registration. Lets a supervised-mode observer push the id to the GUI
  /// right after registration, before any crash/stop.
  Stream<String> get registrations => _registrations.stream;

  /// Ensures this bridge is registered with the auth server.
  ///
  /// Posts the persisted bridge id (if any) so the server updates the
  /// existing registration; the returned id is persisted to its file.
  /// Throws on failure so the caller can fail the connect attempt and retry
  /// on its existing backoff.
  ///
  /// Each real registration then delivers the identity key (see
  /// [BridgeIdentityKeyDelivery]) before it returns, so a fresh run's key is
  /// in the directory before the relay connects. A failed key write is logged
  /// and retried after [identityKeyRetryDelay]; it never fails registration.
  Future<void> ensureRegistered() async {
    if (_registered) {
      return;
    }

    final existingId = await _bridgeIdStorage.read();
    final summary = await _withAccessTokenRetry(
      (accessToken) => _repository.register(
        name: _hostName,
        platform: _platform,
        bridgeId: existingId,
        kind: _kind,
        accessToken: accessToken,
      ),
    );

    _bridgeId = summary.id;
    if (existingId != summary.id) {
      await _bridgeIdStorage.write(bridgeId: summary.id);
    }
    _registered = true;
    if (!_registrations.isClosed) {
      _registrations.add(summary.id);
    }
    await _deliverIdentityKey(summary: summary);
  }

  /// Clears the in-memory and persisted bridge id and resets the
  /// registration memoization after the relay reported this bridge as
  /// revoked (close code 4006).
  ///
  /// The next [ensureRegistered] call re-registers from scratch and receives
  /// a fresh server-minted bridge id.
  Future<void> handleBridgeRevoked() async {
    _identityKeyRetry?.cancel();
    _registered = false;
    _bridgeId = null;
    try {
      await _bridgeIdStorage.clear();
    } on Object catch (error, stackTrace) {
      // Best-effort: a stale persisted id self-heals because re-registering
      // with a revoked id makes the server mint a fresh one. Swallowing here
      // keeps a transient filesystem error from aborting the reconnect path.
      Log.w("Failed to clear persisted bridge id after revocation", error, stackTrace);
    }
  }

  /// Removes this bridge's registration on the auth server.
  ///
  /// Does nothing when no bridge id is persisted. A 404 (already revoked)
  /// counts as success; any other failure is rethrown. Clears the persisted
  /// bridge id once the server no longer holds the registration.
  Future<void> unregister() async {
    final bridgeId = await _bridgeIdStorage.read();
    if (bridgeId == null) {
      return;
    }

    try {
      await _withAccessTokenRetry(
        (accessToken) => _repository.unregister(bridgeId: bridgeId, accessToken: accessToken),
      );
    } on BridgeRegistrationException catch (e) {
      if (e.statusCode != 404) {
        rethrow;
      }
    }
    await _bridgeIdStorage.clear();
  }

  /// Closes the [registrations] stream. Idempotent.
  Future<void> dispose() async {
    _identityKeyRetry?.cancel();
    if (!_registrations.isClosed) {
      await _registrations.close();
    }
  }

  Future<void> _deliverIdentityKey({required BridgeSummary summary}) async {
    // A retry for a registration that was revoked or replaced meanwhile must
    // not touch the current one's retry.
    if (summary.id != _bridgeId) return;
    _identityKeyRetry?.cancel();
    switch (_identityKeyDelivery) {
      case ControlChannelIdentityKeyDelivery():
        return;
      case RefreshTokenIdentityKeyDelivery(:final identityKey, :final readRefreshToken):
        if (summary.identityKey == identityKey) return;
        try {
          await _repository.putIdentityKey(
            bridgeId: summary.id,
            identityKey: identityKey,
            refreshToken: await readRefreshToken(),
          );
          Log.i("[identity] registered this bridge's identity key for ${summary.id}");
        } on Object catch (error, stackTrace) {
          Log.w(
            "[identity] failed to register this bridge's identity key; retrying in $identityKeyRetryDelay",
            error,
            stackTrace,
          );
          // Disposed or re-registered meanwhile: leave no timer behind.
          if (_registrations.isClosed || summary.id != _bridgeId) return;
          _identityKeyRetry = Timer(identityKeyRetryDelay, () => unawaited(_deliverIdentityKey(summary: summary)));
        }
    }
  }

  Future<T> _withAccessTokenRetry<T>(Future<T> Function(String accessToken) action) async {
    final accessToken = await _tokenRefresher.getAccessToken();
    try {
      return await action(accessToken);
    } on BridgeRegistrationException catch (e) {
      if (e.statusCode != 401) {
        rethrow;
      }
      final refreshedToken = await _tokenRefresher.getAccessToken(forceRefresh: true);
      return await action(refreshedToken);
    }
  }
}
