import "package:acp_plugin/acp_testing.dart";
import "package:test/test.dart";

import "../fixtures/muse_serve_fixtures.dart";

/// Plays `muse serve` over a [FakeAcpProcess]: waits for the frames the
/// client writes and answers them.
class MuseServePeer() {
  final FakeAcpProcess process = FakeAcpProcess();
  final Set<Map<String, dynamic>> _taken = {};

  /// The next not yet taken frame for [method].
  Future<Map<String, dynamic>> next({required String method}) async {
    for (var i = 0; i < 100; i++) {
      for (final frame in process.written) {
        if (frame["method"] == method && !_taken.contains(frame)) {
          _taken.add(frame);
          return frame;
        }
      }
      await pumpEventQueue(times: 2);
    }
    throw StateError("the client never sent $method");
  }

  /// Answers the next [method] request with [result] and returns its params.
  Future<Map<String, dynamic>> answer({required String method, required Object? result}) async {
    final frame = await next(method: method);
    process.emit({"jsonrpc": "2.0", "id": frame["id"], "result": result});
    return frame["params"] as Map<String, dynamic>? ?? const {};
  }

  void notify({required String method, required Map<String, dynamic> params}) =>
      process.emit({"jsonrpc": "2.0", "method": method, "params": params});

  /// The `initialize` handshake, through the client's `initialized`.
  Future<Map<String, dynamic>> initialize() async {
    final params = await answer(method: "initialize", result: initializeResult());
    await next(method: "initialized");
    return params;
  }

  List<String> get methods => [for (final frame in process.written) ?frame["method"] as String?];
}
