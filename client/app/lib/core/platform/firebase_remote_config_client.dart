import "dart:async";

import "package:firebase_remote_config/firebase_remote_config.dart";
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../di/firebase_register_module.dart";
import "remote_config_flags.dart";

/// Fetches Remote Config once per launch for the sources that read plain
/// values, and again only for a flag read through [getConfirmedString]. The analytics release cutoff keeps its own fetch because it must
/// tell a fresh fetch from stale values.
@firebaseEnabledEnvironment
@lazySingleton
class FirebaseRemoteConfigClient({
  required final FirebaseRemoteConfig _remoteConfig,
}) {
  static const Duration _fetchTimeout = Duration(seconds: 3);

  /// How long a fetched value counts as confirmed. It bounds how late an open app
  /// that gets no live updates notices that a flag was turned off.
  static const Duration _confirmationLifetime = Duration(minutes: 60);

  late final Future<void> _activated = _fetchAndActivate();
  bool _listening = false;

  /// The flag's fresh value, the one activated on an earlier launch when the fetch
  /// fails, or else its default. A blank console value also means the default,
  /// where `getBool` would read it as false.
  Future<bool> getBool({required BoolRemoteConfig config}) async {
    await _activated;
    final value = _remoteConfig.getValue(config.key);
    return value.asString().isEmpty ? config.defaultValue : value.asBool();
  }

  /// For a flag that must go back to its default everywhere without a restart: another
  /// value counts only while the server confirmed it within [_confirmationLifetime].
  /// Live updates bring a change within seconds, and only a phone that has such a flag
  /// away from its default listens for them.
  Future<String?> getConfirmedString({required StringRemoteConfig config}) async {
    final value = await getString(config: config);
    if (value == null || value == config.defaultValue) return config.defaultValue;
    if (!_listening) {
      _listening = true;
      _remoteConfig.onConfigUpdated.listen(
        (_) => unawaited(_fetchAndActivate()),
        onError: (Object error, StackTrace stackTrace) =>
            logw("Remote Config live updates failed; a confirmed value still expires", error, stackTrace),
      );
    }
    if (!_isConfirmed) await _fetchAndActivate();
    return _isConfirmed ? await getString(config: config) : config.defaultValue;
  }

  bool get _isConfirmed => DateTime.now().difference(_remoteConfig.lastFetchTime) < _confirmationLifetime;

  Future<int> getInt({required IntRemoteConfig config}) async {
    await _activated;
    return _remoteConfig.getInt(config.key);
  }

  /// Null when the flag has no text, since the console can also set an empty one.
  Future<String?> getString({required StringRemoteConfig config}) async {
    await _activated;
    final value = _remoteConfig.getString(config.key);
    return value.isEmpty ? null : value;
  }

  Future<void> _fetchAndActivate() async {
    try {
      await _remoteConfig.setDefaults({
        for (final config in BoolRemoteConfig.values) config.key: config.defaultValue,
        for (final config in IntRemoteConfig.values) config.key: config.defaultValue,
        for (final config in StringRemoteConfig.values) config.key: ?config.defaultValue,
      });
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: _fetchTimeout,
          minimumFetchInterval: Duration.zero,
        ),
      );
      await _remoteConfig.fetchAndActivate();
    } on Object catch (error, stackTrace) {
      logw("Failed to fetch Remote Config; using the last activated values", error, stackTrace);
    }
  }
}
