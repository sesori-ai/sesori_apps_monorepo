import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart" show DeviceKeysResponse, parseJwtUserId;

import "auth_api.dart";
import "token_refresher.dart";

/// An account's device-key directory as the bridge last fetched it.
class const _DeviceKeyDirectory({
  required final String? userId,
  required final Set<String> deviceKeys,
  required final bool legacyClientsRefused,
  required final DateTime fetchedAt,
});

/// Reads the account's device-key directory (`GET /auth/device-keys`) for the
/// key exchange, through a short cache.
///
/// The cache serves for [cacheTtl], and only for the account it was fetched
/// for: every read checks the current access token's `userId`, so after a
/// switch to another account the old account's keys and legacy policy are
/// never used. A device key the cache does not list triggers a refetch (at
/// most once per [missRefetchGap]), so a phone enrolled a moment ago is
/// accepted on its first or next attempt. Both reads fail closed: a fetch that
/// fails throws, and the caller rejects the exchange.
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
    final accessToken = await _tokenRefresher.getAccessToken();
    final cache = _freshCache(accessToken: accessToken);
    if (cache != null) {
      if (cache.deviceKeys.contains(deviceKey)) return true;
      // Anyone holding a token can mint unenrolled keys; refetch on a miss at
      // most once per [missRefetchGap] so they cannot make every exchange wait on the auth server.
      if (_clock.now().difference(cache.fetchedAt) < missRefetchGap) return false;
    }
    return (await _fetch(accessToken: accessToken)).deviceKeys.contains(deviceKey);
  }

  /// Whether the account refuses unsigned (v1.16) key exchanges.
  Future<bool> legacyClientsRefused() async {
    final accessToken = await _tokenRefresher.getAccessToken();
    return (_freshCache(accessToken: accessToken) ?? await _fetch(accessToken: accessToken)).legacyClientsRefused;
  }

  /// The cache, when it is younger than [cacheTtl] and belongs to the account
  /// [accessToken] is for. A token without a readable `userId` never matches.
  _DeviceKeyDirectory? _freshCache({required String accessToken}) {
    final cache = _cache;
    if (cache == null || _clock.now().difference(cache.fetchedAt) >= cacheTtl) return null;
    final userId = parseJwtUserId(accessToken);
    if (userId == null || userId != cache.userId) return null;
    return cache;
  }

  Future<_DeviceKeyDirectory> _fetch({required String accessToken}) async {
    var token = accessToken;
    DeviceKeysResponse response;
    try {
      response = await _api.getDeviceKeys(accessToken: token);
    } on AuthApiException catch (error) {
      if (error.statusCode != 401) rethrow;
      token = await _tokenRefresher.getAccessToken(forceRefresh: true);
      response = await _api.getDeviceKeys(accessToken: token);
    }
    final directory = _DeviceKeyDirectory(
      userId: parseJwtUserId(token),
      deviceKeys: {for (final key in response.deviceKeys) key.publicKey},
      legacyClientsRefused: response.legacyClientsRefused,
      fetchedAt: _clock.now(),
    );
    _cache = directory;
    return directory;
  }
}
