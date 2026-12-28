import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/notification_preferences_api.dart";
import "../api/storage/notification_preferences_device_id_storage.dart";
import "../foundation/models/notification_inbox_threshold.dart";
import "../foundation/models/notification_preferences.dart";

const _foregroundPreferenceReadDeadline = Duration(seconds: 2);
const _settingsPreferenceReadDeadline = Duration(seconds: 10);

@lazySingleton
class NotificationPreferencesRepository({
  required final NotificationPreferencesApi _api,
  required final NotificationPreferencesDeviceIdStorage _deviceIdStorage,
}) {
  final Map<String, NotificationPreferences> _cachedPreferences = {};
  final Map<String, Future<NotificationPreferences>> _activeFetches = {};
  final Map<String, int> _cacheGenerations = {};
  final Map<String, int> _fetchSequences = {};
  // Keyed by user and by the setting being written: a category, or null for
  // the inbox threshold. Writes to one setting run in order.
  final Map<(String, NotificationCategory?), Future<void>> _updateTails = {};

  Future<bool> isEnabled({required String userId, required NotificationCategory category}) async {
    // The auth server already filtered an inbox push by the device's threshold.
    if (category == NotificationCategory.unknown || category == NotificationCategory.sesoriInbox) return true;

    final cached = _cachedPreferences[userId];
    if (cached != null) return _cachedPreference(preferences: cached, category: category);

    final preferences = await _fetchWithDeadline(
      userId: userId,
      deadline: _foregroundPreferenceReadDeadline,
    );
    return _cachedPreference(preferences: preferences, category: category);
  }

  Future<bool> setEnabled({
    required String userId,
    required NotificationCategory category,
    required bool enabled,
  }) async {
    final request = _patchRequest(category: category, enabled: enabled);
    return await _inOrder(
      userId: userId,
      category: category,
      update: (cacheGeneration) async {
        final record = await _update(userId: userId, request: request, cacheGeneration: cacheGeneration);
        final confirmed = _preferenceFrom(notifications: record.notifications, category: category);
        _updateCache(
          userId: userId,
          change: (latest) => latest.copyWith(toggles: Map.unmodifiable({...latest.toggles, category: confirmed})),
        );
        return confirmed;
      },
    );
  }

  Future<NotificationInboxThreshold> setInboxThreshold({
    required String userId,
    required NotificationInboxThreshold threshold,
  }) async {
    if (threshold == NotificationInboxThreshold.unknown) {
      throw ArgumentError.value(threshold, "threshold", "Unsupported inbox threshold");
    }
    return await _inOrder(
      userId: userId,
      category: null,
      update: (cacheGeneration) async {
        final record = await _update(
          userId: userId,
          request: NotificationPreferencePatchApiRequest.inboxThreshold(threshold: threshold),
          cacheGeneration: cacheGeneration,
        );
        final confirmed = record.notifications.inboxThreshold;
        _updateCache(
          userId: userId,
          change: (latest) => latest.copyWith(inboxThreshold: confirmed),
        );
        return confirmed;
      },
    );
  }

  /// Runs [update] after every earlier write to the same setting for
  /// [userId] has finished, so the last choice is the one the server keeps.
  Future<T> _inOrder<T>({
    required String userId,
    required NotificationCategory? category,
    required Future<T> Function(int cacheGeneration) update,
  }) async {
    final updateKey = (userId, category);
    final precedingUpdate = _updateTails[updateKey];
    final turn = Completer<void>();
    final turnFuture = turn.future;
    _updateTails[updateKey] = turnFuture;
    final cacheGeneration = _cacheGeneration(userId: userId);

    if (precedingUpdate != null) {
      await precedingUpdate;
    }
    try {
      _ensureCacheGeneration(userId: userId, expected: cacheGeneration);
      return await update(cacheGeneration);
    } finally {
      turn.complete();
      if (identical(_updateTails[updateKey], turnFuture)) {
        final _ = _updateTails.remove(updateKey);
      }
    }
  }

  Future<NotificationPreferencesApiRecord> _update({
    required String userId,
    required NotificationPreferencePatchApiRequest request,
    required int cacheGeneration,
  }) async {
    if (_cachedPreferences[userId] == null) {
      await _fetch(userId: userId);
    }
    _ensureCacheGeneration(userId: userId, expected: cacheGeneration);
    if (_cachedPreferences[userId] == null) throw ApiError.notAuthenticated();

    final deviceId = await _deviceIdStorage.getOrCreate();
    _ensureCacheGeneration(userId: userId, expected: cacheGeneration);
    final record = await _api.updatePreference(userId: userId, deviceId: deviceId, request: request);
    _ensureCacheGeneration(userId: userId, expected: cacheGeneration);
    _validateDeviceId(record: record, expected: deviceId);
    return record;
  }

  /// Applies only the confirmed setting, so a write still in flight for
  /// another setting is not overwritten by this response.
  void _updateCache({
    required String userId,
    required NotificationPreferences Function(NotificationPreferences latest) change,
  }) {
    final latest = _cachedPreferences[userId];
    if (latest == null) throw ApiError.notAuthenticated();
    _cachedPreferences[userId] = change(latest);
  }

  Future<NotificationPreferences> getAll({required String userId}) => _fetchWithDeadline(
    userId: userId,
    deadline: _settingsPreferenceReadDeadline,
  );

  Future<NotificationPreferences> _fetchWithDeadline({
    required String userId,
    required Duration deadline,
  }) async {
    final fetch = _fetch(userId: userId);
    try {
      return await fetch.timeout(deadline);
    } on TimeoutException {
      if (identical(_activeFetches[userId], fetch)) {
        final _ = _activeFetches.remove(userId);
      }
      rethrow;
    }
  }

  Future<NotificationPreferences> _fetch({required String userId}) {
    final activeFetch = _activeFetches[userId];
    if (activeFetch != null) return activeFetch;

    final cacheGeneration = _cacheGeneration(userId: userId);
    final cachedAtStart = _cachedPreferences[userId];
    final fetchSequence = (_fetchSequences[userId] ?? 0) + 1;
    _fetchSequences[userId] = fetchSequence;
    late final Future<NotificationPreferences> operation;
    operation =
        _fetchAndCache(
          userId: userId,
          cacheGeneration: cacheGeneration,
          cachedAtStart: cachedAtStart,
          fetchSequence: fetchSequence,
        ).whenComplete(() {
          if (identical(_activeFetches[userId], operation)) {
            _activeFetches.remove(userId);
          }
        });
    _activeFetches[userId] = operation;
    return operation;
  }

  Future<NotificationPreferences> _fetchAndCache({
    required String userId,
    required int cacheGeneration,
    required NotificationPreferences? cachedAtStart,
    required int fetchSequence,
  }) async {
    final deviceId = await _deviceIdStorage.getOrCreate();
    _ensureCacheGeneration(userId: userId, expected: cacheGeneration);
    final record = await _api.getPreferences(userId: userId, deviceId: deviceId);
    _ensureCacheGeneration(userId: userId, expected: cacheGeneration);
    _validateDeviceId(record: record, expected: deviceId);

    final preferences = _preferencesFrom(notifications: record.notifications);
    final latest = _cachedPreferences[userId];
    if (_fetchSequences[userId] != fetchSequence || !identical(latest, cachedAtStart)) {
      return latest ?? preferences;
    }
    _cachedPreferences[userId] = preferences;
    return preferences;
  }

  void clearCache({required String userId}) {
    _cachedPreferences.remove(userId);
    _activeFetches.remove(userId);
    _cacheGenerations[userId] = _cacheGeneration(userId: userId) + 1;
    _fetchSequences.remove(userId);
  }

  int _cacheGeneration({required String userId}) => _cacheGenerations[userId] ?? 0;

  void _ensureCacheGeneration({required String userId, required int expected}) {
    if (_cacheGeneration(userId: userId) != expected) throw ApiError.notAuthenticated();
  }

  void _validateDeviceId({required NotificationPreferencesApiRecord record, required String expected}) {
    if (record.deviceId != expected) {
      throw FormatException(
        "Notification preferences response device ID ${record.deviceId} did not match requested device ID $expected",
      );
    }
  }

  bool _cachedPreference({
    required NotificationPreferences preferences,
    required NotificationCategory category,
  }) {
    final enabled = preferences.toggles[category];
    if (enabled == null) {
      throw const FormatException("Notification preference missing from cache");
    }
    return enabled;
  }

  NotificationPreferences _preferencesFrom({
    required NotificationPreferencesApiNotifications notifications,
  }) => NotificationPreferences(
    toggles: Map.unmodifiable({
      NotificationCategory.aiInteraction: notifications.aiInteraction,
      NotificationCategory.connectionStatus: notifications.connectionStatus,
      NotificationCategory.systemUpdate: notifications.systemUpdate,
      NotificationCategory.agentRequested: notifications.agentRequested,
      NotificationCategory.agentUrgent: notifications.agentUrgent,
    }),
    inboxThreshold: notifications.inboxThreshold,
  );

  bool _preferenceFrom({
    required NotificationPreferencesApiNotifications notifications,
    required NotificationCategory category,
  }) => switch (category) {
    NotificationCategory.aiInteraction => notifications.aiInteraction,
    NotificationCategory.connectionStatus => notifications.connectionStatus,
    NotificationCategory.systemUpdate => notifications.systemUpdate,
    NotificationCategory.agentRequested => notifications.agentRequested,
    NotificationCategory.agentUrgent => notifications.agentUrgent,
    NotificationCategory.sesoriInbox || NotificationCategory.unknown => throw ArgumentError.value(
      category,
      "category",
      "Unsupported notification category",
    ),
  };

  NotificationPreferencePatchApiRequest _patchRequest({
    required NotificationCategory category,
    required bool enabled,
  }) => switch (category) {
    NotificationCategory.aiInteraction => NotificationPreferencePatchApiRequest.aiInteraction(enabled: enabled),
    NotificationCategory.connectionStatus => NotificationPreferencePatchApiRequest.connectionStatus(enabled: enabled),
    NotificationCategory.systemUpdate => NotificationPreferencePatchApiRequest.systemUpdate(enabled: enabled),
    NotificationCategory.agentRequested => NotificationPreferencePatchApiRequest.agentRequested(enabled: enabled),
    NotificationCategory.agentUrgent => NotificationPreferencePatchApiRequest.agentUrgent(enabled: enabled),
    NotificationCategory.sesoriInbox || NotificationCategory.unknown => throw ArgumentError.value(
      category,
      "category",
      "Unsupported notification category",
    ),
  };
}
