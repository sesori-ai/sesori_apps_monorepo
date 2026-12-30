import "package:claude_plugin/claude_plugin.dart";
import "package:claude_plugin/src/repositories/mappers/claude_quota_interruption_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  final mapper = ClaudeQuotaInterruptionMapper(contentMapper: const ClaudeContentMapper());
  final observedAt = DateTime.utc(2026, 9, 23, 14, 12, 51);

  PluginQuotaInterruption? mapAfter({
    required Map<String, Object?>? rateLimitInfo,
    required String text,
    required Map<String, Object?> fields,
    Duration arrivesAfter = Duration.zero,
  }) => mapper.map(
    message: ClaudeStreamMessage.parse({
      "type": "assistant",
      "uuid": "transcript-uuid",
      "error": "rate_limit",
      "timestamp": observedAt.toIso8601String(),
      "message": {
        "id": "visible-error-id",
        "content": [
          {"type": "text", "text": text},
        ],
      },
      ...fields,
    }) as ClaudeAssistantMessage,
    lastRateLimit: rateLimitInfo == null
        ? null
        : ClaudeStreamMessage.parse({
            "type": "rate_limit_event",
            "session_id": "s",
            "uuid": "u",
            "rate_limit_info": rateLimitInfo,
          }) as ClaudeRateLimitEventMessage,
    observedAt: observedAt.add(arrivesAfter),
  );

  PluginQuotaInterruption? map({required String text, required Map<String, Object?> fields}) =>
      mapAfter(rateLimitInfo: null, text: text, fields: fields, arrivesAfter: const Duration(days: 1));

  test("observed Sofia quota keeps the visible error ID and original UTC time", () {
    final interruption =
        map(text: "You've hit your session limit · resets 6:30pm (Europe/Sofia)", fields: const {}) ??
        fail("quota interruption was not mapped");
    expect(interruption.errorMessageId, "visible-error-id");
    expect(interruption.observedAt, observedAt);
    expect((interruption.reset as PluginQuotaResetKnown).resetAt, DateTime.utc(2026, 9, 23, 15, 30));
  });

  test("weekly quota uses the original Los Angeles date rather than the UTC date", () {
    final interruption =
        map(
          text: "You've hit your weekly limit · resets 6pm (America/Los_Angeles)",
          fields: {"timestamp": "2026-11-06T01:19:19.806Z"},
        ) ??
        fail("weekly quota was not recognized");
    expect(interruption.errorMessageId, "visible-error-id");
    expect(interruption.observedAt, DateTime.parse("2026-11-06T01:19:19.806Z"));
    expect((interruption.reset as PluginQuotaResetKnown).resetAt, DateTime.utc(2026, 11, 6, 2));
  });

  test("weekly quota reads a dated reset in the named zone", () {
    const timestamp = {"timestamp": "2026-11-15T20:00:00Z"};
    for (final (reset, resetAt) in [
      ("Nov 19 at 6pm", DateTime.utc(2026, 11, 20, 2)),
      ("Nov 19 at 6:30pm", DateTime.utc(2026, 11, 20, 2, 30)),
      ("Nov 15, 2026 at 11pm", DateTime.utc(2026, 11, 16, 7)),
    ]) {
      final interruption =
          map(text: "You've hit your weekly limit · resets $reset (America/Los_Angeles)", fields: timestamp) ??
          fail("weekly quota was not recognized: $reset");
      expect((interruption.reset as PluginQuotaResetKnown).resetAt, resetAt, reason: reset);
    }
  });

  test("a dated reset in January after a December observation lands in the next year", () {
    for (final reset in ["Jan 2 at 6pm", "Jan 2, 2027 at 6pm"]) {
      final interruption =
          map(
            text: "You've hit your weekly limit · resets $reset (America/Los_Angeles)",
            fields: {"timestamp": "2026-12-30T20:00:00Z"},
          ) ??
          fail("weekly quota was not recognized: $reset");
      expect((interruption.reset as PluginQuotaResetKnown).resetAt, DateTime.utc(2027, 1, 3, 2), reason: reset);
    }
  });

  test("invalid, past and unknown-zone dated resets remain unknown", () {
    for (final reset in [
      "Feb 30 at 6pm (America/Los_Angeles)",
      "Foo 19 at 6pm (America/Los_Angeles)",
      "Nov 19 at 6pm (Unknown/Zone)",
      "Nov 10, 2026 at 6pm (America/Los_Angeles)",
      "Nov 19 at 13pm (America/Los_Angeles)",
    ]) {
      final interruption =
          map(
            text: "You've hit your weekly limit · resets $reset",
            fields: {"timestamp": "2026-11-15T20:00:00Z"},
          ) ??
          fail("weekly quota was not recognized: $reset");
      expect(interruption.reset, isA<PluginQuotaResetUnknown>(), reason: reset);
    }
  });

  test("weekly quota with an unusable reset remains an explicit unknown interruption", () {
    for (final suffix in [
      "",
      " · resets tomorrow",
      " · resets 13pm (America/Los_Angeles)",
      " · resets 6pm (Unknown/Zone)",
    ]) {
      final interruption =
          map(text: "You've hit your weekly limit$suffix", fields: const {}) ??
          fail("weekly quota was not recognized: $suffix");
      expect(interruption.reset, isA<PluginQuotaResetUnknown>(), reason: suffix);
    }
  });

  test("weekly quota still requires a tagged root error with a visible identity", () {
    const text = "You've hit your weekly limit · resets 6pm (America/Los_Angeles)";
    for (final fields in [
      {"error": null},
      {"error": "billing_error"},
      {"parent_tool_use_id": "child-tool"},
      {
        "message": {
          "content": [
            {"type": "text", "text": text},
          ],
        },
      },
    ]) {
      expect(map(text: text, fields: fields), isNull);
    }
    expect(map(text: "You've hit your monthly spend limit · /usage-credits to raise it", fields: const {}), isNull);
  });

  test("whole-hour and 12-hour notation use the named zone", () {
    for (final (time, hour) in [("6pm", 15), ("12pm", 9), ("12am", 21)]) {
      final timestamp = time == "12am" ? "2026-09-22T20:00:00Z" : "2026-09-23T08:00:00Z";
      final interruption = map(
        text: "You've hit your session limit · resets $time (Europe/Sofia)",
        fields: {"timestamp": timestamp},
      );
      if (interruption == null) fail("quota interruption was not mapped");
      // A date-less midnight already passed on the observed local date, so it is the next one.
      final day = time == "12am" ? 22 : 23;
      expect((interruption.reset as PluginQuotaResetKnown).resetAt, DateTime.utc(2026, 9, day, hour), reason: time);
    }
  });

  test("missing, stale, malformed and ambiguous reset times remain unknown", () {
    for (final reset in [
      "",
      " · resets tomorrow",
      " · resets 13pm (Europe/Sofia)",
      " · resets 6:80pm (Europe/Sofia)",
      " · resets 6pm (Unknown/Zone)",
    ]) {
      expect(map(text: "You've hit your session limit$reset", fields: const {})?.reset, isA<PluginQuotaResetUnknown>());
    }
    for (final timestamp in ["2026-03-29T00:00:00Z", "2026-10-25T00:00:00Z"]) {
      expect(
        map(
          text: "You've hit your session limit · resets 3:30am (Europe/Sofia)",
          fields: {"timestamp": timestamp},
        )?.reset,
        isA<PluginQuotaResetUnknown>(),
      );
    }
  });

  test("the 5-hour limit message reads 6pm in Europe/Sofia on the observed date", () {
    for (final separator in ["·", "•"]) {
      final interruption =
          map(
            text: "You've hit your 5-hour limit $separator resets 6pm (Europe/Sofia)",
            fields: {"timestamp": "2026-12-15T12:58:27.453Z"},
          ) ??
          fail("5-hour quota was not recognized: $separator");
      expect((interruption.reset as PluginQuotaResetKnown).resetAt, DateTime.utc(2026, 12, 15, 16), reason: separator);
    }
  });

  test("any named limit, minutes, dates and both separators are read", () {
    const timestamp = {"timestamp": "2026-12-15T12:58:27.453Z"};
    for (final (text, resetAt) in [
      ("You've hit your weekly limit • resets 6pm (Europe/Sofia)", DateTime.utc(2026, 12, 15, 16)),
      ("You've hit your Opus limit · resets 6:30pm (Europe/Sofia)", DateTime.utc(2026, 12, 15, 16, 30)),
      ("You've hit your session limit • resets Dec 16, 6pm (Europe/Sofia)", DateTime.utc(2026, 12, 16, 16)),
      ("You've hit your weekly limit · resets Dec 16 at 6pm (Europe/Sofia)", DateTime.utc(2026, 12, 16, 16)),
      ("You've hit your limit · resets 6pm (Europe/Sofia)", DateTime.utc(2026, 12, 15, 16)),
    ]) {
      final interruption = map(text: text, fields: timestamp) ?? fail("quota was not recognized: $text");
      expect((interruption.reset as PluginQuotaResetKnown).resetAt, resetAt, reason: text);
    }
  });

  test("a reset is read although more text follows it", () {
    const timestamp = {"timestamp": "2026-12-15T12:58:27.453Z"};
    for (final (text, resetAt) in [
      (
        "You've hit your weekly limit · resets Dec 22 at 6pm (Europe/Sofia) · out of usage credits",
        DateTime.utc(2026, 12, 22, 16),
      ),
      (
        "You've hit your Fable limit · resets Dec 16, 6pm (Europe/Sofia). /model to switch models",
        DateTime.utc(2026, 12, 16, 16),
      ),
    ]) {
      final interruption = map(text: text, fields: timestamp) ?? fail("quota was not recognized: $text");
      expect(
        interruption.reset,
        isA<PluginQuotaResetKnown>().having((reset) => reset.resetAt, "resetAt", resetAt),
        reason: text,
      );
    }
  });

  test("a limit on one model names it, one on the whole login does not", () {
    for (final (limit, model) in [
      ("Opus limit", "Opus"),
      ("Sonnet limit", "Sonnet"),
      ("Fable limit", "Fable"),
      ("Haiku limit", "Haiku"),
      // Not a model of Claude Code, so nothing says that other models work.
      ("Newname limit", null),
      ("Organization limit", null),
      ("Weekly limit", null),
      ("weekly limit", null),
      ("session limit", null),
      ("5-hour limit", null),
      ("usage limit", null),
      ("limit", null),
    ]) {
      final interruption =
          map(text: "You've hit your $limit · resets 6pm (Europe/Sofia)", fields: const {}) ??
          fail("quota was not recognized: $limit");
      expect(interruption.limitedModel, model, reason: limit);
    }
  });

  test("a model's limit covers its family, ids outside the catalog too", () {
    for (final (modelId, isCovered) in [
      ("opus", true),
      ("opus[1m]", true),
      ("claude-opus-4-1-20250805", true),
      ("sonnet", false),
      ("claude-sonnet-5-6", false),
      // A name of no known family: its turn may be the one that hit the limit.
      ("claude-newname-6", true),
      ("octopus", true),
    ]) {
      expect(
        const ClaudePluginDescriptor().modelLimitCovers(limitedModel: "Opus", modelId: modelId),
        isCovered,
        reason: modelId,
      );
    }
  });

  test("a model of no known family is logged once, by name", () {
    final previous = Log.sink;
    addTearDown(() => Log.sink = previous);
    final lines = <String>[];
    Log.sink = lines.add;
    for (final modelId in ["claude-nextname-6", "claude-nextname-6", "custom-large", "sonnet"]) {
      const ClaudePluginDescriptor().modelLimitCovers(limitedModel: "Opus", modelId: modelId);
    }
    expect(lines, [contains("claude-nextname-6"), contains("custom-large")]);
  });

  test("an unknown limit is logged by its name, without the rest of the message", () {
    final previous = Log.sink;
    addTearDown(() => Log.sink = previous);
    final lines = <String>[];
    Log.sink = lines.add;
    for (final known in ["session ", "weekly ", "5-hour ", "usage ", "", "Opus "]) {
      map(text: "You've hit your ${known}limit · resets 6pm (Europe/Sofia)", fields: const {});
    }
    expect(lines, isEmpty);
    map(text: "You've hit your Organization limit · resets 6pm (Europe/Sofia)", fields: const {});
    expect(lines.single, allOf(contains("'Organization'"), isNot(contains("6pm"))));
  });

  group("after a rate-limit frame", () {
    const sentence = "You've hit your session limit · resets 6:30pm (Europe/Sofia)";
    final sentenceReset = DateTime.utc(2026, 9, 23, 15, 30);
    final frameReset = DateTime.utc(2026, 9, 25, 9);
    late List<String> lines;

    setUp(() {
      final previous = Log.sink;
      addTearDown(() => Log.sink = previous);
      lines = [];
      Log.sink = lines.add;
    });

    Map<String, Object?> info({required String status, required String? type, required DateTime resetsAt}) => {
      "status": status,
      "resetsAt": resetsAt.millisecondsSinceEpoch ~/ 1000,
      "rateLimitType": ?type,
    };

    void expectLimit({
      required Map<String, Object?> rateLimitInfo,
      required String text,
      required DateTime resetAt,
      required String? limitedModel,
    }) {
      final interruption =
          mapAfter(rateLimitInfo: rateLimitInfo, text: text, fields: const {}) ?? fail("not reported: $text");
      expect(
        interruption.reset,
        isA<PluginQuotaResetKnown>().having((reset) => reset.resetAt, "resetAt", resetAt),
        reason: "$rateLimitInfo, $text",
      );
      expect(interruption.limitedModel, limitedModel, reason: "$rateLimitInfo, $text");
    }

    test("a rejected one gives the reset and the kind of limit, whatever the error says", () {
      for (final (type, limitedModel) in [
        ("five_hour", null),
        ("seven_day", null),
        ("seven_day_overage_included", null),
        ("overage", null),
        ("seven_day_opus", "Opus"),
        ("seven_day_sonnet", "Sonnet"),
      ]) {
        for (final text in ["Usage is used up", "You've hit your limit · resets 6:30pm (Europe/Sofia)"]) {
          expectLimit(
            rateLimitInfo: info(status: "rejected", type: type, resetsAt: frameReset),
            text: text,
            resetAt: frameReset,
            limitedModel: limitedModel,
          );
        }
      }
      expectLimit(
        rateLimitInfo: info(status: "rejected", type: "seven_day_opus", resetsAt: frameReset),
        text: "You've hit your Opus limit · resets 6:30pm (Europe/Sofia)",
        resetAt: frameReset,
        limitedModel: "Opus",
      );
      expect(lines, isEmpty);
    });

    test("one whose reset is past, or that isn't rejected, changes nothing", () {
      for (final (status, resetsAt) in [
        ("rejected", observedAt.subtract(const Duration(minutes: 1))),
        ("allowed", frameReset),
        ("allowed_warning", frameReset),
        ("paused", frameReset),
      ]) {
        final rateLimitInfo = info(status: status, type: "seven_day_opus", resetsAt: resetsAt);
        expectLimit(rateLimitInfo: rateLimitInfo, text: sentence, resetAt: sentenceReset, limitedModel: null);
        expect(mapAfter(rateLimitInfo: rateLimitInfo, text: "429 Too many requests", fields: const {}), isNull);
      }
    });

    test("an unknown or missing kind is not used, and logged once per refused turn", () {
      for (final type in ["seven_day_newfamily", null]) {
        final rateLimitInfo = info(status: "rejected", type: type, resetsAt: frameReset);
        lines.clear();
        expect(mapAfter(rateLimitInfo: rateLimitInfo, text: "Usage is used up", fields: const {}), isNull);
        expect(lines.single, contains("'$type'"));
        expectLimit(rateLimitInfo: rateLimitInfo, text: sentence, resetAt: sentenceReset, limitedModel: null);
        expectLimit(
          rateLimitInfo: rateLimitInfo,
          text: "You've hit your Opus limit · resets 6:30pm (Europe/Sofia)",
          resetAt: sentenceReset,
          limitedModel: "Opus",
        );
        expect(lines, hasLength(3));
      }
    });

    test("one whose reset passed before the error arrived is not used", () {
      final rateLimitInfo = info(
        status: "rejected",
        type: "five_hour",
        resetsAt: observedAt.add(const Duration(seconds: 1)),
      );
      PluginQuotaInterruption? arriving({required Duration after}) =>
          mapAfter(rateLimitInfo: rateLimitInfo, text: "Usage is used up", fields: const {}, arrivesAfter: after);
      expect(arriving(after: Duration.zero), isNotNull);
      expect(arriving(after: const Duration(seconds: 2)), isNull);
    });

    test("one with no usable reset still tells the limit, with the error's reset if it has one", () {
      for (final resetsAt in <Object?>[null, "soon", double.infinity, -1, 99999999999999, 1798604400000]) {
        final rateLimitInfo = {"status": "rejected", "rateLimitType": "seven_day_opus", "resetsAt": resetsAt};
        final bare = mapAfter(rateLimitInfo: rateLimitInfo, text: "Usage is used up", fields: const {});
        expect(bare?.reset, isA<PluginQuotaResetUnknown>(), reason: "$resetsAt");
        expect(bare?.limitedModel, "Opus", reason: "$resetsAt");
        expectLimit(
          rateLimitInfo: rateLimitInfo,
          text: "You've hit your Opus limit · resets 6:30pm (Europe/Sofia)",
          resetAt: sentenceReset,
          limitedModel: "Opus",
        );
      }
    });

    test("the error wins when the two disagree on whose limit it is", () {
      for (final (type, name, limitedModel) in [
        ("seven_day_opus", "session", null),
        ("five_hour", "Opus", "Opus"),
        ("seven_day_sonnet", "Opus", "Opus"),
      ]) {
        lines.clear();
        expectLimit(
          rateLimitInfo: info(status: "rejected", type: type, resetsAt: frameReset),
          text: "You've hit your $name limit · resets 6:30pm (Europe/Sofia)",
          resetAt: sentenceReset,
          limitedModel: limitedModel,
        );
        expect(lines.single, allOf(contains("'$type'"), contains("'$name'")));
      }
    });
  });

  test("a reset without a zone is read in this computer's zone", () {
    const timestamp = {"timestamp": "2026-12-15T12:00:00Z"};
    final observed = DateTime.parse(timestamp["timestamp"] ?? "").toLocal();
    final today = DateTime(observed.year, observed.month, observed.day);
    for (final (reset, local) in [
      ("11:59pm", today.add(const Duration(hours: 23, minutes: 59))),
      ("Dec 20, 6pm", DateTime(2026, 12, 20, 18)),
    ]) {
      final interruption =
          map(text: "You've hit your 5-hour limit • resets $reset", fields: timestamp) ??
          fail("quota without a zone was not recognized: $reset");
      expect((interruption.reset as PluginQuotaResetKnown).resetAt, local.toUtc(), reason: reset);
    }
  });

  test("a date-less reset already past on the observed local date is the next day's", () {
    for (final (text, timestamp, resetAt) in [
      (
        "You've hit your weekly limit · resets 4am (Europe/Sofia)",
        "2026-12-10T09:11:24.947Z",
        DateTime.utc(2026, 12, 11, 2),
      ),
      (
        "You've hit your session limit · resets 4pm (Europe/Sofia)",
        "2026-09-23T14:12:51Z",
        DateTime.utc(2026, 9, 24, 13),
      ),
      (
        "You've hit your weekly limit · resets 6pm (America/Los_Angeles)",
        "2026-11-06T03:00:00Z",
        DateTime.utc(2026, 11, 7, 2),
      ),
    ]) {
      final interruption = map(text: text, fields: {"timestamp": timestamp}) ?? fail("quota was not recognized: $text");
      expect((interruption.reset as PluginQuotaResetKnown).resetAt, resetAt, reason: text);
    }
  });

  test("a reset is the same instant whether it is announced before or after midnight", () {
    for (final (text, before, after, resetAt) in [
      (
        "You've hit your weekly limit · resets Dec 26 at 2am (Europe/Sofia)",
        "2026-12-25T21:50:00Z",
        "2026-12-25T22:10:00Z",
        DateTime.utc(2026, 12, 26),
      ),
      (
        "You've hit your weekly limit · resets Nov 19 at 6pm (America/Los_Angeles)",
        "2026-11-19T07:50:00Z",
        "2026-11-19T08:10:00Z",
        DateTime.utc(2026, 11, 20, 2),
      ),
      (
        "You've hit your weekly limit · resets 4am (Europe/Sofia)",
        "2026-12-10T21:50:00Z",
        "2026-12-10T22:10:00Z",
        DateTime.utc(2026, 12, 11, 2),
      ),
      (
        "You've hit your weekly limit · resets 6pm (America/Los_Angeles)",
        "2026-11-06T07:50:00Z",
        "2026-11-06T08:10:00Z",
        DateTime.utc(2026, 11, 7, 2),
      ),
      (
        "You've hit your session limit · resets 6:30pm (Europe/Sofia)",
        "2026-09-22T20:50:00Z",
        "2026-09-22T21:10:00Z",
        DateTime.utc(2026, 9, 23, 15, 30),
      ),
      (
        "You've hit your session limit · resets 3:30am (Europe/Sofia)",
        "2026-09-22T20:50:00Z",
        "2026-09-22T21:10:00Z",
        DateTime.utc(2026, 9, 23, 0, 30),
      ),
    ]) {
      for (final timestamp in [before, after]) {
        final interruption =
            map(text: text, fields: {"timestamp": timestamp}) ?? fail("quota was not recognized: $text");
        expect(
          interruption.reset,
          isA<PluginQuotaResetKnown>().having((reset) => reset.resetAt, "resetAt", resetAt),
          reason: "$text at $timestamp",
        );
      }
    }
  });

  test("ordinary text, subagents, billing errors and generic 429s are not quota observations", () {
    const text = "You've hit your session limit · resets 6:30pm (Europe/Sofia)";
    for (final fields in [
      {"error": null},
      {"error": "billing_error"},
      {"parent_tool_use_id": "child-tool"},
      {
        "message": {
          "id": "",
          "content": [
            {"type": "text", "text": text},
          ],
        },
      },
    ]) {
      expect(map(text: text, fields: fields), isNull);
    }
    for (final text in ["429 Too many requests", "Connection reset by peer", "Please reset your API key"]) {
      expect(map(text: text, fields: const {}), isNull);
    }
  });
}
