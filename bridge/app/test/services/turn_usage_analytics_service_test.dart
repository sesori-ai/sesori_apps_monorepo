import "dart:async";
import "dart:convert";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart" show AcpStdioClient;
import "package:grok_plugin/src/api/grok_acp_api.dart";
import "package:grok_plugin/src/api/models/grok_protocol_dto.dart";
import "package:grok_plugin/src/repositories/grok_turn_usage_repository.dart";
import "package:grok_plugin/src/services/grok_turn_usage_service.dart";
import "package:grok_plugin/src/trackers/grok_turn_usage_tracker.dart";
import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/auth/token_refresher.dart";
import "package:sesori_bridge/src/repositories/product_analytics_repository.dart";
import "package:sesori_bridge/src/runtime/plugin_registry.dart";
import "package:sesori_bridge/src/services/turn_usage_analytics_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, LogLevel, PluginTurnUsage;
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

const _usage = PluginTurnUsage(inputTokens: 1830, cacheReadTokens: 90, cacheWriteTokens: 0, outputTokens: 12);
const _preferenceRead = "GET /product-analytics/preference";
const _eventSent = "POST /product-analytics/events";
final _endedAt = DateTime.utc(2026, 12, 21, 23, 25);

void main() {
  late _FakeAuthServer server;

  setUp(() => server = _FakeAuthServer());

  test("sends one event for an ended turn when the account allows analytics", () async {
    await _record(service: _service(server: server));

    expect(server.calls, [_preferenceRead, _eventSent]);
    expect(server.authorizations, everyElement("Bearer token"));
    expect(server.sentEvents, [
      {
        "schemaVersion": 1,
        "platform": "MACOS",
        "appVersion": "2.0.0",
        "name": "harness_turn_usage",
        "occurredAtMicros": _endedAt.microsecondsSinceEpoch,
        "params": {
          "harness": "codex",
          "input_tokens": "1830",
          "cache_read_tokens": "90",
          "cache_write_tokens": "0",
          "output_tokens": "12",
        },
      },
    ]);
  });

  test("leaves out the cache counts the harness doesn't report", () async {
    await _record(
      service: _service(server: server),
      usage: const PluginTurnUsage(inputTokens: 5, cacheReadTokens: null, cacheWriteTokens: null, outputTokens: 7),
    );

    expect(server.sentEvents.single["params"], {"harness": "codex", "input_tokens": "5", "output_tokens": "7"});
  });

  group("the account's choice", () {
    final cases = <String, Future<http.Response> Function()>{
      "disabled": () async => _preference(value: "disabled"),
      "an unknown value": () async => _preference(value: "paused"),
      "a reply without the preference": () async => http.Response("{}", 200),
      "an expired sign-in": () async => http.Response("", 401),
      "a rate limit": () async => http.Response("", 429),
      "a failed read": () async => http.Response("", 503),
      "offline": () async => throw const SocketException("Failed host lookup"),
    };
    for (final MapEntry(key: name, value: reply) in cases.entries) {
      test("$name sends nothing, in one attempt, and the count is not sent later", () async {
        final service = _service(server: server);
        server.preferenceReply = reply;

        await _record(service: service);
        expect(server.calls, [_preferenceRead]);

        // The next turn, with analytics on, sends its own count only.
        server.preferenceReply = () async => _preference(value: "enabled");
        await _record(
          service: service,
          usage: const PluginTurnUsage(inputTokens: 2, cacheReadTokens: null, cacheWriteTokens: null, outputTokens: 3),
        );
        expect(server.calls, [_preferenceRead, _preferenceRead, _eventSent]);
        expect(server.sentEvents.single["params"], containsPair("input_tokens", "2"));
      });
    }

    test("is read again for every turn", () async {
      final service = _service(server: server);
      await _record(service: service);
      server.preferenceReply = () async => _preference(value: "disabled");
      await _record(service: service);

      expect(server.calls, [_preferenceRead, _eventSent, _preferenceRead]);
    });

    test("signed out reads and sends nothing", () async {
      await _record(
        service: _service(server: server, tokenRefresher: _SignedOutTokenRefresher()),
      );
      expect(server.calls, isEmpty);
    });

    test("an unknown value logs one error line without account data", () async {
      server.preferenceReply = () async => _preference(value: "paused");
      final log = await _captureLog(() => _record(service: _service(server: server)));

      expect(log.trim().split("\n"), [contains("unknown product analytics preference")]);
      expect(log, isNot(contains("user-key")));
      expect(log, isNot(contains("token")));
    });
  });

  test("a Grok turn that ended while analytics was off is never sent, even when its total could not be read", () async {
    final analytics = _service(server: server);
    final grok = _FakeGrokAcpApi();
    final tracker = GrokTurnUsageTracker();
    final counting = GrokTurnUsageService(
      repository: GrokTurnUsageRepository(api: grok, tracker: tracker),
    );
    Future<void> endTurn() async {
      tracker.recordEndedTurn(sessionId: "session");
      for (final counted in counting.countEndedTurns(client: _UnusedAcpClient())) {
        if (await counted case final usage?) await _record(service: analytics, pluginId: "grok", usage: usage);
      }
    }

    server.preferenceReply = () async => _preference(value: "disabled");
    grok.readTotal = () => throw StateError("read failed");
    await endTurn();

    server.preferenceReply = () async => _preference(value: "enabled");
    grok.readTotal = () => _grokTotal(input: 1100, output: 110);
    await endTurn();
    expect(server.sentEvents, isEmpty, reason: "the total still holds the turn that ended while analytics was off");

    grok.readTotal = () => _grokTotal(input: 1107, output: 113);
    await endTurn();
    expect(server.sentEvents.single["params"], {
      "harness": "grok_build",
      "input_tokens": "7",
      "cache_read_tokens": "0",
      "output_tokens": "3",
    });
  });

  group("a build that may not send never reads the preference:", () {
    test("the same version, signed in, without the stable release stamp", () async {
      await _record(
        service: _service(server: server, stableRelease: false),
      );
      expect(server.calls, isEmpty);
    });

    test("an install Sesori doesn't ship", () async {
      await _record(
        service: _service(server: server, officialInstall: false),
      );
      expect(server.calls, isEmpty);
    });

    test("a pre-release version", () async {
      await _record(
        service: _service(server: server, appVersion: "2.0.1-internal.12"),
      );
      expect(server.calls, isEmpty);
    });
  });

  test("a rejected event is logged, not thrown, and not sent again", () async {
    server.eventStatusCode = 400;
    final log = await _captureLog(() => _record(service: _service(server: server)));

    expect(server.calls, [_preferenceRead, _eventSent]);
    expect(log, contains("turn usage not sent"));
  });

  test("shutdown drops the count whose preference is still being read", () async {
    final service = _service(server: server);
    final reply = Completer<http.Response>();
    server.preferenceReply = () => reply.future;

    final recorded = _record(service: service);
    await pumpEventQueue();
    service.dispose();
    reply.complete(_preference(value: "enabled"));
    await recorded;

    expect(server.calls, [_preferenceRead]);
  });

  test("every shipped plugin's turns are counted under its harness name", () async {
    // The real plugin list, so a new plugin fails here until its turns get a
    // name or are marked as not counted in toProductAnalytics().
    final service = _service(server: server);
    final harnesses = <String, Object?>{};
    final log = await _captureLog(() async {
      for (final plugin in bridgePlugins(hermesEnvironment: () => const {})) {
        server.sentEvents.clear();
        await _record(service: service, pluginId: plugin.id);
        harnesses[plugin.id] = switch (server.sentEvents.singleOrNull?["params"]) {
          {"harness": final String harness} => harness,
          _ => null,
        };
      }
    });

    expect(log, isEmpty);
    expect(harnesses, {
      "opencode": "opencode",
      "antigravity": "antigravity",
      "codex": "codex",
      "copilot": "github_copilot",
      "cursor": "cursor",
      "claude": "claude_code",
      "hermes": "hermes_agent",
      "pi": "pi",
      "omp": "oh_my_pi",
      "deepseek": "deepseek",
      "grok": "grok_build",
      "muse": "muse_code",
    });
  });

  test("an unknown plugin sends nothing and logs one error line", () async {
    final log = await _captureLog(
      () => _record(
        service: _service(server: server),
        pluginId: "brand-new",
      ),
    );

    expect(server.sentEvents, isEmpty);
    expect(log.trim().split("\n"), [contains("unknown harness plugin brand-new")]);
  });
}

TurnUsageAnalyticsService _service({
  required _FakeAuthServer server,
  bool stableRelease = true,
  bool officialInstall = true,
  String appVersion = "2.0.0",
  TokenRefresher? tokenRefresher,
}) {
  final tokens = tokenRefresher ?? FakeTokenRefresher(token: "token");
  return TurnUsageAnalyticsService(
    stableRelease: stableRelease,
    officialInstall: officialInstall,
    appVersion: appVersion,
    tokenRefresher: tokens,
    repository: ProductAnalyticsRepository(
      api: SesoriServerApi(
        authBackendUrl: "https://auth.example.test",
        client: MockClient(server.handle),
        requestDeadline: const Duration(seconds: 5),
        tokenRefresher: tokens,
      ),
      platform: PlatformOs.macos,
    ),
  );
}

Future<void> _record({
  required TurnUsageAnalyticsService service,
  String pluginId = "codex",
  PluginTurnUsage usage = _usage,
}) => service.record(pluginId: pluginId, usage: usage, endedAt: _endedAt);

http.Response _preference({required String value}) =>
    http.Response(jsonEncode({"preference": value, "revision": 3, "userKey": "user-key"}), 200);

Future<String> _captureLog(Future<void> Function() action) async {
  final output = BufferingStdout();
  final previousLevel = Log.level;
  try {
    Log.level = LogLevel.verbose;
    await IOOverrides.runZoned(action, stderr: () => output);
    return output.text;
  } finally {
    Log.level = previousLevel;
  }
}

GrokSessionUsageDto _grokTotal({required int input, required int output}) =>
    GrokSessionUsageDto(inputTokens: input, outputTokens: output, cachedReadTokens: 0, cacheCreationTokens: 0);

class _FakeGrokAcpApi() implements GrokAcpApi {
  GrokSessionUsageDto Function() readTotal = () => throw StateError("no total set");

  @override
  Future<GrokSessionUsageDto> sessionUsage({required AcpStdioClient client, required String sessionId}) async =>
      readTotal();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedAcpClient() implements AcpStdioClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The auth server's two product analytics routes.
class _FakeAuthServer() {
  final List<String> calls = [];
  final List<String?> authorizations = [];
  final List<Map<String, Object?>> sentEvents = [];
  Future<http.Response> Function() preferenceReply = () async => _preference(value: "enabled");
  int eventStatusCode = 204;

  Future<http.Response> handle(http.Request request) async {
    final call = "${request.method} ${request.url.path}";
    calls.add(call);
    authorizations.add(request.headers["Authorization"]);
    switch (call) {
      case _preferenceRead:
        return await preferenceReply();
      case _eventSent:
        if (jsonDecode(request.body) case final Map<String, Object?> event) sentEvents.add(event);
        return http.Response("", eventStatusCode);
      case _:
        throw StateError("unexpected call $call");
    }
  }
}

class _SignedOutTokenRefresher() implements TokenRefresher {
  @override
  Future<String> getAccessToken({bool forceRefresh = false}) async => throw StateError("signed out");
}
