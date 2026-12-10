import "dart:io" as io;

import "package:antigravity_plugin/antigravity_plugin.dart" show AntigravityIdentity;
import "package:sesori_bridge/src/runtime/plugin_registry.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginConfig, PluginControlCapability;
import "package:sesori_shared/sesori_shared.dart" show Harness;
import "package:test/test.dart";

void main() {
  test("registry contains every bundled plugin exactly once", () {
    final ids = knownPlugins.map((plugin) => plugin.id).toList();

    expect(
      ids,
      unorderedEquals([
        "opencode",
        AntigravityIdentity.pluginId,
        "codex",
        "copilot",
        "cursor",
        "claude",
        "hermes",
        "pi",
        "omp",
        "deepseek",
        "grok",
      ]),
    );
  });

  test("OpenCode remains the preferred default", () {
    expect(preferredDefaultPluginId, Harness.opencode.name);
  });

  test("Antigravity remains a plugin-owned opaque identity", () {
    final descriptor = knownPlugins.singleWhere((plugin) => plugin.id == AntigravityIdentity.pluginId);

    expect(descriptor.id, Harness.antigravity.name);
    expect(descriptor.displayName, AntigravityIdentity.displayName);
    expect(descriptor.options.map((option) => option.name), contains("bin"));
    expect(descriptor.managementCapabilities(config: const PluginConfig(values: {"bin": null})), {
      PluginControlCapability.lifecycle,
      PluginControlCapability.setupRefresh,
      PluginControlCapability.idleTimeout,
      PluginControlCapability.authentication,
      PluginControlCapability.install,
    });
  });

  group("Sesori and its agents can run on every harness that gives its sessions Sesori's tools", () {
    // list_harnesses, Sesori setup and create_agent accept exactly these.
    const carryingWithoutHermes = [
      "opencode",
      AntigravityIdentity.pluginId,
      "codex",
      "copilot",
      "claude",
      "pi",
      "omp",
      "grok",
      "cursor",
    ];
    late io.Directory home;

    setUp(() => home = io.Directory.systemTemp.createTempSync("plugin-registry-hermes-home"));
    tearDown(() => home.deleteSync(recursive: true));

    Iterable<String> carrying() => bridgePlugins(
      hermesEnvironment: () => {"HOME": home.path},
    ).where((plugin) => plugin.injectsSesoriTools).map((plugin) => plugin.id);

    test("including Hermes while its profile has no MCP servers of its own", () {
      expect(carrying(), unorderedEquals([...carryingWithoutHermes, "hermes"]));
    });

    test("excluding Hermes once its profile has an MCP server of its own", () {
      io.Directory("${home.path}/.hermes").createSync();
      io.File("${home.path}/.hermes/config.yaml").writeAsStringSync("mcp_servers:\n  own:\n    command: own-server\n");

      expect(carrying(), unorderedEquals(carryingWithoutHermes));
    });
  });

  test("registered descriptors remain inert declarations", () {
    for (final plugin in knownPlugins) {
      expect(plugin.id, isNotEmpty);
      expect(plugin.displayName, isNotEmpty);
      expect(plugin.options.map((option) => option.name).toSet(), hasLength(plugin.options.length));
    }
  });
}
