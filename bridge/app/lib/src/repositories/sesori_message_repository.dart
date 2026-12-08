import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriMessageDirection, jsonDecodeMap;

import "../api/database/daos/sesori_tool_record_dao.dart";
import "../api/database/database.dart";
import "models/sesori_message.dart";
import "models/sesori_tool_group_ids.dart";
import "random_hex_id.dart";

/// The messages between each agent and its orchestrator, kept as records of
/// the agent's session, so they go with it. Each conversation keeps its
/// newest [maxMessages].
class SesoriMessageRepository({required final SesoriToolRecordDao _dao, required final Clock _clock}) {
  static const int maxMessages = 200;

  /// The records' group in `sesori_tool_session_records`: the tools'.
  static final String _groupId = SesoriToolGroupIds.messages.value;

  static final Random _secureRandom = Random.secure();

  /// Stores a new, unsent message in the conversation of the agent whose
  /// session is [agentSessionId], dropping the oldest beyond [maxMessages].
  Future<SesoriMessage> add({
    required String agentSessionId,
    required SesoriMessageDirection direction,
    required String text,
  }) async {
    final message = SesoriMessage(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "msg-", byteLength: 8),
      direction: direction,
      text: text,
      createdAt: _now(),
      sentAt: null,
    );
    await _put(agentSessionId: agentSessionId, message: message);
    final messages = await messagesOf(agentSessionId: agentSessionId);
    for (final old in messages.take(max(0, messages.length - maxMessages))) {
      await _dao.deleteSessionRecord(groupId: _groupId, sessionId: agentSessionId, recordKey: old.id);
    }
    return message;
  }

  /// The conversation of the agent whose session is [agentSessionId], oldest
  /// first.
  Future<List<SesoriMessage>> messagesOf({required String agentSessionId}) async {
    final rows = await _dao.listRecordsOfSession(groupId: _groupId, sessionId: agentSessionId);
    return _oldestFirst([for (final row in rows) _fromJson(id: row.recordKey, json: jsonDecodeMap(row.valueJson))]);
  }

  /// The messages going [direction] in [agentSessionId]'s conversation that
  /// are not sent yet, oldest first.
  Future<List<SesoriMessage>> unsent({
    required String agentSessionId,
    required SesoriMessageDirection direction,
  }) async => [
    for (final message in await messagesOf(agentSessionId: agentSessionId))
      if (message.direction == direction && message.sentAt == null) message,
  ];

  /// The directions each agent session has unsent messages in.
  Future<Map<String, Set<SesoriMessageDirection>>> unsentDirectionsBySession() async {
    final waiting = <String, Set<SesoriMessageDirection>>{};
    for (final row in await _dao.listSessionRecords(groupId: _groupId)) {
      final message = _fromJson(id: row.recordKey, json: jsonDecodeMap(row.valueJson));
      if (message.sentAt == null) (waiting[row.sessionId] ??= {}).add(message.direction);
    }
    return waiting;
  }

  /// Records that [messages] of [agentSessionId]'s conversation reached
  /// their recipient now.
  Future<void> markSent({required String agentSessionId, required List<SesoriMessage> messages}) async {
    final sentAt = _now();
    for (final message in messages) {
      await _put(
        agentSessionId: agentSessionId,
        message: SesoriMessage(
          id: message.id,
          direction: message.direction,
          text: message.text,
          createdAt: message.createdAt,
          sentAt: sentAt,
        ),
      );
    }
  }

  Future<void> _put({required String agentSessionId, required SesoriMessage message}) async {
    await _dao.upsertSessionRecord(
      row: SesoriToolSessionRecordDto(
        groupId: _groupId,
        sessionId: agentSessionId,
        recordKey: message.id,
        valueJson: jsonEncode({
          "direction": message.direction.name,
          "text": message.text,
          "createdAt": message.createdAt.millisecondsSinceEpoch,
          "sentAt": message.sentAt?.millisecondsSinceEpoch,
        }),
        updatedAt: _clock.now().millisecondsSinceEpoch,
      ),
    );
  }

  DateTime _now() => DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true);

  static SesoriMessage _fromJson({required String id, required Map<String, Object?> json}) => switch (json) {
    {"direction": final String direction, "text": final String text, "createdAt": final int createdAt} => SesoriMessage(
      id: id,
      direction: SesoriMessageDirection.values.byName(direction),
      text: text,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt, isUtc: true),
      sentAt: switch (json["sentAt"]) {
        final int sentAt => DateTime.fromMillisecondsSinceEpoch(sentAt, isUtc: true),
        _ => null,
      },
    ),
    _ => throw FormatException("Message record $id is not a message"),
  };

  static List<SesoriMessage> _oldestFirst(List<SesoriMessage> messages) => messages
    ..sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
}
