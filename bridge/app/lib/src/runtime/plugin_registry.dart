import "package:antigravity_plugin/antigravity_plugin.dart" show AntigravityPluginDescriptor;
import "package:claude_plugin/claude_plugin.dart" show ClaudePluginDescriptor;
import "package:codex_plugin/codex_plugin.dart" show CodexPluginDescriptor;
import "package:copilot_plugin/copilot_plugin.dart" show CopilotPluginDescriptor;
import "package:cursor_plugin/cursor_plugin.dart" show CursorPluginDescriptor;
import "package:deepseek_plugin/deepseek_plugin.dart" show DeepSeekPluginDescriptor, DeepSeekProbedVersion;
import "package:grok_plugin/grok_plugin.dart" show GrokPluginDescriptor;
import "package:hermes_plugin/hermes_plugin.dart"
    show HermesPluginDescriptor, HermesProbedVersion, hermesProcessEnvironment;
import "package:muse_plugin/muse_plugin.dart" show MusePluginDescriptor;
import "package:omp_plugin/omp_plugin.dart" show OmpPluginDescriptor;
import "package:opencode_plugin/opencode_plugin.dart" show OpenCodePluginDescriptor;
import "package:pi_plugin/pi_plugin.dart" show PiPluginDescriptor;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show BridgePluginDescriptor;

/// Every plugin this bridge build knows how to run.
///
/// Descriptors are side-effect free, except that Hermes reads its profile
/// files when asked whether it carries Sesori's tools. Registration does not
/// imply setup readiness, eligibility, or a running backend generation.
final List<BridgePluginDescriptor> knownPlugins = bridgePlugins(hermesEnvironment: hermesProcessEnvironment);

/// [knownPlugins], with Hermes reading its profile from the HOME and
/// `HERMES_HOME` in [hermesEnvironment], so tests need not depend on the
/// machine's real Hermes profile.
List<BridgePluginDescriptor> bridgePlugins({required Map<String, String> Function() hermesEnvironment}) =>
    List.unmodifiable([
      OpenCodePluginDescriptor.production(),
      AntigravityPluginDescriptor.production(),
      CodexPluginDescriptor.production(),
      CopilotPluginDescriptor.production(),
      const CursorPluginDescriptor(),
      const ClaudePluginDescriptor(),
      HermesPluginDescriptor(profileEnvironment: hermesEnvironment, probed: HermesProbedVersion()),
      PiPluginDescriptor.production(),
      OmpPluginDescriptor.production(),
      DeepSeekPluginDescriptor(probed: DeepSeekProbedVersion()),
      const GrokPluginDescriptor(),
      MusePluginDescriptor.production(),
    ]);

/// Product-preferred default when OpenCode is selectable. Lifecycle policy
/// falls back to the first selectable registration when it is not.
String get preferredDefaultPluginId => OpenCodePluginDescriptor.production().id;
