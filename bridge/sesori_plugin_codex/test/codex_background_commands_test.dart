import "package:codex_plugin/src/api/codex_app_server_api.dart";
import "package:codex_plugin/src/codex_app_server_client.dart";
import "package:codex_plugin/src/models/codex_background_terminals.dart";
import "package:codex_plugin/src/repositories/codex_thread_repository.dart";
import "package:test/test.dart";

void main() {
  test("reads the text of each background command", () async {
    final repository = _repository(
      answer: const {
        "data": [
          {"itemId": "i-1", "processId": "p-1", "command": "npm run dev", "cwd": "/repo"},
          {"itemId": "i-2", "processId": "p-2"},
        ],
        "nextCursor": null,
      },
    );

    expect(await repository.backgroundCommands(threadId: "t-1"), ["npm run dev", null]);
    expect(await repository.backgroundTerminals(threadId: "t-1"), CodexBackgroundTerminals.running);
  });

  test("a Codex without the list can't tell, and an unloaded thread runs nothing", () async {
    final old = _repository(answer: _error(code: -32601, message: "method not found"));
    expect(await old.backgroundCommands(threadId: "t-1"), isNull);
    expect(await old.backgroundTerminals(threadId: "t-1"), CodexBackgroundTerminals.unsupported);

    final unloaded = _repository(answer: _error(code: -32600, message: "thread not found: t-1"));
    expect(await unloaded.backgroundCommands(threadId: "t-1"), isEmpty);
  });
}

CodexRpcException _error({required int code, required String message}) =>
    CodexRpcException(method: "thread/backgroundTerminals/list", code: code, message: message, data: null);

CodexThreadRepository _repository({required Object answer}) => CodexThreadRepository(
  appServerApi: CodexAppServerApi(client: _Transport(answer: answer)),
  codexVersion: null,
);

class _Transport({required final Object _answer}) implements CodexAppServerTransport {
  @override
  Stream<CodexServerNotification> get notifications => const Stream.empty();

  @override
  Future<Object?> request({
    required String method,
    required Object? params,
    required Duration timeout,
  }) async {
    if (_answer case final Exception error) throw error;
    return _answer;
  }
}
