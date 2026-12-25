import "dart:io";

import "package:http/http.dart" as http;
import "package:http/retry.dart";
import "package:sesori_bridge/src/api/models/product_analytics_preference_response.dart";
import "package:sesori_bridge/src/api/models/record_harness_turn_usage_request.dart";
import "package:test/test.dart";

/// The auth server's product analytics types, published on its default branch.
const _serverSchemaUrl =
    "https://raw.githubusercontent.com/sesori-ai/sesori_auth_server/master/src/types/product-analytics.ts";

/// Set to a local copy of the server's `product-analytics.ts` to check against
/// it instead, such as an unmerged server branch or when offline.
const _serverSchemaPathVariable = "SESORI_AUTH_SERVER_ANALYTICS_SCHEMA";

/// Fails CI when the bridge and the auth server disagree on a value, because at
/// runtime the bridge then sends nothing and only logs it.
void main() {
  late String source;

  setUpAll(() async => source = await _loadServerSchema());

  test("the bridge knows every preference the auth server can answer", () {
    final known = {
      for (final value in _enumValues(source: source, name: "ProductAnalyticsPreference"))
        value: ProductAnalyticsPreferenceResponse.fromJson({"preference": value}).preference,
    };
    expect(known, {
      "enabled": ProductAnalyticsPreference.enabled,
      "disabled": ProductAnalyticsPreference.disabled,
    });
  });

  test("an enum that can't be found or read fails instead of passing empty", () {
    for (final unreadable in [
      "",
      'export enum SomethingElse {\n  Enabled = "enabled",\n}',
      "export enum ProductAnalyticsPreference {\n}",
      'export enum ProductAnalyticsPreference {\n  Enabled = "enabled",\n  Disabled = DISABLED,\n}',
    ]) {
      expect(
        () => _enumValues(source: unreadable, name: "ProductAnalyticsPreference"),
        throwsStateError,
        reason: unreadable,
      );
    }
  });

  test("the auth server accepts every platform and harness the bridge sends", () {
    final platforms = _enumValues(source: source, name: "ProductAnalyticsEventPlatform");
    for (final platform in ProductAnalyticsPlatform.values) {
      expect(platforms, contains(_request(platform: platform)["platform"]));
    }
    final harnesses = _enumValues(source: source, name: "ProductAnalyticsHarness");
    for (final harness in ProductAnalyticsHarness.values) {
      final params = HarnessTurnUsageParams(
        harness: harness,
        inputTokens: "1",
        cacheReadTokens: null,
        cacheWriteTokens: null,
        outputTokens: "1",
      ).toJson();
      expect(harnesses, contains(params["harness"]));
    }
  });

  // Pinned as text, so any change to the server's shape fails here until the
  // request is checked against it.
  test("the auth server's harness_turn_usage event has the shape the bridge sends", () {
    expect(source, contains('HarnessTurnUsage = "harness_turn_usage"'));
    expect(source, contains(r"const tokenCountSchema = z.string().regex(/^(0|[1-9][0-9]{0,9})$/);"));
    expect(
      source,
      contains("""
    name: ProductAnalyticsEventName.HarnessTurnUsage,
    params: z.strictObject({
      harness: z.enum(ProductAnalyticsHarness),
      input_tokens: tokenCountSchema,
      cache_read_tokens: tokenCountSchema.optional(),
      cache_write_tokens: tokenCountSchema.optional(),
      output_tokens: tokenCountSchema,
    }),
"""),
    );
    expect(
      source,
      contains(r"""
  return z.strictObject({
    schemaVersion: z.literal(1),
    platform: z.enum(ProductAnalyticsEventPlatform),
    appVersion: z.string().regex(/^\d{1,4}\.\d{1,4}\.\d{1,6}$/),
    name: z.literal(input.name),
    occurredAtMicros: z.number().int().positive().max(Number.MAX_SAFE_INTEGER),
    params: input.params,
  });
"""),
    );
    expect(_request(platform: ProductAnalyticsPlatform.linux), {
      "schemaVersion": 1,
      "platform": "LINUX",
      "appVersion": "2.0.0",
      "name": "harness_turn_usage",
      "occurredAtMicros": 1,
      "params": {
        "harness": "codex",
        "input_tokens": "1",
        "cache_read_tokens": "2",
        "cache_write_tokens": "3",
        "output_tokens": "4",
      },
    });
  });
}

Map<String, dynamic> _request({required ProductAnalyticsPlatform platform}) => RecordHarnessTurnUsageRequest(
  platform: platform,
  appVersion: "2.0.0",
  occurredAtMicros: 1,
  params: const HarnessTurnUsageParams(
    harness: ProductAnalyticsHarness.codex,
    inputTokens: "1",
    cacheReadTokens: "2",
    cacheWriteTokens: "3",
    outputTokens: "4",
  ),
).toJson();

/// The values of the server's TypeScript string enum [name]. Throws when the
/// enum is missing or empty, or has a member this can't read.
Set<String> _enumValues({required String source, required String name}) {
  final body = RegExp("export enum $name \\{([^}]*)\\}").firstMatch(source)?.group(1);
  if (body == null) throw StateError("Could not find the enum $name in the auth server's product-analytics.ts");
  final values = <String>{};
  for (final line in body.split("\n").map((line) => line.trim())) {
    if (line.isEmpty || line.startsWith("//")) continue;
    final value = RegExp(r'^\w+ = "([^"]+)",?$').firstMatch(line)?.group(1);
    if (value == null) throw StateError("Could not read `$line` in the auth server's enum $name");
    values.add(value);
  }
  if (values.isEmpty) throw StateError("The auth server's enum $name has no values");
  return values;
}

Future<String> _loadServerSchema() async {
  final path = Platform.environment[_serverSchemaPathVariable];
  if (path != null && path.isNotEmpty) return await File(path).readAsString();
  // raw.githubusercontent.com may serve a copy up to 5 minutes old, so a
  // server change can take that long to show here after it merges.
  // GitHub answers 5xx or drops the connection now and then, for longer than a few
  // seconds: five tries over 20 s, inside the 30 s a setUpAll gets.
  final client = RetryClient(
    http.Client(),
    retries: 4,
    when: (response) => response.statusCode >= 500,
    whenError: (error, _) => error is http.ClientException,
    delay: (retry) => Duration(seconds: 2 * (retry + 1)),
  );
  final http.Response response;
  try {
    response = await client.get(Uri.parse(_serverSchemaUrl));
  } finally {
    client.close();
  }
  if (response.statusCode != 200) {
    throw StateError(
      "Could not download the auth server's analytics schema (${response.statusCode}). "
      "Set $_serverSchemaPathVariable to a local copy of product-analytics.ts to run offline.",
    );
  }
  return response.body;
}
