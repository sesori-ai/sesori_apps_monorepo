import "dart:convert";

import "package:crypto/crypto.dart";
import "package:meta/meta.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "auth_api.dart";
import "machine_id_api.dart";

/// Repository over the auth server's `/auth/bridges` endpoints.
class BridgeRegistrationRepository({
  required final AuthApi _api,
  required final MachineIdApi _machineIdApi,
  // Test-only `--host-key-override`: stands in for the machine identifier so
  // two bridges on one machine register as distinct hosts.
  required final String? _machineIdOverride,
}) {
  /// Read once per process: the machine identifier does not change while the
  /// bridge runs.
  late final Future<String?> _hostKey = _readHostKey();

  /// Registers (or re-registers) this bridge and returns its [BridgeSummary].
  Future<BridgeSummary> register({
    required String name,
    required String platform,
    required String? bridgeId,
    required BridgeKind kind,
    required String accessToken,
  }) async {
    return await _api.registerBridge(
      name: name,
      platform: platform,
      bridgeId: bridgeId,
      hostKey: await _hostKey,
      kind: kind,
      accessToken: accessToken,
    );
  }

  /// Sets or replaces the identity key of [bridgeId] in the auth server's key
  /// directory, authorized by the account's [refreshToken].
  Future<void> putIdentityKey({
    required String bridgeId,
    required String identityKey,
    required String refreshToken,
  }) {
    return _api.putBridgeIdentityKey(bridgeId: bridgeId, identityKey: identityKey, refreshToken: refreshToken);
  }

  /// Removes the registration identified by [bridgeId].
  Future<void> unregister({
    required String bridgeId,
    required String accessToken,
  }) {
    return _api.deleteBridge(bridgeId: bridgeId, accessToken: accessToken);
  }

  /// The salted SHA-256 of [machineId] as lowercase hex. Only this hash is
  /// sent; the raw identifier never leaves the computer.
  @visibleForTesting
  static String hostKeyFor({required String machineId}) {
    return sha256.convert(utf8.encode("sesori-bridge-host-key-v1$machineId")).toString();
  }

  Future<String?> _readHostKey() async {
    final machineId = _machineIdOverride ?? await _machineIdApi.readMachineId();
    if (machineId == null) {
      Log.w("[registration] no machine identifier; registering without a host key");
      return null;
    }
    return hostKeyFor(machineId: machineId);
  }
}
