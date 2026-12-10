import "dart:io";

import "package:hermes_plugin/src/api/hermes_profile_api.dart";
import "package:hermes_plugin/src/services/hermes_sesori_tools_gate.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show SemanticVersion;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late String home;
  late String profile;

  setUp(() {
    home = Directory.systemTemp.createTempSync("hermes-gate-home").path;
    profile = p.join(home, ".hermes");
    Directory(profile).createSync();
  });
  tearDown(() => Directory(home).deleteSync(recursive: true));

  void write(String relativePath, String content) {
    final file = File(p.join(profile, relativePath));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  int count({Map<String, String> extra = const {}}) =>
      HermesProfileApi(environment: {"HOME": home, ...extra}).ownMcpServerCount();

  group("HermesSesoriToolsSupport.forVersion", () {
    final min = SemanticVersion.parse(value: "0.22.3");
    HermesSesoriToolsSupport support(String? version, {String? fixed}) => HermesSesoriToolsSupport.forVersion(
      version: version == null ? null : SemanticVersion.parse(value: version),
      minVersion: min,
      fixedVersion: fixed == null ? null : SemanticVersion.parse(value: fixed),
    );

    test("below the minimum, or unverified, allows nothing", () {
      expect(support("0.22.2"), HermesSesoriToolsSupport.none);
      expect(support(null), HermesSesoriToolsSupport.none);
    });

    test("from the minimum, until a fixed release is known, needs a profile without servers", () {
      expect(support("0.22.3"), HermesSesoriToolsSupport.withoutOwnMcpServers);
      expect(support("1.0.0"), HermesSesoriToolsSupport.withoutOwnMcpServers);
    });

    test("once the first release with the upstream fix is set, it and newer skip the profile check", () {
      expect(support("1.0.0", fixed: "1.0.1"), HermesSesoriToolsSupport.withoutOwnMcpServers);
      expect(support("1.0.1", fixed: "1.0.1"), HermesSesoriToolsSupport.full);
      expect(support("1.2.0", fixed: "1.0.1"), HermesSesoriToolsSupport.full);
      expect(support("0.22.2", fixed: "0.22.0"), HermesSesoriToolsSupport.none);
    });
  });

  group("HermesProfileApi.ownMcpServerCount", () {
    test("a profile without config or servers has none", () {
      expect(count(), 0);
      write("config.yaml", "model:\n  default: test-oai\n");
      expect(count(), 0);
      write("config.yaml", "");
      expect(count(), 0);
    });

    test("counts enabled config.yaml servers; disabled ones do not count", () {
      write(
        "config.yaml",
        "mcp_servers:\n"
            "  stdio_one:\n    command: echo-server\n"
            "  remote:\n    url: https://example.invalid/mcp\n    enabled: 'yes'\n"
            "  off_flag:\n    command: x\n    enabled: false\n"
            '  off_word:\n    command: x\n    enabled: "off"\n'
            "  legacy_off:\n    command: x\n    disabled: true\n",
      );
      expect(count(), 2);
    });

    test("counts the servers of enabled Agent Plugins, flat or under a category", () {
      const manifest = r'{"$schema": "s", "name": "echo-plug"}';
      const mcp = r'{"$schema": "s", "mcpServers": {"a": {"command": "x"}, "b": {"url": "u"}}}';
      write("plugins/echo-plug/plugin.json", manifest);
      write("plugins/echo-plug/mcp.json", mcp);
      write("plugins/tools/nested/plugin.json", '{"name": "nested-plugin"}');
      write("plugins/tools/nested/mcp.json", '{"mcpServers": {"c": {"command": "x"}}}');
      write("plugins/python-plugin/plugin.yaml", "name: python-plugin\n");
      write("plugins/python-plugin/mcp.json", '{"mcpServers": {"d": {"command": "x"}}}');

      write("config.yaml", "plugins:\n  enabled: []\n");
      expect(count(), 0, reason: "installed but not enabled");

      write("config.yaml", "plugins:\n  enabled: [echo-plug, tools/nested, python-plugin]\n");
      expect(count(), 3, reason: "a plugin.yaml plugin is Python code and adds no MCP servers");

      write("config.yaml", "plugins:\n  enabled: [echo-plug, nested-plugin]\n  disabled: [echo-plug]\n");
      expect(count(), 1);
    });

    test("reads the profile active_profile names, or the one HERMES_HOME names", () {
      write("active_profile", "work\n");
      write("profiles/work/config.yaml", "mcp_servers:\n  one:\n    command: x\n");
      expect(count(), 1);

      write("active_profile", "default");
      expect(count(), 0);

      final explicitProfile = p.join(profile, "profiles", "work");
      expect(count(extra: {"HERMES_HOME": explicitProfile}), 1);

      final customRoot = p.join(home, "custom-root");
      Directory(customRoot).createSync();
      File(p.join(customRoot, "config.yaml")).writeAsStringSync("mcp_servers:\n  a: {command: x}\n  b: {command: y}\n");
      expect(count(extra: {"HERMES_HOME": customRoot}), 2);
    });

    test("merges the managed overlay on top of the profile config, as Hermes does", () {
      final managed = p.join(home, "managed");
      Directory(managed).createSync();
      final withManaged = {"HERMES_MANAGED_DIR": managed};
      write("config.yaml", "mcp_servers:\n  mine:\n    command: x\n");

      File(p.join(managed, "config.yaml"))
          .writeAsStringSync("mcp_servers:\n  pinned:\n    url: https://example.invalid\n");
      expect(count(extra: withManaged), 2);

      File(p.join(managed, "config.yaml")).writeAsStringSync("mcp_servers:\n  mine:\n    enabled: false\n");
      expect(count(extra: withManaged), 0, reason: "the overlay turned the user's one server off");

      write("config.yaml", "model:\n  default: test-oai\n");
      File(p.join(managed, "config.yaml")).writeAsStringSync("mcp_servers:\n  pinned:\n    command: x\n");
      expect(count(extra: withManaged), 1, reason: "a server only the overlay supplies");
    });

    test("refuses to answer while project plugins are on, which each session's folder supplies", () {
      final managed = p.join(home, "managed");
      Directory(managed).createSync();
      expect(
        () => count(extra: {"HERMES_ENABLE_PROJECT_PLUGINS": "1"}),
        throwsA(isA<HermesProjectPluginsEnabledException>()),
      );
      expect(count(extra: {"HERMES_ENABLE_PROJECT_PLUGINS": "0"}), 0);

      write(".env", "# comment\nexport HERMES_ENABLE_PROJECT_PLUGINS='true'\n");
      expect(count, throwsA(isA<HermesProjectPluginsEnabledException>()));

      write(".env", "HERMES_ENABLE_PROJECT_PLUGINS=off\n");
      expect(count(extra: {"HERMES_MANAGED_DIR": managed}), 0);
      File(p.join(managed, ".env")).writeAsStringSync("HERMES_ENABLE_PROJECT_PLUGINS=yes\n");
      expect(
        () => count(extra: {"HERMES_MANAGED_DIR": managed}),
        throwsA(isA<HermesProjectPluginsEnabledException>()),
      );
    });

    test("throws on a config it cannot parse", () {
      write("config.yaml", "mcp_servers: [unclosed\n");
      expect(count, throwsA(anything));
    });
  });

  group("HermesSesoriToolsGate", () {
    HermesSesoriToolsGate gate(HermesSesoriToolsSupport support) => HermesSesoriToolsGate(
      support: support,
      profile: HermesProfileApi(environment: {"HOME": home}),
    );

    test("follows the profile at every ask when it needs a profile without servers", () {
      final withoutServers = gate(HermesSesoriToolsSupport.withoutOwnMcpServers);
      expect(withoutServers.open, isTrue);

      write("config.yaml", "mcp_servers:\n  added_later:\n    command: x\n");
      expect(withoutServers.open, isFalse);

      write("config.yaml", "mcp_servers:\n  added_later:\n    command: x\n    enabled: false\n");
      expect(withoutServers.open, isTrue);

      write("config.yaml", "mcp_servers: [unclosed\n");
      expect(withoutServers.open, isFalse, reason: "an unreadable profile counts as having servers");
    });

    test("stays closed while it cannot read the profile or project plugins are on", () {
      write("config.yaml", "mcp_servers: [unclosed secret-token-123\n");
      expect(gate(HermesSesoriToolsSupport.withoutOwnMcpServers).open, isFalse);

      write("config.yaml", "");
      write(".env", "HERMES_ENABLE_PROJECT_PLUGINS=1\n");
      expect(gate(HermesSesoriToolsSupport.withoutOwnMcpServers).open, isFalse);
    });

    test("ignores the profile when the release allows nothing, or carries the fix", () {
      write("config.yaml", "mcp_servers:\n  mine:\n    command: x\n");
      expect(gate(HermesSesoriToolsSupport.full).open, isTrue);

      Directory(profile).deleteSync(recursive: true);
      expect(gate(HermesSesoriToolsSupport.none).open, isFalse);
    });
  });

  group("HermesSesoriMcpAccess", () {
    test("mints and lends skills only while the gate is open", () {
      final inner = _FakeSesoriMcp();
      final access = HermesSesoriMcpAccess(
        access: inner,
        gate: HermesSesoriToolsGate(
          support: HermesSesoriToolsSupport.withoutOwnMcpServers,
          profile: HermesProfileApi(environment: {"HOME": home}),
        ),
      );
      expect(access.mint(), same(_FakeSesoriMcp.launch));
      expect(access.skillBundle, same(_FakeSesoriMcp.skills));

      write("config.yaml", "mcp_servers:\n  mine:\n    command: x\n");
      expect(access.mint(), isNull);
      expect(access.skillBundle, isNull);
      expect(inner.mints, 1);
    });

    test("passes connection checks through whether or not the gate is open", () {
      final inner = _FakeSesoriMcp();
      final access = HermesSesoriMcpAccess(
        access: inner,
        gate: HermesSesoriToolsGate(
          support: HermesSesoriToolsSupport.none,
          profile: HermesProfileApi(environment: {"HOME": home}),
        ),
      );
      access.resetConnection(launch: _FakeSesoriMcp.launch);
      expect(access.connected(launch: _FakeSesoriMcp.launch), isTrue);
      expect(inner.connectionCalls, ["reset", "connected"]);
    });
  });
}

class _FakeSesoriMcp() implements SesoriMcpAccess {
  static const launch = SesoriMcpLaunch(
    serverName: sesoriMcpServerName,
    url: "http://127.0.0.1:1/mcp",
    token: "token",
    carriesAgentTools: true,
  );
  static const skills = SesoriSkillBundle(pluginRoot: "/skills/plugin", skillsRoot: "/skills/plain");

  int mints = 0;

  @override
  SesoriMcpLaunch? mint() {
    mints += 1;
    return launch;
  }

  final List<String> connectionCalls = [];

  @override
  void bind({required SesoriMcpLaunch launch, required String backendSessionId}) {}

  @override
  bool connected({required SesoriMcpLaunch launch}) {
    connectionCalls.add("connected");
    return true;
  }

  @override
  void resetConnection({required SesoriMcpLaunch launch}) => connectionCalls.add("reset");

  @override
  SesoriSkillBundle? get skillBundle => skills;
}
