import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_persistence/sesori_persistence.dart";

import "../foundation/persistence/persistence_keys.dart";
import "../logging/logging.dart";

/// Remembers that this install was signed out and has not reached Sesori's
/// chat since, so the first setup may still be ahead. Until the computer
/// answers, the home then waits on a neutral page instead of the chat's
/// placeholder, which a new user should never see.
///
/// The mark is stored, as macOS quits and reopens the app in the middle of the
/// first setup when Full Disk Access turns on. An install without the mark,
/// such as one that was signed in all along, opens on the chat.
@lazySingleton
class SesoriSetupStore({
  required final PersisterRepository _persister,
  required final AuthSession _authSession,
}) {
  late final StreamSubscription<AuthState> _authSubscription;
  bool _unconfirmed = false;

  this {
    _authSubscription = _authSession.authStateStream
        .where((state) => state is AuthUnauthenticated)
        .listen((_) => unawaited(_mark()));
  }

  /// Whether Sesori's first setup may still be ahead.
  bool get isUnconfirmed => _unconfirmed;

  /// Reads the mark at launch, and sets it when nobody is signed in.
  Future<void> load() async {
    try {
      if (await _persister.readBool(key: BoolPreferenceKey.sesoriSetupUnconfirmed) ?? false) {
        _unconfirmed = true;
      } else if (!await _authSession.hasLocallyValidSession()) {
        await _mark();
      }
    } on Object catch (error, stackTrace) {
      loge("Failed to read whether Sesori's setup is unconfirmed", error, stackTrace);
    }
  }

  /// Sesori's chat opened, so the setup is behind this install.
  Future<void> confirm() async {
    if (!_unconfirmed) return;
    _unconfirmed = false;
    try {
      await _persister.deleteBool(key: BoolPreferenceKey.sesoriSetupUnconfirmed);
    } on Object catch (error, stackTrace) {
      loge("Failed to clear the unconfirmed Sesori setup", error, stackTrace);
    }
  }

  Future<void> _mark() async {
    if (_unconfirmed) return;
    _unconfirmed = true;
    try {
      await _persister.writeBool(key: BoolPreferenceKey.sesoriSetupUnconfirmed, value: true);
    } on Object catch (error, stackTrace) {
      loge("Failed to store the unconfirmed Sesori setup", error, stackTrace);
    }
  }

  @disposeMethod
  Future<void> dispose() => _authSubscription.cancel();
}
