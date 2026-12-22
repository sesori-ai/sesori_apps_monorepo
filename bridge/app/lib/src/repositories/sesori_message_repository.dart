import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriMessageDirection, jsonDecodeMap;

import "../api/database/daos/sesori_tool_record_dao.dart";
import "../api/database/database.dart";
import "models/sesori_message.dart";
import "models/sesori_tool_group_ids.dart";
import "models/undelivered_messages.dart";
import "random_hex_id.dart";

/// The messages between each agent and its orchestrator, kept as records of
/// the agent's session, so they go with it. Each conversation keeps its
/// newest [maxMessages] sent messages, and every message still waiting.
class SesoriMessageRepository({required final SesoriToolRecordDao _dao, required final Clock _clock}) {
  static const int maxMessages = 200;

  /// How long a message may wait before it counts as undelivered: a few
  /// seconds are normal while its recipient works.
  static const Duration _undeliveredAfter = Duration(minutes: 1);

  /// The records' group in `sesori_tool_session_records`: the tools'.
  static final String _groupId = SesoriToolGroupIds.messages.value;

  static final Random _secureRandom = Random.secure();

  /// Stores a new, unsent message in the conversation of the agent whose
  /// session is [agentSessionId], dropping the oldest sent ones beyond
  /// [maxMessages].
  Future<SesoriMessage> add({
    required String agentSessionId,
    required SesoriMessageDirection direction,
    required String text,
  }) async {
    // Strictly after the conversation's newest message, so the stored order
    // is the order they came in, which deliveries keep across restarts.
    // ponytail: two adds racing in one conversation can still tie; serialise
    // them if that ever shows.
    final now = _now();
    final newest = (await messagesOf(agentSessionId: agentSessionId)).lastOrNull?.createdAt;
    final message = SesoriMessage(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "msg-", byteLength: 8),
      direction: direction,
      text: text,
      createdAt: newest == null || now.isAfter(newest) ? now : newest.add(const Duration(milliseconds: 1)),
      sentAt: null,
    );
    await _put(agentSessionId: agentSessionId, message: message);
    final messages = await messagesOf(agentSessionId: agentSessionId);
    // A waiting message is never dropped: a paused agent gets every one.
    final sent = [
      for (final message in messages)
        if (message.sentAt != null) message,
    ];
    for (final old in sent.take(max(0, messages.length - maxMessages))) {
      await _dao.deleteSessionRecord(groupId: _groupId, sessionId: agentSessionId, recordKey: old.id);
    }
    return message;
  }

  /// The conversation of the agent whose session is [agentSessionId], oldest
  /// first.
  Future<List<SesoriMessage>> messagesOf({required String agentSessionId}) async {
    final rows = await _dao.listRecordsOfSession(groupId: _groupId, sessionId: agentSessionId);
    return _oldestFirst([for (final row in rows) SesoriMessage.fromJson(jsonDecodeMap(row.valueJson))]);
  }

  /// The message [messageId] of any conversation, or null once it is dropped.
  Future<SesoriMessage?> messageById({required String messageId}) async {
    final row = await _dao.findSessionRecordByKey(groupId: _groupId, recordKey: messageId);
    return row == null ? null : SesoriMessage.fromJson(jsonDecodeMap(row.valueJson));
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

  /// The [unsent] messages that have waited longer than a minute, or null when
  /// there are none.
  Future<UndeliveredMessages?> undelivered({
    required String agentSessionId,
    required SesoriMessageDirection direction,
  }) async {
    final unsentMessages = await unsent(agentSessionId: agentSessionId, direction: direction);
    final now = _now();
    final overdue = [
      for (final message in unsentMessages)
        if (now.difference(message.createdAt) > _undeliveredAfter) message,
    ];
    return overdue.isEmpty ? null : UndeliveredMessages(count: overdue.length, oldestAt: overdue.first.createdAt);
  }

  /// The directions each agent session has unsent messages in.
  Future<Map<String, Set<SesoriMessageDirection>>> unsentDirectionsBySession() async {
    final waiting = <String, Set<SesoriMessageDirection>>{};
    for (final row in await _dao.listSessionRecords(groupId: _groupId)) {
      final message = SesoriMessage.fromJson(jsonDecodeMap(row.valueJson));
      if (message.sentAt == null) (waiting[row.sessionId] ??= {}).add(message.direction);
    }
    return waiting;
  }

  /// Records that [messages] reached their recipient now, in the
  /// conversation each lives in now: its agent may have moved to another
  /// session since the messages were read. One dropped meanwhile stays gone.
  Future<void> markSent({required List<SesoriMessage> messages}) async {
    final sentAt = _now();
    for (final message in messages) {
      final row = await _dao.findSessionRecordByKey(groupId: _groupId, recordKey: message.id);
      if (row == null) continue;
      await _put(
        agentSessionId: row.sessionId,
        message: message.copyWith(sentAt: sentAt),
      );
    }
  }

  Future<void> _put({required String agentSessionId, required SesoriMessage message}) async {
    await _dao.upsertSessionRecord(
      row: SesoriToolSessionRecordDto(
        groupId: _groupId,
        sessionId: agentSessionId,
        recordKey: message.id,
        valueJson: jsonEncode(message.toJson()),
        updatedAt: _clock.now().millisecondsSinceEpoch,
      ),
    );
  }

  DateTime _now() => DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true);

  static List<SesoriMessage> _oldestFirst(List<SesoriMessage> messages) => messages
    ..sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
}
