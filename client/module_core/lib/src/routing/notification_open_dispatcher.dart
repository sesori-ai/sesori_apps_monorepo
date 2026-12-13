import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../logging/logging.dart";
import "../platform/local_notification_client.dart";
import "../platform/notification_open_request.dart";
import "../platform/push_messaging_source.dart";
import "../platform/route_dispatcher.dart";
import "../platform/route_source.dart";
import "../services/models/sesori_computer_state.dart";
import "../services/selected_computer_service.dart";
import "../services/sesori_agents_service.dart";
import "../services/sesori_profile_service.dart";
import "computer_switch_dispatcher.dart";
import "notification_session_route.dart";

@lazySingleton
class NotificationOpenDispatcher({
  required final AuthSession _authSession,
  required final PushMessagingSource _pushMessagingSource,
  required final LocalNotificationClient _localNotificationClient,
  required final RouteDispatcher _routeDispatcher,
  required final RouteSource _routeSource,
  required final SelectedComputerService _selectedComputerService,
  required final ComputerSwitchDispatcher _computerSwitchDispatcher,
  required final SesoriProfileService _profileService,
  required final SesoriAgentsService _agentsService,
}) {
  /// How long an agent's notification waits for Sesori on its computer to
  /// load before its page opens in whichever profile is open.
  static const _sesoriReadyWait = Duration(seconds: 10);

  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<NotificationOpenRequest>? _pushOpenSubscription;
  StreamSubscription<NotificationOpenRequest>? _localOpenSubscription;
  NotificationOpenRequest? _pendingOpenRequest;
  bool _started = false;
  bool _disposed = false;

  Future<void> start() async {
    if (_disposed) {
      logw("NotificationOpenDispatcher.start() called after dispose");
      return;
    }
    if (_started) {
      logw("NotificationOpenDispatcher.start() called more than once; ignoring");
      return;
    }

    _started = true;
    _authSubscription = _authSession.authStateStream.listen(_onAuthStateChanged, onError: _onAuthStreamError);
    _pushOpenSubscription = _pushMessagingSource.notificationOpenedStream.listen(
      _handleNotificationOpen,
      onError: _onPushOpenError,
    );
    _localOpenSubscription = _localNotificationClient.notificationOpenedStream.listen(
      _handleNotificationOpen,
      onError: _onLocalOpenError,
    );

    await Future.wait<void>([
      _consumeInitialOpen(_pushMessagingSource.getInitialNotificationOpen()),
      _consumeInitialOpen(_localNotificationClient.getInitialNotificationOpen()),
    ]);
  }

  Future<void> dispose() async {
    _disposed = true;
    await _authSubscription?.cancel();
    await _pushOpenSubscription?.cancel();
    await _localOpenSubscription?.cancel();
    _authSubscription = null;
    _pushOpenSubscription = null;
    _localOpenSubscription = null;
  }

  Future<void> _consumeInitialOpen(Future<NotificationOpenRequest?> future) async {
    try {
      final request = await future;
      if (request != null) {
        _handleNotificationOpen(request);
      }
    } catch (error, stackTrace) {
      loge("Failed to read initial notification open", error, stackTrace);
    }
  }

  void _handleNotificationOpen(NotificationOpenRequest request) {
    if (_disposed) {
      return;
    }
    if (_authSession.currentState is! AuthAuthenticated) {
      _pendingOpenRequest = request;
      return;
    }

    unawaited(_dispatch(request));
  }

  void _onAuthStateChanged(AuthState state) {
    switch (state) {
      case AuthAuthenticated():
        final pendingOpenRequest = _pendingOpenRequest;
        if (pendingOpenRequest == null) {
          return;
        }
        _pendingOpenRequest = null;
        unawaited(_dispatch(pendingOpenRequest));
      case AuthInitial() || AuthUnauthenticated() || AuthAuthenticating() || AuthFailed():
        return;
    }
  }

  Future<void> _dispatch(NotificationOpenRequest request) async {
    final bridgeId = request.bridgeId;
    final bool switchedComputer;
    if (bridgeId != null && bridgeId != await _selectedComputerService.targetBridgeId()) {
      // The switch returns to the home and retargets the connection before the
      // session screen is built, so that screen waits for the new computer's
      // connection and loads the session there, as after a cold launch.
      await _computerSwitchDispatcher.switchTo(bridgeId: bridgeId, source: ComputerSwitchSource.notification);
      switchedComputer = true;
    } else {
      switchedComputer = false;
    }
    if (request.target case NotificationOpenAgent(:final agentId)) {
      await _openProfileOfAgent(agentId: agentId, bridgeId: bridgeId);
    }
    openNotificationTarget(
      request: request,
      routeDispatcher: _routeDispatcher,
      routeSource: _routeSource,
      keepIfAlreadyShown: !switchedComputer,
    );
  }

  /// Opens the profile whose roster holds [agentId] on computer [bridgeId]
  /// (any, when null): an agent's page loads from the open profile, and the
  /// agent may belong to another. Keeps the open profile when it holds the
  /// agent, when no roster answers with it, or when Sesori there does not
  /// load in time.
  Future<void> _openProfileOfAgent({required String agentId, required String? bridgeId}) async {
    final SesoriComputerReady ready;
    try {
      ready = await _profileService.computer
          .whereType<SesoriComputerReady>()
          .firstWhere((computer) => bridgeId == null || computer.bridgeId == bridgeId)
          .timeout(_sesoriReadyWait);
    } on TimeoutException {
      logw("Sesori did not load in time to find agent $agentId's profile; opening it in the open one");
      return;
    }
    final openId = ready.openProfile.id;
    final others = [
      for (final profile in ready.sesori.profiles)
        if (profile.id != openId) profile.id,
    ];
    if (others.isEmpty) return;
    final profileId = await _agentsService.profileOfAgent(agentId: agentId, profileIds: [openId, ...others]);
    if (profileId != null && profileId != openId) await _profileService.select(profileId: profileId);
  }

  // ignore: no_slop_linter/prefer_required_named_parameters
  void _onAuthStreamError(Object error, StackTrace stackTrace) {
    loge("Notification open auth state stream error", error, stackTrace);
  }

  // ignore: no_slop_linter/prefer_required_named_parameters
  void _onPushOpenError(Object error, StackTrace stackTrace) {
    loge("Push notification open stream error", error, stackTrace);
  }

  // ignore: no_slop_linter/prefer_required_named_parameters
  void _onLocalOpenError(Object error, StackTrace stackTrace) {
    loge("Local notification open stream error", error, stackTrace);
  }
}
