import "dart:io" show Directory, FileSystemException;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/claude_command_files_api.dart";
import "../api/models/claude_backend_catalog_dto.dart";
import "../foundation/trimmed_or_null.dart";
import "../models/claude_agent_selection.dart";
import "../models/claude_effort_level.dart";

final class const ClaudeBackendCatalog({
  required final List<PluginAgent> agents,
  required final PluginProvidersResult providers,
  required final List<PluginCommand> commands,

  /// Picker id per API-reported model token. Includes catalog
  /// `resolvedModel` values and short family/context aliases such as
  /// `fable[1m]`.
  required final Map<String, String> modelIdsByApiModel,

  /// Every model Claude lists, by id and API name without context suffix and date.
  /// Includes the older versions the picker leaves out, which still run.
  required final Set<String> listedModels,

  /// How long Claude caches a prompt on the account's billing route.
  required final Duration promptCacheLife,

  /// The API model name Claude reports per picker id: the `resolvedModel`
  /// without its context suffix, since Claude reports `opus` and `opus[1m]`
  /// under the same name.
  required final Map<String, String> reportedModelsByModelId,
}) {
  /// The picker id behind an API model name, or null when the catalog has no
  /// such model. Claude can omit a context suffix from a resolved name, so a
  /// bare match takes the first entry sharing the name.
  String? catalogModelId({required String apiModel}) {
    if (modelIdsByApiModel[apiModel] case final id?) return id;
    final bare = _bareModel(apiModel);
    for (final entry in modelIdsByApiModel.entries) {
      if (_bareModel(entry.key) == bare) return entry.value;
    }
    return null;
  }

  /// Whether Claude lists models, but not [modelId] under any of its names.
  bool lacksModel({required String modelId}) =>
      listedModels.isNotEmpty &&
      !listedModels.contains(_undatedModel(modelId)) &&
      catalogModelId(apiModel: modelId) == null;

  /// Whether a turn Claude reports under [apiModel] ran on [modelId]. Either can
  /// leave out the release date.
  static bool ranOn({required String apiModel, required String modelId}) =>
      _undatedModel(apiModel) == _undatedModel(modelId);

  /// Whether Claude reports turns on picker ids [modelId] and [otherModelId]
  /// under the same API model name, as it does for `opus` and `opus[1m]`.
  bool reportsAlike({required String modelId, required String otherModelId}) {
    final reported = reportedModelsByModelId[modelId];
    return reported != null && reported == reportedModelsByModelId[otherModelId];
  }

  static String _bareModel(String model) => model.replaceFirst(RegExp(r"\[[^\]]*\]$"), "");

  static String _undatedModel(String model) => _bareModel(model).replaceFirst(RegExp(r"-\d{8}$"), "");
}

/// Maps Claude's backend catalog into the backend-neutral plugin contract.
final class ClaudeBackendCatalogRepository({required final ClaudeCommandFilesApi _commandFiles}) {
  static const String providerId = "anthropic";

  /// Claude's own catalog entry that resolves to whichever model and effort the
  /// CLI configuration currently prefers. It is dropped rather than surfaced:
  /// a picker entry named "Default" tells the user nothing about what will run.
  static const String _cliDefaultModelId = "default";

  /// Sesori's default selection, named explicitly in place of [_cliDefaultModelId].
  static const String _defaultModelFamily = "opus";

  /// The families Claude ids carry, used to recognize a model's family and to
  /// build its short alias. Picker order comes from [CatalogStrengthOrder].
  static const List<String> modelFamilies = ["fable", "opus", "sonnet", "haiku"];
  static const ClaudeEffortLevel _defaultEffort = ClaudeEffortLevel.high;

  /// Claude's native `/model`, `/effort` and `/fast` are not offered: the
  /// session's selection owns those settings, and the process state it tracks
  /// would drift.
  static const Set<String> selectionCommands = {"model", "effort", "fast"};

  /// Claude's native command that compacts the conversation.
  static const String compactionCommand = "compact";

  /// Claude Code asks for a 60-minute prompt cache on subscription logins and
  /// gets the API's default 5 minutes on API-key, Bedrock and Vertex routes.
  static const int _subscriptionPromptCacheTtlSeconds = 60 * 60;
  static const int _meteredPromptCacheTtlSeconds = 5 * 60;

  /// A directory a probe for [directory] runs in, which lists the project's
  /// commands and skills without running anything the project controls.
  Future<Directory> createProbeMirror({required String directory}) =>
      _commandFiles.createProbeMirror(projectDirectory: directory);

  Future<void> deleteProbeMirror({required Directory mirror}) async {
    try {
      await _commandFiles.deleteProbeMirror(mirror: mirror);
    } on FileSystemException catch (error, stack) {
      // A leftover holds only copied command and skill files in the system
      // temp directory.
      Log.w("[claude] failed to remove catalog probe mirror ${mirror.path}", error, stack);
    }
  }

  /// The names Claude lists for [directory]'s project and user skills, which
  /// [map] labels as skills.
  Future<Set<String>> readSkillNames({required String directory}) async {
    try {
      return await _commandFiles.readSkillNames(projectDirectory: directory);
    } on FileSystemException catch (error, stack) {
      // Labels only: an unreadable skill folder must not fail the whole list,
      // so its skills keep the command label until the next probe.
      Log.w("[claude] skill labels unavailable for $directory", error, stack);
      return const {};
    }
  }

  /// Maps a handshake. Its commands carry no kind, so a command named in
  /// [skillNames] is labelled a skill and every other one a command.
  ClaudeBackendCatalog map({required Map<String, Object?> handshake, required Set<String> skillNames}) {
    final dto = ClaudeBackendCatalogDto.fromJson(handshake);
    final promptCacheLife = Duration(seconds: _promptCacheTtlSeconds(account: dto.account));
    final fastMode = _fastMode(
      disabledReason: dto.fastModeDisabledReason,
      promptCacheTtlSeconds: promptCacheLife.inSeconds,
    );
    final entries = _newestPerFamily([
      for (final model in dto.models)
        if (_model(model, fastMode: fastMode) case final mapped?) (dto: model, model: mapped),
    ]);
    final models = [for (final entry in entries) entry.model];
    final defaultModel =
        models.where((model) => familyOf(modelId: model.id) == _defaultModelFamily).firstOrNull ?? models.firstOrNull;
    final agentModel = defaultModel == null
        ? null
        : PluginAgentModel(
            modelID: defaultModel.id,
            providerID: providerId,
            variant: defaultModel.defaultVariant,
          );

    return ClaudeBackendCatalog(
      // Only the default is advertised: Plan is a harness mode, not an agent.
      agents: List.unmodifiable([
        PluginAgent(
          name: ClaudeAgentSelection.standard.displayName,
          description: ClaudeAgentSelection.standard.description,
          model: agentModel,
          mode: PluginAgentMode.primary,
          hidden: false,
        ),
      ]),
      providers: PluginProvidersResult(
        providers: models.isEmpty
            ? const []
            : [
                PluginProvider(
                  id: providerId,
                  name: "Anthropic",
                  authType: PluginProviderAuthType.oauth,
                  models: models,
                  defaultModelID: defaultModel?.id,
                ),
              ],
      ),
      commands: List.unmodifiable([
        for (final command in dto.commands) ?_command(command, skillNames: skillNames),
      ]),
      modelIdsByApiModel: Map.unmodifiable(_modelIdsByApiModel(entries)),
      listedModels: Set.unmodifiable({
        for (final model in dto.models)
          for (final name in [model.value, model.resolvedModel])
            if (name?.trim() case final trimmed? when trimmed.isNotEmpty) ClaudeBackendCatalog._undatedModel(trimmed),
      }),
      reportedModelsByModelId: Map.unmodifiable({
        for (final entry in entries)
          if (entry.dto.resolvedModel?.trim() case final resolved? when resolved.isNotEmpty)
            entry.model.id: ClaudeBackendCatalog._bareModel(resolved),
      }),
      promptCacheLife: promptCacheLife,
    );
  }

  /// Whether [handshake] masks the account's fast-mode state behind the SDK
  /// opt-in. Claude CLI 2.1.281 checks the opt-in before the account, so a
  /// catalog probe must opt in and re-read the handshake to learn the real
  /// reason (verified live: `extra_usage_disabled` only appears after opting in).
  bool fastModeNeedsOptIn({required Map<String, Object?> handshake}) {
    final dto = ClaudeBackendCatalogDto.fromJson(handshake);
    return dto.fastModeDisabledReason == _sdkOptInRequired &&
        dto.models.any((model) => model.supportsFastMode ?? false);
  }

  static const String _sdkOptInRequired = "sdk_opt_in_required";

  /// The account-level fast mode every fast-capable model shares.
  PluginFastModeSupport _fastMode({required String? disabledReason, required int promptCacheTtlSeconds}) {
    final reason = switch (disabledReason) {
      // Still masked only when the probe's opt-in failed. Prompts opt in
      // through apply_flag_settings, so fast mode stays offered.
      null || _sdkOptInRequired => null,
      // Transient states say nothing about the account. Offering fast mode is
      // less misleading than a disabled control that recovers on its own.
      final String transient && ("network_error" || "pending") => _transientFastModeReason(raw: transient),
      "extra_usage_disabled" => PluginFastModeUnavailableReason.extraUsageDisabled,
      // The CLI's message: "Fast mode requires a paid subscription".
      "free" => PluginFastModeUnavailableReason.notOnPlan,
      // An organization policy turned fast mode off, or excludes its model.
      "preference" || "model_not_allowed" => PluginFastModeUnavailableReason.disabledByOrganization,
      // A non-Anthropic API provider, an environment override, or a remote kill switch.
      "not_first_party" || "disabled_by_env" || "unknown" => PluginFastModeUnavailableReason.unknown,
      final unmapped => _unmappedFastModeReason(raw: unmapped),
    };
    return reason == null
        ? PluginFastModeSupport.available(promptCacheTtlSeconds: promptCacheTtlSeconds)
        : PluginFastModeSupport.unavailable(reason: reason);
  }

  /// The prompt-cache lifetime for [account]'s billing route. An unknown route
  /// keeps the subscription lifetime, the common case for Sesori users.
  int _promptCacheTtlSeconds({required ClaudeAccountDto? account}) =>
      account?.subscriptionType == null && account?.apiProvider != null
      ? _meteredPromptCacheTtlSeconds
      : _subscriptionPromptCacheTtlSeconds;

  PluginFastModeUnavailableReason? _transientFastModeReason({required String raw}) {
    Log.w("[claude] fast mode offered while its availability is transiently unknown: $raw");
    return null;
  }

  PluginFastModeUnavailableReason _unmappedFastModeReason({required String raw}) {
    Log.w("[claude] fast mode unavailable for an unmapped reason: $raw");
    return PluginFastModeUnavailableReason.unknown;
  }

  /// Each family's newest model per context window, strongest first. Claude
  /// CLI 2.1.283 lists pinned older versions (`claude-opus-4-8`) beside the
  /// family aliases; the picker offers only the newest, as it did when the CLI
  /// listed aliases alone. They are dropped rather than tagged with a family:
  /// the CLI reports no release dates, so a client grouping by family would
  /// pick its representative by id, which puts `claude-opus-4-6` above `opus`.
  /// Ranked by the resolved model, because an alias id (`opus`) carries no
  /// version and would otherwise sort below every pinned one.
  List<_CatalogEntry> _newestPerFamily(List<_CatalogEntry> entries) {
    final ranked = CatalogStrengthOrder.models(
      entries,
      idOf: (entry) => entry.dto.resolvedModel?.trim() ?? entry.model.id,
    );
    final families = <String>{};
    final newest = <_CatalogEntry>[];
    for (final entry in ranked) {
      final family = _familyAlias(modelId: entry.model.id);
      if (family == null || families.add(family)) newest.add(entry);
    }
    return newest;
  }

  Map<String, String> _modelIdsByApiModel(List<_CatalogEntry> mappedModels) {
    final ids = <String, String>{};
    for (final entry in mappedModels) {
      if (entry.dto.resolvedModel?.trim() case final resolved? when resolved.isNotEmpty) {
        ids[resolved] = entry.model.id;
      }
    }
    for (final entry in mappedModels) {
      if (_familyAlias(modelId: entry.model.id) case final alias?) {
        ids.putIfAbsent(alias, () => entry.model.id);
      }
    }
    return ids;
  }

  /// The family of [modelId], in the catalog or not; null for an unknown one.
  static String? familyOf({required String modelId}) {
    final bare = ClaudeBackendCatalog._bareModel(modelId);
    for (final family in modelFamilies) {
      if (bare == family || bare.startsWith("$family-") || bare.contains("-$family-") || bare.endsWith("-$family")) {
        return family;
      }
    }
    return null;
  }

  String? _familyAlias({required String modelId}) {
    final family = familyOf(modelId: modelId);
    if (family == null) return null;
    final bare = ClaudeBackendCatalog._bareModel(modelId);
    return "$family${modelId.substring(bare.length)}";
  }

  PluginModel? _model(ClaudeModelDto dto, {required PluginFastModeSupport? fastMode}) {
    final id = dto.value?.trim();
    if (id == null || id.isEmpty || id == _cliDefaultModelId) return null;
    final variants = dto.supportsEffort ?? false
        ? CatalogStrengthOrder.variants({
            for (final raw in dto.supportedEffortLevels) ?ClaudeEffortLevel.tryParse(raw)?.wireValue,
          })
        : <String>[];
    return PluginModel(
      fastMode: dto.supportsFastMode ?? false ? fastMode : null,
      id: id,
      name: trimmedOrNull(value: dto.displayName) ?? trimmedOrNull(value: dto.resolvedModel) ?? id,
      variants: variants,
      defaultVariant: variants.contains(_defaultEffort.wireValue) ? _defaultEffort.wireValue : null,
      family: null,
      isAvailable: true,
      releaseDate: null,
    );
  }

  PluginCommand? _command(ClaudeCommandDto dto, {required Set<String> skillNames}) {
    final name = dto.name?.trim();
    if (name == null || name.isEmpty || selectionCommands.contains(name)) return null;
    return PluginCommand(
      name: name,
      description: trimmedOrNull(value: dto.description),
      hints: [?trimmedOrNull(value: dto.argumentHint)],
      provider: null,
      source: skillNames.contains(name) ? PluginCommandSource.skill : PluginCommandSource.command,
    );
  }
}

typedef _CatalogEntry = ({ClaudeModelDto dto, PluginModel model});
