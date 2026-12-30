import "dart:convert";

import "package:freezed_annotation/freezed_annotation.dart";
import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/persistence/persistence_keys.dart";
import "../../foundation/persistence/storage_error_description.dart";
import "../../logging/logging.dart";

part "queued_message_storage.freezed.dart";
part "queued_message_storage.g.dart";

/// Every message sent that its computer does not have, oldest first, by session
/// id.
@Freezed(fromJson: true, toJson: true)
sealed class StoredQueuedMessages with _$StoredQueuedMessages {
  const factory({required Map<String, List<StoredQueuedMessage>> sessions}) = _StoredQueuedMessages;

  factory fromJson(Map<String, dynamic> json) => _$StoredQueuedMessagesFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class StoredQueuedMessage with _$StoredQueuedMessage {
  const factory({
    required String promptId,
    required String text,
    required bool dictated,
    required String? command,
    required CommandSource? commandSource,
    required String? agent,
    required AgentModel? agentModel,
    required bool fastMode,

    /// How many attachments it was sent with. They are not stored.
    required int attachmentCount,

    /// When the user pressed Send, in epoch milliseconds.
    required int queuedAt,

    /// When it first left the app, in epoch milliseconds; null while it never
    /// did.
    required int? firstSentAt,

    /// Whether the bridge accepted it before its harness stopped working and
    /// dropped it.
    // COMPATIBILITY 2026-12-30 (v2.0.2): Lists stored by older apps lack it.
    // Require it once no install can upgrade from one of those directly.
    @Default(false) bool accepted,

    /// Whether the bridge was asked to drop it and gave no clear answer.
    // COMPATIBILITY 2026-12-30 (v2.0.2): Lists stored by older apps lack it.
    // Require it once no install can upgrade from one of those directly.
    @Default(false) bool removalUnclear,
  }) = _StoredQueuedMessage;

  factory fromJson(Map<String, dynamic> json) => _$StoredQueuedMessageFromJson(json);
}

/// The messages of [StoredQueuedMessages], held in memory for synchronous
/// access and stored after every change.
///
/// Like [ComposerDraftStorage], it never logs the user's words.
@lazySingleton
class QueuedMessageStorage({required final PersisterRepository _persister}) {
  final Map<String, List<StoredQueuedMessage>> _sessions = {};
  Future<void> _lastWrite = Future<void>.value();

  /// Reads the stored messages, once at launch and before a chat opens.
  Future<void> load() async {
    try {
      final value = await _persister.readString(key: StringPreferenceKey.queuedMessages);
      if (value == null) return;
      _sessions.addAll(StoredQueuedMessages.fromJson(jsonDecodeMap(value)).sessions);
    } on Object catch (error, stackTrace) {
      loge("Failed to read the queued messages: ${describeStorageError(error: error)}", null, stackTrace);
    }
  }

  List<StoredQueuedMessage> read({required String sessionId}) => _sessions[sessionId] ?? const [];

  /// Replaces a session's messages. Returns whether that reached the device.
  Future<bool> write({required String sessionId, required List<StoredQueuedMessage> messages}) {
    if (messages.isEmpty) {
      _sessions.remove(sessionId);
    } else {
      _sessions[sessionId] = messages;
    }
    return _store();
  }

  Future<bool> clearAll() {
    _sessions.clear();
    return _store();
  }

  /// Writes run one at a time and each stores the messages as they are when it
  /// starts, so an older state never lands after a newer one.
  Future<bool> _store() {
    final write = _lastWrite.then((_) => _writeCurrent());
    _lastWrite = write;
    return write;
  }

  Future<bool> _writeCurrent() async {
    try {
      if (_sessions.isEmpty) {
        await _persister.deleteString(key: StringPreferenceKey.queuedMessages);
      } else {
        await _persister.writeString(
          key: StringPreferenceKey.queuedMessages,
          value: jsonEncode(StoredQueuedMessages(sessions: _sessions).toJson()),
        );
      }
      return true;
    } on Object catch (error, stackTrace) {
      loge("Failed to store the queued messages: ${describeStorageError(error: error)}", null, stackTrace);
      return false;
    }
  }
}
