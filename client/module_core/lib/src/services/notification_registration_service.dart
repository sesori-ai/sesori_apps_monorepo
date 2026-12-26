import "dart:async";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart" show DevicePlatform;

import "../capabilities/server_connection/connection_service.dart" show ClockProvider;
import "../foundation/models/notification_permission.dart";
import "../logging/logging.dart";
import "../platform/lifecycle_source.dart";
import "../platform/push_messaging_source.dart";
import "../platform/system_settings_opener.dart";
import "../repositories/notification_ask_repository.dart";
import "../repositories/notification_repository.dart";

/// How long logout cleanup may hold the sync queue. The unregister request has
/// no timeout of its own; past this, later push work runs while the request
/// finishes or fails in the background.
const _logoutCleanupDeadline = Duration(seconds: 5);

/// How old the last registration may get before a resume re-sends it. The
/// server reads a device row's `updatedAt` as when the app was last seen.
const _registrationRefreshAge = Duration(hours: 24);

@lazySingleton
class NotificationRegistrationService({
  required final NotificationRepository _repository,
  required final NotificationAskRepository _askRepository,
  required final AuthSession _authSession,
  required final PushMessagingSource _pushMessagingSource,
  required final LifecycleSource _lifecycleSource,
  required final SystemSettingsOpener _systemSettingsOpener,
  @ignoreParam @visibleForTesting final ClockProvider _clock = const ClockProvider(),
}) {
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<String>? _registeredFidSubscription;
  StreamSubscription<LifecycleState>? _lifecycleSubscription;

  /// The latest FID the messaging provider reported, so logout can remove it
  /// from the server even when its registration there failed during this run.
  String? _latestFid;

  /// What the server last accepted, so repeated reports of the FID are not
  /// resent and a resume re-sends only a changed permission or a stale row.
  ({String fid, NotificationPermission permission, DateTime at})? _registration;

  /// An FID whose registration failed while signed in, so a resume can retry
  /// it without asking FCM for another report. Cleared once it is sent and
  /// whenever the FID is retired or the account leaves, so a retired FID never
  /// reaches the server for the next sign-in.
  String? _unsentFid;
  AuthState? _initialAuthStateToIgnore;
  Future<void> _syncQueue = Future<void>.value();
  bool _locallyUnregistered = false;
  bool _registrationSuspended = false;
  bool _unauthenticatedObservedWhileSuspended = false;
  bool _started = false;
  bool _disposed = false;

  Future<void> start() async {
    if (_disposed) {
      logw("NotificationRegistrationService.start() called after dispose");
      return;
    }
    if (_started) {
      logw("NotificationRegistrationService.start() called more than once; ignoring");
      return;
    }

    final initialState = _authSession.currentState;
    _started = true;
    _initialAuthStateToIgnore = initialState;
    _authSubscription = _authSession.authStateStream.listen(_onAuthStateChanged, onError: _onAuthStreamError);
    // Subscribed before the first registration request: the FID only ever
    // arrives as an event.
    _registeredFidSubscription = _pushMessagingSource.registeredFidStream.listen(
      _onRegisteredFid,
      onError: _onRegisteredFidStreamError,
    );
    _lifecycleSubscription = _lifecycleSource.lifecycleStateStream
        .where((state) => state == LifecycleState.resumed)
        .listen((_) => _onResumed());

    try {
      await _enqueueSync(() => _syncForState(state: initialState));
    } catch (error, stackTrace) {
      logw("Failed to start notification registration", error, stackTrace);
    }
  }

  Future<void> _enqueueSync(Future<void> Function() operation) {
    final next = _syncQueue.catchError((Object _, StackTrace _) {}).then((_) => operation());
    _syncQueue = next.catchError((Object _, StackTrace _) {});
    return next;
  }

  /// Stops push delivery for this installation before local auth is cleared.
  /// Cleanup is best-effort so a failure cannot prevent local logout, and it
  /// is bounded so a stalled request cannot block later push work.
  Future<void> unregisterCurrentDevice() {
    return _enqueueSync(() => _unregisterCurrentDevice().timeout(_logoutCleanupDeadline));
  }

  /// The OS notification permission right now.
  Future<NotificationPermission> notificationPermission() => _readPermission();

  Future<void> openNotificationSettings() => _systemSettingsOpener.openNotificationSettings();

  /// Whether to ask the user for the OS notification permission: once per
  /// installation, and only while the OS would still show its prompt.
  Future<bool> shouldAskPermission() async {
    if (!_pushMessagingSource.canRequestPermission || await _askRepository.wasAsked()) return false;
    return switch (await _readPermission()) {
      NotificationPermission.granted => false,
      NotificationPermission.unknown => true,
      // Android reports denied before its first prompt too; elsewhere it means
      // the user refused.
      NotificationPermission.denied => switch (_pushMessagingSource.devicePlatform) {
        DevicePlatform.android => true,
        DevicePlatform.ios || DevicePlatform.macos || DevicePlatform.windows || DevicePlatform.linux => false,
      },
    };
  }

  /// Shows the OS permission prompt and tells the server when the answer
  /// changed the permission.
  Future<void> askPermission() async {
    await _askRepository.markAsked();
    await _pushMessagingSource.requestPermission();
    await _enqueueSync(_refreshRegistration);
  }

  /// Restores push registration when local auth remains after logout fails.
  Future<void> resumeRegistrationAfterFailedLogout() {
    return _enqueueSync(_resumeRegistrationAfterFailedLogout);
  }

  Future<void> _syncForState({required AuthState state}) async {
    switch (state) {
      case AuthAuthenticated():
        if (_registrationSuspended) {
          if (!_unauthenticatedObservedWhileSuspended) return;
          _registrationSuspended = false;
          _unauthenticatedObservedWhileSuspended = false;
        }
        await _requestRegistration();
      case AuthUnauthenticated() || AuthFailed():
        if (_registrationSuspended) {
          _unauthenticatedObservedWhileSuspended = true;
        }
        await _unregisterLocally();
      case AuthInitial() || AuthAuthenticating():
        return;
    }
  }

  /// The resulting FID reaches the server through [_handleRegisteredFid].
  Future<void> _requestRegistration() async {
    _locallyUnregistered = false;
    await _pushMessagingSource.register();
  }

  Future<void> _unregisterCurrentDevice() async {
    // Do not let queued auth work or a registration event re-register before logout.
    _registrationSuspended = true;
    _unauthenticatedObservedWhileSuspended = false;
    _unsentFid = null;

    final fid = _latestFid;
    if (fid == null) return;
    // Cleared before the request: once the deadline passes it finishes in the
    // background, and a failed logout's resumed registration must re-send the
    // FID rather than skip it as already registered.
    _registration = null;
    try {
      await _repository.unregisterFid(fid: fid);
      logi("Push FID ${_fidForLog(fid)} unregistered from the server for logout");
    } catch (error, stackTrace) {
      logw("Failed to unregister push FID during logout", error, stackTrace);
    }
  }

  Future<void> _resumeRegistrationAfterFailedLogout() async {
    if (_authSession.currentState is! AuthAuthenticated) return;

    _registrationSuspended = false;
    _unauthenticatedObservedWhileSuspended = false;
    await _requestRegistration();
  }

  Future<void> _unregisterLocally() async {
    _unsentFid = null;
    if (_locallyUnregistered) {
      _registration = null;
      return;
    }

    try {
      await _pushMessagingSource.unregister();
      _locallyUnregistered = true;
      logi("Unregistered from FCM and retired this installation's FID");
    } finally {
      _registration = null;
    }
  }

  void _onAuthStateChanged(AuthState state) {
    if (_initialAuthStateToIgnore != null && state == _initialAuthStateToIgnore) {
      _initialAuthStateToIgnore = null;
      return;
    }
    _initialAuthStateToIgnore = null;

    unawaited(
      _enqueueSync(() => _syncForState(state: state)).catchError((Object error, StackTrace stackTrace) {
        logw("Failed to sync push registration for auth state change", error, stackTrace);
      }),
    );
  }

  void _onRegisteredFid(String fid) {
    unawaited(
      _enqueueSync(() => _handleRegisteredFid(fid: fid)).catchError((Object error, StackTrace stackTrace) {
        logw("Failed to register push FID with the server", error, stackTrace);
      }),
    );
  }

  Future<void> _handleRegisteredFid({required String fid}) async {
    logi("Push FID ${_fidForLog(fid)} received from FCM");
    _latestFid = fid;
    _locallyUnregistered = false;
    final authState = _authSession.currentState;
    if (_registrationSuspended && authState is AuthAuthenticated) {
      return;
    }
    if (authState is! AuthAuthenticated) {
      // An FID reported while not signed in never reaches the server. After a
      // sign-out (logout or a rejected session) this unregisters it again and
      // retires it. A cold start while signed out stays AuthInitial, so FCM
      // keeps the registration it made by itself, but that FID is new since
      // the sign-out and the server never stored it. Only a retire that failed
      // (offline) leaves an FID the server may still hold; see
      // docs/regression/notifications.md.
      await _syncForState(state: authState);
      return;
    }
    if (fid == _registration?.fid) {
      logd("Push FID ${_fidForLog(fid)} is already registered with the server");
      return;
    }

    final previousFid = _registration?.fid;
    if (previousFid != null) {
      try {
        await _repository.unregisterFid(fid: previousFid);
        logi("Previous push FID ${_fidForLog(previousFid)} unregistered from the server");
      } catch (error, stackTrace) {
        logw("Failed to unregister previous push FID", error, stackTrace);
      }
      _registration = null;
    }

    _unsentFid = fid;
    await _send(fid: fid, permission: await _readPermission());
    _unsentFid = null;
    logi("Push FID ${_fidForLog(fid)} registered with the server");
  }

  void _onResumed() {
    unawaited(
      _enqueueSync(_refreshRegistration).catchError((Object error, StackTrace stackTrace) {
        logw("Failed to refresh push registration on resume", error, stackTrace);
      }),
    );
  }

  /// Retries a registration that failed, or re-sends one when the OS
  /// permission changed or the server's "last seen" for this device is over a
  /// day old.
  Future<void> _refreshRegistration() async {
    if (_registrationSuspended || _authSession.currentState is! AuthAuthenticated) return;
    switch ((_registration, _unsentFid)) {
      case (null, null):
        return;
      case (null, final String fid):
        await _send(fid: fid, permission: await _readPermission());
        _unsentFid = null;
        logi("Push FID ${_fidForLog(fid)} registered with the server on resume");
      case (final registration?, _):
        final permission = await _readPermission();
        final fresh = _clock().difference(registration.at) < _registrationRefreshAge;
        if (permission == registration.permission && fresh) return;
        await _send(fid: registration.fid, permission: permission);
        logi("Push FID ${_fidForLog(registration.fid)} re-sent with permission ${permission.name}");
    }
  }

  Future<void> _send({required String fid, required NotificationPermission permission}) async {
    await _repository.registerFid(
      fid: fid,
      platform: _pushMessagingSource.devicePlatform,
      notificationPermission: permission,
    );
    _registration = (fid: fid, permission: permission, at: _clock());
  }

  /// A failed read must not block registration; the server treats unknown as
  /// permitted.
  Future<NotificationPermission> _readPermission() async {
    try {
      return await _pushMessagingSource.notificationPermission();
    } catch (error, stackTrace) {
      loge("Failed to read the OS notification permission", error, stackTrace);
      return NotificationPermission.unknown;
    }
  }

  // ignore: no_slop_linter/prefer_required_named_parameters
  void _onAuthStreamError(Object error, StackTrace stackTrace) {
    loge("Notification registration auth state stream error", error, stackTrace);
  }

  // ignore: no_slop_linter/prefer_required_named_parameters
  void _onRegisteredFidStreamError(Object error, StackTrace stackTrace) {
    loge("Notification registration FID stream error", error, stackTrace);
  }

  @disposeMethod
  Future<void> dispose() async {
    _disposed = true;
    await _authSubscription?.cancel();
    await _registeredFidSubscription?.cancel();
    await _lifecycleSubscription?.cancel();
    _authSubscription = null;
    _lifecycleSubscription = null;
    _registeredFidSubscription = null;
  }
}

/// An FID is this installation's push delivery address, so logs carry only a
/// prefix: enough to match a server-side record, not enough to send to.
String _fidForLog(String fid) => fid.length > 6 ? "${fid.substring(0, 6)}…" : fid;
