import "dart:convert";
import "dart:io";

import "package:codex_plugin/codex_plugin.dart";
import "package:codex_plugin/src/runtime/codex_runtime_policy.dart";
import "package:test/test.dart";

void main() {
  test("the app-server connection always connects directly", () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      socket.listen((frame) {
        final message = jsonDecode(frame as String) as Map<String, dynamic>;
        final id = message["id"];
        if (id != null) {
          socket.add(
            jsonEncode({
              "id": id,
              "result": {"userAgent": "codex"},
            }),
          );
        }
      });
    });

    await HttpOverrides.runZoned(
      () async {
        final client = CodexAppServerClient(
          serverUrl: "ws://127.0.0.1:${server.port}",
          onDisconnected: null,
          channelFactory: codexChannelFactory(connectionKey: "test-key"),
        );
        addTearDown(client.dispose);
        await client.connect();
      },
      // Nothing listens there.
      findProxyFromEnvironment: (_, _) => "PROXY 127.0.0.1:1",
    );
  });
}
