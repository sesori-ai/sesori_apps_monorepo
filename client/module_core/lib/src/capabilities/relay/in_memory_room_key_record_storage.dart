import "room_key_record_storage.dart";

/// Records that live as long as one connection, for reads that must leave the
/// app's stored records untouched. It starts empty, so such a connection
/// never resumes.
class InMemoryRoomKeyRecordStorage() implements RoomKeyRecordStorage {
  final Map<String, RoomKeyRecord> _records = {};

  @override
  Future<RoomKeyRecord?> read({required String bridgeId}) async => _records[bridgeId];

  @override
  Future<void> write({required RoomKeyRecord record}) async => _records[record.bridgeId] = record;

  @override
  Future<void> clear() async => _records.clear();
}
