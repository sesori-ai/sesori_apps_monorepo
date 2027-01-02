import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/desktop_attention_preference.dart";
import "../foundation/platform/window_host.dart";
import "../repositories/desktop_instance_repository.dart";

/// Kind of user response requested by a session.
enum _DesktopAttentionKind() {
  permission,
  question,
}

typedef _DesktopAttentionRequest = ({String id, _DesktopAttentionKind kind});

/// Layer-3 owner of desktop SSE-derived native attention notifications.
///
/// The desktop does not register for push. It derives only permission/question
/// attention from the already-authenticated relay stream, displays no prompt or
/// tool payload, and routes notification opens through platform-neutral seams.
@lazySingleton
class DesktopAttentionService({
  required final ConnectionService connectionService,
  required final SessionRepository sessionRepository,
  required final LocalNotificationClient localNotificationClient,
  required final WindowHost windowHost,
  required final DesktopInstanceRepository desktopInstanceRepository,
  required final AuthSession authSession,
  required final RouteDispatcher routeDispatcher,
  required final RouteSource routeSource,
  required final SesoriChatService chatService,
}) {
  final ConnectionService _connectionService = connectionService;
  final SessionRepository _sessionRepository = sessionRepository;
  final LocalNotificationClient _localNotificationClient = localNotificationClient;
  final WindowHost _windowHost = windowHost;
  final DesktopInstanceRepository _desktopInstanceRepository = desktopInstanceRepository;
  final AuthSession _authSession = authSession;
  final RouteDispatcher _routeDispatcher = routeDispatcher;
  final RouteSource _routeSource = routeSource;
  final SesoriChatService _chatService = chatService;

  final BehaviorSubject<DesktopAttentionPreference> _preference = BehaviorSubject<DesktopAttentionPreference>.seeded(
    DesktopAttentionPreference.enabled,
  );
  StreamSubscription<SseEvent>? _connectionEventSubscription;
  StreamSubscription<WindowHostState>? _windowStateSubscription;
  StreamSubscription<NotificationOpenRequest>? _notificationOpenSubscription;
  StreamSubscription<AuthState>? _authSubscription;
  final Map<String, Set<_DesktopAttentionRequest>> _pendingRequests = {};

  /// Requests a delivered alert already told about.
  final Set<_DesktopAttentionRequest> _announcedRequests = {};
  final Map<String, int> _attentionGenerations = {};
  final Map<String, Future<void>> _sessionNotificationWrites = {};
  final Set<Future<void>> _inFlightNotifications = {};
  int _opens = 0;
  Future<bool>? _notificationInitialization;
  WindowHostState _windowState = WindowHostState.hidden;
  NotificationOpenRequest? _pendingOpenRequest;
  bool _notificationsAvailable = false;
  bool _logoutSuspended = false;
  bool _authCleanupInProgress = false;
  bool _deferInitialOpenUntilAuthenticated = false;
  bool _started = false;
  bool _disposed = false;
  int _nextAttentionGeneration = 0;
  int _authCleanupGeneration = 0;

  ValueStream<DesktopAttentionPreference> get preference => _preference.stream;

  DesktopAttentionPreference get currentPreference => _preference.value;

  Future<void> start() async {
    if (_disposed) {
      logw("DesktopAttentionService.start() called after dispose");
      return;
    }
    if (_started) {
      logw("DesktopAttentionService.start() called more than once; ignoring");
      return;
    }
    _started = true;
    _windowState = _windowHost.currentState;
    _windowStateSubscription = _windowHost.states.listen(
      (state) => _onWindowState(state: state),
      onError: (Object error, StackTrace stackTrace) {
        loge("Desktop attention window-state stream failed", error, stackTrace);
      },
    );

    try {
      _preference.add(await _desktopInstanceRepository.readAttentionPreference());
    } on Object catch (error, stackTrace) {
      logw("Failed to read the desktop attention-notification preference; using enabled", error, stackTrace);
    }

    await _prepareInitialOpenDeferral();
    // Linux can deliver its launch activation through the initialize callback,
    // so the broadcast stream must have a listener before initialization.
    _notificationOpenSubscription = _localNotificationClient.notificationOpenedStream.listen(
      (request) => _onNotificationOpen(request: request),
      onError: (Object error, StackTrace stackTrace) {
        loge("Desktop local-notification open stream failed", error, stackTrace);
      },
    );
    _connectionEventSubscription = _connectionService.events.listen(
      (event) => _onConnectionEvent(event: event),
      onError: (Object error, StackTrace stackTrace) {
        loge("Desktop attention relay event stream failed", error, stackTrace);
      },
    );
    _authSubscription = _authSession.authStateStream.listen(
      (state) => _onAuthState(state: state),
      onError: (Object error, StackTrace stackTrace) {
        loge("Desktop attention auth-state stream failed", error, stackTrace);
      },
    );
    // Native readiness may wait for an OS permission decision. Keep listening
    // before the UI starts, without making that decision a rendering prerequisite.
    unawaited(_initializeNotificationHandling());
  }

  Future<void> _initializeNotificationHandling() async {
    final initialized = await _ensureNotificationsAvailable();

    try {
      // Consume launch metadata even when native initialization failed after
      // reading it, so a later account cannot inherit this startup open.
      final initialOpen = await _localNotificationClient.getInitialNotificationOpen();
      if (initialOpen != null) {
        _onNotificationOpen(request: initialOpen);
      }
    } on Object catch (error, stackTrace) {
      loge("Failed to read the initial desktop notification open", error, stackTrace);
    }
    if (!initialized) {
      // Replay requests that joined the failed startup attempt once. Further
      // failures retain the existing event-driven retry policy.
      _resumePendingAttention(alsoAnnounced: true);
    }
  }

  Future<void> _prepareInitialOpenDeferral() async {
    if (_authSession.currentState is AuthAuthenticated) {
      return;
    }
    try {
      _deferInitialOpenUntilAuthenticated = await _authSession.hasLocallyValidSession();
    } on Object catch (error, stackTrace) {
      _deferInitialOpenUntilAuthenticated = false;
      logw(
        "Failed to determine whether a desktop notification open belongs to a restorable session",
        error,
        stackTrace,
      );
    }
  }

  Future<bool> _ensureNotificationsAvailable() {
    if (_notificationsAvailable) {
      return Future<bool>.value(true);
    }
    final existing = _notificationInitialization;
    if (existing != null) {
      return existing;
    }
    final operation = _initializeNotifications();
    _notificationInitialization = operation;
    return operation.whenComplete(() {
      if (identical(_notificationInitialization, operation)) {
        _notificationInitialization = null;
      }
    });
  }

  Future<bool> _initializeNotifications() async {
    try {
      await _localNotificationClient.initialize();
      _notificationsAvailable = true;
      return true;
    } on Object catch (error, stackTrace) {
      loge("Failed to initialize desktop attention notifications", error, stackTrace);
      return false;
    }
  }

  Future<void> setPreference({required DesktopAttentionPreference preference}) async {
    if (_disposed) {
      throw StateError("DesktopAttentionService is disposed");
    }
    final wasEnabled = _preference.value.isEnabled;
    if (preference == _preference.value) {
      return;
    }
    await _desktopInstanceRepository.writeAttentionPreference(preference: preference);
    _preference.add(preference);
    if (!preference.isEnabled) {
      _invalidateAllAttention();
      await _settleAndCancelAll(
        failureMessage: "Failed to clear desktop notifications after disabling attention alerts",
      );
      return;
    }
    if (!wasEnabled && preference.isEnabled) {
      _resumePendingAttention(alsoAnnounced: true);
    }
  }

  void _onWindowState({required WindowHostState state}) {
    final wasFocused = _windowState == WindowHostState.focused;
    _windowState = state;
    if (wasFocused && state != WindowHostState.focused) {
      _resumePendingAttention(alsoAnnounced: false);
    }
  }

  void _onConnectionEvent({required SseEvent event}) {
    final data = event.data;
    if (data case SesoriPermissionAsked(
      :final requestID,
      :final sessionID,
      :final displaySessionId,
    )) {
      _registerAttention(
        sessionId: displaySessionId ?? sessionID,
        request: (id: requestID, kind: _DesktopAttentionKind.permission),
      );
      return;
    }
    if (data case SesoriQuestionAsked(:final id, :final sessionID, :final displaySessionId)) {
      _registerAttention(
        sessionId: displaySessionId ?? sessionID,
        request: (id: id, kind: _DesktopAttentionKind.question),
      );
      return;
    }
    if (data case SesoriPermissionReplied(
      :final requestID,
      :final sessionID,
      :final displaySessionId,
    )) {
      _resolveAttention(
        sessionId: displaySessionId ?? sessionID,
        request: (id: requestID, kind: _DesktopAttentionKind.permission),
      );
      return;
    }
    if (data
        case SesoriQuestionReplied(
              :final requestID,
              :final sessionID,
              :final displaySessionId,
            ) ||
            SesoriQuestionRejected(
              :final requestID,
              :final sessionID,
              :final displaySessionId,
            )) {
      _resolveAttention(
        sessionId: displaySessionId ?? sessionID,
        request: (id: requestID, kind: _DesktopAttentionKind.question),
      );
    }
  }

  void _registerAttention({required String sessionId, required _DesktopAttentionRequest request}) {
    _pendingRequests.putIfAbsent(sessionId, () => <_DesktopAttentionRequest>{}).add(request);
    unawaited(
      _queueAttention(
        sessionId: sessionId,
        kind: request.kind,
        generation: _advanceAttentionGeneration(sessionId: sessionId),
      ),
    );
  }

  void _resolveAttention({required String sessionId, required _DesktopAttentionRequest request}) {
    final requests = _pendingRequests[sessionId];
    requests?.remove(request);
    _announcedRequests.remove(request);
    final generation = _advanceAttentionGeneration(sessionId: sessionId);
    if (requests == null || requests.isEmpty) {
      _pendingRequests.remove(sessionId);
      _queueResolvedCancellation(
        sessionId: sessionId,
        generation: generation,
      );
      return;
    }
    unawaited(
      _queueAttention(
        sessionId: sessionId,
        kind: requests.last.kind,
        generation: generation,
      ),
    );
  }

  void _queueResolvedCancellation({required String sessionId, required int generation}) {
    final previous = _sessionNotificationWrites[sessionId];
    final operation = _runSerializedCancellation(
      previous: previous,
      sessionId: sessionId,
      generation: generation,
    );
    _trackSessionNotificationWrite(sessionId: sessionId, operation: operation);
  }

  Future<void> _runSerializedCancellation({
    required Future<void>? previous,
    required String sessionId,
    required int generation,
  }) async {
    try {
      await previous;
      if (_attentionGenerations[sessionId] != generation || _pendingRequests.containsKey(sessionId)) {
        return;
      }
      await _localNotificationClient.cancelForSession(sessionId: sessionId);
      if (_attentionGenerations[sessionId] == generation && !_pendingRequests.containsKey(sessionId)) {
        _attentionGenerations.remove(sessionId);
      }
    } on Object catch (error, stackTrace) {
      loge("Unexpected desktop attention cancellation failure", error, stackTrace);
    }
  }

  Future<void> _queueAttention({
    required String sessionId,
    required _DesktopAttentionKind kind,
    required int generation,
  }) async {
    // Readiness is preparation, not a native write: logout/disposal must not
    // wait for it. Recheck the existing fences before admitting serialized work.
    if (!_shouldAttemptAttention(sessionId: sessionId, generation: generation) ||
        !await _ensureNotificationsAvailable() ||
        !_shouldShowAttention(sessionId: sessionId, generation: generation)) {
      return;
    }
    final previous = _sessionNotificationWrites[sessionId];
    final operation = _runSerializedAttention(
      previous: previous,
      sessionId: sessionId,
      kind: kind,
      generation: generation,
    );
    _trackSessionNotificationWrite(sessionId: sessionId, operation: operation);
  }

  void _trackSessionNotificationWrite({required String sessionId, required Future<void> operation}) {
    _sessionNotificationWrites[sessionId] = operation;
    _inFlightNotifications.add(operation);
    unawaited(
      operation.whenComplete(() {
        _inFlightNotifications.remove(operation);
        if (identical(_sessionNotificationWrites[sessionId], operation)) {
          _sessionNotificationWrites.remove(sessionId);
        }
      }),
    );
  }

  Future<void> _runSerializedAttention({
    required Future<void>? previous,
    required String sessionId,
    required _DesktopAttentionKind kind,
    required int generation,
  }) async {
    try {
      await previous;
      await _showAttention(sessionId: sessionId, kind: kind, generation: generation);
    } on Object catch (error, stackTrace) {
      loge("Unexpected desktop attention operation failure", error, stackTrace);
    }
  }

  Future<void> _showAttention({
    required String sessionId,
    required _DesktopAttentionKind kind,
    required int generation,
  }) async {
    if (!_shouldShowAttention(sessionId: sessionId, generation: generation)) {
      return;
    }

    final ApiResponse<Session> response;
    try {
      response = await _sessionRepository.getSession(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      logw("Failed to resolve a session for a desktop attention notification", error, stackTrace);
      return;
    }
    final Session session;
    switch (response) {
      case SuccessResponse(:final data):
        session = data;
      case ErrorResponse(:final error):
        logw("Failed to resolve a session for a desktop attention notification", error);
        return;
    }

    if (!_shouldShowAttention(sessionId: sessionId, generation: generation)) {
      return;
    }
    final authState = _authSession.currentState;
    if (authState is! AuthAuthenticated) {
      return;
    }
    final profileName = _chatService.loadedProfileNameOfChat(sessionId: sessionId);
    final announced = {...?_pendingRequests[sessionId]};
    try {
      await _localNotificationClient.show(
        title: profileName == null ? session.title ?? "Sesori" : "Sesori · $profileName",
        body: switch (kind) {
          _DesktopAttentionKind.permission => "Permission approval needed",
          _DesktopAttentionKind.question => "Question waiting for your response",
        },
        category: NotificationCategory.aiInteraction,
        sessionId: session.id,
        projectId: session.projectID,
        sessionTitle: session.title,
        accountId: authState.user.id,
        // The desktop opens attention notifications on the computer it views.
        bridgeId: null,
        agentId: null,
        inboxItem: null,
        notificationId: null,
      );
      _announcedRequests.addAll(announced);
    } on Object catch (error, stackTrace) {
      logw("Failed to show a desktop attention notification", error, stackTrace);
    }
  }

  bool _shouldAttemptAttention({required String sessionId, required int generation}) {
    return !_disposed &&
        !_logoutSuspended &&
        !_authCleanupInProgress &&
        _attentionGenerations[sessionId] == generation &&
        (_pendingRequests[sessionId]?.isNotEmpty ?? false) &&
        _preference.value.isEnabled &&
        _windowState != WindowHostState.focused &&
        _authSession.currentState is AuthAuthenticated;
  }

  bool _shouldShowAttention({required String sessionId, required int generation}) {
    return _notificationsAvailable && _shouldAttemptAttention(sessionId: sessionId, generation: generation);
  }

  /// Stops new alerts synchronously, waits for already-started native writes,
  /// and clears every delivered alert before logout can remove credentials.
  Future<void> suspendAndClearForLogout() {
    _logoutSuspended = true;
    _invalidateAllAttention();
    return _settleAndCancelAll(
      failureMessage: "Failed to clear desktop notifications before logout",
    );
  }

  /// Restores attention handling after a logout attempt that did not complete.
  void resumeAfterLogoutAttempt() {
    if (_disposed) {
      return;
    }
    _logoutSuspended = false;
    _resumePendingAttention(alsoAnnounced: true);
  }

  /// Discards state captured under the account whose logout completed, then
  /// lifts the attempt fence without replaying any of that account's alerts.
  void completeSuccessfulLogout() {
    if (_disposed) {
      return;
    }
    _pendingOpenRequest = null;
    _pendingRequests.clear();
    _announcedRequests.clear();
    _attentionGenerations.clear();
    _logoutSuspended = false;
  }

  /// Alerts of what still waits. Sessions whose every request was alerted before
  /// stay quiet unless [alsoAnnounced], for alerts that were cleared since.
  void _resumePendingAttention({required bool alsoAnnounced}) {
    if (_disposed || _logoutSuspended || _authCleanupInProgress || _authSession.currentState is! AuthAuthenticated) {
      return;
    }
    for (final entry in _pendingRequests.entries) {
      if (entry.value.isEmpty || (!alsoAnnounced && _announcedRequests.containsAll(entry.value))) {
        continue;
      }
      unawaited(
        _queueAttention(
          sessionId: entry.key,
          kind: entry.value.last.kind,
          generation: _advanceAttentionGeneration(sessionId: entry.key),
        ),
      );
    }
  }

  int _advanceAttentionGeneration({required String sessionId}) {
    final generation = ++_nextAttentionGeneration;
    _attentionGenerations[sessionId] = generation;
    return generation;
  }

  void _invalidateAllAttention() {
    for (final sessionId in _attentionGenerations.keys.toList(growable: false)) {
      _advanceAttentionGeneration(sessionId: sessionId);
    }
  }

  Future<void> _settleInFlightNotifications() async {
    await Future.wait<void>(_inFlightNotifications.toList(growable: false));
  }

  Future<void> _settleAndCancelAll({required String failureMessage}) async {
    await _settleInFlightNotifications();
    try {
      await _localNotificationClient.cancelAll();
    } on Object catch (error, stackTrace) {
      logw(failureMessage, error, stackTrace);
    }
  }

  void _beginAuthCleanup() {
    final generation = ++_authCleanupGeneration;
    _authCleanupInProgress = true;
    final operation = _settleAndCancelAll(
      failureMessage: "Failed to clear desktop notifications after authentication ended",
    );
    unawaited(_finishAuthCleanup(operation: operation, generation: generation));
  }

  Future<void> _finishAuthCleanup({required Future<void> operation, required int generation}) async {
    try {
      await operation;
    } finally {
      if (_authCleanupGeneration == generation) {
        _authCleanupInProgress = false;
        _resumePendingAttention(alsoAnnounced: true);
      }
    }
  }

  void _onNotificationOpen({required NotificationOpenRequest request}) {
    if (_disposed || _logoutSuspended || _authCleanupInProgress) {
      return;
    }
    final authState = _authSession.currentState;
    if (authState is! AuthAuthenticated) {
      if (_deferInitialOpenUntilAuthenticated) {
        _pendingOpenRequest = request;
      }
      return;
    }
    if (request.accountId != authState.user.id) {
      return;
    }
    unawaited(_openNotification(request: request));
  }

  void _onAuthState({required AuthState state}) {
    switch (state) {
      case AuthAuthenticated():
        _deferInitialOpenUntilAuthenticated = false;
        final pending = _pendingOpenRequest;
        if (pending != null) {
          _pendingOpenRequest = null;
          _onNotificationOpen(request: pending);
        }
        _resumePendingAttention(alsoAnnounced: true);
      case AuthUnauthenticated() || AuthFailed():
        _deferInitialOpenUntilAuthenticated = false;
        _pendingOpenRequest = null;
        _pendingRequests.clear();
        _announcedRequests.clear();
        _attentionGenerations.clear();
        _beginAuthCleanup();
      case AuthInitial() || AuthAuthenticating():
        return;
    }
  }

  Future<void> _openNotification({required NotificationOpenRequest request}) async {
    final open = ++_opens;
    try {
      await _windowHost.show();
    } on Object catch (error, stackTrace) {
      logw("Failed to focus the desktop window for a notification open", error, stackTrace);
    }
    if (!_isNotificationOpenAllowed(request: request)) {
      return;
    }

    if (request.target case NotificationOpenSession(:final sessionId)
        when _chatService.isInFront(sessionId: sessionId)) {
      // Already in view, perhaps under its own question: opening it again
      // would close that sheet and lose the answers picked in it.
      return;
    }
    final chatProfileId = switch (request.target) {
      NotificationOpenSession(:final sessionId) => await _chatService.profileOfChat(
        sessionId: sessionId,
        bridgeId: request.bridgeId,
      ),
      NotificationOpenInboxItem() ||
      NotificationOpenInbox() ||
      NotificationOpenAgent() ||
      NotificationOpenHome() => null,
    };
    // A newer tap during the wait owns the window now.
    if (open != _opens || !_isNotificationOpenAllowed(request: request)) {
      return;
    }
    if (chatProfileId != null) {
      await _chatService.openProfile(profileId: chatProfileId);
      if (open != _opens || !_isNotificationOpenAllowed(request: request)) {
        return;
      }
      // Sesori's own chat, which lives on the home.
      _chatService.show();
      _routeDispatcher.dismissPopups();
      _routeDispatcher.replaceStack(stack: RouteStack(paths: [_routeDispatcher.homePath]));
      return;
    }
    _routeDispatcher.dismissPopups();
    openNotificationTarget(
      request: request,
      routeDispatcher: _routeDispatcher,
      routeSource: _routeSource,
      keepIfAlreadyShown: true,
    );
  }

  bool _isNotificationOpenAllowed({required NotificationOpenRequest request}) {
    if (_disposed || _logoutSuspended || _authCleanupInProgress) {
      return false;
    }
    final authState = _authSession.currentState;
    return authState is AuthAuthenticated && request.accountId == authState.user.id;
  }

  @disposeMethod
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    await _authSubscription?.cancel();
    await _notificationOpenSubscription?.cancel();
    await _windowStateSubscription?.cancel();
    await _connectionEventSubscription?.cancel();
    await _settleInFlightNotifications();
    await _preference.close();
  }
}
