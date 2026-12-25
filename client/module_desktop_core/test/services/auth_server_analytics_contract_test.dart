import "dart:io";

import "package:http/http.dart" as http;
import "package:http/retry.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/src/services/desktop_product_analytics_delivery_service.dart";
import "package:test/test.dart";

/// The auth server's closed product-analytics schema, published on its default
/// branch. The server rejects any event name, param or value it doesn't list.
const _serverSchemaUrl =
    "https://raw.githubusercontent.com/sesori-ai/sesori_auth_server/master/src/types/product-analytics.ts";

/// Set to a local copy of the server's `product-analytics.ts` to check against
/// it instead, such as an unmerged server branch or when offline.
const _serverSchemaPathVariable = "SESORI_AUTH_SERVER_ANALYTICS_SCHEMA";

/// The one param shape the server accepts besides a closed enum: a token count
/// as a bounded decimal string. Pinned, so a looser string can't slip through.
const _tokenCountDeclaration = r"z.string().regex(/^(0|[1-9][0-9]{0,9})$/)";

const _eventSourcePath = "../module_core/lib/src/foundation/models/product_analytics/product_analytics_event.dart";

/// Fails CI when Sesori Desktop can send a product event the auth server would
/// reject, so a new event's server change has to land first.
void main() {
  late _ServerSchema server;

  setUpAll(() async {
    server = _ServerSchema.parse(source: await _loadServerSchema());
  });

  test("the catalogue holds every product event variant", () {
    final declared = {
      for (final match in RegExp(r"final class (?:const )?(\w+Event)\(").allMatches(
        File(_eventSourcePath).readAsStringSync(),
      ))
        match[1],
    };
    final catalogued = {for (final event in _everyEvent()) event.runtimeType.toString()};
    expect(
      declared.difference(catalogued),
      isEmpty,
      reason: "Add every value of each new event to _everyEvent() in this test",
    );
  });

  test("the schema parser rejects a param declaration it can't read", () {
    const fixture = """
export enum ProductAnalyticsEventName {
  Fixture = "fixture",
}
export const productAnalyticsEventBodySchema = z.discriminatedUnion("name", [
  eventBodySchema({
    name: ProductAnalyticsEventName.Fixture,
    params: z.strictObject({ kind: z.literal("a") }),
  }),
]);
""";
    expect(
      () => _ServerSchema.parse(source: fixture),
      throwsA(isA<StateError>().having((error) => error.message, "message", contains("kind:z.literal"))),
    );
  });

  test("the schema parser reads the pinned token counts", () {
    final params = _ServerSchema.parse(source: _tokenCountFixture(declaration: _tokenCountDeclaration))
        .events["harness_turn_usage"];
    expect(
      params?.map((key, param) => MapEntry(key, param.isRequired)),
      {
        "harness": true,
        "input_tokens": true,
        "cache_read_tokens": false,
        "cache_write_tokens": false,
        "output_tokens": true,
      },
    );
    bool? accepts(String value) => params?["input_tokens"]?.accepts(value);
    for (final count in ["0", "7", "1830", "9999999999"]) {
      expect(accepts(count), isTrue, reason: count);
    }
    for (final other in ["", "01", "-1", "1.5", "1e3", "10000000000", "12 tokens", "codex"]) {
      expect(accepts(other), isFalse, reason: other);
    }
    expect(params?["harness"]?.accepts("codex"), isTrue);
    expect(params?["harness"]?.accepts("1830"), isFalse);
  });

  for (final declaration in [
    "z.string()",
    r"z.string().regex(/^(0|[1-9][0-9]{0,19})$/)",
    r"z.string().regex(/^[0-9]+$/)",
    "$_tokenCountDeclaration.nullable()",
    "z.number().int()",
  ]) {
    test("the schema parser rejects a count declared as $declaration", () {
      expect(
        () => _ServerSchema.parse(source: _tokenCountFixture(declaration: declaration)),
        throwsA(isA<StateError>().having((error) => error.message, "message", contains("can't read event"))),
      );
    });
  }

  // Phone-only, so the check below skips it, but the auth server lists it.
  test("the auth server lists the desktop-link email event under the phone's name", () {
    expect(server.events, contains(const ProductAnalyticsEvent.desktopLinkEmailed().wireName));
  });

  test("the auth server accepts every product event the desktop sends", () {
    final problems = <String>{};
    for (final event in _everyEvent()) {
      final params = DesktopProductAnalyticsDeliveryService.wireParams(event: event);
      if (params == null) continue;
      final accepted = server.events[event.wireName];
      if (accepted == null) {
        problems.add("event `${event.wireName}` is not in the server's ProductAnalyticsEventName");
        continue;
      }
      for (final MapEntry(:key, :value) in params.entries) {
        final param = accepted[key];
        if (param == null) {
          problems.add("event `${event.wireName}`: param `$key` is not in the server's schema");
        } else if (!param.accepts(value)) {
          problems.add("event `${event.wireName}`: param `$key` value `$value` is not accepted by the server");
        }
      }
      for (final MapEntry(:key, value: param) in accepted.entries) {
        if (param.isRequired && !params.containsKey(key)) {
          problems.add("event `${event.wireName}`: the server requires param `$key`, which the desktop doesn't send");
        }
      }
    }
    expect(
      problems,
      isEmpty,
      reason:
          "The auth server (sesori-ai/sesori_auth_server, src/types/product-analytics.ts) would reject these. "
          "Land and deploy the server PR that accepts them before this client change.",
    );
  });
}

/// The server's `harness_turn_usage` event, with its counts declared as
/// [declaration].
String _tokenCountFixture({required String declaration}) =>
    """
export enum ProductAnalyticsEventName {
  HarnessTurnUsage = "harness_turn_usage",
}
export enum ProductAnalyticsHarness {
  Codex = "codex",
}
const tokenCountSchema = $declaration;
export const productAnalyticsEventBodySchema = z.discriminatedUnion("name", [
  eventBodySchema({
    name: ProductAnalyticsEventName.HarnessTurnUsage,
    params: z.strictObject({
      harness: z.enum(ProductAnalyticsHarness),
      input_tokens: tokenCountSchema,
      cache_read_tokens: tokenCountSchema.optional(),
      cache_write_tokens: tokenCountSchema.optional(),
      output_tokens: tokenCountSchema,
    }),
  }),
]);
""";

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

/// One param the server accepts on an event.
class const _ServerParam({required final bool Function(String value) accepts, required final bool isRequired});

/// What the server accepts per event name: each param, the values it takes and
/// whether it is required.
class _ServerSchema({required final Map<String, Map<String, _ServerParam>> events}) {
  /// Reads the TypeScript source textually: its string enums, its top-level
  /// consts, and each `eventBodySchema({ name, params })` in the union. A param
  /// is accepted when it is written `key: z.enum(SomeEnum)` or as the pinned
  /// [_tokenCountDeclaration], directly or through a const, and required unless
  /// `.optional()` follows. Any other param declaration throws, so the guard
  /// never skips one silently.
  factory parse({required String source}) {
    final enums = <String, Map<String, String>>{
      for (final [name, body] in _groups(pattern: RegExp(r"export enum (\w+) \{([^}]*)\}"), text: source))
        name: {
          for (final [member, value] in _groups(pattern: RegExp(r'(\w+) = "([^"]*)"'), text: body)) member: value,
        },
    };
    final consts = <String, String>{
      for (final [name, definition] in _groups(
        pattern: RegExp(r"^const (\w+) = ([\s\S]*?);$", multiLine: true),
        text: source,
      ))
        name: definition,
    };
    String expand({required String text, required int depth}) {
      if (depth > 5) return text;
      return text.replaceAllMapped(
        RegExp(r"\b\w+\b"),
        (match) => switch (consts[match[0]]) {
          final definition? => expand(text: definition, depth: depth + 1),
          null => match[0] ?? "",
        },
      );
    }

    Set<String> enumValues({required String enumName}) => switch (enums[enumName]) {
      final members? => members.values.toSet(),
      null => throw StateError("The server's schema has no enum $enumName"),
    };

    final paramPattern = RegExp(
      r"(\w+): (?:z\.enum\((\w+)\)|" + RegExp.escape(_tokenCountDeclaration) + r")(\.optional\(\))?",
    );
    final tokenCount = RegExp(r"^(0|[1-9][0-9]{0,9})$");

    final eventNames = enums["ProductAnalyticsEventName"] ?? const {};
    final unionStart = source.indexOf("productAnalyticsEventBodySchema");
    final unionEnd = source.indexOf("\n]);", unionStart);
    if (unionStart < 0 || unionEnd < 0) {
      throw StateError("Could not find productAnalyticsEventBodySchema's union in the server's schema");
    }
    final union = source.substring(unionStart, unionEnd);
    final events = <String, Map<String, _ServerParam>>{};
    for (final block in union.split("eventBodySchema({").skip(1)) {
      final name = switch (_groups(pattern: RegExp(r"name: ProductAnalyticsEventName\.(\w+)"), text: block)) {
        [[final member], ...] => eventNames[member],
        _ => null,
      };
      if (name == null) throw StateError("Could not read an event name in the server's schema: $block");
      final params = expand(text: block.substring(block.indexOf("params:") + "params:".length), depth: 0);
      final declarations = _groups(pattern: paramPattern, text: params);
      // Anything else (z.literal, z.string, a spread, a shape that isn't
      // z.strictObject) would otherwise be skipped silently.
      final unread = params
          .replaceAll(paramPattern, "")
          .replaceFirst(RegExp(r"z\s*\.strictObject\("), "")
          // ponytail: cross-param `.refine(check)` rules aren't evaluated; the
          // catalogue's combinations are trusted to satisfy them.
          .replaceAll(RegExp(r"\s*\.refine\(\w+\)"), "")
          .replaceAll("...", "")
          .replaceAll(RegExp(r"[\s{}(),]"), "");
      if (unread.isNotEmpty) {
        throw StateError(
          "The guard can't read event `$name`'s params (`$unread`); it only understands "
          "`key: z.enum(SomeEnum)` and `key: $_tokenCountDeclaration`, each with optional `.optional()`. Update _ServerSchema.parse in this test.",
        );
      }
      events[name] = {
        for (final [key, enumName, optional] in declarations)
          key: _ServerParam(
            // Only a count has no enum name.
            accepts: enumName.isEmpty ? tokenCount.hasMatch : enumValues(enumName: enumName).contains,
            isRequired: optional.isEmpty,
          ),
      };
    }
    if (events.isEmpty) throw StateError("Found no eventBodySchema entries in the server's schema");
    return _ServerSchema(events: events);
  }
}

/// Every match of [pattern] in [text], as its capture groups.
List<List<String>> _groups({required RegExp pattern, required String text}) => [
  for (final match in pattern.allMatches(text))
    [for (var group = 1; group <= match.groupCount; group++) match[group] ?? ""],
];

/// Every product event with every value of each of its params. A new variant
/// must be added here; the first test fails until it is.
List<ProductAnalyticsEvent> _everyEvent() {
  const bools = [true, false];
  final submissions = [
    const AnalyticsSubmission.command(),
    for (final inputMode in AnalyticsInputMode.values) AnalyticsSubmission.text(inputMode: inputMode),
  ];
  return [
    const ProductAnalyticsEvent.analyticsSchemaReady(),
    const ProductAnalyticsEvent.analyticsActivationReady(),
    for (final inventoryState in AnalyticsInventoryState.values)
      ProductAnalyticsEvent.projectInventoryLoaded(inventoryState: inventoryState),
    for (final activityState in AnalyticsActivityState.values)
      ProductAnalyticsEvent.sessionActivityViewed(activityState: activityState),
    for (final submission in submissions)
      for (final harness in AnalyticsHarness.values) ...[
        ProductAnalyticsEvent.sessionMessageSent(submission: submission, harness: harness),
        for (final workspaceKind in AnalyticsWorkspaceKind.values)
          ProductAnalyticsEvent.sessionCreatedWithMessage(
            submission: submission,
            workspaceKind: workspaceKind,
            harness: harness,
          ),
      ],
    for (final fileCount in AnalyticsFileCountBucket.values)
      for (final source in AnalyticsFileSource.values)
        ProductAnalyticsEvent.promptFilesSent(fileCount: fileCount, source: source),
    for (final failureReason in AnalyticsSessionCreationFailureReason.values)
      for (final workspaceKind in AnalyticsWorkspaceKind.values)
        ProductAnalyticsEvent.sessionCreationFailed(failureReason: failureReason, workspaceKind: workspaceKind),
    for (final finish in AnalyticsVoiceFinish.values)
      for (final mode in AnalyticsVoiceMode.values)
        ProductAnalyticsEvent.voiceTranscriptionCompleted(finish: finish, mode: mode),
    const ProductAnalyticsEvent.sessionQuestionAnswered(),
    const ProductAnalyticsEvent.sessionQuestionRejected(),
    for (final decision in AnalyticsPermissionDecision.values)
      ProductAnalyticsEvent.sessionPermissionAnswered(decision: decision),
    const ProductAnalyticsEvent.sessionAbortSucceeded(),
    for (final outcome in AnalyticsHarnessInstallOutcome.values)
      ProductAnalyticsEvent.harnessInstallFinished(outcome: outcome),
    for (final entry in AnalyticsPromptsEntry.values) ProductAnalyticsEvent.transcriptPromptsOpened(entry: entry),
    for (final source in AnalyticsFeedbackSource.values) ...[
      for (final answer in AnalyticsFeedbackAnswer.values)
        ProductAnalyticsEvent.feedbackPromptAnswered(answer: answer, source: source),
      for (final input in AnalyticsFeedbackInput.values)
        ProductAnalyticsEvent.privateFeedbackSent(input: input, source: source),
    ],
    for (final surface in OnboardingSurface.values) ...[
      ProductAnalyticsEvent.needHelpMenuOpened(surface: surface),
      for (final channel in SupportChannel.values)
        ProductAnalyticsEvent.supportLinkOpened(channel: channel, surface: surface),
      ProductAnalyticsEvent.whyBridgeOpened(surface: surface),
      for (final method in BridgeInstallMethod.values)
        for (final os in BridgeInstallOs.values) ...[
          ProductAnalyticsEvent.installCommandCopied(method: method, os: os, surface: surface),
          ProductAnalyticsEvent.installCommandShared(method: method, os: os, surface: surface),
        ],
      ProductAnalyticsEvent.runCommandCopied(surface: surface),
      ProductAnalyticsEvent.runCommandShared(surface: surface),
      ProductAnalyticsEvent.desktopLinkCopied(surface: surface),
      ProductAnalyticsEvent.desktopLinkShared(surface: surface),
    ],
    const ProductAnalyticsEvent.desktopLinkEmailed(),
    for (final screen in AnalyticsScreen.values) ProductAnalyticsEvent.screenViewed(screen: screen),
    for (final source in ComputerSwitchSource.values)
      for (final targetOnline in bools)
        ProductAnalyticsEvent.computerSwitched(source: source, targetOnline: targetOnline),
    for (final action in ComputerManageAction.values) ProductAnalyticsEvent.computerManaged(action: action),
    for (final pinned in bools) ProductAnalyticsEvent.sessionPinChanged(pinned: pinned),
    for (final surface in FounderCallSurface.values) ...[
      ProductAnalyticsEvent.founderCallShown(surface: surface),
      ProductAnalyticsEvent.founderCallLinkOpened(surface: surface),
      ProductAnalyticsEvent.founderCallDeclined(surface: surface),
    ],
    for (final harness in AnalyticsHarness.values) ...[
      for (final outcome in AnalyticsSideQuestionOutcome.values)
        ProductAnalyticsEvent.sideQuestionAsked(harness: harness, outcome: outcome),
      for (final outcome in AnalyticsMessageEditOutcome.values)
        ProductAnalyticsEvent.sessionMessageEdited(harness: harness, outcome: outcome),
    ],
    for (final outcome in AnalyticsQuestionPageOutcome.values)
      for (final questionCount in AnalyticsQuestionCountBucket.values) ...[
        for (final hasImages in bools)
          ProductAnalyticsEvent.questionPageFinished(
            outcome: outcome,
            questionCount: questionCount,
            hasImages: hasImages,
          ),
        for (final surface in AnalyticsInboxPageSurface.values)
          ProductAnalyticsEvent.inboxQuestionPageFinished(
            outcome: outcome,
            surface: surface,
            questionCount: questionCount,
          ),
      ],
    for (final timing in AnalyticsDesktopRestartTiming.values)
      ProductAnalyticsEvent.desktopRestartRequested(timing: timing),
    for (final milestone in SesoriFunnelMilestone.values) ProductAnalyticsEvent.sesoriFunnelStep(milestone: milestone),
    for (final questionCount in AnalyticsQuestionCountBucket.values)
      ProductAnalyticsEvent.inboxQuestionPageOpened(questionCount: questionCount),
    for (final outcome in AnalyticsInboxTodoOutcome.values) ProductAnalyticsEvent.inboxTodoFinished(outcome: outcome),
    const ProductAnalyticsEvent.inboxTodoRefineRequested(),
  ];
}
