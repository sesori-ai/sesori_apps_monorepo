import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

void main() {
  test("reaches this computer directly and other addresses through the environment's proxy", () async {
    final reached = <String>[];
    Future<HttpServer> listen({required String name}) async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        reached.add(name);
        await request.response.close();
      });
      return server;
    }

    final target = await listen(name: "target");
    final proxy = await listen(name: "proxy");

    await HttpOverrides.runZoned(
      () async {
        final client = createLoopbackDirectHttpClient();
        addTearDown(() => client.close(force: true));
        for (final url in [
          "http://127.0.0.1:${target.port}/",
          "http://localhost:${target.port}/",
          "http://elsewhere.invalid/",
        ]) {
          final response = await (await client.getUrl(Uri.parse(url))).close();
          await response.drain<void>();
        }
      },
      findProxyFromEnvironment: (_, _) => "PROXY 127.0.0.1:${proxy.port}",
    );

    expect(reached, ["target", "target", "proxy"]);
  });

  test("knows the names of this computer", () {
    for (final host in ["localhost", "127.0.0.1", "127.0.0.2", "::1"]) {
      expect(isLoopbackHost(host: host), isTrue, reason: host);
    }
    for (final host in ["example.com", "localhost.example.com", "10.0.0.1", ""]) {
      expect(isLoopbackHost(host: host), isFalse, reason: host);
    }
  });
}
