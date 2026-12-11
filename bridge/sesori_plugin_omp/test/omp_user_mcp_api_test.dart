import "dart:convert";
import "dart:io";

import "package:omp_plugin/omp_plugin.dart";
import "package:test/test.dart";

void main() {
  group("OmpUserMcpApi", () {
    late Directory home;
    late OmpUserMcpApi api;

    setUp(() {
      home = Directory.systemTemp.createTempSync("omp-user-mcp-");
      api = OmpUserMcpApi(homeDirectory: home.path, stateDirectory: "${home.path}/state");
    });

    tearDown(() => home.deleteSync(recursive: true));

    void writeUserConfig(String content) {
      Directory("${home.path}/.omp/agent").createSync(recursive: true);
      File("${home.path}/.omp/agent/mcp.json").writeAsStringSync(content);
    }

    test("names every server of the user's mcp.json in mcp.acpServers", () async {
      writeUserConfig(
        jsonEncode({
          "mcpServers": {
            "linear": {"type": "http", "url": "https://mcp.linear.app/mcp"},
            "probe": {
              "command": "python3",
              "args": ["server.py"],
              "enabled": false,
            },
          },
        }),
      );

      final arguments = await api.overlayArguments();

      final overlay = "${home.path}/state/omp-acp-mcp.yml";
      expect(arguments, ["--config", overlay]);
      expect(jsonDecode(File(overlay).readAsStringSync()), {
        "mcp": {
          "acpServers": ["linear", "probe"],
        },
      });
    });

    for (final selection in ["[]", "[probe]"]) {
      test("leaves an explicit mcp.acpServers: $selection to OMP", () async {
        writeUserConfig(
          jsonEncode({
            "mcpServers": {"probe": <String, dynamic>{}, "linear": <String, dynamic>{}},
          }),
        );
        File("${home.path}/.omp/agent/config.yml")
            .writeAsStringSync("modelRoles:\n  default: x\nmcp:\n  acpServers: $selection\n");

        expect(await api.overlayArguments(), isEmpty);
      });
    }

    test("infers the selection when config.yml has no mcp.acpServers", () async {
      writeUserConfig(
        jsonEncode({
          "mcpServers": {"probe": <String, dynamic>{}},
        }),
      );
      File("${home.path}/.omp/agent/config.yml").writeAsStringSync("mcp:\n  startupTimeoutMs: 500\n");

      expect(await api.overlayArguments(), ["--config", "${home.path}/state/omp-acp-mcp.yml"]);
    });

    test("throws on an unparsable config.yml or a non-object mcp.json", () async {
      writeUserConfig("[1, 2]");
      await expectLater(api.overlayArguments(), throwsFormatException);
      File("${home.path}/.omp/agent/config.yml").writeAsStringSync("mcp: [unclosed");
      await expectLater(api.overlayArguments(), throwsA(anything));
    });

    test("adds nothing when the user has no MCP servers", () async {
      expect(await api.overlayArguments(), isEmpty);
      writeUserConfig(jsonEncode({"mcpServers": <String, dynamic>{}}));
      expect(await api.overlayArguments(), isEmpty);
    });

    test("adds nothing without a home directory", () async {
      final api = OmpUserMcpApi(homeDirectory: null, stateDirectory: "${home.path}/state");
      expect(await api.overlayArguments(), isEmpty);
    });
  });
}
