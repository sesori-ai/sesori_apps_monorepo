import "dart:async";
import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/api/first_session_milestone_storage.dart";
import "package:sesori_bridge/src/api/models/record_first_session_request.dart";
import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/auth/bridge_id_provider.dart";
import "package:sesori_bridge/src/foundation/abortable_request.dart";
import "package:test/test.dart";

/// First-session milestone markers in a folder of the test's own, removed
/// after it.
FirstSessionMilestoneStorage temporaryFirstSessionMilestoneStorage() {
  final directory = Directory.systemTemp.createTempSync("sesori-first-session-");
  addTearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });
  return FirstSessionMilestoneStorage(directoryPath: directory.path);
}

/// Markers in memory, so a test sees them written once the event queue drains.
class MemoryFirstSessionMilestoneStorage() implements FirstSessionMilestoneStorage {
  final Set<String> _keys = {};

  @override
  Future<bool> markerExists({required String key}) async => _keys.contains(key);

  @override
  Future<void> writeMarker({required String key}) async => _keys.add(key);
}

/// Records the first-session requests it gets; fails with [failure] or waits
/// for [pending] when set.
class FakeFirstSessionServerApi() implements SesoriServerApi {
  final List<RecordFirstSessionRequest> requests = [];
  Object? failure;
  Completer<void>? pending;

  @override
  Future<void> recordFirstSession({
    required RecordFirstSessionRequest request,
    required AbortSignal abortSignal,
  }) async {
    requests.add(request);
    if (pending case final pending?) await pending.future;
    if (failure case final failure?) throw failure;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(invocation.memberName.toString());
}

class const FixedBridgeIdProvider(@override final String? bridgeId) implements BridgeIdProvider;

/// An unsigned JWT whose only claim is [userId].
String unsignedJwt({required String userId}) {
  String encode(Map<String, Object> json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll("=", "");
  return "${encode({"alg": "none"})}.${encode({"userId": userId})}.signature";
}
