import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show PlatformOs;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginTurnUsage;
import "package:sesori_shared/sesori_shared.dart" show Harness;

import "../../api/models/record_harness_turn_usage_request.dart";

extension HarnessProductAnalyticsMapper on Harness {
  /// The name turns of this harness are counted under. Return null for a
  /// harness whose turns are deliberately not counted.
  ProductAnalyticsHarness? toProductAnalytics() => switch (this) {
    Harness.opencode => ProductAnalyticsHarness.opencode,
    Harness.codex => ProductAnalyticsHarness.codex,
    Harness.copilot => ProductAnalyticsHarness.githubCopilot,
    Harness.cursor => ProductAnalyticsHarness.cursor,
    Harness.claude => ProductAnalyticsHarness.claudeCode,
    Harness.hermes => ProductAnalyticsHarness.hermesAgent,
    Harness.pi => ProductAnalyticsHarness.pi,
    Harness.omp => ProductAnalyticsHarness.ohMyPi,
    Harness.deepseek => ProductAnalyticsHarness.deepseek,
    Harness.grok => ProductAnalyticsHarness.grokBuild,
    Harness.antigravity => ProductAnalyticsHarness.antigravity,
    Harness.muse => ProductAnalyticsHarness.museCode,
  };
}

extension PlatformOsProductAnalyticsMapper on PlatformOs {
  ProductAnalyticsPlatform toProductAnalytics() => switch (this) {
    PlatformOs.macos => ProductAnalyticsPlatform.macos,
    PlatformOs.linux => ProductAnalyticsPlatform.linux,
    PlatformOs.windows => ProductAnalyticsPlatform.windows,
  };
}

extension PluginTurnUsageProductAnalyticsMapper on PluginTurnUsage {
  HarnessTurnUsageParams toProductAnalytics({required ProductAnalyticsHarness harness}) => HarnessTurnUsageParams(
    harness: harness,
    inputTokens: inputTokens.toString(),
    cacheReadTokens: cacheReadTokens?.toString(),
    cacheWriteTokens: cacheWriteTokens?.toString(),
    outputTokens: outputTokens.toString(),
  );
}
