import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show bridgeVersion;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  group("AcpAgentApi.initialize", () {
    late FakeAcpProcess fake;
    late AcpStdioClient client;
    late AcpAgentApi api;

    setUp(() async {
      fake = FakeAcpProcess();
      client = AcpStdioClient(
        launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "agent", args: ["acp"]),
        processFactory: (_) async => fake,
        logTag: "acp-test",
      );
      await client.connect();
      api = AcpAgentApi(client: client);
    });

    tearDown(() async {
      await client.dispose();
      await fake.close();
    });

    Future<Map<String, dynamic>> waitForFrame(String method) async {
      for (var i = 0; i < 400; i++) {
        final matches = fake.written.where((frame) => frame["method"] == method);
        if (matches.isNotEmpty) return matches.last;
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      throw StateError("agent never wrote a '$method' frame");
    }

    Map<String, dynamic> initializeResult({required List<Map<String, dynamic>> authMethods}) => {
      "protocolVersion": 1,
      "agentCapabilities": <String, dynamic>{},
      "authMethods": authMethods,
    };

    test("initializeOnly returns auth methods without authenticating", () async {
      final initializing = api.initializeOnly(
        clientIdentity: const AcpClientIdentity(name: "fixture-client", title: "Fixture Client", version: "1.2.3"),
        formElicitation: false,
        capabilityMeta: null,
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      expect((initialize["params"] as Map)["clientInfo"], {
        "name": "fixture-client",
        "title": "Fixture Client",
        "version": "1.2.3",
      });
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"id": "oauth-personal", "name": "Log in with Google"},
          ],
        ),
      });

      final result = await initializing;

      expect(result.authMethods.single.id, "oauth-personal");
      expect(fake.written.where((frame) => frame["method"] == "authenticate"), isEmpty);
    });

    test("initializeOnly returns an unsupported negotiated version for probe policy", () async {
      final initializing = api.initializeOnly(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": {
          ...initializeResult(authMethods: const []),
          "protocolVersion": 2,
        },
      });

      expect((await initializing).protocolVersion, 2);
    });

    test("initializeWithoutAuthentication keeps advertised methods and sends no authenticate", () async {
      final initializing = api.initializeWithoutAuthentication(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"id": "device-login", "name": "Sign in with a device code"},
          ],
        ),
      });

      final result = await initializing;

      expect(result.requiresAuth, isTrue);
      expect(fake.written.where((frame) => frame["method"] == "authenticate"), isEmpty);
    });

    test("initializeWithoutAuthentication rejects an unsupported negotiated version", () async {
      final initializing = api.initializeWithoutAuthentication(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": {
          ...initializeResult(authMethods: const []),
          "protocolVersion": 2,
        },
      });

      await expectLater(initializing, throwsA(isA<StateError>()));
    });

    test("authenticate can continue an initializeOnly result", () async {
      final initializing = api.initializeOnly(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"id": "oauth-personal", "name": "Log in with Google"},
          ],
        ),
      });
      final initialized = await initializing;

      final authenticating = api.authenticate(
        initializeResult: initialized,
        authMethodId: "oauth-personal",
        authMethodAllowlist: null,
        timeout: const Duration(seconds: 5),
      );
      final authenticate = await waitForFrame("authenticate");
      expect(authenticate["params"], {"methodId": "oauth-personal"});
      fake.emit({"jsonrpc": "2.0", "id": authenticate["id"], "result": <String, dynamic>{}});

      await authenticating;
    });

    test("an unanswered authenticate is told apart from other timeouts", () async {
      await expectLater(
        api.authenticate(
          initializeResult: AcpInitializeResult.fromJson(
            initializeResult(
              authMethods: [
                {"id": "login", "name": "Login"},
              ],
            ),
          ),
          authMethodId: "login",
          authMethodAllowlist: null,
          timeout: const Duration(milliseconds: 20),
        ),
        throwsA(isA<AcpAuthenticationTimeoutException>()),
      );
    });

    test("picks the first non-terminal auth method when none is configured", () async {
      final initializing = api.initialize(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        authMethodId: null,
        authMethodAllowlist: null,
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"type": "terminal", "id": "setup", "name": "Interactive setup"},
            {"id": "provider", "name": "Configured provider"},
          ],
        ),
      });
      final authenticate = await waitForFrame("authenticate");
      expect(authenticate["params"], {"methodId": "provider"});
      fake.emit({"jsonrpc": "2.0", "id": authenticate["id"], "result": <String, dynamic>{}});
      await initializing;
    });

    test("advertised auth methods without an id still require authentication", () async {
      final initializing = api.initialize(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        authMethodId: null,
        authMethodAllowlist: null,
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"name": "Missing id"},
            {"id": "", "name": "Empty id"},
          ],
        ),
      });

      await expectLater(initializing, throwsA(isA<PluginAuthenticationRequiredException>()));
      expect(fake.written.where((frame) => frame["method"] == "authenticate"), isEmpty);
    });

    test("an allowlist selects only an advertised permitted method", () async {
      final initializing = api.initialize(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        authMethodId: null,
        authMethodAllowlist: const {"cached_token"},
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"id": "grok.com", "name": "Interactive login"},
            {"id": "cached_token", "name": "Cached token"},
          ],
        ),
      });
      final authenticate = await waitForFrame("authenticate");
      expect(authenticate["params"], {"methodId": "cached_token"});
      fake.emit({"jsonrpc": "2.0", "id": authenticate["id"], "result": <String, dynamic>{}});
      await initializing;
    });

    test("a rejected allowlisted method becomes a typed authentication failure", () async {
      final initializing = api.initialize(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        authMethodId: null,
        authMethodAllowlist: const {"cached_token"},
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"id": "cached_token", "name": "Cached token"},
          ],
        ),
      });
      final authenticate = await waitForFrame("authenticate");
      fake.emit({
        "jsonrpc": "2.0",
        "id": authenticate["id"],
        "error": {"code": -32000, "message": "Rejected"},
      });

      await expectLater(
        initializing,
        throwsA(
          isA<PluginAuthenticationRequiredException>().having(
            (error) => error.cause,
            "cause",
            isA<AcpRpcException>(),
          ),
        ),
      );
    });

    test("an allowlist rejects an interactive-only advertised list", () async {
      final initializing = api.initialize(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        authMethodId: null,
        authMethodAllowlist: const {"cached_token", "xai.api_key"},
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      expect((initialize["params"] as Map)["clientInfo"], {"name": "sesori-bridge", "version": bridgeVersion});
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"id": "grok.com", "name": "Interactive login"},
          ],
        ),
      });
      await expectLater(initializing, throwsA(isA<PluginAuthenticationRequiredException>()));
      expect(fake.written.where((frame) => frame["method"] == "authenticate"), isEmpty);
    });

    test("a terminal-only agent fails typed, naming the connection", () async {
      final initializing = api.initialize(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        authMethodId: null,
        authMethodAllowlist: null,
        timeout: const Duration(seconds: 5),
      );
      final initialize = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"type": "terminal", "id": "setup", "name": "Interactive setup"},
          ],
        ),
      });
      await expectLater(
        initializing,
        throwsA(
          isA<PluginAuthenticationRequiredException>().having(
            (error) => error.message,
            "message",
            contains("acp-test"),
          ),
        ),
      );
      expect(fake.written.where((frame) => frame["method"] == "authenticate"), isEmpty);
    });

    test("authenticate runs inside the same deadline as initialize", () async {
      const timeout = Duration(milliseconds: 600);
      final stopwatch = Stopwatch()..start();
      final initializing = api.initialize(
        clientIdentity: acpDefaultClientIdentity,
        formElicitation: false,
        capabilityMeta: null,
        authMethodId: "login",
        authMethodAllowlist: null,
        timeout: timeout,
      );
      final initialize = await waitForFrame("initialize");
      // Spend half the budget before answering, then never answer authenticate:
      // the handshake must give up at ~the original deadline, not a full
      // timeout after the initialize reply.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      fake.emit({
        "jsonrpc": "2.0",
        "id": initialize["id"],
        "result": initializeResult(
          authMethods: [
            {"id": "login", "name": "Login"},
          ],
        ),
      });
      await waitForFrame("authenticate");
      await expectLater(initializing, throwsA(isA<TimeoutException>()));
      expect(
        stopwatch.elapsed,
        lessThan(const Duration(milliseconds: 850)),
        reason: "a fresh per-request timeout would let authenticate run until ~900 ms",
      );
    });
  });
}
