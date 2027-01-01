import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show approvalToolCallLines;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared;

import "../models/openapi/agent_info.g.dart";
import "../models/openapi/command_info.g.dart";
import "../models/openapi/form_boolean_field.g.dart";
import "../models/openapi/form_field.g.dart";
import "../models/openapi/form_info.g.dart";
import "../models/openapi/form_integer_field.g.dart";
import "../models/openapi/form_multiselect_field.g.dart";
import "../models/openapi/form_number_field.g.dart";
import "../models/openapi/form_option.g.dart";
import "../models/openapi/form_string_field.g.dart";
import "../models/openapi/model_info.g.dart";
import "../models/openapi/permission_request.g.dart";
import "../models/openapi/project.g.dart";
import "../models/openapi/provider_info.g.dart";
import "../models/openapi/session_info.g.dart";
import "../models/openapi/skill_info.g.dart";
import "../models/v2_agent_names.dart";
import "v2_message_mapper.dart";

/// Pure v2 catalog projection with plugin-owned agent-name normalization.
class const V2ModelMapper({required final String _pluginId}) {
  PluginProject mapProject({required Project project, required PluginProjectActivity? activity}) => PluginProject(
    id: project.canonical,
    directory: project.canonical,
    name: project.name ?? _basename(path: project.canonical),
    activity: activity,
  );

  PluginSession mapSession({required SessionInfo session, required String projectId}) => PluginSession(
    id: session.id,
    projectID: projectId,
    directory: session.location.directory,
    parentID: session.parentID,
    title: session.title,
    time: PluginSessionTime(
      created: session.time.created.toInt(),
      updated: session.time.updated.toInt(),
      archived: session.time.archived?.toInt(),
    ),
  );

  /// Activity/deletion metadata needs no agent catalog or prompt defaults.
  shared.Session mapSessionMetadata({required SessionInfo session, required String projectId}) => shared.Session(
    id: session.id,
    pluginId: _pluginId,
    projectID: projectId,
    directory: session.location.directory,
    parentID: session.parentID,
    title: session.title,
    time: shared.SessionTime(
      created: session.time.created.toInt(),
      updated: session.time.updated.toInt(),
      archived: session.time.archived?.toInt(),
    ),
    promptDefaults: null,
    branchName: null,
    lastUserActivityAt: null,
    autoContinuation: null,
    approvalOverride: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );

  shared.Session mapSessionDetails({
    required SessionInfo session,
    required String projectId,
    required V2AgentNames agentNames,
  }) => mapSessionMetadata(session: session, projectId: projectId).copyWith(
    promptDefaults: shared.SessionPromptDefaults(
      agent: switch (session.agent) {
        final id? => agentNames.displayName(id: id),
        null => null,
      },
      model: switch (session.model) {
        final model? => shared.AgentModel(providerID: model.providerID, modelID: model.id, variant: model.variant),
        null => null,
      },
    ),
  );

  /// Without [agentNames] the agent is left out: its native id is not the
  /// display name the bridge stores.
  PluginSessionSelection mapSessionSelection({required SessionInfo session, required V2AgentNames? agentNames}) =>
      PluginSessionSelection(
        agent: switch ((session.agent, agentNames)) {
          (final id?, final names?) => names.displayName(id: id),
          _ => null,
        },
        model: switch (session.model) {
          final model? => PluginAgentModel(providerID: model.providerID, modelID: model.id, variant: model.variant),
          null => null,
        },
      );

  PluginAgent mapAgent({required AgentInfo agent}) => PluginAgent(
    name: agent.name,
    description: agent.description,
    model: switch (agent.model) {
      final model? => PluginAgentModel(providerID: model.providerID, modelID: model.id, variant: model.variant),
      null => null,
    },
    mode: switch (agent.mode) {
      AgentInfoMode.primary => PluginAgentMode.primary,
      AgentInfoMode.subagent => PluginAgentMode.subagent,
      AgentInfoMode.all => PluginAgentMode.all,
      AgentInfoMode.unknown => PluginAgentMode.unknown,
    },
    hidden: agent.hidden,
  );

  PluginProvidersResult mapProviders({
    required List<ProviderInfo> providers,
    required List<ModelInfo> models,
    required ModelInfo? defaultModel,
  }) => PluginProvidersResult(
    providers: [
      for (final provider in providers)
        if (provider.activation != ProviderInfoActivation.disabled)
          PluginProvider(
            id: provider.id,
            name: provider.name,
            authType: PluginProviderAuthType.unknown,
            models: _providerModels(models: models.where((model) => model.providerID == provider.id)),
            defaultModelID: defaultModel?.providerID == provider.id ? defaultModel?.id : null,
          ),
    ],
  );

  List<PluginModel> _providerModels({required Iterable<ModelInfo> models}) {
    final mapped =
        models.map((model) {
          final variants = model.variants.map((variant) => variant.id).toList();
          return PluginModel(
            id: model.id,
            name: model.name,
            family: model.family,
            variants: CatalogStrengthOrder.variants(variants),
            defaultVariant: CatalogStrengthOrder.backendDefault(variants),
            isAvailable: model.enabled && model.status != ModelInfoStatus.deprecated,
            releaseDate: model.time.released > 0
                ? DateTime.fromMillisecondsSinceEpoch(model.time.released.toInt(), isUtc: true)
                : null,
            fastMode: null,
          );
        }).toList()..sort((a, b) {
          final left = a.releaseDate;
          final right = b.releaseDate;
          if (left == null && right != null) return 1;
          if (right == null && left != null) return -1;
          final byDate = left == null || right == null ? 0 : right.compareTo(left);
          return byDate == 0 ? a.name.compareTo(b.name) : byDate;
        });
    return CatalogStrengthOrder.models(mapped, idOf: (model) => model.id);
  }

  PluginCommand mapCommand({required CommandInfo command}) => PluginCommand(
    name: command.name,
    description: command.description,
    provider: null,
    source: PluginCommandSource.unknown,
  );

  /// A prompt attaches a skill by its id, so the id is the command name too.
  PluginCommand mapSkill({required SkillInfo skill}) => PluginCommand(
    name: skill.id,
    description: skill.description,
    provider: null,
    source: PluginCommandSource.skill,
  );

  /// The start of the names OpenCode gives the tools of MCP server [server].
  static String mcpToolPrefix({required String server}) => "${server.replaceAll(RegExp("[^a-zA-Z0-9_-]"), "_")}_";

  /// The arguments of the MCP tool call [permission] asks for; null for any
  /// other request, which names in `resources` what it is about.
  static Map<String, dynamic>? mcpToolArguments({required PermissionRequest permission}) => switch (permission) {
    PermissionRequest(resources: ["*"], metadata: {"input": final Map<String, dynamic> input}) => input,
    _ => null,
  };

  /// [shellCommand] is the whole command of the call this asks for. OpenCode's
  /// `resources` only list its parts, without `cd` and the operators between
  /// them, so they are labelled when they have to stand in for it.
  /// [mcpServer] is the server of the MCP tool this asks for, when known.
  PluginPendingPermission mapPermission({
    required PermissionRequest permission,
    required String? displaySessionId,
    required String? shellCommand,
    required String? mcpServer,
  }) => PluginPendingPermission(
    id: permission.id,
    sessionID: permission.sessionID,
    displaySessionId: displaySessionId,
    tool: permission.action,
    description: switch (permission) {
      _ when shellCommand != null => markdownCodeBlock(text: shellCommand),
      PermissionRequest(:final message?) => markdownCodeBlock(text: message),
      PermissionRequest(:final action) when mcpToolArguments(permission: permission) != null => markdownCodeBlock(
        text: approvalToolCallLines(
          server: mcpServer,
          tool: mcpServer == null ? action : action.substring(mcpToolPrefix(server: mcpServer).length),
          arguments: mcpToolArguments(permission: permission) ?? const {},
        ).join("\n"),
      ),
      PermissionRequest(resources: []) => markdownCodeBlock(text: permission.action),
      PermissionRequest(:final action, :final resources) when V2MessageMapper.isShellTool(name: action) =>
        "OpenCode's summary of the command:\n\n${markdownCodeBlock(text: resources.join(", "))}",
      PermissionRequest(:final resources) => markdownCodeBlock(text: resources.join(", ")),
    },
    // OpenCode answers "always" as "once" when the request has nothing to
    // save (no savable site, or a managed save policy cleared `save`), and
    // its Desktop app hides the option then; mirror that.
    allowAlways: permission.save?.isNotEmpty ?? false,
  );

  /// Shared field ordering for display and the future answer mapper. Conditions
  /// remain a native-only capability; hidden/external fields are not rendered.
  static List<FormField> visibleFormFields({required FormInfo form}) => form.fields.items
      .where(
        (field) => switch (field) {
          FormStringField(:final hidden) ||
          FormMultiselectField(:final hidden) ||
          FormBooleanField(:final hidden) ||
          FormNumberField(:final hidden) ||
          FormIntegerField(:final hidden) => hidden != true,
          _ => false,
        },
      )
      .toList();

  PluginPendingQuestion? mapForm({required FormInfo form, required String? displaySessionId}) {
    final fields = visibleFormFields(form: form);
    if (fields.isEmpty) {
      Log.w("OpenCode v2 form ${form.id} has no field Sesori can show");
      return null;
    }
    return PluginPendingQuestion(
      interactionKind: PluginQuestionInteractionKind.question,
      id: form.id,
      sessionID: form.sessionID,
      displaySessionId: displaySessionId,
      questions: [for (final field in fields) _mapField(field: field)],
    );
  }

  PluginQuestionInfo _mapField({required FormField field}) => switch (field) {
    FormStringField() => _question(
      key: field.key,
      title: field.title,
      description: field.description,
      options: _options(options: field.options ?? const [], defaults: {?field.defaultValue}),
      multiple: false,
      custom: field.options == null || (field.custom ?? false),
    ),
    FormMultiselectField() => _question(
      key: field.key,
      title: field.title,
      description: field.description,
      options: _options(options: field.options, defaults: {...?field.defaultValue}),
      multiple: true,
      custom: field.custom ?? false,
    ),
    FormBooleanField() => _question(
      key: field.key,
      title: field.title,
      description: field.description,
      options: [
        PluginQuestionOption(label: "true", description: "Yes", isDefault: field.defaultValue ?? false),
        PluginQuestionOption(label: "false", description: "No", isDefault: field.defaultValue == false),
      ],
      multiple: false,
      custom: false,
    ),
    FormNumberField(:final key, :final title, :final description) ||
    FormIntegerField(
      :final key,
      :final title,
      :final description,
    ) => _question(key: key, title: title, description: description, options: const [], multiple: false, custom: true),
    _ => throw StateError("Only supported visible fields reach question projection"),
  };

  List<PluginQuestionOption> _options({required List<FormOption> options, required Set<String> defaults}) => [
    for (final option in options)
      PluginQuestionOption(
        label: option.label,
        description: option.description ?? option.label,
        isDefault: defaults.contains(option.value),
      ),
  ];

  PluginQuestionInfo _question({
    required String key,
    required String? title,
    required String? description,
    required List<PluginQuestionOption> options,
    required bool multiple,
    required bool custom,
  }) => PluginQuestionInfo(
    header: title ?? key,
    question: description ?? title ?? key,
    options: options,
    multiple: multiple,
    custom: custom,
  );

  String? _basename({required String path}) {
    final segments = path.replaceAll(r"\", "/").split("/").where((segment) => segment.isNotEmpty);
    return segments.isEmpty ? null : segments.last;
  }
}
