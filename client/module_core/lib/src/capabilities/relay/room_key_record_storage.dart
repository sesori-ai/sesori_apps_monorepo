import "dart:convert";

import "package:collection/collection.dart";
import "package:freezed_annotation/freezed_annotation.dart";
import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/persistence/persistence_keys.dart";
import "../../logging/logging.dart";

part "room_key_record_storage.freezed.dart";
part "room_key_record_storage.g.dart";

/// The room key of one bridge, stored only after a verified v2 `ready`. It is
/// also the app's pin for that bridge: while it exists, the app never accepts
/// an unsigned `ready` from that bridge.
@Freezed(fromJson: true, toJson: true)
sealed class RoomKeyRecord with _$RoomKeyRecord {
  const factory({
    required String bridgeId,

    /// The bridge's Ed25519 identity key I_b that signed the `ready`.
    required String identityKey,

    /// The room key, base64url as the bridge sent it.
    required String roomKey,
  }) = _RoomKeyRecord;

  factory fromJson(Map<String, dynamic> json) => _$RoomKeyRecordFromJson(json);
}

/// The stored shape: every bridge's record under one secure-storage key,
/// because secure storage cannot list its keys.
@Freezed(fromJson: true, toJson: true)
sealed class RoomKeyRecordList with _$RoomKeyRecordList {
  const factory({required List<RoomKeyRecord> records}) = _RoomKeyRecordList;

  factory fromJson(Map<String, dynamic> json) => _$RoomKeyRecordListFromJson(json);
}

/// Persists one [RoomKeyRecord] per bridge in secure storage. Reads throw when
/// storage fails, so a failed read is never mistaken for "no pin". Writes and
/// clears run in call order, so a write queued before a logout's [clear] can't
/// land after it.
@lazySingleton
class RoomKeyRecordStorage({required final SecureStorageRepository _storage}) {
  late final Future<void> _legacyKeyDeleted = _deleteLegacyKey();
  Future<void> _lastMutation = Future<void>.value();

  /// The record for [bridgeId], or `null` when the app has none.
  Future<RoomKeyRecord?> read({required String bridgeId}) async {
    final records = await _readAll();
    return records.firstWhereOrNull((record) => record.bridgeId == bridgeId);
  }

  /// Stores [record], replacing the bridge's previous one.
  Future<void> write({required RoomKeyRecord record}) => _inOrder(
    mutation: () async {
      final others = (await _readAll()).where((stored) => stored.bridgeId != record.bridgeId);
      final list = RoomKeyRecordList(records: [...others, record]);
      await _storage.write(key: CoreSecretKey.relayRoomKeyRecords, value: jsonEncode(list.toJson()));
    },
  );

  /// Deletes every record, at logout.
  Future<void> clear() => _inOrder(mutation: () => _storage.delete(key: CoreSecretKey.relayRoomKeyRecords));

  Future<void> _inOrder({required Future<void> Function() mutation}) {
    final result = _lastMutation.then((_) => mutation());
    // The caller gets [result]'s failure; the queue only waits for its end.
    _lastMutation = result.catchError((Object _) {});
    return result;
  }

  Future<List<RoomKeyRecord>> _readAll() async {
    await _legacyKeyDeleted;
    final encoded = await _storage.read(key: CoreSecretKey.relayRoomKeyRecords);
    if (encoded == null) return const [];
    return RoomKeyRecordList.fromJson(jsonDecodeMap(encoded)).records;
  }

  Future<void> _deleteLegacyKey() async {
    try {
      await _storage.delete(key: CoreSecretKey.relayRoomKey);
    } on Object catch (error, stackTrace) {
      logw("Failed to delete the legacy relay room key", error, stackTrace);
    }
  }
}
