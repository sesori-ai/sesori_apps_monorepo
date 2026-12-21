// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'record_harness_turn_usage_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$RecordHarnessTurnUsageRequestToJson(
  _RecordHarnessTurnUsageRequest instance,
) => <String, dynamic>{
  'schemaVersion': instance.schemaVersion,
  'platform': _$ProductAnalyticsPlatformEnumMap[instance.platform]!,
  'appVersion': instance.appVersion,
  'name': instance.name,
  'occurredAtMicros': instance.occurredAtMicros,
  'params': instance.params.toJson(),
};

const _$ProductAnalyticsPlatformEnumMap = {
  ProductAnalyticsPlatform.macos: 'MACOS',
  ProductAnalyticsPlatform.linux: 'LINUX',
  ProductAnalyticsPlatform.windows: 'WINDOWS',
};

Map<String, dynamic> _$HarnessTurnUsageParamsToJson(
  _HarnessTurnUsageParams instance,
) => <String, dynamic>{
  'harness': _$ProductAnalyticsHarnessEnumMap[instance.harness]!,
  'input_tokens': instance.inputTokens,
  'cache_read_tokens': ?instance.cacheReadTokens,
  'cache_write_tokens': ?instance.cacheWriteTokens,
  'output_tokens': instance.outputTokens,
};

const _$ProductAnalyticsHarnessEnumMap = {
  ProductAnalyticsHarness.opencode: 'opencode',
  ProductAnalyticsHarness.codex: 'codex',
  ProductAnalyticsHarness.githubCopilot: 'github_copilot',
  ProductAnalyticsHarness.cursor: 'cursor',
  ProductAnalyticsHarness.claudeCode: 'claude_code',
  ProductAnalyticsHarness.hermesAgent: 'hermes_agent',
  ProductAnalyticsHarness.pi: 'pi',
  ProductAnalyticsHarness.ohMyPi: 'oh_my_pi',
  ProductAnalyticsHarness.deepseek: 'deepseek',
  ProductAnalyticsHarness.grokBuild: 'grok_build',
  ProductAnalyticsHarness.antigravity: 'antigravity',
  ProductAnalyticsHarness.museCode: 'muse_code',
};
