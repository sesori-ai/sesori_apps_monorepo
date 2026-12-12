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
        "muse",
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
    const carryingBeforeProbes = [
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

    // Hermes joins only once a probe finds a release that supports them, and
    // then only while its profile has no MCP servers of its own; DeepSeek only
    // once a probe or its running adapter shows 0.3.0 or newer. Their
    // descriptor tests cover both. Muse withholds Sesori's MCP server in the
    // untrusted workspace it runs in, so it never carries them.
    test("excluding Hermes and DeepSeek before their versions are probed", () {
      expect(carrying(), unorderedEquals(carryingBeforeProbes));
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
