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
import "../services/inbox_item_open_service.dart";
import "../services/models/sesori_computer_state.dart";
import "../services/selected_computer_service.dart";
import "../services/sesori_agents_service.dart";
import "../services/sesori_chat_service.dart";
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
  required final SesoriChatService _chatService,
  required final InboxItemOpenService _inboxItemOpenService,
}) {
  /// How long an agent's notification waits for Sesori on its computer to
  /// load before its page opens in whichever profile is open.
  static const _sesoriReadyWait = Duration(seconds: 10);

  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<NotificationOpenRequest>? _pushOpenSubscription;
  StreamSubscription<NotificationOpenRequest>? _localOpenSubscription;
  NotificationOpenRequest? _pendingOpenRequest;

  /// Counts dispatches, so one still waiting for a profile can tell
  /// that a newer tap or a sign-out took over.
  int _dispatches = 0;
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
      case AuthUnauthenticated():
        // One still waiting must not replace the sign-in screen.
        _dispatches++;
      case AuthInitial() || AuthAuthenticating() || AuthFailed():
        return;
    }
  }

  Future<void> _dispatch(NotificationOpenRequest request) async {
    final dispatch = ++_dispatches;
    _inboxItemOpenService.drop();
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
    if (request.target case NotificationOpenSession(:final sessionId)
        when _chatService.isInFront(sessionId: sessionId)) {
      // Already in view, perhaps under its own question: opening it again
      // would close that sheet and lose the answers picked in it.
      return;
    }
    final computerId = await _selectedComputerService.targetBridgeId();
    final String? profileId;
    switch (request.target) {
      case final NotificationOpenInboxItem item:
        if (dispatch != _dispatches) return;
        // Already in front: opening it again would cut off what the user does there.
        if (_routeSource.inboxItemInFront == item.itemId) return;
        _openInbox(profileId: item.profileId, item: item, bridgeId: computerId);
        return;
      case NotificationOpenInbox(:final profileId):
        if (dispatch != _dispatches) return;
        _openInbox(profileId: profileId, item: null, bridgeId: computerId);
        return;
      case NotificationOpenAgent(:final agentId):
        profileId = await _profileOfAgent(agentId: agentId, bridgeId: computerId);
      case NotificationOpenSession(:final sessionId):
        profileId = await _chatService.profileOfChat(sessionId: sessionId, bridgeId: computerId);
      case NotificationOpenHome():
        profileId = null;
    }
    // With no computer chosen yet, connecting chooses one.
    final movedComputer = computerId != null && await _selectedComputerService.targetBridgeId() != computerId;
    // A newer tap, or a switch to another computer, during the wait owns the
    // screen now. A session still opens after a switch: its page tells what
    // went wrong, so the tap never goes unanswered.
    if (dispatch != _dispatches || (movedComputer && request.target is! NotificationOpenSession)) {
      logw("Dropped a notification open: the app moved on while finding its profile");
      return;
    }
    if (profileId != null && !movedComputer) {
      await _profileService.select(profileId: profileId);
      if (dispatch != _dispatches) {
        logw("Dropped a notification open: a newer one came while opening its profile");
        return;
      }
      if (request.target is NotificationOpenSession) {
        // Sesori's own chat, which lives on the home.
        _chatService.show();
        _routeDispatcher.dismissPopups();
        _routeDispatcher.replaceStack(stack: RouteStack(paths: [_routeDispatcher.homePath]));
        return;
      }
    }
    openNotificationTarget(
      request: request,
      routeDispatcher: _routeDispatcher,
      routeSource: _routeSource,
      keepIfAlreadyShown: !switchedComputer,
    );
  }

  /// Shows the home, which opens the Inbox, and [item] in it, once Sesori on
  /// that computer has loaded.
  void _openInbox({required String? profileId, required NotificationOpenInboxItem? item, required String? bridgeId}) {
    _inboxItemOpenService.request(profileId: profileId, item: item, bridgeId: bridgeId);
    _routeDispatcher.dismissPopups();
    _routeDispatcher.replaceStack(stack: RouteStack(paths: [_routeDispatcher.homePath]));
  }

  /// The profile to open on computer [bridgeId] (any, when null) for
  /// [agentId]'s page, which loads from the open profile, when the agent
  /// belongs to another. Null keeps the open profile: it holds the agent, no
  /// roster answers with it, or Sesori there does not load in time.
  Future<String?> _profileOfAgent({required String agentId, required String? bridgeId}) async {
    final SesoriComputerReady ready;
    try {
      ready = await _profileService.computer
          .whereType<SesoriComputerReady>()
          .firstWhere((computer) => bridgeId == null || computer.bridgeId == bridgeId)
          .timeout(_sesoriReadyWait);
    } on TimeoutException {
      logw("Sesori did not load in time to find agent $agentId's profile; opening it in the open one");
      return null;
    }
    final openId = ready.openProfile.id;
    final others = [
      for (final profile in ready.sesori.profiles)
        if (profile.id != openId) profile.id,
    ];
    if (others.isEmpty) return null;
    final profileId = await _agentsService.profileOfAgent(agentId: agentId, profileIds: [openId, ...others]);
    return profileId == openId ? null : profileId;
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
