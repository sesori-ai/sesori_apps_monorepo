import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:test/test.dart";

void main() {
  group("BridgeCrashTraceParser", () {
    const List<String> frames = <String>[
      "#0      _parseSecretEnvelope (package:sesori_bridge/src/secrets/secret_envelope.dart:41:7)",
      "#1      SecretStore.read (package:sesori_bridge/src/secrets/secret_store.dart:88:12)",
      "#2      RunWithSecretHandler.handle (package:sesori_bridge/src/tools/run_with_secret_handler.dart:57:31)",
      "<asynchronous suspension>",
      "#3      ToolRouter.dispatch (package:sesori_bridge/src/tools/tool_router.dart:120:5)",
      "#4      _rootRunUnary (dart:async/zone.dart:1538:47)",
    ];

    BridgeCrashTraceParser parse({required List<String> lines}) {
      final BridgeCrashTraceParser parser = BridgeCrashTraceParser();
      for (final String line in lines) {
        parser.addLine(line: line);
      }
      return parser;
    }

    test("keeps the type and frames of a multi-line FormatException and drops its message", () {
      final BridgeCrashTraceParser parser = parse(
        lines: <String>[
          "[bridge] starting tool call",
          "Unhandled exception:",
          "FormatException: Unexpected character (at character 13)",
          "sk-live-SECRETPART-abc",
          ...frames,
        ],
      );

      final BridgeCrashTrace? trace = parser.trace;
      expect(trace?.type, "FormatException");
      expect(trace?.frames, <String>[
        for (final String frame in frames)
          if (frame.startsWith("#")) frame,
      ]);
      final String report = "${BridgeCrash(type: trace?.type ?? "")} ${trace?.stackTrace}";
      expect(report, isNot(contains("SECRETPART")));
      expect(report, isNot(contains("Unexpected character")));
    });

    test("reports no trace when stderr had no unhandled exception", () {
      final BridgeCrashTraceParser parser = parse(lines: <String>["#0 looks like a frame", "plain output"]);

      expect(parser.trace, isNull);
    });

    test("a thrown value without a type prefix becomes the unknown type", () {
      final BridgeCrashTraceParser parser = parse(lines: <String>["Unhandled exception:", "sk-live-SECRET", ...frames]);

      expect(parser.trace?.type, BridgeCrashTraceParser.unknownType);
    });

    test("a later unhandled exception replaces the earlier one", () {
      final BridgeCrashTraceParser parser = parse(
        lines: <String>[
          "Unhandled exception:",
          "FormatException: first",
          "#0 first (package:a/a.dart:1:1)",
          "Unhandled exception:",
          "StateError: second",
          "#0 second (package:b/b.dart:2:2)",
        ],
      );

      expect(parser.trace?.type, "StateError");
      expect(parser.trace?.frames, <String>["#0 second (package:b/b.dart:2:2)"]);
    });
  });
}
