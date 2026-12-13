import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/models/notification_inbox_threshold.dart";
import "../foundation/models/notification_preferences.dart";
import "../logging/logging.dart";
import "../repositories/notification_preferences_repository.dart";

enum NotificationPreferencesAccountStatus() {
  unavailable,
  available,
}

typedef _AccountOperation = ({AuthState authState, int generation, String userId});

@lazySingleton
class NotificationPreferencesService({
  required final AuthSession _authSession,
  required final NotificationPreferencesRepository _repository,
}) {
  late final BehaviorSubject<NotificationPreferencesAccountStatus> _accountStatus;
  late final StreamSubscription<AuthState> _authSubscription;

  String? _currentUserId;
  int _accountGeneration = 0;

  this {
    _currentUserId = _userIdFrom(state: _authSession.currentState);
    _accountStatus = BehaviorSubject.seeded(_statusFor(userId: _currentUserId));
    _authSubscription = _authSession.authStateStream.listen(
      // ignore: no_slop_linter/prefer_required_named_parameters, Stream callback
      (state) => _onAuthStateChanged(state: state),
      // ignore: no_slop_linter/prefer_required_named_parameters, Stream callback
      onError: (Object error, StackTrace stackTrace) => _onAuthStateError(
        error: error,
        stackTrace: stackTrace,
      ),
    );
  }

  Stream<NotificationPreferencesAccountStatus> get accountStatusStream => _accountStatus.stream;

  Future<NotificationPreferences> getAll() async {
    final operation = _captureAccount();
    final preferences = await _repository.getAll(userId: operation.userId);
    _ensureCurrent(operation: operation);
    return preferences;
  }

  Future<bool> setEnabled({required NotificationCategory category, required bool enabled}) async {
    final operation = _captureAccount();
    final confirmed = await _repository.setEnabled(
      userId: operation.userId,
      category: category,
      enabled: enabled,
    );
    _ensureCurrent(operation: operation);
    return confirmed;
  }

  Future<NotificationInboxThreshold> setInboxThreshold({required NotificationInboxThreshold threshold}) async {
    final operation = _captureAccount();
    final confirmed = await _repository.setInboxThreshold(userId: operation.userId, threshold: threshold);
    _ensureCurrent(operation: operation);
    return confirmed;
  }

  Future<bool> isEnabled({required NotificationCategory category}) async {
    final operation = _currentOperation();
    if (operation == null) return false;
    if (category == NotificationCategory.unknown) return true;

    try {
      final enabled = await _repository.isEnabled(userId: operation.userId, category: category);
      if (!_isCurrent(operation: operation)) return false;
      return enabled;
    } on Object catch (error, stackTrace) {
      if (!_isCurrent(operation: operation)) return false;
      logw(
        "Failed to load notification preferences; defaulting ${category.name} to enabled",
        error,
        stackTrace,
      );
      return true;
    }
  }

  void _onAuthStateChanged({required AuthState state}) {
    final nextUserId = _userIdFrom(state: state);
    if (nextUserId == _currentUserId) return;

    final previousUserId = _currentUserId;
    _currentUserId = nextUserId;
    _accountGeneration++;
    if (previousUserId != null) {
      _repository.clearCache(userId: previousUserId);
    }
    _accountStatus.add(_statusFor(userId: nextUserId));
  }

  void _onAuthStateError({required Object error, required StackTrace stackTrace}) {
    loge("Notification preferences auth stream failed", error, stackTrace);
  }

  _AccountOperation _captureAccount() {
    final operation = _currentOperation();
    if (operation == null) throw ApiError.notAuthenticated();
    return operation;
  }

  void _ensureCurrent({required _AccountOperation operation}) {
    if (!_isCurrent(operation: operation)) throw ApiError.notAuthenticated();
  }

  _AccountOperation? _currentOperation() {
    final authState = _authSession.currentState;
    final userId = _userIdFrom(state: authState);
    if (userId == null || userId != _currentUserId) return null;
    return (authState: authState, generation: _accountGeneration, userId: userId);
  }

  bool _isCurrent({required _AccountOperation operation}) =>
      identical(operation.authState, _authSession.currentState) &&
      operation.generation == _accountGeneration &&
      operation.userId == _currentUserId;

  static String? _userIdFrom({required AuthState state}) => switch (state) {
    AuthAuthenticated(:final user) => user.id,
    AuthInitial() || AuthUnauthenticated() || AuthAuthenticating() || AuthFailed() => null,
  };

  static NotificationPreferencesAccountStatus _statusFor({required String? userId}) => userId == null
      ? NotificationPreferencesAccountStatus.unavailable
      : NotificationPreferencesAccountStatus.available;

  @disposeMethod
  Future<void> dispose() async {
    await _authSubscription.cancel();
    await _accountStatus.close();
  }
}
