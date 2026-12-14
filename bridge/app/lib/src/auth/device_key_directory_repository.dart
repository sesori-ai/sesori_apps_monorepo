import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart" show DeviceKeysResponse;

import "auth_api.dart";
import "token_refresher.dart";

/// The account's device-key directory as the bridge last fetched it.
class const _DeviceKeyDirectory({
  required final Set<String> deviceKeys,
  required final bool legacyClientsRefused,
  required final DateTime fetchedAt,
});

/// Reads the account's device-key directory (`GET /auth/device-keys`) for the
/// key exchange, through a short cache.
///
/// The cache serves for [cacheTtl]. A device key the cache does not list
/// triggers a refetch (at most once per [missRefetchGap]), so a phone enrolled
/// a moment ago is accepted on its first or next attempt.
/// Both reads fail closed: a fetch that fails throws, and the caller rejects
/// the exchange.
class DeviceKeyDirectoryRepository({
  required final AuthApi _api,
  required final TokenRefresher _tokenRefresher,
  required final Clock _clock,
}) {
  static const cacheTtl = Duration(minutes: 10);
  static const missRefetchGap = Duration(seconds: 30);

  _DeviceKeyDirectory? _cache;

  /// Whether [deviceKey] (canonical padded base64, as the directory stores
  /// it) is enrolled on the account.
  Future<bool> isEnrolled({required String deviceKey}) async {
    final cache = _freshCache();
    if (cache != null) {
      if (cache.deviceKeys.contains(deviceKey)) return true;
      // Anyone holding a token can mint unenrolled keys; refetch on a miss at
      // most once per [missRefetchGap] so they cannot stall the relay loop.
      if (_clock.now().difference(cache.fetchedAt) < missRefetchGap) return false;
    }
    return (await _fetch()).deviceKeys.contains(deviceKey);
  }

  /// Whether the account refuses unsigned (v1.16) key exchanges.
  Future<bool> legacyClientsRefused() async {
    return (_freshCache() ?? await _fetch()).legacyClientsRefused;
  }

  _DeviceKeyDirectory? _freshCache() {
    final cache = _cache;
    if (cache == null || _clock.now().difference(cache.fetchedAt) >= cacheTtl) return null;
    return cache;
  }

  Future<_DeviceKeyDirectory> _fetch() async {
    DeviceKeysResponse response;
    try {
      response = await _api.getDeviceKeys(accessToken: await _tokenRefresher.getAccessToken());
    } on AuthApiException catch (error) {
      if (error.statusCode != 401) rethrow;
      response = await _api.getDeviceKeys(accessToken: await _tokenRefresher.getAccessToken(forceRefresh: true));
    }
    final directory = _DeviceKeyDirectory(
      deviceKeys: {for (final key in response.deviceKeys) key.publicKey},
      legacyClientsRefused: response.legacyClientsRefused,
      fetchedAt: _clock.now(),
    );
    _cache = directory;
    return directory;
  }
}
